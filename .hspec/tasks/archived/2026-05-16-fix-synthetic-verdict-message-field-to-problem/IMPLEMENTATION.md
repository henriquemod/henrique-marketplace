# IMPLEMENTATION

## Summary

2 waves, 3 tasks executed. Surgical rename of verdict `issues[].message` → `issues[].problem` in the two live sources that diverged from the canonical schema enforced by `validate-verdict.sh`.

## Waves

### Wave 1 — parallel (T-01, T-02)

- **T-01** — `plugins/engineering/skills/hspec-create-plan/SKILL.md:119` — renamed `"message"` → `"problem"` in synthetic-REVISE example. Verifier: `severity: none`. Commit `e4b57ee`.
- **T-02** — `plugins/engineering/agents/plan-feasibility-judge.md:78` — renamed `"message"` → `"problem"` in output contract JSON block. Verifier: `severity: none`. Commit `fbf4dd5`.

### Wave 2 — T-03

- **T-03** — Repo-wide audit sweep. `grep -rn '"message"' plugins/engineering/` returned zero hits. Canonical files (`validate-verdict.sh`, `VERDICT-FORMAT.md`) and the three verdict fixtures confirmed untouched via `git diff HEAD~2 HEAD --stat`. No file modifications required; empty commit `d3bbcc4` for audit-trail continuity.

## Deviations

None. No decisions recorded during implementation phase.

## Commit range

`e4b57ee..d3bbcc4`
