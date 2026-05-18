"""llm_harness — provider-agnostic LLM tool-loop harness.

This package is being scaffolded. Only briefing schema validation is wired in
T-01; ``run`` is filled in by T-06.
"""

from __future__ import annotations

from .schema import BriefingError, load_briefing, validate_briefing


def run(briefing_path: str) -> str:
    """Execute a harness run from a briefing JSON file.

    Not yet implemented — wired in T-06. Returns the path to the written
    artifact when complete.
    """
    raise NotImplementedError(
        "llm_harness.run sera implementado em T-06"
    )


__all__ = [
    "BriefingError",
    "load_briefing",
    "validate_briefing",
    "run",
]
