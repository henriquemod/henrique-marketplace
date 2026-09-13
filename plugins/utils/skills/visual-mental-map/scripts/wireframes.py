from collections import Counter
from html import escape
import json
import math

PAGE_SIZE = (595.276, 841.89)
MARGIN = 48
GUTTER = 16
PADDING = 6


def content_parts(data):
    parts = {"intro": [("title", data["title"]),
                       *[("paragraph", p) for p in data["summary"]]]}
    sources = {s["id"]: s for s in data.get("sources", [])}
    for section in data["sections"]:
        name = section["id"]
        parts[f"{name}.text"] = [
            ("section", section),
            *[("paragraph", p) for p in section["paragraphs"]],
            *[("bullet", p) for p in section.get("bullets", [])],
            *[("citation", sources[s]) for s in section.get("source_refs", [])],
        ]
        if section.get("diagram"):
            parts[f"{name}.diagram"] = [("diagram", section["diagram"])]
        after = [("paragraph", section[k]) for k in ("takeaway", "bridge") if section.get(k)]
        if after:
            parts[f"{name}.after"] = after
    if sources:
        parts["sources"] = [("sources_title", data.get("sources_title", "Sources")),
                            *[("source", source) for source in sources.values()]]
    return parts


def tracks(value, field):
    if (not isinstance(value, list) or not 1 <= len(value) <= 12
            or any(isinstance(v, bool) or not isinstance(v, (int, float))
                   or not math.isfinite(v) or v <= 0 for v in value)):
        raise ValueError(f"{field} needs 1 to 12 positive finite track weights")


def validate_pages(data):
    pages = data.get("pages")
    if not isinstance(pages, list) or not pages:
        raise ValueError("schema_version 2 needs a non-empty pages array")
    available = content_parts(data)
    used = []
    for number, page in enumerate(pages, 1):
        if not isinstance(page, dict):
            raise ValueError(f"Page {number} must be an object")
        if page.get("orientation", "portrait") not in ("portrait", "landscape"):
            raise ValueError(f"Page {number}: orientation must be portrait or landscape")
        tracks(page.get("columns"), f"Page {number} columns")
        tracks(page.get("rows"), f"Page {number} rows")
        if not isinstance(page.get("cells"), list) or not page["cells"]:
            raise ValueError(f"Page {number} needs cells")
        occupied = set()
        for cell in page["cells"]:
            if not isinstance(cell, dict):
                raise ValueError(f"Page {number}: each cell must be an object")
            for key, default in (("row", None), ("column", None), ("rowspan", 1), ("colspan", 1)):
                value = cell.get(key, default)
                if type(value) is not int or value < (0 if key in ("row", "column") else 1):
                    raise ValueError(f"Page {number}: invalid cell {key}")
            row, col = cell["row"], cell["column"]
            bottom, right = row + cell.get("rowspan", 1), col + cell.get("colspan", 1)
            if bottom > len(page["rows"]) or right > len(page["columns"]):
                raise ValueError(f"Page {number}: cell extends outside the grid")
            slots = {(r, c) for r in range(row, bottom) for c in range(col, right)}
            if occupied & slots:
                raise ValueError(f"Page {number}: cells overlap at row {row}, column {col}")
            occupied |= slots
            refs = cell.get("content")
            if not isinstance(refs, list) or not refs or any(not isinstance(r, str) for r in refs):
                raise ValueError(f"Page {number}: cell content needs non-empty string references")
            unknown = set(refs) - available.keys()
            if unknown:
                raise ValueError(f"Page {number}: unknown content {sorted(unknown)}")
            if sum(r.endswith(".diagram") for r in refs) > 1:
                raise ValueError(f"Page {number}: give each diagram its own cell, including its caption")
            used.extend(refs)
    repeated = [r for r, count in Counter(used).items() if count > 1]
    missing = available.keys() - set(used)
    if missing or repeated:
        raise ValueError(f"Place every content part exactly once; missing={sorted(missing)}, repeated={repeated}")
    if used[0] != "intro" or ("sources" in available and used[-1] != "sources"):
        raise ValueError("Reading order must start with intro and end with sources when present")
    if [r for r in used if r.endswith(".text")] != [f'{s["id"]}.text' for s in data["sections"]]:
        raise ValueError("Cell reading order must preserve the section order")
    for section in data["sections"]:
        after = f'{section["id"]}.after'
        if after in used and used.index(after) < used.index(f'{section["id"]}.text'):
            raise ValueError(f"{after} must follow its explanation")
        if any(k in section for k in ("layout", "image_fraction", "page_orientation")):
            raise ValueError("In schema_version 2, use page cells instead of section layout/orientation fields")


def page_blocks(data):
    parts = content_parts(data)
    for page in data["pages"]:
        for cell in page["cells"]:
            for ref in cell["content"]:
                yield from parts[ref]


def page_geometry(page):
    width, height = PAGE_SIZE if page.get("orientation", "portrait") == "portrait" else PAGE_SIZE[::-1]

    def positions(weights, total):
        usable = total - GUTTER * (len(weights) - 1)
        sizes = [usable * weight / sum(weights) for weight in weights]
        starts = [MARGIN]
        for size in sizes[:-1]:
            starts.append(starts[-1] + size + GUTTER)
        return starts, sizes

    xs, widths = positions(page["columns"], width - 2 * MARGIN)
    ys, heights = positions(page["rows"], height - 2 * MARGIN)
    cells = []
    for cell in page["cells"]:
        r, c = cell["row"], cell["column"]
        rs, cs = cell.get("rowspan", 1), cell.get("colspan", 1)
        cells.append((xs[c], ys[r], sum(widths[c:c+cs]) + GUTTER * (cs - 1),
                      sum(heights[r:r+rs]) + GUTTER * (rs - 1)))
    return width, height, cells


def measure_text(items, width):
    measured = []
    for paragraph in items:
        _, height = paragraph.wrap(width, 100000)
        measured.append((paragraph, height, paragraph.getSpaceAfter()))
    return measured, sum(h + gap for _, h, gap in measured)


def write_preview(page, number, path):
    width, height, boxes = page_geometry(page)
    svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">',
           '<rect width="100%" height="100%" fill="white"/>']
    for order, (cell, (x, top, w, h)) in enumerate(zip(page["cells"], boxes), 1):
        color = "#ac3f44" if any(r.endswith(".diagram") for r in cell["content"]) else "#2870a0"
        svg.append(f'<rect x="{x}" y="{top}" width="{w}" height="{h}" fill="{color}" fill-opacity="0.05" stroke="{color}"/>')
        for line, label in enumerate([f"Page {number}, reading order {order}", *cell["content"]]):
            svg.append(f'<text x="{x+6}" y="{top+16+line*12}" font-family="sans-serif" font-size="9" fill="{color}">{escape(label)}</text>')
    svg.append("</svg>")
    path.write_text("\n".join(svg), encoding="utf-8")


def fit_cell(items, width, height, image_size=None, context="Cell"):
    measured, text_height = measure_text(items, width)
    if text_height > height + 0.01:
        raise ValueError(f"{context}: text needs {text_height:.1f}pt, cell has {height:.1f}pt. Enlarge or split the cell; do not shrink type.")
    picture = None
    if image_size:
        remaining = height - text_height - 10
        if remaining <= 0:
            raise ValueError(f"{context}: caption leaves no room for the graph")
        scale = min(width / image_size[0], remaining / image_size[1])
        picture = (image_size[0] * scale, image_size[1] * scale)
    return measured, text_height, picture


def label_box_size(image_size, picture, native_height):
    # The pinned LikeC4 1.53 PNG exporter uses deviceScaleFactor 2.
    # Raster dimensions include its padding; model bounds do not.
    return native_height * 2 * min(picture[0] / image_size[0], picture[1] / image_size[1])


def write_grid_pdf(data, output, quality, styles):
    from PIL import Image as Raster
    from reportlab.pdfgen.canvas import Canvas
    from reportlab.platypus import Paragraph
    from reportlab.lib.colors import HexColor
    from reportlab.lib.styles import ParagraphStyle

    parts = content_parts(data)
    styles = dict(styles, heading=ParagraphStyle("CellHeading", parent=styles["heading"],
                                                fontSize=14, leading=18, spaceAfter=10, spaceBefore=0))
    canvas = Canvas(str(output / "report.pdf"), pagesize=PAGE_SIZE)
    canvas.setTitle(data["title"])
    layout = []
    previews = output / "assets" / "wireframes"
    previews.mkdir()

    def paragraph(kind, value):
        if kind == "section":
            return Paragraph(f'<a name="{value["id"]}"/>' + escape(value["title"]), styles["heading"])
        if kind == "citation":
            return Paragraph(f'<link href="#source-{value["id"]}" color="#245e91">{escape(value["title"])}</link>', styles["caption"])
        if kind == "source":
            label = escape(value["title"])
            if value.get("url"):
                label = f'<link href="{escape(value["url"], quote=True)}" color="#245e91">{label}</link>'
            return Paragraph(f'<a name="source-{value["id"]}"/>{label}. {escape(value["reference"])}', styles["body"])
        style = {"title": "title", "sources_title": "heading", "bullet": "bullet"}.get(kind, "body")
        return Paragraph(("• " if kind == "bullet" else "") + escape(value), styles[style])

    for number, page in enumerate(data["pages"], 1):
        width, height, boxes = page_geometry(page)
        canvas.setPageSize((width, height))
        canvas.setStrokeColor(HexColor("#c6d0d8"))
        canvas.setLineWidth(0.5)
        canvas.line(MARGIN, height - 34, width - MARGIN, height - 34)
        canvas.setFont("Document", 8)
        canvas.setFillColor(HexColor("#5d6d7e"))
        canvas.drawRightString(width - MARGIN, 27, f"{number} / {len(data['pages'])}")
        page_report = {"page": number, "orientation": page.get("orientation", "portrait"), "cells": []}
        for order, (cell, (x, top, w, h)) in enumerate(zip(page["cells"], boxes), 1):
            context = f"Page {number}, cell {order} ({', '.join(cell['content'])})"
            values = [item for ref in cell["content"] for item in parts[ref]]
            diagram = next((v for k, v in values if k == "diagram"), None)
            before, after = [], []
            target = before
            for kind, value in values:
                if kind == "diagram":
                    target = after
                    after.extend(Paragraph(escape(value[k]), styles["caption"]) for k in ("caption", "scope"))
                else:
                    target.append(paragraph(kind, value))
            image_size, path = None, None
            if diagram:
                path = output / "assets" / "images" / f'{diagram["view"]}.png'
                with Raster.open(path) as raster:
                    image_size = raster.size
            inner_w, inner_h = w - 2 * PADDING, h - 2 * PADDING
            if inner_w <= 0 or inner_h <= 0:
                raise ValueError(f"{context}: cell is smaller than its padding")
            measured, text_height, picture = fit_cell(before + after, inner_w, inner_h, image_size, context)
            cursor = height - top - PADDING

            def draw_text(rows):
                nonlocal cursor
                for flowable, fh, gap in rows:
                    flowable.drawOn(canvas, x + PADDING, cursor - fh)
                    cursor -= fh + gap

            draw_text(measured[:len(before)])
            record = {"content": cell["content"], "box_pt": [round(v, 2) for v in (x, top, w, h)],
                      "text_height_pt": round(text_height, 2), "warnings": []}
            if diagram:
                pw, ph = picture
                settings = quality[diagram["view"]]
                estimate = label_box_size(image_size, picture, settings.get("native_label_box_height", 0))
                if estimate and estimate < 14:
                    raise ValueError(f"{context}: graph {diagram['view']} has an estimated label box of {estimate:.1f}pt. Enlarge its cell or reflow the graph; minimum is 14pt.")
                canvas.drawImage(str(path), x + PADDING + (inner_w - pw) / 2, cursor - ph,
                                 width=pw, height=ph, mask="auto")
                cursor -= ph + 10
                record["image_pt"] = [round(pw, 2), round(ph, 2)]
                settings.update(page=number, page_orientation=page.get("orientation", "portrait"),
                                layout="wireframe", image_width_pt=round(pw, 2), image_height_pt=round(ph, 2),
                                smallest_label_box_pt_estimate=round(estimate, 1))
                settings["warnings"] = [s for s in settings["warnings"] if not s.startswith("Small label box")]
            draw_text(measured[len(before):])
            used = text_height + (picture[1] + 10 if picture else 0)
            record["used_height_fraction"] = round(used / inner_h, 3)
            if used / inner_h < 0.45:
                record["warnings"].append("Less than 45% of cell height used; review the row weights or intentional whitespace")
            page_report["cells"].append(record)
        write_preview(page, number, previews / f"page-{number}.svg")
        layout.append(page_report)
        canvas.showPage()
    canvas.save()
    (output / "assets" / "page-layout.json").write_text(json.dumps(layout, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    import argparse
    from pathlib import Path

    parser = argparse.ArgumentParser(description="Preview page wireframes before exporting any graphs.")
    parser.add_argument("manifest", type=Path)
    parser.add_argument("--output", type=Path, required=True, help="fresh directory for SVG page previews")
    args = parser.parse_args()
    data = json.loads(args.manifest.read_text(encoding="utf-8"))
    validate_pages(data)
    args.output.mkdir(parents=True, exist_ok=False)
    for number, page in enumerate(data["pages"], 1):
        write_preview(page, number, args.output / f"page-{number}.svg")
