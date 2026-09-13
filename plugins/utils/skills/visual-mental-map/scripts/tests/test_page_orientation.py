"""Wide graphs need a wider page; tall graphs need a taller page."""

import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_output import diagram_orientation


class PageOrientation(unittest.TestCase):
    def test_uses_landscape_for_a_wide_graph(self):
        self.assertEqual(diagram_orientation({"bounds": {"width": 1000, "height": 200}}), "landscape")

    def test_uses_portrait_for_a_tall_graph(self):
        self.assertEqual(diagram_orientation({"bounds": {"width": 200, "height": 1000}}), "portrait")


if __name__ == "__main__":
    unittest.main()
