# IMPLEMENTATION: Move Obsidian archive to SDK

## Mode

Sequential-on-main (legacy lane). Use-worktrees toggle is `true` globally but
the user selected sequential at Q1 because the plan's tasks touch overlapping
files across waves (notably `bin/hspec`, `cmd-archive.sh`, the audit skill
companion) and the only parallel wave is a 3-task documentation/test batch
that doesn't benefit from worktree isolation.

## Waves executed

| Wave | Tasks | Notes |
|------|-------|-------|
| 1    | T-01  | Relocate `_vault_paths.py` to `scripts/lib/vault_paths.py`. |
| 2    | T-02  | Implement `scripts/archive_impl.py` SDK entry point. |
| 3    | T-03, T-05 | (Executed sequentially per legacy lane.) Bash wrapper + hook deletion. |
| 4    | T-04  | Register `archive` namespace in `bin/hspec`. |
| 5    | T-07, T-08, T-09 | Standalone command rewrite, audit-skill rewrite, test suite rewrite. |
| 6    | T-06  | Delete `scripts/archive-task.sh`. |

All nine tasks completed and verified inline against their plan criteria.

## Deviations recorded

- **#16 — T-08 touched ARCHIVE-COMMIT.md** alongside `SKILL.md` (only the
  latter was listed in `files_to_touch`). Rationale: the raw `git mv` being
  replaced lives in the SKILL.md companion; editing only `SKILL.md` would
  leave a contradiction between the preamble (now SDK-based) and B.3 (still
  `git mv`). Classified `minor`, auto-recorded.
- **#17 — T-09 test files renamed** (`test_archive_task_happy.sh`,
  `test_archive_task_negative.sh`, `test_archive_task_collisions.sh`) and
  the orphan `test_archive_task.sh` removed. Plan note explicitly permitted
  dropping the `_hook` suffix and reviewing the legacy file for duplicate
  coverage. All eight scenarios from the plan are represented.

No `major` deviations.

## Commit range

`46bba35..cfe65ed` (9 per-task commits via `hspec commit run --stage implement-plan`).
