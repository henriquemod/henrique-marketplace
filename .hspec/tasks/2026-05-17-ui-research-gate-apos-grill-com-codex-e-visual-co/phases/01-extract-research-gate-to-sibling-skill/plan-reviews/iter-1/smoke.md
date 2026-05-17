# Phase 01 — Smoke verification

Static smoke-test of the extracted `/engineering:hspec-research` skill against the contract previously inline as Step 1.5 of `hspec-create-plan/SKILL.md`. Run after T-03 landed on main; checks read `plugins/engineering/skills/hspec-research/SKILL.md` directly.

| # | Check | Result | Notes |
|---|-------|--------|-------|
| 1 | Pre-condition asserts `grilled`; no `hspec-state.sh transition` invocation in any code path | PASS | One match for `assert --expect grilled` (line 22). One match for `hspec-state.sh transition` is in prose stating the skill does NOT invoke it (D11 hard-rule). No actual invocation. |
| 2 | Briefing references new prompt home `plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md` | PASS | One match, in the briefing-assembly section. |
| 3 | D3 6-field flat `state.json.research` block; no `required` boolean | PASS | All six fields present (`status`, `ran_at`, `backend`, `model`, `reasoning_effort`, `skipped_reason`). Zero matches for `required:` — phase 03 will introduce it. |
| 4 | Codex dispatch invocation `research-dispatch.sh codex` present | PASS | Static check; no Codex network call exercised in this sandbox. End-to-end Codex run is deferred (would be SKIP-with-reason `codex-unavailable-in-sandbox` if attempted; the failure handler 3-option path is documented and would surface AskUserQuestion). |
| 5 | RESEARCH.md output contract: 4 fixed sections + provenance tags | PASS | All four section names appear once; all three provenance tags (`VERIFIED`, `CITED`, `ASSUMED`) appear once each. |
| 6 | Failure handler with 3 options, Abortar default-safe | PASS | `Reexecutar`, `Seguir sem research`, `Abortar` all present; `Abortar` flagged as default-safe in the failure-handling section. |

## D11 cross-check (task status preserved)

The extracted skill contains no `hspec-state.sh transition` invocation (check 1). Therefore, by static inspection, running `/engineering:hspec-research` cannot change task status. Task status remains `grilled` end-to-end.

## Outcome

All deterministic checks PASS. Codex network-dependent end-to-end run was not exercised in this static pass; if a live run is desired the failure-handler 3-option AskUserQuestion path is the documented degradation route. Phase 02 and phase 03 may proceed to consume `/engineering:hspec-research` as the canonical research-gate skill.
