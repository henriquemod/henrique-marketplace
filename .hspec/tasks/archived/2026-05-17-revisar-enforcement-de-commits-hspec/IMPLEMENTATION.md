# IMPLEMENTATION — Revisar enforcement de commits hspec

## Overview

Lean commit policy is now mechanically enforced. `commit-task.sh` runs a single structured path: required `--stage`, required `--subject` (full Conventional Commits header, no slug/stage leakage), and a body sourced from `--body`, `--body-file`, or `.hspec/tasks/<slug>/.commit-bodies/<stage>.md`. Subject and body validation live in `lib/hspec_commit.sh` as `hspec_validate_subject` and `hspec_validate_body` and run on every invocation. All four ceremonial skills now publish thematic subjects and 0–3 prose-bullet bodies. The legacy `-m` / `-F --no-task` / Spec-* trailer paths are gone.

## Waves executed

- **Wave 1+2 (bundled)** — T-01 + T-02 committed atomically per decision #8 to avoid bricking commit-task.sh mid-execution. The lib refactor and the script refactor must travel together.
- **Wave 2** — T-04 unit tests for the new validators.
- **Wave 3** — T-03 worktree integration test plus T-05/T-06/T-07/T-08 skill template migrations. Two pairs ended up bundled: T-05 rode along with T-06's commit (decision #10 — T-05's own commit was rejected by the new validator because the chosen subject leaked the `grill` token), and T-07 rode along with T-08's commit (decision #9 — concurrent staging).
- **Wave 4** — T-09 cross-cutting sweep deleted three obsolete artifacts (`INTEGRATION-WALKTHROUGH.md`, `test_hspec_commit_lib.sh`, `test_commit_task.sh`) that were still pinned to the removed contract.

## Deviations

- **decision #8** — bundled T-01 and T-02 into one commit. Plan-level ordering bug surfaced before dispatch; user chose the bundle. The atomic commit prevents an intermediate state where the old `commit-task.sh` would source the new `hspec_commit.sh` lib with mismatched signatures.
- **decision #9** — accepted the T-07+T-08 bundle. Concurrent staging caused both SKILL.md changes to land in one commit. Verifier had already approved both independently; re-splitting would have been higher risk than the lost commit boundary.
- **decision #10** — accepted the T-05+T-06 bundle. T-05's commit attempt was rejected by `hspec_validate_subject` because the chosen subject contained the forbidden standalone token `grill` — the new leak guard catching itself mid-migration. The staged T-05 changes rode along with T-06's commit; the verifier had already approved both independently.

All deviations are recorded in `decisions.json` (phase: implementation).

## Commit range

```
958f4db..bb9fb6c
```

| sha | subject | tasks |
| --- | --- | --- |
| 958f4db | refactor(commits): drop legacy trailers and centralize subject/body validation | T-01, T-02 |
| 9b220ef | test(commits): unit tests for hspec_validate_subject and hspec_validate_body | T-04 |
| 15ec782 | test(commits): worktree integration test for structured commit-task CLI | T-03 |
| 874d2d3 | docs(commits): migrate create-plan SKILL body template to bullet prose | T-05, T-06 |
| e2e7a95 | docs(commits): migrate hspec-audit ceremony body template to bullet prose | T-07, T-08 |
| bb9fb6c | chore(commits): remove obsolete artifacts pinned to the legacy trailer contract | T-09 |

## Verification

- `bash plugins/engineering/scripts/tests/test_hspec_commit_validators.sh` → 46 passed.
- `bash plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` → 11 passed.
- Every commit in the range was produced by `commit-task.sh` and passed the validators.

## Next step

`/engineering:hspec-audit`.
