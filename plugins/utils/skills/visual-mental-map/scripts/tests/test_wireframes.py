"""Page plans place every part once inside the grid; lints flag repeated grids and over-wide prose; the catalogue draws."""

import json
import sys
import tempfile
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from wireframes import validate_pages, page_geometry, content_parts, page_lints, write_sheet
from graph_layout import apply_grid

SKILL = Path(__file__).resolve().parents[2]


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
        page["cells"] = [{"row": 0, "column": 0, "rowspan": 2}, {"row": 1, "column": 1}]
        _, _, boxes = page_geometry(page)
        self.assertEqual(boxes[0][:2], (48, 48))
        self.assertAlmostEqual(boxes[0][2], 241.638)
        self.assertAlmostEqual(boxes[0][3], 745.89)
        self.assertAlmostEqual(boxes[1][0] - (boxes[0][0] + boxes[0][2]), 16)
        self.assertAlmostEqual(boxes[1][1] + boxes[1][3], 793.89)

    def test_the_legend_part_exists_only_when_the_manifest_declares_it(self):
        self.assertNotIn("legend", content_parts(document()))
        self.assertIn("legend", content_parts(dict(document(), legend=True)))


class PageLints(unittest.TestCase):
    def test_two_consecutive_pages_with_the_same_grid_are_flagged(self):
        data = document()
        data["sections"].append({"id": "pack", "title": "Pack", "paragraphs": ["Packing follows."],
                                 "diagram": {"view": "pack", "caption": "Packing.", "scope": "Happy path."}})
        data["pages"].append({"columns": [1, 1], "rows": [1, 1], "cells": [
            {"row": 0, "column": 0, "colspan": 2, "content": ["pack.text"]},
            {"row": 1, "column": 0, "colspan": 2, "content": ["pack.diagram"]}]})
        self.assertEqual([n for n, _ in page_lints(data)], [2])

    def test_long_prose_across_the_full_page_width_is_flagged_but_a_narrow_column_is_not(self):
        data = document()
        data["sections"][0]["paragraphs"] = ["word " * 70]
        self.assertTrue(any("wider than about 75 characters" in m for _, m in page_lints(data)))
        data["pages"][0]["cells"][0]["colspan"] = 1
        data["pages"][0]["cells"][1] = {"row": 0, "column": 1, "content": ["payment.diagram"]}
        self.assertEqual(page_lints(data), [])


class LayoutCatalogue(unittest.TestCase):
    def test_every_catalogue_layout_is_a_valid_page_and_appears_on_the_sheet(self):
        layouts = json.loads((SKILL / "assets" / "layouts.json").read_text(encoding="utf-8"))
        with tempfile.TemporaryDirectory() as folder:
            sheet = Path(folder) / "sheet.svg"
            write_sheet(layouts, sheet)
            svg = sheet.read_text(encoding="utf-8")
        self.assertGreaterEqual(len(layouts), 10)
        for name, entry in layouts.items():
            self.assertIn(f">{name}<", svg)
            self.assertIn(entry["role"], ("open", "teach", "compare", "close"))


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
