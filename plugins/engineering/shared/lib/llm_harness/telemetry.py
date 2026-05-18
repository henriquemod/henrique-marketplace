"""Per-call LLM telemetry writer (stdlib-only, provider-agnostic)."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from .trajectory import RunDir


_REQUIRED_KEYS = (
    "ts",
    "model",
    "latency_ms",
    "tokens_in",
    "tokens_out",
    "retries",
    "error",
)


class TelemetryWriter:
    """Append-only JSONL writer for per-call LLM telemetry."""

    def __init__(self, run_dir: RunDir) -> None:
        self._path: Path = run_dir.telemetry_path
        self._path.parent.mkdir(parents=True, exist_ok=True)

    def record(self, call: dict[str, Any]) -> None:
        """Append a telemetry record as one JSON line.

        ``call`` must include keys: ``ts``, ``model``, ``latency_ms``,
        ``tokens_in``, ``tokens_out``, ``retries``, ``error``. ``error`` is
        ``None`` on success.
        """
        if not isinstance(call, dict):
            raise TypeError("call must be a dict")
        missing = [k for k in _REQUIRED_KEYS if k not in call]
        if missing:
            raise ValueError(
                f"telemetry record missing required keys: {missing}"
            )
        line = json.dumps(call, ensure_ascii=False, separators=(",", ":"))
        with self._path.open("a", encoding="utf-8") as fh:
            fh.write(line)
            fh.write("\n")


__all__ = ["TelemetryWriter"]
