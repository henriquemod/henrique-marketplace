"""Page plans: content parts, validation, cell geometry, lints, and SVG previews."""

from collections import Counter
from html import escape
import json
import math

PAGE_SIZE = (595.276, 841.89)
MARGIN = 48
GUTTER = 16
PADDING = 6
# 10.5pt Source Serif averages about 5.3pt per character, so 400pt is roughly
# 75 characters, the upper end of the classic 45–75 measure.
MEASURE_LIMIT_PT = 400
MEASURE_MIN_WORDS = 60


def content_parts(data):
    parts = {"intro": [("title", data["title"]),
                       *[("paragraph", p) for p in data["summary"]]]}
    sources = {s["id"]: s for s in data.get("sources", [])}
    for section in data["sections"]:
        name = section["id"]
        text = [("section", section),
                *[("paragraph", p) for p in section.get("paragraphs", [])],
                *[("bullet", p) for p in section.get("bullets", [])]]
        if section.get("source_refs"):
            text.append(("citations", [sources[s] for s in section["source_refs"]]))
        parts[f"{name}.text"] = text
        if section.get("diagram"):
            parts[f"{name}.diagram"] = [("diagram", section["diagram"])]
        after = [(key, section[key]) for key in ("takeaway", "bridge") if section.get(key)]
        if after:
            parts[f"{name}.after"] = after
    if data.get("legend") is True:
        parts["legend"] = [("legend", None)]
    if sources:
        parts["sources"] = [("sources_title", None),
                            *[("source", source) for source in sources.values()]]
    return parts


def tracks(value, field):
    if (not isinstance(value, list) or not 1 <= len(value) <= 12
            or any(isinstance(v, bool) or not isinstance(v, (int, float))
                   or not math.isfinite(v) or v <= 0 for v in value)):
        raise ValueError(f"{field} needs 1 to 12 positive finite track weights")


def validate_page_shape(page, number):
    """Check one page plan's geometry; content references are checked by validate_pages."""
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


def validate_pages(data):
    pages = data.get("pages")
    if not isinstance(pages, list) or not pages:
        raise ValueError("schema_version 2 needs a non-empty pages array")
    available = content_parts(data)
    used = []
    for number, page in enumerate(pages, 1):
        validate_page_shape(page, number)
        for cell in page["cells"]:
            refs = cell["content"]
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


def grid_signature(page):
    cells = sorted((c["row"], c["column"], c.get("rowspan", 1), c.get("colspan", 1),
                    any(r.endswith(".diagram") for r in c["content"])) for c in page["cells"])
    return (page.get("orientation", "portrait"), tuple(page["columns"]), tuple(page["rows"]), tuple(cells))


def page_lints(data):
    """Review warnings about page rhythm and text measure. Never fatal."""
    parts = content_parts(data)
    warnings = []
    previous = None
    for number, page in enumerate(data["pages"], 1):
        signature = grid_signature(page)
        if signature == previous and len(data["pages"]) > 1:
            warnings.append((number, "Same grid as the previous page; vary the layout or merge the lesson"))
        previous = signature
        _, _, boxes = page_geometry(page)
        for cell, (_, _, w, _) in zip(page["cells"], boxes):
            if any(r.endswith(".diagram") for r in cell["content"]):
                continue
            words = sum(len(text.split()) for ref in cell["content"] for kind, text in parts[ref]
                        if kind in ("paragraph", "bullet"))
            if w - 2 * PADDING > MEASURE_LIMIT_PT and words >= MEASURE_MIN_WORDS:
                warnings.append((number, f"Text cell {', '.join(cell['content'])} is wider than about 75 characters; "
                                         "use two columns or a narrower cell for long prose"))
    return warnings


def preview_svg(page, label, scale=1.0, x=0, y=0):
    width, height, boxes = page_geometry(page)
    svg = [f'<svg xmlns="http://www.w3.org/2000/svg" x="{x:.0f}" y="{y:.0f}" width="{width*scale:.1f}" height="{height*scale:.1f}" viewBox="0 0 {width} {height}">',
           '<rect width="100%" height="100%" fill="white" stroke="#c6d0d8"/>']
    for order, (cell, (x, top, w, h)) in enumerate(zip(page["cells"], boxes), 1):
        refs = cell["content"]
        color = ("#ac3f44" if any(r.endswith(".diagram") for r in refs)
                 else "#3d8b57" if "legend" in refs else "#2870a0")
        svg.append(f'<rect x="{x:.1f}" y="{top:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{color}" fill-opacity="0.05" stroke="{color}"/>')
        for line, text in enumerate([f"{label}, reading order {order}", *refs]):
            svg.append(f'<text x="{x+6:.1f}" y="{top+16+line*12:.1f}" font-family="sans-serif" font-size="9" fill="{color}">{escape(text)}</text>')
    svg.append("</svg>")
    return "\n".join(svg)


def write_preview(page, number, path):
    path.write_text(preview_svg(page, f"Page {number}"), encoding="utf-8")


def write_sheet(layouts, path, columns=4, thumb=0.28):
    """Draw every catalogue layout as a thumbnail on one SVG sheet."""
    names = list(layouts)
    slot_w, slot_h = PAGE_SIZE[1] * thumb + 24, PAGE_SIZE[1] * thumb + 40
    rows = math.ceil(len(names) / columns)
    sheet = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{columns*slot_w:.0f}" height="{rows*slot_h:.0f}">',
             '<rect width="100%" height="100%" fill="#f6f7f9"/>']
    for index, name in enumerate(names):
        entry = layouts[name]
        validate_page_shape(entry["page"], name)
        x, y = (index % columns) * slot_w + 12, (index // columns) * slot_h + 12
        sheet.append(f'<text x="{x:.0f}" y="{y+10:.0f}" font-family="sans-serif" font-size="11" font-weight="bold" fill="#243343">{escape(name)}</text>')
        sheet.append(f'<text x="{x:.0f}" y="{y+22:.0f}" font-family="sans-serif" font-size="8" fill="#42566a">{escape(entry.get("purpose", ""))[:70]}</text>')
        sheet.append(preview_svg(entry["page"], name, thumb, x, y + 28))
    sheet.append("</svg>")
    path.write_text("\n".join(sheet), encoding="utf-8")


if __name__ == "__main__":
    import argparse
    from pathlib import Path

    parser = argparse.ArgumentParser(description="Preview page wireframes before exporting any graphs.")
    parser.add_argument("manifest", type=Path, nargs="?", help="analysis.json with a pages plan")
    parser.add_argument("--sheet", type=Path, help="layouts.json catalogue to draw as one SVG sheet")
    parser.add_argument("--output", type=Path, required=True,
                        help="fresh directory for page previews, or the SVG file for --sheet")
    args = parser.parse_args()
    if args.sheet:
        write_sheet(json.loads(args.sheet.read_text(encoding="utf-8")), args.output)
    elif args.manifest:
        data = json.loads(args.manifest.read_text(encoding="utf-8"))
        validate_pages(data)
        args.output.mkdir(parents=True, exist_ok=False)
        for number, page in enumerate(data["pages"], 1):
            write_preview(page, number, args.output / f"page-{number}.svg")
        for number, message in page_lints(data):
            print(f"Page {number}: {message}")
    else:
        parser.error("give a manifest or --sheet")
