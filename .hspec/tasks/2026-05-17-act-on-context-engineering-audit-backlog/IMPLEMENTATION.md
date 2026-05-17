# IMPLEMENTATION — Phase 01 (B-02 dead-weight delete)

> Scope of this implementation: Phase 01 only. Phases 02–06 remain `pending`
> per `ROADMAP.md` and will be implemented in subsequent invocations of
> `/engineering:hspec-implement-plan`.

## Lane

Sequential-on-main (no worktrees). Downgrade decision recorded at the start
of execution because `worktree-helpers.sh detect_intra_wave_overlap` has a
jq bug that silently misses overlapping `files_to_touch` when the JSON's
`tasks` field is shaped as an array (which is what `extract-plan.sh`
emits). Specifically T-09 and T-15 both target
`hspec-ui-research/SKILL.md` and would conflict on parallel merge-back.
The bug itself is out-of-scope for B-02 (dead-weight delete).

## Waves executed

A single linear sequence T-01 → T-20. No intra-wave parallelism because of
the lane downgrade. Dependency ordering (T-03→T-02, T-19→T-13, T-20→T-12 +
T-19) is satisfied by the natural T-NN order.

## Per-task outcome

| Task  | Outcome              | Notes                                                                                                         |
|-------|----------------------|---------------------------------------------------------------------------------------------------------------|
| T-01  | DONE                 | F-DW-01: removed architectural-ambiguity TODO from `hspec-audit/SKILL.md`.                                    |
| T-02  | DONE                 | F-DW-02: removed Bootstrap caveat from `hspec-implement-plan/SKILL.md`.                                       |
| T-03  | DONE                 | F-DW-03: removed reversal-of-D6 callout in `hspec-implement-plan/SKILL.md`.                                   |
| T-04  | DONE                 | F-DW-04: removed state-oracle defensive section in `hspec-new-task/SKILL.md`.                                 |
| T-05  | DONE                 | F-DW-05: extracted Recovery to `hspec-nuke/RECOVERY.md` (lazy-loaded post-destruction).                       |
| T-06  | DONE                 | F-DW-06: extracted Failure semantics to `hspec-open-ticket/FAILURE-RECOVERY.md`.                              |
| T-07  | DONE                 | F-DW-07: trimmed trigger-phrase bloat in `hspec-pr-comments-review` frontmatter description (154 chars).      |
| T-08  | DONE                 | F-DW-08: removed restated jira-non-blocking hard rule 8 in `hspec-ship/SKILL.md`.                             |
| T-09  | DONE                 | F-DW-09: removed manual-invocation tolerance disclaimer in `hspec-ui-research/SKILL.md`.                      |
| T-10  | DONE                 | F-DW-10: extracted state-write failure to `hspec-update-ticket/FAILURE-RECOVERY.md`.                          |
| T-11  | DONE                 | F-DW-11: removed no-cascade gloss in `web-research/SKILL.md`.                                                 |
| T-12  | DONE                 | F-DW-12: purged five legacy worktree stages + permissive branch in `hspec-state.sh`.                          |
| T-13  | DONE (false-positive)| F-DW-13: `pr-review` stage is live (consumed by `hspec-pr-comments-review`). Recorded in `FALSE-POSITIVES.md`.|
| T-14  | DONE                 | F-DW-14: deleted `_emit_stub`, `vault_adr_path`, and dated docstring from `grill_vault.py`.                   |
| T-15  | DONE                 | F-DW-15: dropped broken `--background` flag from dispatcher call in `hspec-ui-research/SKILL.md`.             |
| T-16  | DONE (false-positive)| F-DW-16: `--strict` is exercised by `test_research_dispatch.sh` + `research-dispatch-smoke.sh`. Recorded.     |
| T-17  | DONE (false-positive)| F-DW-17: `--validate-only` has 3 consumers (`plan-builder.md`, `hspec-create-plan/SKILL.md`, test). Recorded. |
| T-18  | DONE                 | F-DW-18: relocated T-07 sandbox/workdir comment to archived task notes.                                       |
| T-19  | DONE                 | F-XS-07 dead-stage closure noted in `PHASE-NOTES.md`; remainder deferred to B-01.                             |
| T-20  | DONE                 | F-XS-08 legacy-stages closure noted; schema column deferred to B-01.                                          |

## Deviations

Three findings (F-DW-13, F-DW-16, F-DW-17) flipped from "delete code" to
"record false positive" at execution time. Each task spec explicitly
anticipated this branch via a CONFIRM-BEFORE-DELETING clause, so the
deviation is contract-internal, not a violation of the plan. All three are
documented in
`.hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/01-b02-dead-weight-delete/FALSE-POSITIVES.md`.

No `decisions.json` entries were added during execution because each
deviation was already anticipated by the plan; no new decision had to be
locked.

## Cross-phase coordination

- F-DW-12 / T-12 deletes the legacy worktree stage chain; the documentation
  in `hspec-implement-plan/SKILL.md` that still references those stages
  remains as a known temporary contradiction — owned by F-XS-01 in phase
  B-01 per `ROADMAP.md` ordering (D1: B-02 → B-01).
- F-XS-07 (additive type whitelist) and F-XS-08 (`post_transition_commit_required`
  column) are deferred to B-01 per `PHASE-NOTES.md`.

## Commit range

`7083047..651978e` (20 task commits, all under
`/engineering:hspec-implement-plan` stage). Preceded by `09442f2`
(state-transition commit) and followed by the terminal close commit
written by this skill's Step 3.

## Next step

`/engineering:hspec-audit` may now be invoked. Phase 01 is closed; phases
02–06 remain `pending` for future invocations.
