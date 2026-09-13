import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from wireframes import validate_pages, page_geometry, fit_cell, label_box_size
from graph_layout import apply_grid


def document():
    return {
        "title": "Payment controls dispatch", "summary": ["Only paid orders proceed."],
        "sections": [{"id": "payment", "title": "Confirm payment", "paragraphs": ["Payment releases packing."],
                      "diagram": {"view": "payment", "caption": "A release condition.", "scope": "Success only."}}],
        "pages": [{"columns": [1, 1], "rows": [1, 1], "cells": [
            {"row": 0, "column": 0, "colspan": 2, "content": ["intro", "payment.text"]},
            {"row": 1, "column": 0, "colspan": 2, "content": ["payment.diagram"]},
        ]}],
    }


def four_steps():
    return {"nodes": [dict(id=name, x=0, y=0, width=180, height=100) for name in ("accept", "pay", "pack", "dispatch")],
            "edges": [dict(source="accept", target="pay"), dict(source="pay", target="pack"),
                      dict(source="pack", target="dispatch")]}


class PageWireframes(unittest.TestCase):
    def test_rejects_cells_that_overlap_even_when_their_content_differs(self):
        data = document()
        data["pages"][0]["cells"][1]["row"] = 0

        with self.assertRaisesRegex(ValueError, "cells overlap"):
            validate_pages(data)

    def test_rejects_a_plan_that_silently_omits_a_diagram(self):
        data = document()
        data["pages"][0]["cells"].pop()

        with self.assertRaisesRegex(ValueError, "missing=\\['payment.diagram'\\]"):
            validate_pages(data)

    def test_spanned_cells_keep_the_outer_margins_and_internal_gutter(self):
        page = document()["pages"][0]
        page["cells"] = [{"row": 0, "column": 0, "rowspan": 2},
                         {"row": 1, "column": 1}]

        _, _, boxes = page_geometry(page)

        self.assertEqual(boxes[0][:2], (48, 48))
        self.assertAlmostEqual(boxes[0][2], 241.638)
        self.assertAlmostEqual(boxes[0][3], 745.89)
        self.assertAlmostEqual(boxes[1][0] - (boxes[0][0] + boxes[0][2]), 16)
        self.assertAlmostEqual(boxes[1][1] + boxes[1][3], 793.89)

    def test_label_estimate_includes_export_padding_at_actual_print_size(self):
        self.assertEqual(label_box_size((472, 650), (236, 325), 18), 18)

    def test_rejects_text_overflow_instead_of_shrinking_or_clipping_it(self):
        from reportlab.lib.styles import ParagraphStyle
        from reportlab.platypus import Paragraph

        prose = Paragraph("First line<br/>Second line<br/>Third line", ParagraphStyle("body", fontSize=10, leading=15))

        with self.assertRaisesRegex(ValueError, "text needs 45.0pt, cell has 30.0pt"):
            fit_cell([prose], 200, 30)


class CompactGraphs(unittest.TestCase):
    def test_wraps_the_same_directed_path_into_two_rows_and_two_columns(self):
        view = four_steps()

        apply_grid(view, [["accept", "pay"], ["dispatch", "pack"]])

        self.assertEqual([(e["source"], e["target"]) for e in view["edges"]],
                         [("accept", "pay"), ("pay", "pack"), ("pack", "dispatch")])
        self.assertEqual(len({n["x"] for n in view["nodes"]}), 2)
        self.assertEqual(len({n["y"] for n in view["nodes"]}), 2)
        self.assertGreater(view["edges"][0]["points"][-1][0], view["edges"][0]["points"][0][0])
        self.assertGreater(view["edges"][1]["points"][-1][1], view["edges"][1]["points"][0][1])
        self.assertLess(view["edges"][2]["points"][-1][0], view["edges"][2]["points"][0][0])

    def test_rejects_a_diagonal_relationship_instead_of_dropping_it_to_fit(self):
        view = four_steps()
        view["edges"].append(dict(source="accept", target="pack"))

        with self.assertRaisesRegex(ValueError, "adjacent nodes"):
            apply_grid(view, [["accept", "pay"], ["dispatch", "pack"]])


if __name__ == "__main__":
    unittest.main()
