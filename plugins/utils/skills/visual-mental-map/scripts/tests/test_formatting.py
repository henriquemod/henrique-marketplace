from pathlib import Path
import sys
import tempfile
import unittest

import pymupdf

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import build_items, compose_pdf, FONTS
from test_compose import document
from test_manifest import manifest


class ReportFormatting(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.output = Path(self.folder.name)

    def test_title_words_keep_their_natural_spacing_on_wrapped_lines(self):
        title = "Validador de PR: do gate por label ao disparo manual"
        compose_pdf(document([{"kind": "title", "text": title}], w=236, h=200), self.output, FONTS)
        with pymupdf.open(self.output / "report.pdf") as pdf:
            words = pdf[0].get_text("words")
        gate = next(w for w in words if w[4] == "gate")
        por = next(w for w in words if w[4] == "por")
        self.assertLess(por[0] - gate[2], 8, "Title words must not stretch to fill the line")

    def test_blocks_report_the_same_explicit_gaps_that_the_pdf_draws(self):
        doc = document([{"kind": "heading", "number": None, "text": "A heading"},
                        {"kind": "paragraph", "text": "First paragraph."},
                        {"kind": "paragraph", "text": "Second paragraph."}], w=300, h=200)
        measured = compose_pdf(doc, self.output, FONTS)
        blocks = measured[0]["blocks"]
        self.assertEqual([b["gap_pt"] for b in blocks], [0, 6, 6])
        with pymupdf.open(self.output / "report.pdf") as pdf:
            first = pdf[0].search_for("First paragraph.")[0]
            second = pdf[0].search_for("Second paragraph.")[0]
        self.assertAlmostEqual(second.y0 - first.y0, blocks[1]["height_pt"] + 6, places=2)

    def test_figure_first_page_header_names_the_figures_section(self):
        data = manifest()
        data["sections"].append({"id": "current", "title": "Current topic", "paragraphs": ["Current explanation."],
                                 "diagram": {"view": "current", "alt": "Current.", "caption": "Current figure."}})
        data["pages"].append({"columns": [1], "rows": [1], "cells": [
            {"row": 0, "column": 0, "content": ["current.diagram", "current.text"]}]})
        views = {name: {"bounds": {"width": 200, "height": 100}, "nodes": [], "edges": []}
                 for name in ("payment", "current")}
        doc = build_items(data, [], views, None, {"elements": [], "relationships": []})
        from PIL import Image
        images = self.output / "assets" / "images"
        images.mkdir(parents=True)
        Image.new("RGB", (400, 200), "white").save(images / "payment.png")
        Image.new("RGB", (400, 200), "white").save(images / "current.png")
        compose_pdf(doc, self.output, FONTS)
        with pymupdf.open(self.output / "report.pdf") as pdf:
            self.assertEqual(pdf[1].get_text(clip=pymupdf.Rect(300, 0, 596, 48)).strip(), "Current topic")

    def test_a_narrow_heading_wraps_without_hyphenating_words(self):
        doc = document([{"kind": "heading", "number": None,
                         "text": "Two forms diverge in workflow origin"}], w=130, h=200)
        compose_pdf(doc, self.output, FONTS)
        with pymupdf.open(self.output / "report.pdf") as pdf:
            words = [w[4] for w in pdf[0].get_text("words") if w[1] < 300]
        self.assertEqual(words, ["Two", "forms", "diverge", "in", "workflow", "origin"])

    def test_an_unbreakable_heading_cannot_escape_its_cell_width(self):
        doc = document([{"kind": "heading", "number": None, "text": "W" * 60}], w=130, h=200)
        with self.assertRaisesRegex(ValueError, "text exceeds.*width"):
            compose_pdf(doc, self.output, FONTS)

    def test_body_lists_and_references_keep_natural_word_spacing(self):
        prose = "This short report explains how a payment releases the order for packing and dispatch."
        doc = document([{"kind": "paragraph", "text": prose},
                        {"kind": "bullet", "text": prose},
                        {"kind": "source", "number": 1, "url": None, "title": "Reference", "reference": prose}], w=180, h=400)
        compose_pdf(doc, self.output, FONTS)
        with pymupdf.open(self.output / "report.pdf") as pdf:
            words = pdf[0].get_text("words", clip=pymupdf.Rect(80, 48, 228, 448))
            spans = [s for b in pdf[0].get_text("dict")["blocks"] if b["type"] == 0
                     for line in b["lines"] for s in line["spans"] if s["bbox"][1] < 448]
        gaps = [right[0] - left[2] for left, right in zip(words, words[1:]) if left[5:7] == right[5:7]]
        self.assertLess(max(gaps), 4, "Body, bullet, and source text must not stretch word spacing")
        self.assertEqual({s["size"] for s in spans}, {10.5, 9.5, 9})


if __name__ == "__main__":
    unittest.main()
