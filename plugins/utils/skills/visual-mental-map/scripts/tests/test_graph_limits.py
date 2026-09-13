"""Six blocks or arrows is the maximum; five blocks need an editorial reason."""

import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import check_view


class GraphLimits(unittest.TestCase):
    def test_rejects_seven_visible_blocks_including_a_parent_container(self):
        nodes = [{"id": "shop", "title": "Shop", "level": 0, "children": ["accept"]}]
        nodes += [{"id": name, "title": name, "level": 1}
                  for name in ("accept", "pay", "pack", "label", "dispatch", "notify")]
        with self.assertRaisesRegex(ValueError, "7 visible blocks"):
            check_view({"nodes": nodes, "edges": []},
                       {"view": "order", "density_reason": "One order flow"})

    def test_rejects_seven_messages_even_with_only_two_participants(self):
        nodes = [{"id": "client"}, {"id": "server"}]
        edges = [{"source": "client", "target": "server", "label": "Requests"}] * 7
        with self.assertRaisesRegex(ValueError, "7 arrows"):
            check_view({"nodes": nodes, "edges": edges}, {"view": "retry"})

    def test_requires_a_specific_reason_for_five_blocks(self):
        nodes = [{"id": name} for name in ("accept", "pay", "pack", "dispatch", "notify")]
        with self.assertRaisesRegex(ValueError, "density_reason"):
            check_view({"nodes": nodes, "edges": []}, {"view": "order"})


if __name__ == "__main__":
    unittest.main()
