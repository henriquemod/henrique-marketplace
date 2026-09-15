"""A spaced label keeps a visible gap from its connector, and leaves the snapshot with integer bounds."""

import json
import sys
import tempfile
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import smallest_label_height, space_arrow_labels
from graph_layout import apply_grid

# LikeC4 1.53 paints the label background this far beyond labelBBox, so the
# background, not the box, is what has to clear the connector.
PAINT_X, PAINT_Y = 6, 4


def view_with_unlabeled_arrow():
    return {"id": "flow", "bounds": {"x": 0, "y": 0, "width": 400, "height": 100},
            "nodes": [{"id": "a", "labelBBox": {"x": 10, "y": 30, "width": 90, "height": 47}},
                      {"id": "b", "labelBBox": {"x": 230, "y": 30, "width": 90, "height": 47}}],
            "edges": [{"source": "a", "target": "b", "label": None, "labelBBox": None, "points": [[180, 50], [220, 50]]}]}


def view_with_labeled_arrow(points):
    """One labeled arrow along `points`, with the label box where LikeC4 centred it: on the line."""
    middle = [(points[0][0] + points[-1][0]) / 2, (points[0][1] + points[-1][1]) / 2]
    return {"id": "flow", "bounds": {"x": 0, "y": 0, "width": 400, "height": 240},
            "nodes": [{"id": "a", "labelBBox": {"x": 10, "y": 20, "width": 90, "height": 47}},
                      {"id": "b", "labelBBox": {"x": 260, "y": 150, "width": 90, "height": 47}}],
            "edges": [{"source": "a", "target": "b", "label": "sends", "points": points,
                       "labelBBox": {"x": middle[0] - 20, "y": middle[1] - 9, "width": 41, "height": 18}}]}


def spaced(view):
    with tempfile.TemporaryDirectory() as folder:
        project = Path(folder)
        (project / "likec4.config.json").write_text("{}", encoding="utf-8")

        space_arrow_labels({"flow": view}, [{"view": "flow"}], project)

        return json.loads((project / ".likec4" / "flow.likec4.snap").read_text(encoding="utf-8"))


class ArrowLabels(unittest.TestCase):
    def test_an_unlabeled_arrow_does_not_count_as_a_label(self):
        self.assertEqual(smallest_label_height(view_with_unlabeled_arrow()), 47)

    def test_a_horizontal_arrow_label_background_clears_the_connector(self):
        saved = spaced(view_with_labeled_arrow([[110, 60], [260, 60]]))
        box = saved["edges"][0]["labelBBox"]
        self.assertGreater(60 - (box["y"] + box["height"] + PAINT_Y), 0,
                           "the label background sits on the connector it labels")

    def test_a_vertical_arrow_label_background_clears_the_connector(self):
        saved = spaced(view_with_labeled_arrow([[200, 40], [200, 190]]))
        box = saved["edges"][0]["labelBBox"]
        self.assertGreater(box["x"] - PAINT_X - 200, 0,
                           "the label background sits on the connector it labels")

    def test_snapshot_bounds_stay_integers_after_offsetting_a_label(self):
        view = view_with_unlabeled_arrow()
        view["edges"][0].update(label="sends", labelBBox={"x": 0, "y": 0, "width": 41, "height": 18},
                                points=[[380, 0], [381, 100]])

        saved = spaced(view)

        bounds = saved["bounds"]
        box = saved["edges"][0]["labelBBox"]
        self.assertTrue(all(isinstance(bounds[key], int) for key in ("x", "y", "width", "height")), bounds)
        self.assertGreaterEqual(bounds["x"] + bounds["width"], box["x"] + box["width"] + 8)

    def test_compact_grid_accepts_arrows_without_a_label_box(self):
        view = {"nodes": [dict(id=name, x=0, y=0, width=180, height=100) for name in ("a", "b", "c", "d")],
                "edges": [dict(source="a", target="b", labelBBox=None), dict(source="b", target="c", labelBBox=None),
                          dict(source="c", target="d", labelBBox=None)]}

        apply_grid(view, [["a", "b"], ["d", "c"]])

        self.assertEqual(len({n["x"] for n in view["nodes"]}), 2)


if __name__ == "__main__":
    unittest.main()
