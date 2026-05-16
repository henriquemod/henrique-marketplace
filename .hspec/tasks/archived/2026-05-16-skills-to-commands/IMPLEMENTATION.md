# IMPLEMENTATION — Collapse hspec command-wrappers into their skills

Implemented 2026-05-16 across 3 waves / 7 tasks.

## Wave summary

| Wave | Tasks | Outcome |
|------|-------|---------|
| 1 | T-01, T-02, T-03, T-04, T-05 | Absorbed state-gating/orchestration logic from five hspec command-wrappers into the corresponding SKILL.md files as a new `## Pre-conditions and state transitions` section placed immediately after the YAML frontmatter. |
| 2 | T-06 | Deleted the five hspec command-wrapper files (`hspec-grill.md`, `hspec-create-plan.md`, `hspec-implement-plan.md`, `hspec-audit.md`, `hspec-new-task.md`). `hspec-archive.md` retained per decision #4. |
| 3 | T-07 | Ran smoke test; verified slash-resolution. |

## T-07 — smoke test + slash-resolution

Command: `bash plugins/engineering/scripts/tests/polir-flow-smoke.sh`

Tail of stdout:

```
PASS: transition emite hint canônico com /clear
PASS: assert em estado errado emite hint canônico com /clear

All smoke scenarios passed.
```

Exit code: 0 — polir-flow-smoke passes end-to-end with no regression after the command-wrapper deletions.

### Slash-resolution check

With the five command files removed, `/engineering:hspec-grill` (and the other four migrated phases) now resolves directly to the skill of the same name. Resolved targets:

- `/engineering:hspec-grill` → `plugins/engineering/skills/hspec-grill/SKILL.md`
- `/engineering:hspec-create-plan` → `plugins/engineering/skills/hspec-create-plan/SKILL.md`
- `/engineering:hspec-implement-plan` → `plugins/engineering/skills/hspec-implement-plan/SKILL.md`
- `/engineering:hspec-audit` → `plugins/engineering/skills/hspec-audit/SKILL.md`
- `/engineering:hspec-new-task` → `plugins/engineering/skills/hspec-new-task/SKILL.md`

`/engineering:hspec-archive` continues to resolve to its command file (intentional, decision #4).

## Notes

- No deviations from plan. No major surprises.
- Each absorb-into-skill commit and the delete commit landed atomically with the `[hspec/2026-05-16-skills-to-commands]` prefix.
