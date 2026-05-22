"""Run directory, trajectory writer, and live stream helpers.

This module is stdlib-only. It must not import provider SDKs (e.g. openai).

Live stream fallback
--------------------
`LiveStream` always appends prefixed lines (`[<kind>] <text>`) to the run
directory's ``live.txt`` and, when ``stderr_enabled`` is true (default),
mirrors them to ``sys.stderr``. Stdout is never touched, so callers that
emit machine-readable output on stdout remain safe. If stderr is closed or
unavailable, the file write still succeeds and the stderr error is
swallowed to keep the harness running.
"""

from __future__ import annotations

import json
import sys
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


_LIVE_KINDS = frozenset({"reasoning", "content", "tool_call", "tool_result"})
_EVENT_TYPES = frozenset(
    {"response", "thought", "reasoning", "tool_call", "observation", "state"}
)


def _utc_timestamp() -> str:
    """Return a UTC timestamp formatted as ``YYYYMMDDTHHMMSSZ``."""
    return datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")


@dataclass
class RunDir:
    """Filesystem layout for a single harness run."""

    path: Path
    trajectory_path: Path
    telemetry_path: Path
    live_path: Path

    @classmethod
    def create(
        cls, task_slug: str, purpose: str, base: str = ".hspec"
    ) -> "RunDir":
        """Create and return the run directory for ``task_slug``/``purpose``.

        Layout: ``<base>/tasks/<task_slug>/runs/<UTC>-<purpose>/``.
        """
        timestamp = _utc_timestamp()
        path = Path(base) / "tasks" / task_slug / "runs" / f"{timestamp}-{purpose}"
        path.mkdir(parents=True, exist_ok=True)
        return cls(
            path=path,
            trajectory_path=path / "trajectory.jsonl",
            telemetry_path=path / "telemetry.jsonl",
            live_path=path / "live.txt",
        )


class TrajectoryWriter:
    """Append-only JSONL writer for harness trajectory events."""

    def __init__(self, run_dir: RunDir) -> None:
        self._path = run_dir.trajectory_path
        self._path.parent.mkdir(parents=True, exist_ok=True)

    def write_event(self, event: dict[str, Any]) -> None:
        """Append a single trajectory event as one JSON line.

        Event ``type`` is expected to be one of: ``response``, ``thought``,
        ``reasoning``, ``tool_call``, ``observation``, ``state``.
        """
        if not isinstance(event, dict):
            raise TypeError("event must be a dict")
        etype = event.get("type")
        if etype is not None and etype not in _EVENT_TYPES:
            raise ValueError(f"unknown trajectory event type: {etype!r}")
        line = json.dumps(event, ensure_ascii=False, separators=(",", ":"))
        with self._path.open("a", encoding="utf-8") as fh:
            fh.write(line)
            fh.write("\n")


class LiveStream:
    """Mirror live harness output to ``live.txt`` and optionally stderr.

    Stdout is never written to. See module docstring for fallback behavior.
    """

    def __init__(self, run_dir: RunDir, stderr_enabled: bool = True) -> None:
        self._path = run_dir.live_path
        self._stderr_enabled = stderr_enabled
        self._path.parent.mkdir(parents=True, exist_ok=True)

    def emit(self, kind: str, text: str) -> None:
        """Emit ``text`` tagged by ``kind`` to live.txt (always) and stderr."""
        if kind not in _LIVE_KINDS:
            raise ValueError(
                f"kind must be one of {sorted(_LIVE_KINDS)}, got {kind!r}"
            )
        line = f"[{kind}] {text}"
        if not line.endswith("\n"):
            line_out = line + "\n"
        else:
            line_out = line
        with self._path.open("a", encoding="utf-8") as fh:
            fh.write(line_out)
        if self._stderr_enabled:
            try:
                sys.stderr.write(line_out)
                sys.stderr.flush()
            except (OSError, ValueError):
                # stderr may be closed; file write already succeeded.
                pass


__all__ = ["RunDir", "TrajectoryWriter", "LiveStream"]
