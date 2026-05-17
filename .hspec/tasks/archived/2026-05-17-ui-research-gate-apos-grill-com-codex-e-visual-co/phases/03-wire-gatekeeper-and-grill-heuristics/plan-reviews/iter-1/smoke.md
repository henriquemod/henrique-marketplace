# Phase 03 — Wiring smoke verification

| # | Check | Result |
|---|-------|--------|
| 1 | `check-gates.sh` emits gates `["ui","research"]` in order | PASS |
| 2 | `--skip ui --skip research` → `any_blocking == false` | PASS |
| 3 | `ui.skill_to_invoke == "/engineering:hspec-ui-research"` | PASS |
| 4 | `research.artifact_path` ends with `/RESEARCH.md` | PASS |
| 5 | `hspec-create-plan/SKILL.md` ordering: `assert grilled,planning` (l.13) < `Lazy schema migration` (l.107) < `check-gates.sh` (l.130) < `## Step 2` (l.151) | PASS |
| 6 | `hspec-grill/SKILL.md` ordering: `## Synthesis-check` (l.199) < `## When to conclude` (l.248) < `Concluir sessão` (l.254) | PASS |

All six checks PASS. Phase 03 wiring is internally consistent: `check-gates.sh` reads `state.json.{ui,research}.required`, the grill synthesis-check writes them, and `hspec-create-plan` consumes them as a pure gatekeeper.
