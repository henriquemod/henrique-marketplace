import contextlib
import copy
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import pymupdf

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import build_items, compose_pdf, FONTS, measure_bundle, print_cell_summary, write_layout_report, write_markdown
from test_compose import document
from test_manifest import manifest


class BuildIteration(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.root = Path(self.folder.name)
        self.manifest = self.root / "analysis.json"
        self.data = manifest()
        self.manifest.write_text(json.dumps(self.data))
        self.output = self.root / "output"

    def test_caption_only_figures_measure_and_render_without_an_empty_limits_label(self):
        self.data["style"] = "imrad"
        del self.data["sections"][0]["paragraphs"]
        del self.data["sections"][0]["diagram"]["scope"]
        self.data["sections"][0]["diagram"]["caption"] = "Payment releases packing. Success path only."
        self.manifest.write_text(json.dumps(self.data))

        measure_bundle(self.manifest, self.output)
        doc = json.loads((self.output / "assets" / "document.json").read_text())
        from PIL import Image
        images = self.output / "assets" / "images"
        images.mkdir()
        Image.new("RGB", (800, 500), "white").save(images / "payment.png")
        measured = compose_pdf(doc, self.output, FONTS)
        write_markdown(doc, self.output)

        with pymupdf.open(self.output / "report.pdf") as pdf:
            text = pdf[0].get_text()
        markdown = (self.output / "report.md").read_text()
        self.assertIn("Figure 1. Payment releases packing. Success path only.", text)
        self.assertIn("**Figure 1.** Payment releases packing. Success path only.", markdown)
        self.assertNotIn("Limits:", text)
        self.assertNotIn("Limits", markdown)
        self.assertIn("Confirm payment", text)
        layout = json.loads((self.output / "assets" / "page-layout.json").read_text())
        self.assertEqual(layout[0]["cells"][1]["text_height_pt"], round(measured[1]["text_height_pt"], 2))

    def test_separate_scope_still_prints_as_limits_when_supplied(self):
        self.data["style"] = "imrad"
        self.manifest.write_text(json.dumps(self.data))
        measure_bundle(self.manifest, self.output)
        doc = json.loads((self.output / "assets" / "document.json").read_text())
        from PIL import Image
        images = self.output / "assets" / "images"
        images.mkdir()
        Image.new("RGB", (800, 500), "white").save(images / "payment.png")
        compose_pdf(doc, self.output, FONTS)
        write_markdown(doc, self.output)

        with pymupdf.open(self.output / "report.pdf") as pdf:
            self.assertIn("Limits: Success only.", pdf[0].get_text())
        self.assertIn("*Limits:* Success only.", (self.output / "report.md").read_text())

    def test_cover_prints_subtitle_and_date_without_working_context(self):
        self.data.update(cover=True, subtitle="Where effects may start", date="September 2026")
        doc = build_items(self.data, [], {"payment": {"bounds": {"width": 200, "height": 100}, "nodes": [], "edges": []}},
                          None, {"elements": [], "relationships": []})
        from PIL import Image
        images = self.output / "assets" / "images"
        images.mkdir(parents=True)
        Image.new("RGB", (400, 200), "white").save(images / "payment.png")
        compose_pdf(doc, self.output, FONTS)
        with pymupdf.open(self.output / "report.pdf") as pdf:
            cover = pdf[0].get_text()
        self.assertIn("Where effects may start", cover)
        self.assertIn("September 2026", cover)
        self.assertNotIn(self.data["audience"], cover)
        self.assertNotIn(self.data["objective"], cover)

    def test_cover_without_subtitle_keeps_objective_private(self):
        doc = document([{"kind": "paragraph", "text": "Opening prose."}])
        doc["cover"] = True
        compose_pdf(doc, self.output, FONTS)
        with pymupdf.open(self.output / "report.pdf") as pdf:
            self.assertNotIn(doc["objective"], pdf[0].get_text())

    def test_header_uses_opening_heading_and_carries_it_onto_continuations(self):
        doc = document([{"kind": "heading", "number": None, "text": "Previous section"}], h=300)
        second = copy.deepcopy(doc["pages"][0])
        second["number"] = 2
        second["cells"][0]["items"] = [{"kind": "heading", "number": "2", "text": "Current section"}]
        third = copy.deepcopy(second)
        third["number"] = 3
        third["cells"][0]["items"] = [{"kind": "paragraph", "text": "Continuation."},
                                       {"kind": "heading", "number": None, "text": "Later section"}]
        doc["pages"].extend([second, third])
        compose_pdf(doc, self.output, FONTS)
        with pymupdf.open(self.output / "report.pdf") as pdf:
            self.assertEqual(pdf[1].get_text(clip=pymupdf.Rect(300, 0, 596, 48)).strip(), "2 Current section")
            self.assertEqual(pdf[2].get_text(clip=pymupdf.Rect(300, 0, 596, 48)).strip(), "2 Current section")

    def test_measure_only_runs_without_likec4_images_or_cached_model(self):
        result = subprocess.run([sys.executable, str(Path(__file__).resolve().parents[1] / "build_output.py"),
                                 str(self.manifest), "--output", str(self.output), "--measure-only", "--json",
                                 "--likec4-command", "/no-such-likec4"], capture_output=True, text=True, check=True)
        payload = json.loads(result.stdout)
        self.assertTrue(payload["measure_only"])
        self.assertIn("No cached view bounds", payload["quality"]["payment"]["warnings"][0])
        self.assertIsNone(payload["quality"]["payment"]["smallest_label_box_pt_estimate"])
        self.assertFalse((self.output / "report.pdf").exists())
        self.assertFalse((self.output / "assets" / "images").exists())

    def test_cached_bounds_match_full_build_measurements(self):
        project = self.root / "project"
        project.mkdir()
        (project / "likec4.config.json").write_text('{"name": "shop"}')
        model = {"projectId": "shop", "views": {"payment": {
            "bounds": {"width": 200, "height": 100}, "nodes": [{"id": "pay", "labelBBox": {"height": 24}}], "edges": []}}}
        (self.root / "model.json").write_text(json.dumps([model]))
        quality = measure_bundle(self.manifest, self.output)
        self.assertEqual(quality["payment"]["image_width_pt"], 200)
        self.assertEqual(quality["payment"]["image_height_pt"], 100)
        self.assertEqual(quality["payment"]["smallest_label_box_pt_estimate"], 24)
        from PIL import Image
        images = self.output / "assets" / "images"
        images.mkdir()
        Image.new("RGB", (400, 200), "white").save(images / "payment.png")
        doc = json.loads((self.output / "assets" / "document.json").read_text())
        measured = compose_pdf(doc, self.output, FONTS)
        layout = json.loads((self.output / "assets" / "page-layout.json").read_text())
        self.assertEqual(layout[0]["cells"][1]["text_height_pt"], round(measured[1]["text_height_pt"], 2))
        self.assertEqual(layout[0]["cells"][1]["used_height_fraction"], round(measured[1]["used_height_fraction"], 3))

    def test_measure_only_reports_overflow_instead_of_aborting(self):
        self.data["sections"][0]["diagram"]["caption"] = "Payment releases packing. " * 250
        self.manifest.write_text(json.dumps(self.data))
        measure_bundle(self.manifest, self.output)
        layout = json.loads((self.output / "assets" / "page-layout.json").read_text())
        graph = layout[0]["cells"][1]
        self.assertIn("Text exceeds the cell height; enlarge or split the cell", graph["warnings"])
        self.assertIn("Caption and prose leave no room for the graph", graph["warnings"])
        self.assertEqual(graph["image_pt"], [0, 0])

    def test_after_only_cells_are_exempt_but_mixed_cells_still_warn(self):
        doc = document([], h=200)
        cells = doc["pages"][0]["cells"]
        cells[0]["content"] = ["payment.after"]
        cells.append(dict(cells[0], order=2, content=["payment.text", "payment.after"]))
        measured = [{"page": 1, "order": 1, "text_height_pt": 30, "used_height_fraction": 0.16},
                    {"page": 1, "order": 2, "text_height_pt": 30, "used_height_fraction": 0.16}]
        (self.output / "assets" / "wireframes").mkdir(parents=True)
        write_layout_report(self.data, doc, measured, {}, self.output)
        layout = json.loads((self.output / "assets" / "page-layout.json").read_text())
        self.assertEqual(layout[0]["cells"][0]["warnings"], [])
        self.assertEqual(len(layout[0]["cells"][1]["warnings"]), 1)
        self.assertIn("Less than 45%", layout[0]["cells"][1]["warnings"][0])

    def test_summary_joins_each_cell_with_its_own_view_warnings(self):
        (self.output / "assets").mkdir(parents=True)
        cells = [{"content": ["pay.diagram"], "view": "pay", "box_pt": [48, 48, 200, 300],
                  "text_height_pt": 42, "image_pt": [180, 90], "used_height_fraction": 0.44,
                  "smallest_label_box_pt_estimate": 21.6, "warnings": []},
                 {"content": ["pack.diagram"], "view": "pack", "box_pt": [248, 48, 200, 300],
                  "text_height_pt": 42, "image_pt": [180, 90], "used_height_fraction": 0.44,
                  "smallest_label_box_pt_estimate": 21.6, "warnings": []}]
        (self.output / "assets" / "page-layout.json").write_text(json.dumps([{"page": 2, "cells": cells, "warnings": []}]))
        quality = {"pay": {"warnings": ["Long payment title"]}, "pack": {"warnings": ["Long packing title"]},
                   "document": {"warnings": []}}
        with contextlib.redirect_stdout(io.StringIO()) as stdout:
            print_cell_summary(self.output, quality)
        self.assertEqual(stdout.getvalue().splitlines()[1:], [
            "2 | pay.diagram | 300.0 | 42.0 | 180.0 x 90.0 | 44% | 21.6 | Long payment title",
            "2 | pack.diagram | 300.0 | 42.0 | 180.0 x 90.0 | 44% | 21.6 | Long packing title"])


if __name__ == "__main__":
    unittest.main()
