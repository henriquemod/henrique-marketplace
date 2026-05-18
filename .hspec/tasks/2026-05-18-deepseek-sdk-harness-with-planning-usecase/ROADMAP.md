---
task_slug: 2026-05-18-deepseek-sdk-harness-with-planning-usecase
mode: multi-phase
generated: 2026-05-18
---

# ROADMAP: llm_harness + DeepSeek/Codex planning pipeline

## Phases

| # | Slug | Status | Depends on | Goal |
|---|------|--------|------------|------|
| 01 | `01-llm-harness-library-and-cli` | pending | — | Ship the provider-agnostic `llm_harness` Python library (`providers`, `loop`, `reasoning`, `tools/fs`, `trajectory`, `telemetry`, `schema`) plus the thin `hspec harness run` CLI implementing the artifact-first output contract and 3-channel streaming, verified end-to-end against DeepSeek-v4-pro. |
| 02 | `02-create-plan-deepseek-codex-pipeline` | pending | 01 | Integrate the harness into `hspec-create-plan` via an AskUserQuestion offering `Claude + gsd-planner` (legacy) or `DeepSeek-v4-pro + Codex review` (harness), including the 3-iteration PASS/REVISE/BLOCK revision loop driven by `hspec research dispatch codex`. |

## Rationale

Two clear signals justify multi-phase. (1) **Breadth.** ~10+ files across two separable concerns: the `llm_harness` Python library with seven submodules + CLI wrapper, and the `hspec-create-plan` skill integration with a 3-iteration revision loop. (2) **Explicit sequencing.** Decisions #7/#8/#9 require the harness library and CLI contract to exist and be exercisable before the planning skill can wire AskUserQuestion, run the DeepSeek→Codex pipeline, and orchestrate the revision loop; phase 02 has no meaning without phase 01.

Each phase is independently verifiable: phase 01 ships a callable `hspec harness run <provider> <briefing.json>` producing `PLAN.md` + `trajectory.jsonl` + `telemetry.jsonl` + `live.txt` for a hand-crafted briefing against DeepSeek; phase 02 ships the skill change consuming that CLI plus the existing Codex dispatcher.

## Inter-phase contract

Phase 01 freezes the briefing JSON schema (`schema.py`), the CLI exit-code surface, and the run-directory layout. Phase 02 consumes those contracts verbatim — it does NOT renegotiate them.
