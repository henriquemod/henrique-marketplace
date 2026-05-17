# IMPLEMENTATION.md — 2026-05-17-hspec-gemini-cli-web-research-subagent

## Summary

8 tasks executed across 6 dependency-ordered waves, all merged into `main` with `[hspec/<slug>]` commit prefixes. Final state: a shared web-research capability composed of:

- `plugins/engineering/scripts/research-dispatch.sh` — single-entry bash dispatcher with three backends (gemini, codex, claude-internal sentinel), strict briefing JSON validation, schema validation with one retry, graceful Markdown fallback, and persistence under `.hspec/tasks/<slug>/research/`.
- `plugins/engineering/skills/web-research/CONTRACTS.md` — contract for the briefing input + the fixed output JSON schema.
- `plugins/engineering/skills/web-research/SKILL.md` — eight-section protocol consumer skills follow (backend detection, AskUserQuestion template, briefing assembly, invocation, failure handling, result surfacing, decision-link convention).
- `plugins/engineering/scripts/tests/test_research_dispatch.sh` — bash test harness with six PATH-stubbed scenarios; host-independent.
- Cross-references appended to `hspec-grill`, `hspec-create-plan`, `hspec-audit` SKILL.md files.

Commit range: `aa21836..48386c4` (8 commits).

## Waves

| Wave | Tasks | Mode |
|------|-------|------|
| 1 | T-01, T-02 | sequential within wave; each in isolated worktree |
| 2 | T-03 | isolated worktree |
| 3 | T-04 | isolated worktree (executor deviation — see below) |
| 4 | T-05 | isolated worktree |
| 5 | T-06, T-07 | dispatched in parallel; each in isolated worktree |
| 6 | T-08 | isolated worktree |

User opted into worktree-paralleled mode. `compute-waves.sh` reported `max_wave_width = 2`; intra-wave overlap detection returned `OK` for waves 1 and 5; no submodules.

## Verifier results

All eight tasks PASSED `engineering:plan-vs-code-verifier` with `severity: "none"`. No hybrid deviations recorded as decisions; no `decisions.json` `implementation`-phase entries added.

## Cross-cutting notes and deviations

- **Path-safety contract drift.** Several executors initially routed Edit/Write to the main repo path instead of the worktree (T-05, T-07, T-08), detected via `git status` in the worktree, and corrected by replicating into the worktree and reverting on main. Net: no extraneous main-repo commits. The contract at `~/.claude/get-shit-done/references/worktree-path-safety.md` covers cwd-drift; executors who hit this corrected themselves. T-04's executor went one step further and committed directly on `main` instead of its worktree branch (commit `2bdacf8`); the cherry-pick step was therefore a no-op on a clean tree, and the verifier confirmed `severity: "none"`. Worth surfacing in the audit for hardening guidance.
- **Body-file inclusion in commits.** Starting with T-03, executors included `.hspec/tasks/<slug>/.commit-bodies/T-XX.md` in the task commit (orchestrator-authored file present in worktree at commit time). This matches the pre-existing pattern in the repo (`grill.md`, `plan.md` body conventions) and is acceptable. Orchestrator removed the untracked copy from main before cherry-pick to avoid "would overwrite untracked" conflicts.
- **Worktree cleanup required manual unlock.** `cleanup_worktree_silent` swallowed failures from `git worktree remove` on locked worktrees; orchestrator unlocked + removed explicitly after each wave.
- **Capability gate.** Initial `detect_worktree_runtime_capability` failed (no `CLAUDE_CODE_AGENT_RUNTIME` env var, no `.claude/agent-runtime` marker). User chose to create the marker and proceed; recorded here for traceability.
- **Pre-implementation state hygiene.** `state.json` had an uncommitted `planning→planned` transition from the prior `hspec-create-plan` run; orchestrator committed it (`03e860e`) before transitioning to `implementing`.

## decisions.json

No new `implementation`-phase entries. All implementation-phase choices traced back to existing decisions captured in grill/plan phases (decisions 1-11 per FINDINGS.md). The two implementer-level shape choices made during execution were:

- T-03 layout: single dispatcher with internal functions vs separate `research-gemini.sh`/`research-codex.sh`. Justification recorded in T-03's plan-notes (shared scaffolding dominates; testability preserved by sourcing the dispatcher in T-06).
- T-04 retry mechanism: append the reinforcement instruction to the briefing's `.context` rather than mutating `invoke_*` signatures. Documented inline in research-dispatch.sh and surfaced in the T-04 executor report.

## Final state

- `git log` contains 8 task commits prefixed `feat|test(<slug>): ...`.
- `state.json`: status transitions to `implemented` via `hspec-state.sh transition --to implemented` (next step in this skill).
- Next step: `/engineering:hspec-audit`.
