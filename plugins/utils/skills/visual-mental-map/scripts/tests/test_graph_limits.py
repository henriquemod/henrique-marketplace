"""Block views stop at six blocks and arrows; sequences at four lifelines and eight messages; three colors and shapes per view."""

import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import check_view


def nodes(*names, **extra):
    return [dict(id=name, title=name, level=0, **extra) for name in names]


def edges(count, source="client", target="server"):
    return [{"source": source, "target": target, "label": "Requests"}] * count


class GraphLimits(unittest.TestCase):
    def test_rejects_seven_visible_blocks_including_a_parent_container(self):
        view_nodes = [{"id": "shop", "title": "Shop", "level": 0, "children": ["accept"]}]
        view_nodes += [{"id": name, "title": name, "level": 1}
                       for name in ("accept", "pay", "pack", "label", "dispatch", "notify")]
        with self.assertRaisesRegex(ValueError, "7 visible blocks"):
            check_view({"nodes": view_nodes, "edges": []}, {"view": "order", "density_reason": "One order flow"})

    def test_rejects_seven_messages_even_with_only_two_participants(self):
        with self.assertRaisesRegex(ValueError, "7 arrows"):
            check_view({"nodes": nodes("client", "server"), "edges": edges(7)}, {"view": "retry"})

    def test_rejects_a_container_nested_inside_another_container(self):
        view_nodes = [{"id": "shop", "title": "Shop", "level": 0},
                      {"id": "orders", "title": "Orders", "level": 1},
                      {"id": "basket", "title": "Basket", "level": 2}]
        with self.assertRaisesRegex(ValueError, "nested containers"):
            check_view({"nodes": view_nodes, "edges": []}, {"view": "shop"})

    def test_requires_a_specific_reason_for_five_blocks(self):
        with self.assertRaisesRegex(ValueError, "density_reason"):
            check_view({"nodes": nodes("accept", "pay", "pack", "dispatch", "notify"), "edges": []}, {"view": "order"})

    def test_a_sequence_may_carry_eight_messages_between_three_lifelines(self):
        report = check_view({"variant": "sequence", "nodes": nodes("buyer", "shop", "bank"), "edges": edges(8)}, {"view": "checkout"})
        self.assertEqual((report["sequence"], report["arrows"]), (True, 8))

    def test_a_sequence_stops_at_four_lifelines(self):
        with self.assertRaisesRegex(ValueError, "5 lifelines"):
            check_view({"variant": "sequence", "nodes": nodes("a", "b", "c", "d", "e"), "edges": []}, {"view": "checkout"})

    def test_a_sequence_stops_at_eight_messages(self):
        with self.assertRaisesRegex(ValueError, "9 messages"):
            check_view({"variant": "sequence", "nodes": nodes("client", "server"), "edges": edges(9)}, {"view": "checkout"})

    def test_a_compact_grid_is_refused_on_a_sequence(self):
        with self.assertRaisesRegex(ValueError, "block views only"):
            check_view({"variant": "sequence", "nodes": nodes("a", "b"), "edges": []}, {"view": "seq", "grid": [["a", "b"], ["c", "d"]]})

    def test_rejects_a_fourth_color_in_one_view(self):
        view_nodes = [dict(id=c, title=c, level=0, color=c) for c in ("primary", "amber", "gray", "green")]
        with self.assertRaisesRegex(ValueError, "4 colors"):
            check_view({"nodes": view_nodes, "edges": []}, {"view": "palette"})

    def test_a_group_boundary_does_not_count_toward_the_shape_limit(self):
        view_nodes = [dict(id=s, title=s, level=0, shape=s) for s in ("person", "queue", "storage")]
        view_nodes.append({"id": "@gr1", "kind": "@group", "title": "Inside", "level": 0, "shape": "rectangle"})
        self.assertEqual(check_view({"nodes": view_nodes, "edges": []}, {"view": "shapes"})["shapes"], ["person", "queue", "storage"])

    def test_rejects_a_fourth_shape_in_one_view(self):
        view_nodes = [dict(id=s, title=s, level=0, shape=s) for s in ("person", "queue", "storage", "browser")]
        with self.assertRaisesRegex(ValueError, "4 shapes"):
            check_view({"nodes": view_nodes, "edges": []}, {"view": "shapes"})

    def test_warns_when_a_block_description_runs_past_eight_words(self):
        view_nodes = [{"id": "db", "title": "Orders DB", "level": 0,
                       "description": {"txt": "Stores every order record the shop has ever accepted since launch"}}]
        warnings = check_view({"nodes": view_nodes, "edges": []}, {"view": "store"})["warnings"]
        self.assertTrue(any("description over 8 words" in w for w in warnings), warnings)

    def test_an_eight_word_block_description_needs_no_warning(self):
        view_nodes = [{"id": "db", "title": "Orders DB", "level": 0,
                       "description": {"txt": "Stores every order record accepted by the shop"}}]
        self.assertEqual(check_view({"nodes": view_nodes, "edges": []}, {"view": "store"})["warnings"], [])

    def test_warns_about_an_icon_beside_a_one_word_title(self):
        view_nodes = [{"id": "db", "title": "Database", "level": 0, "icon": "tech:postgresql"}]
        warnings = check_view({"nodes": view_nodes, "edges": []}, {"view": "store"})["warnings"]
        self.assertTrue(any("one-word title" in w for w in warnings), warnings)


if __name__ == "__main__":
    unittest.main()
