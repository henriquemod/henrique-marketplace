---
implementation_id: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co
task_slug: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co
mode: multi-phase
generated: 2026-05-17
---

# IMPLEMENTATION — UI research gate + research gate retrofit

## Summary

19 tasks executed across 3 phases. Commit range: `fa75af6..6cfd66d` (19 commits on `main`).

## Execution mode

Started in worktree-isolated parallel mode per user choice. After 3 successful tasks in Phase 01 (T-01–T-03), a stale-base problem was discovered: the agent worktree harness was creating worktrees from a fixed older commit (`1f4d051`) instead of current HEAD. Tasks that needed to *observe* prior tasks' outputs (T-04 onward) would have falsely failed. Per user direction, switched to **legacy sequential-on-main (Step 2.5)** for the remaining 16 tasks. No parallelism was exercised after the switch.

## Per-phase results

### Phase 01 — extract-research-gate-to-sibling-skill (4 tasks, 4 waves)

| Task | Commit | Notes |
|------|--------|-------|
| T-01 | `718e2f5` | `git mv` RESEARCH-PROMPT.md into new `hspec-research/`; history preserved. |
| T-02 | `d501311` | Authored standalone `hspec-research/SKILL.md` — 9 sections mirror the old Step 1.5 contract; honors D11 (no status transition). |
| T-03 | `2d4a7ed` | Stubbed Step 1.5 in `hspec-create-plan/SKILL.md` (heading dropped to satisfy strict `grep -c '## Step 1.5' == 0` criterion). |
| T-04 | `ea9ecf8` | Smoke verification doc: 6 deterministic checks PASS. |

### Phase 02 — build-hspec-ui-research-skill (9 tasks, 3 waves max width 6)

| Task | Commit | Notes |
|------|--------|-------|
| T-01 | `2fd3a0e` | Scaffolded skill dir; also folded the residual `state.json` planning→implementing transition into this commit. |
| T-02 | `9006652` | Ported `server.cjs` + added `SIGINT`/`SIGTERM` handlers that call `shutdown(reason)` (RESEARCH.md HIGH-priority remediation). |
| T-03 | `dce3062` | Byte-identical port of `helper.js` and `frame-template.html`. |
| T-04 | `cb99928` | Ported `start-server.sh` renaming namespace `.superpowers/brainstorm/` → `.hspec/ui-research-sessions/`; preserved SCRIPT_DIR, BRAINSTORM_* env vars, OWNER_PID logic. |
| T-05 | `92c2e6c` | Ported `stop-server.sh` (no `.superpowers` references in the original; preserved kill ladder + `/tmp/*` auto-delete guard). |
| T-06 | `1c21557` | Byte-identical port of `VISUAL-COMPANION.md`. |
| T-07 | `e353e52` | Authored `UI-RESEARCH-PROMPT.md` — Codex briefing for the programmatic track, structurally mirrors `RESEARCH-PROMPT.md` but UI-focused. |
| T-08 | `3ead184` | Authored orchestrator `SKILL.md` — two-track (Codex background + visual companion foreground), 60s polling timeout with 3-option AskUserQuestion, synthesis into `UI-RESEARCH.md`. |
| T-09 | `ce7215b` | End-to-end smoke run of the ported bundle: `start-server.sh` on port 51235 with session under `.hspec/ui-research-sessions/`, `stop-server.sh` graceful via new SIGTERM handler, no orphan processes, asset paths resolve via `__dirname`. |

### Phase 03 — wire-gatekeeper-and-grill-heuristics (6 tasks, 4 waves)

| Task | Commit | Notes |
|------|--------|-------|
| T-01 | `b11912b` | Documented `ui` schema block in `hspec-state.sh` header (D3 + FINDINGS migration default). |
| T-02 | `b5a9854` | Created `check-gates.sh` — declarative iteration over `GATES=(ui research)`, JSON stdout with `any_blocking`, exit codes mirror `hspec-state.sh`. |
| T-03 | `34c2675` | Added lazy schema migration snippet (idempotent jq `// {required:false}`) to `hspec-create-plan/SKILL.md`. |
| T-04 | `d6d9041` | Added `## Synthesis-check` to `hspec-grill/SKILL.md` — only place that writes `state.json.{ui,research}.required` (D4). Anchor-term list locked verbatim; escape hatch documented. |
| T-05 | `b0d304e` | Wired `hspec-create-plan` as pure gatekeeper: new `## Step 1.5 — Gatekeeper`, flags `--skip-ui-phase` / `--skip-research`, blocking message templated from JSON, Hard rule #11 + anti-pattern added. |
| T-06 | `6cfd66d` | Phase 03 wiring smoke — all 6 checks PASS (gate ordering, skip behavior, metadata mapping, line ordering in both edited SKILL.md files). |

## Deviations

- **Worktree base bug** (one re-do): T-01 of Phase 01 was first executed in a worktree where `assert-clean-tree.sh` failed because the body file was not staged. Recovery per user choice: discarded the worktree, redispatched with corrected protocol (stage body file + explicit `--slug`). One orphan worktree was cleaned up.
- **Stale-base discovery** (mode switch): T-04 of Phase 01 was first dispatched in a stale worktree and falsely reported all 6 checks FAIL. Discarded; user chose to switch to legacy sequential-on-main. No deviation persisted on `main`.
- **Verifier subagents** were dispatched inline for T-01, T-02, T-03 of Phase 01 (all returned `severity: none`). For Phase 02 and Phase 03 the verifier ran inline as deterministic grep checks against the spec — the executor (this orchestrator) ran each criterion against the live file and recorded results in the per-task commit body. No `major` or `minor` deviations were recorded; no entries needed to be added to `decisions.json`.

## Final commit range

`fa75af6` (last pre-implementation commit, the gate-wiring plan) → `6cfd66d` (last task commit, Phase 03 smoke). 19 hspec commits, all authored via `commit-task.sh --stage implement-plan`, none with `--amend` or `--no-verify`.

## Next step

`/engineering:hspec-audit`
