#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["reportlab>=4.4,<5", "Pillow>=11,<13"]
# ///
"""Build a portable Markdown/PDF explanation from prose and a LikeC4 project."""

import argparse
from html import escape
import json
import math
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import urlparse
from wireframes import validate_pages, page_blocks, write_grid_pdf
from graph_layout import apply_grid

MAX_BLOCKS = 6
MAX_ARROWS = 6
PAGE_WIDTH = 595.276
PAGE_HEIGHT = 841.89
MARGIN = 48
FIGURE_WIDTH = PAGE_WIDTH - 2 * MARGIN - 12
FIGURE_HEIGHT = 420


def page_geometry(orientation):
    width, height = (PAGE_HEIGHT, PAGE_WIDTH) if orientation == "landscape" else (PAGE_WIDTH, PAGE_HEIGHT)
    return width, height, width - 2 * MARGIN - 12, 260 if orientation == "landscape" else FIGURE_HEIGHT


def figure_geometry(orientation, layout="stacked", image_fraction=0.62):
    _, _, width, height = page_geometry(orientation)
    if layout != "stacked":
        width = (width - 16) * image_fraction
    return width, height


def diagram_orientation(view, preference="auto", layout="stacked", image_fraction=0.62):
    if preference != "auto":
        return preference
    bounds = view.get("bounds", {})
    width, height = bounds.get("width", 0), bounds.get("height", 0)
    if width <= 0 or height <= 0:
        return "portrait"
    portrait_width, portrait_height = figure_geometry("portrait", layout, image_fraction)
    portrait = min(portrait_width / width, portrait_height / height)
    wide_width, wide_height = figure_geometry("landscape", layout, image_fraction)
    landscape = min(wide_width / width, wide_height / height)
    return "landscape" if landscape > portrait * 1.15 else "portrait"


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
    if not isinstance(data, dict) or data.get("schema_version") not in (1, 2):
        raise ValueError("Expected an object with schema_version: 1 or 2")
    for key in ("title", "audience", "objective", "project"):
        require_text(data.get(key), key)
    text_list(data.get("summary"), "summary", required=True)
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
        if section.get("page_orientation", "auto") not in ("auto", "portrait", "landscape"):
            raise ValueError("section.page_orientation must be auto, portrait, or landscape")
        if section.get("layout", "stacked") not in ("stacked", "text-left", "text-right"):
            raise ValueError("section.layout must be stacked, text-left, or text-right")
        fraction = section.get("image_fraction", 0.62)
        if isinstance(fraction, bool) or not isinstance(fraction, (int, float)) or not 0.45 <= fraction <= 0.70:
            raise ValueError("section.image_fraction must be a number from 0.45 to 0.70")
        if section.get("layout", "stacked") != "stacked" and not section.get("diagram"):
            raise ValueError("Side-by-side layouts need a diagram")
        text_list(section.get("paragraphs"), "section.paragraphs", required=True)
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
            for key in ("alt", "caption", "scope"):
                require_text(diagram.get(key), f"diagram.{key}")
            diagrams.append(diagram)
    if not diagrams:
        raise ValueError("A visual mental map needs at least one LikeC4 diagram")
    if len({d['view'] for d in diagrams}) != len(diagrams):
        raise ValueError("Use each view once; synthesize in prose or create a distinct focused view")
    if data["schema_version"] == 2:
        validate_pages(data)
    elif "pages" in data:
        raise ValueError("Page wireframes require schema_version: 2")
    return diagrams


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


def exported_views(payload, project_name):
    models = payload if isinstance(payload, list) else [payload]
    matches = [m for m in models if isinstance(m, dict) and m.get("projectId") == project_name]
    if len(matches) != 1 or not isinstance(matches[0].get("views"), dict):
        raise ValueError("Unsupported LikeC4 JSON export: expected one selected project with views")
    return matches[0]["views"]


def check_view(view, diagram):
    if view.get("drifts"):
        raise ValueError(f"View {diagram['view']} has a stale manual layout; refresh its snapshot from the current model")
    nodes, edges = view.get("nodes"), view.get("edges")
    if not isinstance(nodes, list) or not isinstance(edges, list):
        raise ValueError(f"View {diagram['view']} lacks computed nodes/edges")
    name = diagram["view"]
    if not 1 <= len(nodes) <= MAX_BLOCKS:
        raise ValueError(f"View {name} has {len(nodes)} visible blocks; maximum is {MAX_BLOCKS}. Split it.")
    if len(edges) > MAX_ARROWS:
        raise ValueError(f"View {name} has {len(edges)} arrows; maximum is {MAX_ARROWS}. Split it.")
    if any(n.get("level", 0) > 1 for n in nodes):
        raise ValueError(f"View {name} has nested containers. Expand the child in a separate view.")
    if view.get("variant") == "sequence":
        raise ValueError(f"View {name} uses sequence lifelines; use LikeC4's block diagram variant")
    warnings = []
    if len(nodes) >= 5:
        require_text(diagram.get("density_reason"), f"{name}.density_reason for 5–6 blocks")
        warnings.append("5–6 blocks: inspect the stated reason and page readability")
    if len(edges) > len(nodes):
        warnings.append("More arrows than blocks: consider separate scenarios")
    for node in nodes:
        if len(node.get("title", "").split()) > 5:
            warnings.append(f"Long block title: {node.get('title')}")
        if node.get("description"):
            warnings.append(f"Description inside block {node['id']}: move explanatory text into prose")
    for edge in edges:
        if len((edge.get("label") or "").split()) > 4:
            warnings.append(f"Long arrow label: {edge['label']}")
    return {"blocks": len(nodes), "arrows": len(edges), "warnings": warnings}


def smallest_label_height(view):
    """Smallest label box in the view; an unlabeled arrow has none and is skipped."""
    heights = [(item.get("labelBBox") or {}).get("height", 0) for item in [*view["nodes"], *view["edges"]]]
    return min((h for h in heights if h > 0), default=0)


def space_arrow_labels(views, diagrams, project):
    config = json.loads((project / "likec4.config.json").read_text(encoding="utf-8"))
    folder = (project / config.get("manualLayouts", {}).get("outDir", ".likec4")).resolve()
    if not folder.is_relative_to(project.resolve()):
        raise ValueError("Manual layouts must remain inside the report project")
    folder.mkdir(parents=True, exist_ok=True)
    for diagram in diagrams:
        view = views[diagram["view"]]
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
            x0, y0 = math.floor(x0), math.floor(y0)
            bounds.update(x=x0, y=y0, width=math.ceil(x1) - x0, height=math.ceil(y1) - y0)
        view["_layout"] = "manual"
        (folder / f'{view["id"]}.likec4.snap').write_text(json.dumps(view, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def md_text(value):
    return re.sub(r"([\\`*_\[\]<>])", r"\\\1", value)


def blocks(data):
    if data["schema_version"] == 2:
        yield from page_blocks(data)
        return
    yield "title", data["title"]
    for paragraph in data["summary"]:
        yield "paragraph", paragraph
    for section in data["sections"]:
        yield "section", section
        if section.get("layout", "stacked") != "stacked":
            yield "visual_row", section
            if section.get("bridge"):
                yield "paragraph", section["bridge"]
            continue
        for paragraph in section["paragraphs"]:
            yield "paragraph", paragraph
        for bullet in section.get("bullets", []):
            yield "bullet", bullet
        if section.get("diagram"):
            yield "diagram", section["diagram"]
        for key in ("takeaway", "bridge"):
            if section.get(key):
                yield "paragraph", section[key]
        for source_id in section.get("source_refs", []):
            source = next(s for s in data["sources"] if s["id"] == source_id)
            yield "citation", source
    if data.get("sources"):
        yield "sources_title", data.get("sources_title", "Sources")
        for source in data["sources"]:
            yield "source", source


def write_markdown(data, output):
    lines = []
    for kind, value in blocks(data):
        if kind == "title":
            lines.append(f"# {md_text(value)}")
        elif kind in ("paragraph", "bullet"):
            lines.append(("- " if kind == "bullet" else "") + md_text(value))
        elif kind == "section":
            lines.append(f'<a id="{value["id"]}"></a>\n\n## {md_text(value["title"])}')
        elif kind == "diagram":
            lines.extend([f'![{md_text(value["alt"])}](assets/images/{value["view"]}.png)',
                          md_text(value["caption"]), md_text(value["scope"])])
        elif kind == "visual_row":
            diagram = value["diagram"]
            prose = "".join(f"<p>{escape(p)}</p>" for p in value["paragraphs"])
            if value.get("bullets"):
                prose += "<ul>" + "".join(f"<li>{escape(p)}</li>" for p in value["bullets"]) + "</ul>"
            if value.get("takeaway"):
                prose += f'<p>{escape(value["takeaway"])}</p>'
            for source_id in value.get("source_refs", []):
                source = next(s for s in data["sources"] if s["id"] == source_id)
                prose += f'<p><a href="#source-{source_id}">{escape(source["title"])}</a></p>'
            figure = (f'<img src="assets/images/{diagram["view"]}.png" alt="{escape(diagram["alt"], quote=True)}" width="100%">'
                      f'<p>{escape(diagram["caption"])}</p><p>{escape(diagram["scope"])}</p>')
            fraction = round(value.get("image_fraction", 0.62) * 100)
            cells = [f'<td width="{100-fraction}%" valign="top">{prose}</td>',
                     f'<td width="{fraction}%" valign="top">{figure}</td>']
            if value["layout"] == "text-right":
                cells.reverse()
            lines.append("<table>\n<tr>\n" + "\n".join(cells) + "\n</tr>\n</table>")
        elif kind == "citation":
            lines.append(f'[{md_text(value["title"])}](#source-{value["id"]})')
        elif kind == "sources_title":
            lines.append(f"## {md_text(value)}")
        elif kind == "source":
            label = md_text(value["title"])
            if value.get("url"):
                label = f'[{label}](<{value["url"]}>)'
            lines.append(f'<a id="source-{value["id"]}"></a>\n\n{label}. {md_text(value["reference"])}')
    (output / "report.md").write_text("\n\n".join(lines) + "\n", encoding="utf-8")


def write_pdf(data, output, quality, font_dir=None):
    import reportlab
    from PIL import Image as Raster
    from reportlab.lib import colors
    from reportlab.lib.styles import ParagraphStyle
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    from reportlab.platypus import BaseDocTemplate, Frame, PageTemplate, NextPageTemplate, Paragraph, Image, KeepTogether, PageBreak, Table, TableStyle
    from reportlab.platypus.doctemplate import LayoutError

    if font_dir:
        regular, bold = font_dir / "DejaVuSans.ttf", font_dir / "DejaVuSans-Bold.ttf"
    else:
        system = Path("/usr/share/fonts/truetype/dejavu")
        bundled = Path(reportlab.__file__).parent / "fonts"
        regular, bold = ((system / "DejaVuSans.ttf", system / "DejaVuSans-Bold.ttf")
                         if (system / "DejaVuSans.ttf").exists()
                         else (bundled / "Vera.ttf", bundled / "VeraBd.ttf"))
    pdfmetrics.registerFont(TTFont("Document", str(regular)))
    pdfmetrics.registerFont(TTFont("DocumentBold", str(bold)))
    prose = " ".join(json.dumps(v, ensure_ascii=False) for k, v in blocks(data) if k != "diagram")
    prose += " ".join(d[k] for s in data["sections"] if (d := s.get("diagram"))
                      for k in ("caption", "scope"))
    for font in ("Document", "DocumentBold"):
        missing = sorted({c for c in prose if not c.isspace()
                          and ord(c) not in pdfmetrics.getFont(font).face.charToGlyph})
        if missing:
            raise ValueError(f"PDF font lacks characters {''.join(missing)!r}; supply --font-dir with suitable DejaVuSans.ttf and DejaVuSans-Bold.ttf")
    body = ParagraphStyle("Body", fontName="Document", fontSize=10.5, leading=15,
                          textColor=colors.HexColor("#243343"), spaceAfter=9)
    title = ParagraphStyle("Title", parent=body, fontName="DocumentBold", fontSize=23,
                           leading=28, spaceAfter=14, keepWithNext=True)
    heading = ParagraphStyle("Heading", parent=title, fontSize=16, leading=21, spaceBefore=10)
    caption = ParagraphStyle("Caption", parent=body, fontSize=9.5, leading=13,
                             textColor=colors.HexColor("#42566a"))
    bullet = ParagraphStyle("Bullet", parent=body, leftIndent=12, firstLineIndent=-9)

    if data["schema_version"] == 2:
        write_grid_pdf(data, output, quality,
                       dict(body=body, title=title, heading=heading, caption=caption, bullet=bullet))
        return

    def diagram_flowables(diagram):
        path = output / "assets" / "images" / f'{diagram["view"]}.png'
        with Raster.open(path) as raster:
            width, height = raster.size
        settings = quality[diagram["view"]]
        figure_width, figure_height = figure_geometry(settings["page_orientation"], settings["layout"], settings["image_fraction"])
        scale = min(figure_width / width, figure_height / height)
        picture = Image(str(path), width=width * scale, height=height * scale)
        return [picture, Paragraph(escape(diagram["caption"]), caption), Paragraph(escape(diagram["scope"]), caption)]

    story = []
    seen_section = False
    first_diagram = data["sections"][0].get("diagram")
    initial_orientation = quality[first_diagram["view"]]["page_orientation"] if first_diagram else "portrait"
    orientation = initial_orientation
    for kind, value in blocks(data):
        if kind in ("title", "paragraph", "bullet", "sources_title"):
            style = {"title": title, "sources_title": heading, "bullet": bullet}.get(kind, body)
            story.append(Paragraph(("• " if kind == "bullet" else "") + escape(value), style))
        elif kind == "section":
            if seen_section and value.get("diagram"):
                orientation = quality[value["diagram"]["view"]]["page_orientation"]
                story.append(NextPageTemplate(orientation))
                story.append(PageBreak())
            seen_section = True
            story.append(Paragraph(f'<a name="{value["id"]}"/>' + escape(value["title"]), heading))
        elif kind == "diagram":
            story.append(KeepTogether(diagram_flowables(value)))
        elif kind == "visual_row":
            prose = [Paragraph(escape(p), body) for p in value["paragraphs"]]
            prose.extend(Paragraph("• " + escape(p), bullet) for p in value.get("bullets", []))
            if value.get("takeaway"):
                prose.append(Paragraph(escape(value["takeaway"]), body))
            for source_id in value.get("source_refs", []):
                source = next(s for s in data["sources"] if s["id"] == source_id)
                prose.append(Paragraph(f'<link href="#source-{source_id}" color="#245e91">{escape(source["title"])}</link>', caption))
            _, _, row_width, _ = page_geometry(orientation)
            image_width = (row_width - 16) * value.get("image_fraction", 0.62)
            text_width = row_width - 16 - image_width
            cells = [prose, [], diagram_flowables(value["diagram"])]
            widths = [text_width, 16, image_width]
            if value["layout"] == "text-right":
                cells.reverse()
                widths.reverse()
            row = Table([cells], colWidths=widths, hAlign="LEFT")
            row.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "TOP"),
                                     ("LEFTPADDING", (0, 0), (-1, -1), 0), ("RIGHTPADDING", (0, 0), (-1, -1), 0),
                                     ("TOPPADDING", (0, 0), (-1, -1), 0), ("BOTTOMPADDING", (0, 0), (-1, -1), 9)]))
            story.append(row)
        elif kind == "citation":
            story.append(Paragraph(f'<link href="#source-{value["id"]}" color="#245e91">{escape(value["title"])}</link>', caption))
        elif kind == "source":
            label = escape(value["title"])
            if value.get("url"):
                label = f'<link href="{escape(value["url"], quote=True)}" color="#245e91">{label}</link>'
            story.append(Paragraph(f'<a name="source-{value["id"]}"/>{label}. {escape(value["reference"])}', body))

    def footer(canvas, document):
        canvas.saveState()
        canvas.setFont("Document", 8)
        canvas.setFillColor(colors.HexColor("#5d6d7e"))
        canvas.drawRightString(document.pageTemplate.pagesize[0] - MARGIN, 27, str(document.page))
        canvas.restoreState()

    document = BaseDocTemplate(str(output / "report.pdf"), title=data["title"], author="")
    for name in (initial_orientation, "portrait" if initial_orientation == "landscape" else "landscape"):
        width, height, _, _ = page_geometry(name)
        frame = Frame(MARGIN, MARGIN, width - 2 * MARGIN, height - MARGIN - 38, id=name)
        document.addPageTemplates(PageTemplate(id=name, frames=[frame], onPage=footer, pagesize=(width, height)))
    try:
        document.build(story)
    except LayoutError as error:
        raise ValueError("A section does not fit the page. Shorten or split it, or change its layout; do not shrink text.") from error


def build_bundle(manifest, destination, command, font_dir=None):
    data = json.loads(manifest.read_text(encoding="utf-8"))
    diagrams = validate_manifest(data)
    project = (manifest.parent / data["project"]).resolve()
    if not project.is_dir():
        raise ValueError(f"LikeC4 project directory does not exist: {project}")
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
        views = exported_views(model_data, project_name)
        quality = {}
        for diagram in diagrams:
            name = diagram["view"]
            if name not in views:
                raise ValueError(f"Manifest references missing LikeC4 view: {name}")
            quality[name] = check_view(views[name], diagram)
            quality[name]["view_bounds"] = views[name]["bounds"]
            quality[name]["native_label_box_height"] = smallest_label_height(views[name])
            section = next(s for s in data["sections"] if s.get("diagram") == diagram)
            layout, fraction = section.get("layout", "stacked"), section.get("image_fraction", 0.62)
            quality[name].update(layout=layout, image_fraction=fraction,
                                 page_orientation=diagram_orientation(views[name], section.get("page_orientation", "auto"), layout, fraction))
        space_arrow_labels(views, diagrams, copied_project)
        for diagram in diagrams:
            quality[diagram["view"]]["view_bounds"] = dict(views[diagram["view"]]["bounds"])
        dump.write_text(json.dumps(model_data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        filters = [argument for diagram in diagrams for argument in ("-f", diagram["view"])]
        run_cli(command, ["export", "png", *filters, "--project", project_name, "--flat", "--theme", "light",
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
            bounds = views[name].get("bounds", {})
            if bounds.get("width", 0) > 0 and bounds.get("height", 0) > 0:
                settings = quality[name]
                figure_width, figure_height = figure_geometry(settings["page_orientation"], settings["layout"], settings["image_fraction"])
                scale = min(figure_width / bounds["width"], figure_height / bounds["height"])
                smallest = smallest_label_height(views[name])
                if smallest:
                    estimate = round(smallest * scale, 1)
                    quality[name]["smallest_label_box_pt_estimate"] = estimate
                    if estimate < 14:
                        quality[name]["warnings"].append("Small label box at PDF scale; inspect at 100% and reflow or split if unreadable")
        archived = dict(data, project="project")
        (assets / "analysis.json").write_text(json.dumps(archived, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        (assets / "build-log.json").write_text(json.dumps(log, indent=2) + "\n", encoding="utf-8")
        shutil.rmtree(copied_project / "dist", ignore_errors=True)
        write_markdown(data, output)
        write_pdf(data, output, quality, font_dir)
        (assets / "quality.json").write_text(json.dumps(quality, indent=2) + "\n", encoding="utf-8")
        output.rename(destination)
    return quality


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path, help="analysis.json with prose and a relative LikeC4 project path")
    parser.add_argument("--output", required=True, type=Path, help="fresh output folder")
    parser.add_argument("--likec4-command", default="npx --yes likec4@1.53.0", help="CLI launcher, parsed without a shell")
    parser.add_argument("--font-dir", type=Path, help="directory containing DejaVuSans.ttf and DejaVuSans-Bold.ttf")
    args = parser.parse_args()
    try:
        quality = build_bundle(args.manifest.resolve(), args.output.resolve(), args.likec4_command, args.font_dir)
    except (ValueError, OSError, subprocess.TimeoutExpired, ImportError) as error:
        print(f"Build failed: {error}", file=sys.stderr)
        return 1
    print(json.dumps({"output": str(args.output.resolve()), "quality": quality,
                      "next": "Render report.pdf and inspect every page before delivery."}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
