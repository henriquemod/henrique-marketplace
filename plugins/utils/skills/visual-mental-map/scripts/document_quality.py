"""Measured editorial warnings and review decisions for a rendered report."""

import argparse
import hashlib
import json
from pathlib import Path

from wireframes import content_parts, MARGIN, PADDING, page_lints


def validate_groups(data):
    groups = data.get("groups", [])
    if not isinstance(groups, list):
        raise ValueError("groups must be an array")
    names = set()
    available = content_parts(data)
    for group in groups:
        if not isinstance(group, dict) or not isinstance(group.get("name"), str) or not group["name"].strip():
            raise ValueError("Each explanation group needs a nonempty name")
        if group["name"] in names:
            raise ValueError(f"Duplicate explanation group: {group['name']}")
        names.add(group["name"])
        refs = group.get("content")
        if (not isinstance(refs, list) or not refs or any(not isinstance(r, str) for r in refs)
                or len(set(refs)) != len(refs)):
            raise ValueError(f"Group {group['name']} needs nonempty unique content references")
        if set(refs) - available.keys():
            raise ValueError(f"Group {group['name']} has unknown content: {sorted(set(refs) - available.keys())}")


def explanation_candidates(data, document):
    candidates = []
    for group in data.get("groups", []):
        members = [(p, c) for p in document["pages"] for c in p["cells"] if set(c["content"]) & set(group["content"])]
        width = min(max(c["w"] for _, c in members), min(p["width"] - 2 * MARGIN for p, _ in members)) - 2 * PADDING
        candidates.append({**group, "width_pt": width,
                           "available_height_pt": min(p["height"] for p, _ in members) - 2 * (MARGIN + PADDING),
                           "pages": sorted({p["number"] for p, _ in members}),
                           "items": [i for _, c in members for i in c["items"] if i["ref"] in group["content"]]})
    return candidates


def save(path, data):
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    temporary.replace(path)


def artifact_digest(output, diagnostics):
    digest = hashlib.sha256(json.dumps(diagnostics, sort_keys=True).encode())
    for name in ("report.pdf", "report.md", "assets/document.json", "assets/page-layout.json", "assets/quality.json"):
        path = output / name
        digest.update(name.encode())
        digest.update(path.read_bytes() if path.exists() else b"missing")
    return digest.hexdigest()


def write_diagnostics(data, document, measured, quality, output, measurement_only):
    diagnostics = []

    def warning(message, suggestion, measurements=None, **location):
        diagnostics.append({"severity": "warning", "message": message, **location,
                            "measurements": measurements or {}, "suggestion": suggestion})

    grouped = {ref for g in data.get("groups", []) for ref in g["content"]}
    ungrouped = [f"{s['id']}.text" for s in data["sections"] if f"{s['id']}.text" not in grouped]
    if ungrouped:
        warning("Explanations have no declared group", "Declare the content parts that readers should read together.", content=ungrouped)
    for page_no, message in page_lints(data):
        warning(message, "Review the page plan in the context of this explanation.", page=page_no)
    for name, entry in quality.items():
        for message in entry.get("warnings", []):
            if name == "document" and message in [f"Page {p}: {m}" for p, m in page_lints(data)]:
                continue
            warning(message, "Inspect the reported condition and revise or explain its use.", view=name)
    legend = quality.get("document", {}).get("legend", {})
    for category in ("elements", "relationships"):
        by_kind = {}
        for entry in legend.get(category, []):
            by_kind.setdefault(entry["kind"], []).append(entry)
        for kind, appearances in by_kind.items():
            if len(appearances) > 1:
                warning("Symbol appearance changes", "Keep each symbol consistent or explain the contextual difference.",
                        {"appearances": appearances}, symbol=kind)
    for page in document["pages"]:
        cells = []
        usable_height = page["height"] - 2 * (MARGIN + PADDING)
        for cell in page["cells"]:
            record = next(m for m in measured if m["page"] == page["number"] and m["order"] == cell["order"])
            location = {"page": page["number"], "content": cell["content"]}
            fraction = record["used_height_fraction"]
            if fraction < 0.45 and not all(r.endswith(".after") for r in cell["content"]):
                warning("Sparse content cell", "Rebalance row weights or explain the intentional whitespace.",
                        {"used_fraction": round(fraction, 3), "cell_height_pt": cell["h"]}, **location)
            if fraction > 1.0001:
                diagnostics.append({"severity": "error", "message": "Content exceeds cell height", **location,
                                    "measurements": {"used_fraction": fraction}, "suggestion": "Enlarge or split the cell."})
            label = record.get("label_box_pt")
            if label is not None and 0 < label < 14:
                diagnostics.append({"severity": "error", "message": "Graph labels are too small", **location,
                                    "measurements": {"label_box_pt": label}, "suggestion": "Enlarge the graph or revise its layout."})
            for block in record.get("blocks", []):
                if block["kind"] != "figure" and block["height_pt"] > 0.4 * usable_height:
                    warning("Large text block", "Rebalance its allocation or split at a meaningful boundary; preserve useful content.",
                            {"height_pt": block["height_pt"], "recommended_max_pt": 0.4 * usable_height},
                            page=page["number"], content=[block["ref"]])
                if block.get("heading_limit_pt") and block["height_pt"] > block["heading_limit_pt"] + 0.1:
                    warning("Heading exceeds three lines", "Give the heading more width or reconsider its wording in context.",
                            {"height_pt": block["height_pt"], "three_line_height_pt": block["heading_limit_pt"]},
                            page=page["number"], content=[block["ref"]])
            for item in cell["items"]:
                if item.get("distant_key"):
                    warning("Legend requires looking back", "Repeat this figure's key or explain why the earlier key is sufficient.",
                            {"symbols": item["distant_key"]}, page=page["number"], content=[item["ref"]])
            cells.append((cell, fraction))
        for cell, fraction in cells:
            below = [c for c, _ in cells if c["y"] >= cell["y"] + cell["h"] - 0.1
                     and min(c["x"] + c["w"], cell["x"] + cell["w"]) > max(c["x"], cell["x"])]
            if below:
                following = min(below, key=lambda c: c["y"])
                gap = following["y"] - cell["y"] - fraction * (cell["h"] - 2 * PADDING)
                if gap > 36:
                    warning("Large gap between aligned cells", "Move the following content up or rebalance row weights.",
                            {"gap_pt": round(gap, 2), "recommended_max_pt": 36}, page=page["number"],
                            content=list(dict.fromkeys(cell["content"] + following["content"])))
    for group in measured[0].get("groups", []):
        if len(group["pages"]) > 1:
            fits = group["height_pt"] <= group["available_height_pt"] and group["labels_fit"]
            warning("Explanation spans pages", "Try keeping this measured candidate together on a fresh page." if fits
                    else "Split at a meaningful boundary; this candidate cannot fit a fresh page without compromising readability.",
                    {key: group[key] for key in ("width_pt", "height_pt", "available_height_pt")} | {"fits_fresh_page": fits},
                    group=group["name"], content=group["content"], pages=group["pages"])
    diagnostics = list({json.dumps(d, sort_keys=True): d for d in diagnostics}.values())
    digest = artifact_digest(output, diagnostics)
    report = {"artifact_digest": digest, "measurement_only": measurement_only,
              "review_status": "pending", "diagnostics": diagnostics}
    save(output / "assets" / "diagnostics.json", report)
    save(output / "assets" / "group-layout.json", measured[0].get("groups", []))
    save(output / "assets" / "review.json", {"artifact_digest": digest, "visual_inspection": "",
         "decisions": [{"warning": d, "reason": ""} for d in diagnostics if d["severity"] == "warning"]})
    save(output / "assets" / "review-status.json", {"status": "pending", "artifact_digest": digest})
    return report


def review_bundle(output, decisions_path):
    output, decisions_path = Path(output), Path(decisions_path)
    save(output / "assets" / "review-status.json", {"status": "pending"})
    report = json.loads((output / "assets" / "diagnostics.json").read_text())
    report["review_status"] = "pending"
    save(output / "assets" / "diagnostics.json", report)
    decisions = json.loads(decisions_path.read_text())
    if report["measurement_only"] or not (output / "report.pdf").is_file():
        raise ValueError("Run a full build before delivery review")
    digest = artifact_digest(output, report["diagnostics"])
    if digest != report["artifact_digest"] or decisions.get("artifact_digest") != digest:
        raise ValueError("Artifact changed or review decisions are stale; rebuild and review the current output")
    if any(d["severity"] == "error" for d in report["diagnostics"]):
        raise ValueError("Structural errors cannot be accepted")
    if not isinstance(decisions.get("visual_inspection"), str) or not decisions["visual_inspection"].strip():
        raise ValueError("Record visual inspection of every rendered page")
    accepted = decisions.get("decisions")
    if not isinstance(accepted, list) or any(not isinstance(d, dict) for d in accepted):
        raise ValueError("Review must address every warning exactly once")
    actual = [json.dumps(d.get("warning"), sort_keys=True) for d in accepted]
    expected = [json.dumps(d, sort_keys=True) for d in report["diagnostics"]]
    if sorted(actual) != sorted(expected):
        raise ValueError("Review must address every warning exactly once; no missing, duplicated, or stale decisions")
    if any(not isinstance(d.get("reason"), str) or not d["reason"].strip() for d in accepted):
        raise ValueError("Every accepted warning needs a nonempty reason")
    result = {"status": "ready", "artifact_digest": digest, "visual_inspection": decisions["visual_inspection"], "decisions": accepted}
    save(output / "assets" / "review-status.json", result)
    report["review_status"] = "ready"
    save(output / "assets" / "diagnostics.json", report)
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--review", type=Path, required=True, help="completed review.json from this build")
    args = parser.parse_args()
    try:
        print(json.dumps(review_bundle(args.output, args.review), ensure_ascii=False, indent=2))
    except (ValueError, OSError) as error:
        parser.exit(1, f"Review failed: {error}\n")
