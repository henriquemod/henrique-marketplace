"""The Typst template refuses overflow and unreadable graph labels; it never shrinks type or clips."""

import json
import shutil
import sys
import tempfile
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import compose_pdf, FONTS


def document(items, w=200.0, h=120.0):
    return {"title": "Payment controls dispatch", "short_title": "Payment controls dispatch", "audience": "A developer",
            "objective": "Explain the gate.", "date": None, "style": "progressive", "cover": False, "toc": False,
            "lang": "en", "region": None,
            "labels": {"figure": "Figure", "sources": "Sources", "answer": "Answer", "limits": "Limits", "legend": "Legend",
                       "contents": "Contents", "audience": "Audience", "date": "Date"},
            "pages": [{"number": 1, "orientation": "portrait", "width": 595.276, "height": 841.89,
                       "cells": [{"order": 1, "content": ["intro"], "x": 0, "y": 0, "w": w, "h": h,
                                  "box_pt": [48, 48, w, h], "items": items}]}]}


class Composition(unittest.TestCase):
    def setUp(self):
        from PIL import Image
        self.folder = tempfile.TemporaryDirectory()
        self.output = Path(self.folder.name)
        (self.output / "assets" / "images").mkdir(parents=True)
        Image.new("RGB", (800, 400), "white").save(self.output / "assets" / "images" / "flow.png")

    def tearDown(self):
        self.folder.cleanup()

    def test_a_fitting_cell_produces_a_pdf_and_reports_its_used_height(self):
        items = [{"kind": "title", "text": "Payment controls dispatch"}, {"kind": "summary", "paragraphs": ["Only paid orders proceed."]}]
        measured = compose_pdf(document(items, w=300, h=200), self.output, FONTS)
        self.assertTrue((self.output / "report.pdf").is_file())
        self.assertEqual((measured[0]["page"], measured[0]["order"]), (1, 1))
        self.assertTrue(0.2 < measured[0]["used_height_fraction"] < 0.8, measured)

    def test_prose_taller_than_its_cell_stops_the_build_instead_of_shrinking(self):
        items = [{"kind": "paragraph", "text": "Payment releases packing. " * 40}]
        with self.assertRaisesRegex(ValueError, "text needs .* cell has .* do not shrink type"):
            compose_pdf(document(items, w=200, h=60), self.output, FONTS)

    def test_a_graph_whose_labels_would_print_below_14pt_stops_the_build(self):
        figure = {"kind": "figure", "view": "flow", "number": 1, "image": "/assets/images/flow.png", "px": [800, 400],
                  "native_label_h": 18, "alt": "Two boxes.", "caption": "A release condition.", "scope": "Success only."}
        with self.assertRaisesRegex(ValueError, "estimated label box of 8.5pt"):
            compose_pdf(document([figure], w=200, h=300), self.output, FONTS)


if __name__ == "__main__":
    unittest.main()
