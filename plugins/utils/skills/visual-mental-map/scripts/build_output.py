#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["typst>=0.15,<0.16", "Pillow>=11,<13", "pymupdf>=1.26,<2"]
# ///
"""Build a portable Markdown/PDF explanation from prose and a LikeC4 project."""

import argparse
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import urlparse
from wireframes import validate_pages, content_parts, page_geometry, page_lints, write_preview, MARGIN, PADDING
from graph_layout import apply_grid
from document_quality import validate_groups, explanation_candidates, write_diagnostics

SKILL = Path(__file__).resolve().parent.parent
TEMPLATE = Path(__file__).resolve().parent / "typst" / "report.typ"
FONTS = SKILL / "assets" / "fonts"
MAX_BLOCKS = 6
MAX_ARROWS = 6
MAX_LIFELINES = 4
MAX_MESSAGES = 8
MAX_COLORS = 3
MAX_SHAPES = 3
MAX_DESCRIPTION_WORDS = 8
MIN_LABEL_PT = 14
STYLES = ("progressive", "pyramid", "narrative", "imrad")
LABEL_KEYS = ("figure", "sources", "answer", "limits", "legend", "contents", "audience", "date")
LABELS = {
    "en": {"figure": "Figure", "sources": "Sources", "answer": "Answer", "limits": "Limits", "legend": "Legend",
           "contents": "Contents", "audience": "Audience", "date": "Date"},
    "pt-BR": {"figure": "Figura", "sources": "Fontes", "answer": "Resposta", "limits": "Limites", "legend": "Legenda",
              "contents": "Sumário", "audience": "Público", "date": "Data"},
    "es": {"figure": "Figura", "sources": "Fuentes", "answer": "Respuesta", "limits": "Límites", "legend": "Leyenda",
           "contents": "Índice", "audience": "Público", "date": "Fecha"},
}
LABELS["pt"] = LABELS["pt-BR"]
# LikeC4 1.53.0 palette from @likec4/core styles: element fill and stroke, relationship line.
ELEMENT_COLORS = {
    "primary": ("#3b82f6", "#2563eb"), "blue": ("#3b82f6", "#2563eb"),
    "secondary": ("#0284c7", "#0369a1"), "sky": ("#0284c7", "#0369a1"),
    "muted": ("#64748b", "#475569"), "slate": ("#64748b", "#475569"),
    "gray": ("#737373", "#525252"), "red": ("#AC4D39", "#853A2D"), "green": ("#428a4f", "#2d5d39"),
    "amber": ("#A35829", "#7E451D"), "indigo": ("#6366f1", "#4f46e5"),
}
RELATIONSHIP_COLORS = {
    "primary": "#3b82f6", "blue": "#3b82f6", "secondary": "#0ea5e9", "sky": "#0ea5e9", "muted": "#64748b",
    "slate": "#64748b", "gray": "#8D8D8D", "red": "#AC4D39", "green": "#15803d", "amber": "#b45309", "indigo": "#6366f1",
}


def require_text(value, field):
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"{field} must be a non-empty string")
    return value


def text_list(value, field, required=False):
    if not isinstance(value, list) or (required and not value):
        raise ValueError(f"{field} must be {'a non-empty' if required else 'an'} array")
    for item in value:
        require_text(item, field)


def identifier(value, field):
    require_text(value, field)
    if not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_-]*", value):
        raise ValueError(f"{field} must start with a letter and contain letters, digits, _ or -")


def validate_manifest(data):
    if isinstance(data, dict) and data.get("schema_version") == 1:
        raise ValueError("Schema version 1 is no longer supported since visual-mental-map 2.0.0. "
                         "Rebuild archived reports with skill version 1.1.0, or migrate the manifest to a version 2 page plan.")
    if not isinstance(data, dict) or data.get("schema_version") != 2:
        raise ValueError("Expected an object with schema_version: 2")
    for key in ("title", "audience", "objective", "project"):
        require_text(data.get(key), key)
    text_list(data.get("summary"), "summary", required=True)
    if data.get("style", "progressive") not in STYLES:
        raise ValueError(f"style must be one of {', '.join(STYLES)}")
    for key in ("cover", "toc"):
        if not isinstance(data.get(key, False), bool):
            raise ValueError(f"{key} must be true or false")
    if not isinstance(data.get("legend", False), bool) and data.get("legend") != "local":
        raise ValueError("legend must be true, false, or local")
    for key in ("date", "subtitle"):
        if key in data:
            require_text(data[key], key)
    language = data.get("language", "en")
    if not isinstance(language, str) or not re.fullmatch(r"[a-z]{2,3}(-[A-Za-z0-9]{2,8})*", language):
        raise ValueError("language must be a BCP-47 tag such as en, pt-BR, or es")
    labels = data.get("labels", {})
    if not isinstance(labels, dict) or set(labels) - set(LABEL_KEYS) or any(not isinstance(v, str) or not v.strip() for v in labels.values()):
        raise ValueError(f"labels must map a subset of {', '.join(LABEL_KEYS)} to non-empty strings")
    if "sources_title" in data:
        require_text(data["sources_title"], "sources_title")
    sources = data.get("sources", [])
    sections = data.get("sections")
    if not isinstance(sources, list) or not isinstance(sections, list) or not sections:
        raise ValueError("sources must be an array and sections must be a non-empty array")
    source_ids = set()
    for source in sources:
        if not isinstance(source, dict):
            raise ValueError("Each source must be an object")
        identifier(source.get("id"), "source.id")
        if source["id"] in source_ids:
            raise ValueError(f"Duplicate source ID: {source['id']}")
        source_ids.add(source["id"])
        for key in ("title", "reference"):
            require_text(source.get(key), f"source.{key}")
        if "url" in source:
            url = require_text(source["url"], "source.url")
            if urlparse(url).scheme not in ("https", "http"):
                raise ValueError("source.url must use https or http; put file paths in reference")
    section_ids = set()
    diagrams = []
    for section in sections:
        if not isinstance(section, dict):
            raise ValueError("Each section must be an object")
        identifier(section.get("id"), "section.id")
        if section["id"] in section_ids:
            raise ValueError(f"Duplicate section ID: {section['id']}")
        section_ids.add(section["id"])
        require_text(section.get("title"), "section.title")
        text_list(section.get("paragraphs", []), "section.paragraphs", required=section.get("diagram") is None)
        text_list(section.get("bullets", []), "section.bullets")
        text_list(section.get("source_refs", []), "section.source_refs")
        if set(section.get("source_refs", [])) - source_ids:
            raise ValueError(f"Unknown source reference in section {section['id']}")
        for key in ("takeaway", "bridge"):
            if key in section:
                require_text(section[key], f"section.{key}")
        diagram = section.get("diagram")
        if diagram is not None:
            if not isinstance(diagram, dict):
                raise ValueError("section.diagram must be an object")
            identifier(diagram.get("view"), "diagram.view")
            for key in ("alt", "caption"):
                require_text(diagram.get(key), f"diagram.{key}")
            if "scope" in diagram:
                require_text(diagram["scope"], "diagram.scope")
            if not isinstance(diagram.get("repeat_legend", False), bool):
                raise ValueError("diagram.repeat_legend must be true or false")
            diagrams.append(diagram)
    if not diagrams:
        raise ValueError("A visual mental map needs at least one LikeC4 diagram")
    if len({d['view'] for d in diagrams}) != len(diagrams):
        raise ValueError("Use each view once; synthesize in prose or create a distinct focused view")
    validate_pages(data)
    validate_groups(data)
    return diagrams


def document_labels(data):
    language = data.get("language", "en")
    labels = dict(LABELS.get(language) or LABELS.get(language.split("-")[0]) or LABELS["en"])
    if data.get("sources_title"):
        labels["sources"] = data["sources_title"]
    labels.update(data.get("labels", {}))
    return labels


def run_cli(command, args, cwd, log):
    invocation = [*command, *map(str, args)]
    print(f"Running {shlex.join(invocation)}", file=sys.stderr, flush=True)
    environment = dict(os.environ, CI="true", NO_UPDATE_NOTIFIER="1")
    result = subprocess.run(invocation, cwd=cwd, env=environment, capture_output=True, text=True, timeout=240)
    log.append({"command": invocation, "returncode": result.returncode,
                "stdout": result.stdout, "stderr": result.stderr})
    if result.returncode:
        raise ValueError(f"LikeC4 failed:\n{result.stderr[-6000:]}\n{result.stdout[-2000:]}")
    return result.stdout


def exported_model(payload, project_name):
    models = payload if isinstance(payload, list) else [payload]
    matches = [m for m in models if isinstance(m, dict) and m.get("projectId") == project_name]
    if len(matches) != 1 or not isinstance(matches[0].get("views"), dict):
        raise ValueError("Unsupported LikeC4 JSON export: expected one selected project with views")
    return matches[0]


def is_sequence(view):
    return view.get("variant") == "sequence"


def check_view(view, diagram):
    if view.get("drifts"):
        raise ValueError(f"View {diagram['view']} has a stale manual layout; refresh its snapshot from the current model")
    nodes, edges = view.get("nodes"), view.get("edges")
    if not isinstance(nodes, list) or not isinstance(edges, list):
        raise ValueError(f"View {diagram['view']} lacks computed nodes/edges")
    name = diagram["view"]
    sequence = is_sequence(view)
    if sequence:
        if not 1 <= len(nodes) <= MAX_LIFELINES:
            raise ValueError(f"View {name} has {len(nodes)} lifelines; maximum is {MAX_LIFELINES}. Split the scenario.")
        if len(edges) > MAX_MESSAGES:
            raise ValueError(f"View {name} has {len(edges)} messages; maximum is {MAX_MESSAGES}. Split the scenario.")
        if "grid" in diagram:
            raise ValueError(f"View {name} is a sequence; diagram.grid applies to block views only")
    else:
        if not 1 <= len(nodes) <= MAX_BLOCKS:
            raise ValueError(f"View {name} has {len(nodes)} visible blocks; maximum is {MAX_BLOCKS}. Split it.")
        if len(edges) > MAX_ARROWS:
            raise ValueError(f"View {name} has {len(edges)} arrows; maximum is {MAX_ARROWS}. Split it.")
    if any(n.get("level", 0) > 1 for n in nodes):
        raise ValueError(f"View {name} has nested containers. Expand the child in a separate view.")
    colors = sorted({n.get("color", "primary") for n in nodes})
    shapes = sorted({n.get("shape", "rectangle") for n in nodes if n.get("kind") != "@group"})
    if len(colors) > MAX_COLORS:
        raise ValueError(f"View {name} uses {len(colors)} colors ({', '.join(colors)}); maximum is {MAX_COLORS}. One meaning per color.")
    if len(shapes) > MAX_SHAPES:
        raise ValueError(f"View {name} uses {len(shapes)} shapes ({', '.join(shapes)}); maximum is {MAX_SHAPES}. Split the question.")
    warnings = []
    if not sequence and len(nodes) >= 5:
        require_text(diagram.get("density_reason"), f"{name}.density_reason for 5–6 blocks")
        warnings.append("5–6 blocks: inspect the stated reason and page readability")
    if not sequence and len(edges) > len(nodes):
        warnings.append("More arrows than blocks: consider separate scenarios")
    for node in nodes:
        title = node.get("title") or ""
        if len(title.split()) > 5:
            warnings.append(f"Long block title: {title}")
        description = node.get("description")
        if isinstance(description, dict):
            description = description.get("txt") or description.get("md") or ""
        if description and len(description.split()) > MAX_DESCRIPTION_WORDS:
            warnings.append(f"Block {node['id']} description over {MAX_DESCRIPTION_WORDS} words: keep it to a phrase, explain in prose")
        if node.get("icon") and len(title.split()) == 1:
            warnings.append(f"Block {node['id']} has an icon next to a one-word title; check that it adds information")
    for edge in edges:
        if len((edge.get("label") or "").split()) > 4:
            warnings.append(f"Long arrow label: {edge['label']}")
    return {"blocks": len(nodes), "arrows": len(edges), "sequence": sequence,
            "colors": colors, "shapes": shapes, "warnings": warnings}


def smallest_label_height(view):
    """Smallest label box in the view; an unlabeled arrow has none and is skipped."""
    boxes = [item.get("labelBBox") for item in [*view["nodes"], *view["edges"]]]
    if is_sequence(view):
        boxes = [n.get("labelBBox") for n in view["nodes"]]
        boxes += [s.get("labelBBox") for s in (view.get("sequenceLayout") or {}).get("steps", [])]
    heights = [(box or {}).get("height", 0) for box in boxes]
    return min((h for h in heights if h > 0), default=0)


def space_arrow_labels(views, diagrams, project):
    config = json.loads((project / "likec4.config.json").read_text(encoding="utf-8"))
    folder = (project / config.get("manualLayouts", {}).get("outDir", ".likec4")).resolve()
    if not folder.is_relative_to(project.resolve()):
        raise ValueError("Manual layouts must remain inside the report project")
    folder.mkdir(parents=True, exist_ok=True)
    for diagram in diagrams:
        view = views[diagram["view"]]
        if is_sequence(view):
            continue
        if "grid" in diagram:
            apply_grid(view, diagram["grid"])
        for edge in view["edges"]:
            box, points = edge.get("labelBBox"), edge.get("points", [])
            if not box or not edge.get("label") or len(points) < 2:
                continue
            middle = (len(points) - 1) // 2
            left, right = points[middle], points[middle + 1]
            x, y = (left[0] + right[0]) / 2, (left[1] + right[1]) / 2
            # LikeC4 1.53 paints the background 4px vertically and 6px
            # horizontally beyond labelBBox; reserve 12px more for clearance.
            if abs(right[0] - left[0]) >= abs(right[1] - left[1]):
                box["y"] = y - box["height"] - 16
            else:
                box["x"] = x + 18
            bounds = view["bounds"]
            x0, y0 = min(bounds["x"], box["x"] - 8), min(bounds["y"], box["y"] - 8)
            x1 = max(bounds["x"] + bounds["width"], box["x"] + box["width"] + 8)
            y1 = max(bounds["y"] + bounds["height"], box["y"] + box["height"] + 8)
            # Playwright rejects a fractional viewport, and a label midpoint
            # between two odd coordinates produces one.
            x0, y0 = int(x0 // 1), int(y0 // 1)
            bounds.update(x=x0, y=y0, width=int(-(-x1 // 1)) - x0, height=int(-(-y1 // 1)) - y0)
        view["_layout"] = "manual"
        (folder / f'{view["id"]}.likec4.snap').write_text(json.dumps(view, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def color_values(token, spec):
    custom = (spec.get("customColors") or {}).get(token) or {}
    fill, stroke = ELEMENT_COLORS.get(token, (None, None))
    elements = custom.get("elements") or {}
    line = RELATIONSHIP_COLORS.get(token) or (custom.get("relationships") or {}).get("line")
    return elements.get("fill") or fill or "#737373", elements.get("stroke") or stroke or "#525252", line or "#8D8D8D"


def legend_entries(views, diagrams, spec):
    elements, relationships = {}, {}
    for diagram in diagrams:
        view = views[diagram["view"]]
        for node in view["nodes"]:
            kind = node.get("kind")
            appearance = element_appearance(node)
            if not kind or kind == "@group" or appearance in elements:
                continue
            declared = (spec.get("elements") or {}).get(kind) or (spec.get("deployments") or {}).get(kind) or {}
            fill, stroke, _ = color_values(node.get("color", "primary"), spec)
            elements[appearance] = {"kind": kind, "notation": declared.get("notation"), "shape": node.get("shape", "rectangle"),
                              "color": node.get("color", "primary"), "fill": fill, "stroke": stroke,
                              "multiple": bool((node.get("style") or {}).get("multiple"))}
        for edge in view["edges"]:
            kind = edge.get("kind")
            appearance = relationship_appearance(edge)
            if not kind or kind == "@step" or appearance in relationships:
                continue
            declared = (spec.get("relationships") or {}).get(kind) or {}
            _, _, line = color_values(edge.get("color", "gray"), spec)
            relationships[appearance] = {"kind": kind, "notation": declared.get("notation"), "line": edge.get("line", "dashed"),
                                   "head": edge.get("head") or "normal", "color": line, "color_token": edge.get("color", "gray")}
    return list(elements.values()), list(relationships.values())


def element_appearance(node):
    return (node.get("kind"), node.get("shape", "rectangle"), node.get("color", "primary"),
            bool(node.get("multiple", (node.get("style") or {}).get("multiple"))))


def relationship_appearance(edge):
    return (edge.get("kind"), edge.get("line", "dashed"), edge.get("head") or "normal", edge.get("color_token", edge.get("color", "gray")))


def local_key(view, legend, seen, page, repeat):
    nodes = {element_appearance(n) for n in view["nodes"]}
    edges = {relationship_appearance(e) for e in view["edges"]}
    used = {"elements": [e for e in legend["elements"] if element_appearance(e) in nodes],
            "relationships": [r for r in legend["relationships"] if relationship_appearance(r) in edges]}
    key, distant = {}, []
    for category, entries in used.items():
        key[category] = []
        for entry in entries:
            appearance = json.dumps(entry, sort_keys=True)
            if repeat or appearance not in seen:
                key[category].append(entry)
                seen[appearance] = page
            elif seen[appearance] < page:
                distant.append(entry["notation"])
    return key, distant


def check_legend(data, elements, relationships):
    warnings = []
    missing = [e["kind"] for e in [*elements, *relationships] if not e.get("notation")]
    if data.get("legend"):
        if missing:
            raise ValueError(f"The legend needs a notation for every kind in the document; missing: {', '.join(missing)}")
    else:
        shapes = {e["shape"] for e in elements}
        if len(shapes) >= 3 or relationships:
            warnings.append("Document uses several shapes or relationship kinds without a legend; add notation to the specification and set legend: true")
    return warnings


def md_text(value):
    return re.sub(r"([\\`*_\[\]<>])", r"\\\1", value)


def build_items(data, diagrams, views, images, legend):
    """Turn the page plan into drawable items shared by the PDF template and the Markdown writer."""
    from PIL import Image as Raster
    parts = content_parts(data)
    sources = {s["id"]: n for n, s in enumerate(data.get("sources", []), 1)}
    section_numbers = {s["id"]: str(n) for n, s in enumerate(data["sections"], 1)} if data.get("style") == "imrad" else {}
    figure = 0
    seen_keys = {}
    pages = []
    for number, page in enumerate(data["pages"], 1):
        width, height, boxes = page_geometry(page)
        cells = []
        for order, (cell, (x, y, w, h)) in enumerate(zip(page["cells"], boxes), 1):
            items = []
            for ref in cell["content"]:
                start = len(items)
                if ref == "intro":
                    items.append({"kind": "title", "text": data["title"], "ref": ref})
                    items.append({"kind": "summary", "paragraphs": list(data["summary"]), "ref": ref})
                    continue
                for kind, value in parts[ref]:
                    if kind == "section":
                        items.append({"kind": "heading", "id": value["id"], "text": value["title"],
                                      "number": section_numbers.get(value["id"])})
                    elif kind in ("paragraph", "bullet", "takeaway", "bridge"):
                        items.append({"kind": kind, "text": value})
                    elif kind == "citations":
                        items.append({"kind": "citations", "refs": [{"id": s["id"], "number": sources[s["id"]], "title": s["title"]} for s in value]})
                    elif kind == "diagram":
                        figure += 1
                        view = views[value["view"]]
                        if images is None:
                            px = [2 * view["bounds"][key] for key in ("width", "height")]
                        else:
                            with Raster.open(images / f'{value["view"]}.png') as raster:
                                px = list(raster.size)
                        items.append({"kind": "figure", "view": value["view"], "number": figure,
                                      "image": f'/assets/images/{value["view"]}.png', "px": px,
                                      "native_label_h": smallest_label_height(view),
                                      "alt": value["alt"], "caption": value["caption"], "scope": value.get("scope", "")})
                        if data.get("legend") == "local":
                            key, distant = local_key(view, legend, seen_keys, number, value.get("repeat_legend", False))
                            if key["elements"] or key["relationships"]:
                                items[-1]["key"] = key
                            items[-1]["distant_key"] = distant
                    elif kind == "legend":
                        items.append({"kind": "legend", **legend})
                    elif kind == "sources_title":
                        items.append({"kind": "sources_title"})
                    elif kind == "source":
                        items.append({"kind": "source", "id": value["id"], "number": sources[value["id"]],
                                      "title": value["title"], "reference": value["reference"], "url": value.get("url")})
                for item in items[start:]:
                    item["ref"] = ref
            cells.append({"order": order, "content": cell["content"], "x": round(x - MARGIN, 3), "y": round(y - MARGIN, 3),
                          "w": round(w, 3), "h": round(h, 3), "box_pt": [round(v, 2) for v in (x, y, w, h)], "items": items})
        first_ref = page["cells"][0]["content"][0]
        section = next((s for s in data["sections"] if first_ref.startswith(s["id"] + ".")), None)
        pages.append({"number": number, "orientation": page.get("orientation", "portrait"),
                      "width": round(width, 3), "height": round(height, 3), "cells": cells,
                      "opening": section["title"] if section else None})
    language = data.get("language", "en")
    lang, _, region = language.partition("-")
    title = data["title"]
    document = {"title": title, "short_title": title if len(title) <= 60 else title[:57].rstrip() + "…",
            "audience": data["audience"], "objective": data["objective"], "subtitle": data.get("subtitle"), "date": data.get("date"),
            "style": data.get("style", "progressive"), "cover": bool(data.get("cover")), "toc": bool(data.get("toc")),
            "lang": lang, "region": region.upper() or None, "labels": document_labels(data), "pages": pages}
    document["groups"] = explanation_candidates(data, document)
    return document


def write_markdown(document, output):
    labels, style = document["labels"], document["style"]
    lines = []
    for page in document["pages"]:
        for cell in page["cells"]:
            for item in cell["items"]:
                kind = item["kind"]
                if kind == "title":
                    lines.append(f"# {md_text(item['text'])}")
                elif kind == "summary":
                    if style == "pyramid":
                        lines.append(f"> **{md_text(labels['answer'])}.** " + "\n>\n> ".join(md_text(p) for p in item["paragraphs"]))
                    else:
                        lines.extend(md_text(p) for p in item["paragraphs"])
                elif kind == "heading":
                    number = f"{item['number']} " if item.get("number") else ""
                    lines.append(f'<a id="{item["id"]}"></a>\n\n## {number}{md_text(item["text"])}')
                elif kind == "paragraph":
                    lines.append(md_text(item["text"]))
                elif kind == "bullet":
                    lines.append("- " + md_text(item["text"]))
                elif kind == "citations":
                    lines.append(" ".join(f"[\\[{r['number']}\\]](#source-{r['number']})" for r in item["refs"]))
                elif kind == "figure":
                    lines.extend([f'![{md_text(item["alt"])}](assets/images/{item["view"]}.png)',
                                  f"**{md_text(labels['figure'])} {item['number']}.** {md_text(item['caption'])}"])
                    if item["scope"]:
                        lines.append(f"*{md_text(labels['limits'])}:* {md_text(item['scope'])}" if style == "imrad" else md_text(item["scope"]))
                    if item.get("key"):
                        lines.append(markdown_legend(item["key"], labels))
                elif kind == "takeaway":
                    lines.append("> " + md_text(item["text"]))
                elif kind == "bridge":
                    lines.append(f"*{md_text(item['text'])}*")
                elif kind == "legend":
                    lines.append(markdown_legend(item, labels))
                elif kind == "sources_title":
                    lines.append(f"## {md_text(labels['sources'])}")
                elif kind == "source":
                    label = md_text(item["title"])
                    if item.get("url"):
                        label = f'[{label}](<{item["url"]}>)'
                    lines.append(f'<a id="source-{item["number"]}"></a>\n\n\\[{item["number"]}\\] {label}. {md_text(item["reference"])}')
    (output / "report.md").write_text("\n\n".join(lines) + "\n", encoding="utf-8")


def markdown_legend(item, labels):
    rows = [f"**{md_text(labels['legend'])}**", ""]
    rows += [f"- {md_text(e['notation'] or '')} ({e['shape']}, {e['color']})" for e in item["elements"]]
    rows += [f"- {md_text(r['notation'] or '')} ({r['line']} line, {r['head']} head)" for r in item["relationships"]]
    return "\n".join(rows)


def compose_pdf(document, output, font_dir, measure_only=False):
    import typst
    template = output / "assets" / "typst" / "report.typ"
    template.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(TEMPLATE, template)
    (output / "assets" / "document.json").write_text(json.dumps(document, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    options = dict(root=str(output), font_paths=[str(font_dir)], ignore_system_fonts=True,
                   sys_inputs={"document": "/assets/document.json", "measure-only": str(measure_only).lower()})
    try:
        if not measure_only:
            typst.compile(str(template), output=str(output / "report.pdf"), **options)
        measured = json.loads(typst.query(str(template), "<cell-layout>", field="value", **options))
        if document.get("groups"):
            measured[0]["groups"] = json.loads(typst.query(str(template), "<group-layout>", field="value", **options))
    except (RuntimeError, typst.TypstError) as error:
        raise ValueError(f"PDF composition failed: {error}") from error
    if not measure_only:
        import pymupdf
        with pymupdf.open(output / "report.pdf") as pdf:
            offset = len(pdf) - len(document["pages"])
            if offset != int(document["cover"]) + int(document["toc"]):
                raise ValueError("PDF page count differs from the page plan")
            for plan, page in zip(document["pages"], list(pdf)[offset:]):
                for word in page.get_text("words"):
                    for cell in plan["cells"]:
                        left, top = MARGIN + cell["x"], MARGIN + cell["y"]
                        if left <= word[0] < left + cell["w"] and top <= word[1] < top + cell["h"]:
                            if word[2] > left + cell["w"] + 0.5:
                                raise ValueError(f"Page {plan['number']}, cell {cell['order']}: text exceeds cell width: {word[4]}")
    return measured


def write_layout_report(data, document, measured, quality, output):
    lints = page_lints(data)
    layout = []
    for page in document["pages"]:
        report = {"page": page["number"], "orientation": page["orientation"], "cells": [],
                  "warnings": [message for number, message in lints if number == page["number"]]}
        for cell in page["cells"]:
            record = next((m for m in measured if m["page"] == page["number"] and m["order"] == cell["order"]), None)
            if record is None:
                raise ValueError(f"Page {page['number']}, cell {cell['order']} was not composed")
            entry = {"content": cell["content"], "box_pt": cell["box_pt"],
                     "text_height_pt": round(record["text_height_pt"], 2),
                     "used_height_fraction": round(record["used_height_fraction"], 3), "warnings": []}
            entry["blocks"] = record.get("blocks", [])
            if record["used_height_fraction"] < 0.45 and not all(ref.endswith(".after") for ref in cell["content"]):
                entry["warnings"].append("Less than 45% of cell height used; review the row weights or intentional whitespace")
            if record["text_height_pt"] > cell["h"] - 2 * PADDING:
                entry["warnings"].append("Text exceeds the cell height; enlarge or split the cell")
            figure = next((i for i in cell["items"] if i["kind"] == "figure"), None)
            if figure:
                entry["view"] = figure["view"]
                entry["image_pt"] = [round(v, 2) for v in record["image_pt"]]
                entry["smallest_label_box_pt_estimate"] = round(record["label_box_pt"], 1) if figure["native_label_h"] else None
                if min(record["image_pt"]) <= 0:
                    entry["warnings"].append("Caption and prose leave no room for the graph")
                if figure["native_label_h"] and record["label_box_pt"] < MIN_LABEL_PT:
                    entry["warnings"].append(f"Graph label box below {MIN_LABEL_PT}pt; enlarge its cell or reflow the graph")
                quality[figure["view"]].update(page=page["number"], page_orientation=page["orientation"], figure=figure["number"],
                                               image_width_pt=entry["image_pt"][0], image_height_pt=entry["image_pt"][1],
                                               smallest_label_box_pt_estimate=entry["smallest_label_box_pt_estimate"])
            report["cells"].append(entry)
        layout.append(report)
        write_preview(data["pages"][page["number"] - 1], page["number"], output / "assets" / "wireframes" / f"page-{page['number']}.svg")
    (output / "assets" / "page-layout.json").write_text(json.dumps(layout, indent=2) + "\n", encoding="utf-8")
    return [f"Page {number}: {message}" for number, message in lints]


def measure_bundle(manifest, destination, font_dir=None, model_path=None):
    data = json.loads(manifest.read_text(encoding="utf-8"))
    diagrams = validate_manifest(data)
    if destination.exists():
        raise ValueError(f"Output already exists: {destination}. Choose a fresh directory.")
    if model_path is None:
        model_path = next((p for p in (manifest.parent / "model.json", manifest.parent / "assets" / "model.json") if p.is_file()), None)
    model = {}
    if model_path is not None:
        payload = json.loads(model_path.read_text(encoding="utf-8"))
        config = (manifest.parent / data["project"]) / "likec4.config.json"
        project_name = json.loads(config.read_text(encoding="utf-8"))["name"]
        model = exported_model(payload, project_name)
    views = dict(model.get("views", {}))
    quality = {}
    for diagram in diagrams:
        name = diagram["view"]
        warnings = []
        if name not in views:
            views[name] = {"bounds": {"width": 400, "height": 250}, "nodes": [], "edges": []}
            warnings.append("No cached view bounds; using a provisional 400 x 250pt placeholder. Export the current model to check graph fit.")
        quality[name] = {"warnings": warnings, "view_bounds": views[name]["bounds"],
                         "native_label_box_height": smallest_label_height(views[name])}
    elements, relationships = legend_entries(views, diagrams, model.get("specification") or {})
    quality["document"] = {"warnings": ["Measurement only: graph dimensions use cached or provisional bounds; run a full build before delivery."],
                           "legend": {"elements": elements, "relationships": relationships}}
    if data.get("legend") and (not model or any(d["view"] not in model["views"] for d in diagrams)):
        quality["document"]["warnings"].append("Legend is incomplete without all cached views; its text height is provisional.")
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".visual-map-", dir=destination.parent) as temporary:
        output = Path(temporary) / "measurement"
        (output / "assets" / "wireframes").mkdir(parents=True)
        document = build_items(data, diagrams, views, None, quality["document"]["legend"])
        measured = compose_pdf(document, output, (font_dir or FONTS).resolve(), measure_only=True)
        quality["document"]["warnings"] += write_layout_report(data, document, measured, quality, output)
        (output / "assets" / "quality.json").write_text(json.dumps(quality, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        write_diagnostics(data, document, measured, quality, output, True)
        output.rename(destination)
    return quality


def print_cell_summary(output, quality):
    layout = json.loads((output / "assets" / "page-layout.json").read_text(encoding="utf-8"))
    print("Page | Content | Cell h pt | Text h pt | Image pt | Used | Label pt | Warnings")
    for page in layout:
        for cell in page["cells"]:
            image = " x ".join(f"{v:.1f}" for v in cell.get("image_pt", [])) or "-"
            label = cell.get("smallest_label_box_pt_estimate")
            figure = quality.get(cell.get("view"), {})
            warnings = [*page["warnings"], *cell["warnings"], *figure.get("warnings", [])]
            print(f"{page['page']} | {', '.join(cell['content'])} | {cell['box_pt'][3]:.1f} | {cell['text_height_pt']:.1f} | "
                  f"{image} | {cell['used_height_fraction']:.0%} | {label if label is not None else '-'} | {'; '.join(warnings) or '-'}")
    for warning in quality["document"]["warnings"]:
        print(warning)
    diagnostics_path = output / "assets" / "diagnostics.json"
    if diagnostics_path.exists():
        for entry in json.loads(diagnostics_path.read_text())["diagnostics"]:
            print(f"{entry['severity'].upper()}: {entry['message']} | {entry.get('content', entry.get('view', 'document'))} | "
                  f"{entry['measurements']} | {entry['suggestion']}")


def build_bundle(manifest, destination, command, font_dir=None):
    data = json.loads(manifest.read_text(encoding="utf-8"))
    diagrams = validate_manifest(data)
    project = (manifest.parent / data["project"]).resolve()
    font_dir = (font_dir or FONTS).resolve()
    if not project.is_dir():
        raise ValueError(f"LikeC4 project directory does not exist: {project}")
    if not (font_dir / "Inter-Regular.ttf").is_file() or not (font_dir / "SourceSerif4-Regular.otf").is_file():
        raise ValueError(f"Font directory needs Inter and Source Serif 4 files: {font_dir}")
    if destination.exists():
        raise ValueError(f"Output already exists: {destination}. Choose a fresh directory.")
    if destination == project or project in destination.parents:
        raise ValueError("Output must be outside the source LikeC4 project")
    config = project / "likec4.config.json"
    if not config.is_file():
        raise ValueError("Use an isolated project with a root likec4.config.json")
    project_name = json.loads(config.read_text(encoding="utf-8")).get("name")
    require_text(project_name, "LikeC4 config.name")
    source_files = sorted(p for p in project.rglob("*") if p.suffix in (".c4", ".likec4") and p.is_file())
    if not source_files:
        raise ValueError("LikeC4 project has no .c4 or .likec4 source files")
    for path in project.rglob("*"):
        if path.is_symlink():
            raise ValueError(f"Use a self-contained project without symlinks: {path}")
        if path.parent != project and path.name in ("likec4.config.json", ".likec4rc", "likec4.config.ts", "likec4.config.js"):
            raise ValueError("Use one isolated LikeC4 project without nested project configs")
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".visual-map-", dir=destination.parent) as temporary:
        output = Path(temporary) / "bundle"
        assets = output / "assets"
        images = assets / "images"
        images.mkdir(parents=True)
        (assets / "wireframes").mkdir()
        copied_project = assets / "project"
        shutil.copytree(project, copied_project, ignore=shutil.ignore_patterns("node_modules", "dist", ".git", ".venv", "__pycache__"))
        log = []
        command = shlex.split(command)
        if not command:
            raise ValueError("--likec4-command cannot be empty")
        flags = ["validate"]
        for path in source_files:
            flags.extend(["--file", str(copied_project / path.relative_to(project))])
        raw = run_cli(command, [*flags, "--json", "--no-layout", str(copied_project)], copied_project, log)
        validation = json.loads(raw)
        if validation.get("valid") is not True:
            raise ValueError("LikeC4 validation did not report valid: true")
        stats = validation.get("stats", {})
        if stats.get("totalFiles") != len(source_files) or stats.get("totalErrors") != 0:
            raise ValueError("LikeC4 must validate every source file with zero project errors")
        dump = assets / "model.json"
        run_cli(command, ["export", "json", "--pretty", "--project", project_name,
                          "-o", dump, copied_project], copied_project, log)
        model_data = json.loads(dump.read_text(encoding="utf-8"))
        model = exported_model(model_data, project_name)
        views = model["views"]
        quality = {}
        for diagram in diagrams:
            name = diagram["view"]
            if name not in views:
                raise ValueError(f"Manifest references missing LikeC4 view: {name}")
            quality[name] = check_view(views[name], diagram)
            quality[name]["view_bounds"] = views[name]["bounds"]
            quality[name]["native_label_box_height"] = smallest_label_height(views[name])
        elements, relationships = legend_entries(views, diagrams, model.get("specification") or {})
        quality["document"] = {"warnings": check_legend(data, elements, relationships),
                               "legend": {"elements": elements, "relationships": relationships}}
        space_arrow_labels(views, diagrams, copied_project)
        for diagram in diagrams:
            quality[diagram["view"]]["view_bounds"] = dict(views[diagram["view"]]["bounds"])
        dump.write_text(json.dumps(model_data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        block_views = [d["view"] for d in diagrams if not is_sequence(views[d["view"]])]
        sequence_views = [d["view"] for d in diagrams if is_sequence(views[d["view"]])]
        for names, extra in ((block_views, []), (sequence_views, ["--seq"])):
            if names:
                filters = [argument for name in names for argument in ("-f", name)]
                run_cli(command, ["export", "png", *filters, *extra, "--project", project_name, "--flat", "--theme", "light",
                                  "--max-attempts", "1", "--outdir", images, copied_project], copied_project, log)
        from PIL import Image as Raster
        for diagram in diagrams:
            name = diagram["view"]
            matches = list(images.rglob(f"{name}.png"))
            if len(matches) != 1:
                raise ValueError(f"Expected exactly one PNG for view {name}, got {len(matches)}")
            target = images / f"{name}.png"
            if matches[0] != target:
                shutil.move(str(matches[0]), target)
            with Raster.open(target) as raster:
                raster.verify()
        document = build_items(data, diagrams, views, images, quality["document"]["legend"])
        archived = dict(data, project="project")
        (assets / "analysis.json").write_text(json.dumps(archived, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        (assets / "build-log.json").write_text(json.dumps(log, indent=2) + "\n", encoding="utf-8")
        shutil.rmtree(copied_project / "dist", ignore_errors=True)
        write_markdown(document, output)
        measured = compose_pdf(document, output, font_dir)
        quality["document"]["warnings"] += write_layout_report(data, document, measured, quality, output)
        (assets / "quality.json").write_text(json.dumps(quality, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        write_diagnostics(data, document, measured, quality, output, False)
        output.rename(destination)
    return quality


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path, help="analysis.json with prose and a relative LikeC4 project path")
    parser.add_argument("--output", required=True, type=Path, help="fresh output folder")
    parser.add_argument("--likec4-command", default="npx --yes likec4@1.53.0", help="CLI launcher, parsed without a shell")
    parser.add_argument("--font-dir", type=Path, help="directory with the Inter and Source Serif 4 files; defaults to the skill's assets/fonts")
    parser.add_argument("--measure-only", action="store_true", help="measure text with placeholders; skip LikeC4 and PDF/PNG export")
    parser.add_argument("--model", type=Path, help="cached model.json for --measure-only; defaults to model.json beside the manifest or in assets/")
    parser.add_argument("--json", action="store_true", help="print only JSON, without the cell summary table")
    args = parser.parse_args()
    if args.model and not args.measure_only:
        parser.error("--model requires --measure-only")
    try:
        if args.measure_only:
            quality = measure_bundle(args.manifest.resolve(), args.output.resolve(), args.font_dir, args.model)
        else:
            quality = build_bundle(args.manifest.resolve(), args.output.resolve(), args.likec4_command, args.font_dir)
        if not args.json:
            print_cell_summary(args.output, quality)
    except (ValueError, OSError, subprocess.TimeoutExpired, ImportError) as error:
        print(f"Build failed: {error}", file=sys.stderr)
        return 1
    print(json.dumps({"output": str(args.output.resolve()), "quality": quality,
                      "measure_only": args.measure_only,
                      "next": "Run a full build before delivery." if args.measure_only else
                      "Inspect every PDF page, complete assets/review.json, then run document_quality.py --review before delivery."}, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
