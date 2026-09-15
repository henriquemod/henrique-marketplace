import copy
import json
from pathlib import Path
import sys
import tempfile
import unittest

import pymupdf

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import build_items, compose_pdf, FONTS, legend_entries, validate_manifest, write_markdown
from document_quality import write_diagnostics
from test_manifest import manifest


class LocalLegends(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.output = Path(self.folder.name)
        self.data = manifest()
        self.data["legend"] = "local"
        self.data["groups"] = [{"name": "Payment", "content": ["payment.text", "payment.diagram"]}]
        self.views = {"payment": {"bounds": {"width": 200, "height": 100},
                                  "nodes": [{"id": "pay", "kind": "internalWorkflowKind", "shape": "document",
                                             "color": "primary", "labelBBox": {"height": 24}}], "edges": []}}
        self.spec = {"elements": {"internalWorkflowKind": {"notation": "Workflow controlled by the main branch"}}}

    def build(self):
        from PIL import Image
        images = self.output / "assets/images"
        images.mkdir(parents=True)
        Image.new("RGB", (400, 200), "white").save(images / "payment.png")
        Image.new("RGB", (400, 200), "white").save(images / "later.png")
        diagrams = validate_manifest(self.data)
        elements, relationships = legend_entries(self.views, diagrams, self.spec)
        legend = {"elements": elements, "relationships": relationships}
        doc = build_items(self.data, diagrams, self.views, images, legend)
        measured = compose_pdf(doc, self.output, FONTS)
        write_markdown(doc, self.output)
        report = write_diagnostics(self.data, doc, measured, {"document": {"warnings": [], "legend": legend}}, self.output, False)
        return doc, measured, report

    def add_later_figure(self, repeat=False):
        self.data["sections"].append({"id": "later", "title": "Later explanation", "paragraphs": ["The same boundary applies."],
                                     "diagram": {"view": "later", "alt": "Later workflow.", "caption": "The later workflow.",
                                                 "repeat_legend": repeat}})
        self.data["pages"].append({"columns": [1], "rows": [1], "cells": [
            {"row": 0, "column": 0, "content": ["later.text", "later.diagram"]}]})
        self.views["later"] = copy.deepcopy(self.views["payment"])

    def test_first_use_key_is_inside_the_figure_block_and_uses_notation(self):
        doc, measured, _ = self.build()
        figure = doc["pages"][0]["cells"][1]["items"][0]
        self.assertEqual(figure["key"]["elements"][0]["shape"], "document")
        with pymupdf.open(self.output / "report.pdf") as pdf:
            text = pdf[0].get_text()
            self.assertIn("Workflow controlled by the main branch", text)
            caption = pdf[0].search_for("A release condition.")[0]
            key = pdf[0].search_for("Workflow controlled by the main branch")[0]
        self.assertGreater(key.y0, caption.y1)
        self.assertLess(key.y1, 794)
        self.assertNotIn("internalWorkflowKind", text)
        markdown = (self.output / "report.md").read_text()
        self.assertIn("Workflow controlled by the main branch", markdown)
        self.assertNotIn("internalWorkflowKind", markdown)
        no_key = copy.deepcopy(doc)
        no_key["pages"][0]["cells"][1]["items"][0].pop("key")
        without = compose_pdf(no_key, self.output, FONTS)
        self.assertGreater(measured[1]["text_height_pt"], without[1]["text_height_pt"])

    def test_reused_symbols_on_a_later_page_warn_without_repeating_the_key(self):
        self.add_later_figure()
        doc, _, report = self.build()
        figure = doc["pages"][1]["cells"][0]["items"][2]
        self.assertNotIn("key", figure)
        warning = next(d for d in report["diagnostics"] if d["message"] == "Legend requires looking back")
        self.assertEqual(warning["page"], 2)
        self.assertEqual(warning["content"], ["later.diagram"])

    def test_explicit_repetition_uses_only_the_current_figures_symbols(self):
        self.add_later_figure(repeat=True)
        self.views["payment"]["nodes"].append({"id": "actor", "kind": "actor", "color": "muted", "shape": "person"})
        self.spec["elements"]["actor"] = {"notation": "Person outside the system"}
        doc, _, report = self.build()
        figure = doc["pages"][1]["cells"][0]["items"][2]
        self.assertIn("key", figure)
        self.assertEqual([e["notation"] for e in figure["key"]["elements"]], ["Workflow controlled by the main branch"])
        self.assertNotIn("Legend requires looking back", [d["message"] for d in report["diagnostics"]])

    def test_a_changed_appearance_gets_its_own_key_and_a_warning(self):
        self.add_later_figure()
        self.views["later"]["nodes"][0]["color"] = "amber"
        doc, _, report = self.build()
        figure = doc["pages"][1]["cells"][0]["items"][2]
        self.assertIn("key", figure)
        self.assertEqual(figure["key"]["elements"][0]["fill"], "#A35829")
        self.assertIn("Symbol appearance changes", [d["message"] for d in report["diagnostics"]])

    def test_relationship_keys_use_the_color_drawn_in_the_current_figure(self):
        self.add_later_figure(repeat=True)
        self.spec["relationships"] = {"reads": {"notation": "Reads without changing"}}
        self.views["payment"]["edges"] = [{"kind": "reads", "line": "dashed", "color": "gray"}]
        self.views["later"]["edges"] = [{"kind": "reads", "line": "dashed", "color": "amber"}]
        doc, _, _ = self.build()
        figure = doc["pages"][1]["cells"][0]["items"][2]
        self.assertEqual([r["color"] for r in figure["key"]["relationships"]], ["#b45309"])

    def test_local_keys_draw_each_figures_actual_color(self):
        self.add_later_figure()
        self.views["later"]["nodes"][0]["color"] = "amber"
        self.build()
        with pymupdf.open(self.output / "report.pdf") as pdf:
            first_fills = [tuple(round(c, 3) for c in d["fill"]) for d in pdf[0].get_drawings() if d["fill"]]
            later_fills = [tuple(round(c, 3) for c in d["fill"]) for d in pdf[1].get_drawings() if d["fill"]]
        self.assertIn((0.231, 0.51, 0.965), first_fills)
        self.assertIn((0.639, 0.345, 0.161), later_fills)


if __name__ == "__main__":
    unittest.main()
