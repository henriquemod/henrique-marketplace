# IMPLEMENTATION — melhorar-commits-hspec-conventional-commits

**Mode:** multi-phase (2 phases)
**Total tasks:** 14 (phase 01: 6, phase 02: 8)
**Total waves:** 6 (3 per phase)
**Commit range:** `87c50cc..c498c97` (14 task commits + 1 planning-bundle commit `68a8dbf`)

## Phase 01 — Evolve commit-task.sh + helpers + tests

| Wave | Tasks | Commits |
|------|-------|---------|
| 1 | T-01, T-03 | `87c50cc`, `0bddea2` |
| 2 | T-02, T-05, T-06 | `bee5682`, `56397ad`, `b9610e2` |
| 3 | T-04 | `f0ab011` |

Outputs:
- `plugins/engineering/scripts/lib/hspec_commit.sh` (new pure helper library)
- `plugins/engineering/scripts/commit-task.sh` (rewrote with structured `--stage`/`--type`/`--subject`/`--body-file`/`--plan-task`/`--no-task` flags, Conventional Commits validation, `Spec-*` trailers, pedagogical pt-BR errors, post-commit clean-tree check; legacy `-m`/`-F` preserved with DEPRECATED warning)
- `plugins/engineering/scripts/assert-clean-tree.sh` (new helper, exit 7 outside repo / exit 30 dirty / exit 0 clean)
- `plugins/engineering/scripts/tests/test_commit_task.sh` (extended with cases 9–17 covering structured mode; legacy cases 1–8 preserved)
- `plugins/engineering/scripts/tests/test_assert_clean_tree.sh` (new, 4 cases)
- `plugins/engineering/scripts/tests/test_hspec_commit_lib.sh` (new, 28/28 ok)

## Phase 02 — Wire hspec skills to commit-task.sh + assert-clean-tree.sh

| Wave | Tasks | Commits |
|------|-------|---------|
| 1 | T-01..T-06 (6 skill wirings) | `530cdf0`, `f1e026b`, `08abb7a`, `d7e2145`, `423f41f`, `03e7c27` |
| 2 | T-07 (walkthrough doc) | `ce81cc4` |
| 3 | T-08 (out-of-scope audit) | `c498c97` |

Outputs:
- Updated `SKILL.md` for: `hspec-new-task`, `hspec-grill`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit`, `hspec-update-ticket` — each now ends with `commit-task.sh --stage=<stage>` + `assert-clean-tree.sh`, body templates per stage, Hard rules forbidding direct `git commit`.
- `hspec-implement-plan/SKILL.md`: per-task commit with type from `feat|fix|refactor|test|perf` (NO fallback); wave summary folded into LAST per-task commit body (NO separate wave-summary commit, per decision #2).
- `hspec-audit/SKILL.md`: two-commit sequence (audit then archive) with `SLUG` captured into shell variable before archive mv. Notes section flags known architectural ambiguity: phase 01 `commit-task.sh` does not currently accept `--slug=`, so step B.5 of the archive sequence requires a follow-up flag addition. Per decision #5, the skill escalates rather than falling back to `git commit`.
- `plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md`: end-to-end manual walkthrough with mechanical reviewer assertions; out-of-scope audit notes that `hspec-nuke`, `hspec-ship`, and `hspec-open-ticket` either self-commit or do not mutate the source tree, with a flagged adjacent gap (nuke/open-ticket still use legacy `[hspec/<slug>]` subjects rather than Conventional Commits — recommended follow-up task, not silent scope widening).

## Deviations recorded

- **Decision #12 (added during implementation):** assert-clean-tree.sh exit-7 message was patched to include both "repositório git" and "git work tree" so it satisfies both T-03's pt-BR requirement and T-05's specific `repositorio|repositório` assertion. Minor wording-only deviation.
- **Verifier false positive on T-01 (phase 01):** the plan-vs-code-verifier returned "major" because the file was uncommitted at verification time — but the orchestrator contract explicitly forbids executors from committing. Overridden and proceeded to commit; no actual code/content deviation.
- **Edit on T-04 (phase 02) post-executor:** rephrased one anti-pattern sentence to avoid the negative grep `commit-task.sh.*--type=chore.*wave` tripping on prose that warned against the very pattern. Meaning preserved.

## Known follow-ups (flagged, not implemented)

1. **`commit-task.sh --slug=<value>` flag** — required by `hspec-audit` step B.5 (post-archive commit). Phase 01 contract did not ship it; the skill documents the gap and escalates rather than falling back to `git commit`.
2. **Legacy commit subjects in `hspec-nuke` and `hspec-open-ticket`** — these self-commit using `[hspec/<slug>] <verb>` subjects that bypass the Conventional Commits standard introduced by this task. Documented as a scope gap in `INTEGRATION-WALKTHROUGH.md`.

## Next step

`/engineering:hspec-audit`
