"""Figures and sources are numbered in reading order; IMRaD numbers sections; Markdown mirrors the PDF items."""

import sys
import tempfile
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import build_items, write_markdown


def manifest():
    return {
        "schema_version": 2, "title": "Payment controls dispatch", "audience": "A developer", "objective": "Explain the gate.",
        "project": "project", "summary": ["Only paid orders proceed."], "language": "pt-BR",
        "sources": [{"id": "spec", "title": "Spec", "reference": "Section 2"}, {"id": "adr", "title": "ADR 7", "reference": "Decision"}],
        "sections": [
            {"id": "payment", "title": "Confirm payment", "paragraphs": ["Payment releases packing."], "source_refs": ["adr"],
             "diagram": {"view": "payment", "alt": "Two boxes.", "caption": "A release condition.", "scope": "Success only."}},
            {"id": "pack", "title": "Pack", "paragraphs": ["Packing follows."],
             "diagram": {"view": "pack", "alt": "One box.", "caption": "Packing.", "scope": "Happy path."}},
        ],
        "pages": [{"columns": [1, 1], "rows": [1, 1], "cells": [
            {"row": 0, "column": 0, "colspan": 2, "content": ["intro", "payment.text"]},
            {"row": 1, "column": 0, "content": ["pack.diagram"]},
            {"row": 1, "column": 1, "content": ["payment.diagram", "pack.text", "sources"]},
        ]}],
    }


def views():
    return {name: {"nodes": [{"id": name, "labelBBox": {"height": 24}}], "edges": []} for name in ("payment", "pack")}


class Numbering(unittest.TestCase):
    def setUp(self):
        from PIL import Image
        self.folder = tempfile.TemporaryDirectory()
        self.images = Path(self.folder.name)
        for name in ("payment", "pack"):
            Image.new("RGB", (400, 200), "white").save(self.images / f"{name}.png")

    def tearDown(self):
        self.folder.cleanup()

    def items(self, data):
        document = build_items(data, [], views(), self.images, {"elements": [], "relationships": []})
        return document, [i for page in document["pages"] for cell in page["cells"] for i in cell["items"]]

    def test_figures_are_numbered_by_cell_reading_order_not_section_order(self):
        _, items = self.items(manifest())
        figures = [(i["view"], i["number"]) for i in items if i["kind"] == "figure"]
        self.assertEqual(figures, [("pack", 1), ("payment", 2)])

    def test_citations_use_the_position_in_the_source_list(self):
        _, items = self.items(manifest())
        citations = next(i for i in items if i["kind"] == "citations")
        self.assertEqual([r["number"] for r in citations["refs"]], [2])

    def test_only_imrad_numbers_the_section_headings(self):
        _, plain = self.items(manifest())
        _, numbered = self.items(dict(manifest(), style="imrad"))
        self.assertEqual([i["number"] for i in plain if i["kind"] == "heading"], [None, None])
        self.assertEqual([i["number"] for i in numbered if i["kind"] == "heading"], ["1", "2"])

    def test_language_splits_into_typst_lang_and_region_with_localized_labels(self):
        document, _ = self.items(manifest())
        self.assertEqual((document["lang"], document["region"], document["labels"]["figure"]), ("pt", "BR", "Figura"))

    def test_markdown_escapes_punctuation_so_plain_prose_renders_literally(self):
        data = manifest()
        data["sections"][0]["paragraphs"] = ["Pass *args and _kwargs_ to handler[0] <config>."]
        document, _ = self.items(data)

        write_markdown(document, self.images)

        text = (self.images / "report.md").read_text(encoding="utf-8")
        self.assertIn(r"Pass \*args and \_kwargs\_ to handler\[0\] \<config\>.", text)

    def test_markdown_carries_figure_numbers_and_numbered_sources_in_the_same_order(self):
        document, _ = self.items(dict(manifest(), style="pyramid"))
        write_markdown(document, self.images)
        text = (self.images / "report.md").read_text(encoding="utf-8")
        self.assertLess(text.index("**Figura 1.** Packing."), text.index("**Figura 2.** A release condition."))
        self.assertIn("> **Resposta.** Only paid orders proceed.", text)
        self.assertIn('<a id="source-2"></a>\n\n\\[2\\] ADR 7. Decision', text)


if __name__ == "__main__":
    unittest.main()
