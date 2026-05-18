"""Gated live test against the DeepSeek provider.

This is a gated live test that hits the real DeepSeek API.
Recorded cassette deferred to a future task — for now the test is
skipped unless ``DEEPSEEK_API_KEY`` is set in the environment.

How to enable::

    DEEPSEEK_API_KEY=... pytest -k integration_deepseek

The test loads ``fixtures/briefing_smoke.json``, rewrites ``output_path``
and ``tools.allowlist_root`` into a pytest ``tmp_path`` sandbox, writes
the briefing to disk, chdir's into the sandbox so the harness can
resolve a fake ``.hspec/state.json``, then invokes ``llm_harness.run``
and asserts the artifact + ``RunDir`` layout
(``trajectory.jsonl``/``telemetry.jsonl``/``live.txt``).
"""

from __future__ import annotations

import json
import os
from pathlib import Path

import pytest


_FIXTURE = Path(__file__).parent / "fixtures" / "briefing_smoke.json"


@pytest.mark.skipif(
    not os.environ.get("DEEPSEEK_API_KEY"),
    reason="live test; requires DEEPSEEK_API_KEY",
)
def test_integration_deepseek_smoke(tmp_path, monkeypatch):
    # Load fixture and rewrite tmp-sensitive paths.
    briefing = json.loads(_FIXTURE.read_text(encoding="utf-8"))
    output_path = tmp_path / "harness-smoke-output.md"
    briefing["output_path"] = str(output_path)
    briefing.setdefault("tools", {})["allowlist_root"] = str(tmp_path)

    briefing_path = tmp_path / "briefing.json"
    briefing_path.write_text(json.dumps(briefing), encoding="utf-8")

    # Harness reads `.hspec/state.json` relative to cwd to derive task_slug.
    hspec_dir = tmp_path / ".hspec"
    hspec_dir.mkdir()
    (hspec_dir / "state.json").write_text(
        json.dumps({"active_task": "integration-smoke"}), encoding="utf-8"
    )
    monkeypatch.chdir(tmp_path)

    from llm_harness import run

    path = run(str(briefing_path))

    artifact = Path(path)
    assert artifact.exists(), f"artifact missing: {artifact}"
    text = artifact.read_text(encoding="utf-8")
    assert "pong" in text.lower(), f"expected 'pong' in artifact, got: {text!r}"

    # RunDir layout: .hspec/tasks/<slug>/runs/<UTC>-smoke/
    runs_root = tmp_path / ".hspec" / "tasks" / "integration-smoke" / "runs"
    smoke_dirs = sorted(runs_root.glob("*-smoke"))
    assert smoke_dirs, f"no -smoke run dir under {runs_root}"
    run_dir = smoke_dirs[-1]
    assert (run_dir / "trajectory.jsonl").exists()
    assert (run_dir / "telemetry.jsonl").exists()
    assert (run_dir / "live.txt").exists()
