"""The legend names every kind the document shows, in LikeC4's own colors, or the build stops."""

import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import legend_entries, check_legend


def spec():
    return {"elements": {"actor": {"notation": "Person outside", "style": {"shape": "person"}},
                         "buffer": {"notation": "Queue of events", "style": {"shape": "queue"}},
                         "system": {"style": {}}},
            "deployments": {"zone": {"notation": "Network zone"}},
            "relationships": {"async": {"notation": "Asynchronous message", "line": "dashed", "head": "vee"}},
            "customColors": {"brand": {"elements": {"fill": "#112233", "stroke": "#445566"}, "relationships": {"line": "#778899"}}}}


def views():
    return {"flow": {"nodes": [{"id": "buyer", "kind": "actor", "shape": "person", "color": "muted"},
                               {"id": "events", "kind": "buffer", "shape": "queue", "color": "amber", "style": {"multiple": True}},
                               {"id": "edge", "kind": "zone", "shape": "rectangle", "color": "brand"},
                               {"id": "@gr1", "kind": "@group", "shape": "rectangle", "color": "primary"}],
                     "edges": [{"kind": "async", "line": "dashed", "head": "vee", "color": "amber"},
                               {"kind": None, "line": "dashed", "color": "gray"}]}}


class LegendEntries(unittest.TestCase):
    def test_collects_each_kind_once_with_its_notation_and_likec4_fill(self):
        elements, relationships = legend_entries(views(), [{"view": "flow"}], spec())
        by_kind = {e["kind"]: e for e in elements}
        self.assertEqual(sorted(by_kind), ["actor", "buffer", "zone"])
        self.assertEqual((by_kind["buffer"]["fill"], by_kind["buffer"]["multiple"]), ("#A35829", True))
        self.assertEqual(by_kind["zone"]["notation"], "Network zone")
        self.assertEqual([(r["kind"], r["notation"], r["color"]) for r in relationships], [("async", "Asynchronous message", "#b45309")])

    def test_uses_the_custom_color_declared_in_the_specification(self):
        elements, _ = legend_entries(views(), [{"view": "flow"}], spec())
        zone = next(e for e in elements if e["kind"] == "zone")
        self.assertEqual((zone["fill"], zone["stroke"]), ("#112233", "#445566"))


class LegendRules(unittest.TestCase):
    def test_a_declared_legend_fails_on_a_kind_without_notation(self):
        elements, relationships = legend_entries(
            {"v": {"nodes": [{"id": "s", "kind": "system", "shape": "rectangle", "color": "primary"}], "edges": []}}, [{"view": "v"}], spec())
        with self.assertRaisesRegex(ValueError, "missing: system"):
            check_legend({"legend": True}, elements, relationships)

    def test_three_shapes_without_a_legend_only_warn(self):
        elements, relationships = legend_entries(views(), [{"view": "flow"}], spec())
        elements.append({"kind": "store", "notation": "Data", "shape": "storage"})
        warnings = check_legend({}, elements, [])
        self.assertTrue(any("without a legend" in w for w in warnings), warnings)

    def test_one_shape_and_no_relationship_kinds_need_no_legend(self):
        self.assertEqual(check_legend({}, [{"kind": "step", "notation": None, "shape": "rectangle"}], []), [])


if __name__ == "__main__":
    unittest.main()
