# ROADMAP — 2026-05-16-hspec-jira-ticket-stages

Multi-phase plan integrating Jira lifecycle into hspec.

## Phases

| #  | Phase                                  | Status   | Depends on |
|----|----------------------------------------|----------|------------|
| 01 | jira-foundation-and-intake             | pending  | —          |
| 02 | hspec-open-ticket-and-nuke             | pending  | 01         |
| 03 | hspec-update-ticket-and-ship-hook      | pending  | 01         |

Phases 02 and 03 are independent of each other and may be planned/implemented in parallel after 01 lands.

## Phase summaries

### 01-jira-foundation-and-intake
Land `jira_common.py` + low-level Python scripts (`jira-get-issue`, `jira-list-transitions`, `jira-create-issue`, `jira-add-comment`, `jira-transition`) with the JSON-compact stdout / stderr-enum contract from D10, env-var auth from D3, and extend `hspec-new-task` with `--ticket` flag, 3-option AskUserQuestion fallback (D8), regex + optional remote validation, and the orthogonal `jira` block in task `state.json` (`ticket`, `summary`, `origin`). Folder naming `<TICKET>-<slug>` when ticket provided at new-task time (D4 cenário A).

### 02-hspec-open-ticket-and-nuke
Ship `/engineering:hspec-open-ticket` (4-section TASK.md-derived template per D5, `--project` flag, draft+AskUserQuestion confirm, POST, persist `jira.ticket`/`jira.origin=created-by-open-ticket`, folder rename via `git mv` for D4 cenário B, dedicated commit) and `/engineering:hspec-nuke` (D7 — `git rm -rf` + state reset + commit, AskUserQuestion guard with Cancel-as-default, status allowlist `{initialized, grilling, grilled, planned}`). Inject conditional suggestion line at the end of `hspec-grill` output (D9) when `jira.origin == null` and user opted "criar depois" at new-task.

### 03-hspec-update-ticket-and-ship-hook
Ship `/engineering:hspec-update-ticket` (D6 — 4-section DEBRIEFING.md-derived comment translating files→capabilities, append-only `state.jira.updates[]` audit log with AskUserQuestion-before-draft cancel-default re-run guard, sha-unchanged warning, LLM-inferred Jira transition cached in `state.jira.transitions_resolved`, `--no-transition` flag, idempotent transition no-op when destination already matches). Inject conditional suggestion line at the end of `hspec-ship` output (D9) when `jira.ticket != null`.
