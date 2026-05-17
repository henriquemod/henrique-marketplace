# create-plan: 2026-05-17-hspec-gemini-cli-web-research-subagent

## Plan summary

Single-plan, 8 tasks, building a transversal web-research capability for hspec: a `research-dispatch.sh` script (with backend helpers for gemini/codex and a claude-internal sentinel), a fixed JSON output schema with retry-and-Markdown-fallback, artifact persistence under `.hspec/tasks/<slug>/research/`, a shared `skills/web-research/SKILL.md` documenting the full protocol (dynamic menu via `command -v`, briefing JSON contract, decisions.json linking), and short references inserted into hspec-grill / hspec-create-plan / hspec-audit. Scripts-only — no subagent layer (decision 10).

## Task list

- T-01: Create research-dispatch.sh skeleton with CLI, briefing validation, and pt-BR stderr
- T-02: Document briefing JSON contract and fixed output schema
- T-03: Implement backend invocations: gemini, codex, and claude-sentinel
- T-04: Schema validation with one retry and Markdown fallback
- T-05: Persist artifact under .hspec/tasks/<slug>/research/ and echo path on stdout
- T-06: Test harness for research-dispatch.sh
- T-07: Author plugins/engineering/skills/web-research/SKILL.md (shared protocol)
- T-08: Reference the shared web-research skill from hspec-grill, hspec-create-plan, hspec-audit SKILL.md

## Judge verdicts

- plan-feasibility-judge: PASS (iteration 1)
- plan-alignment-judge: PASS (iteration 1)

## Artifacts written

- .hspec/tasks/2026-05-17-hspec-gemini-cli-web-research-subagent/plan.md
