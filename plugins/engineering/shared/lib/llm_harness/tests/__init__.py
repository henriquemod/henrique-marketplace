"""Test package for llm_harness.

Ensures the parent ``lib/`` directory is on ``sys.path`` so the
``llm_harness`` package is importable regardless of cwd, since the
repo does not ship intermediate ``__init__.py`` files along
``plugins/engineering/shared/lib/``.
"""

from __future__ import annotations

import sys
from pathlib import Path

_LIB_DIR = Path(__file__).resolve().parents[2]  # .../lib
if str(_LIB_DIR) not in sys.path:
    sys.path.insert(0, str(_LIB_DIR))
