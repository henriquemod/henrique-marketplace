---
roadmap_id: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co
task_slug: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co
mode: multi-phase
generated: 2026-05-17
---

# ROADMAP — UI research gate + research gate retrofit

## Phases

| #  | Name                                       | Status   | Depends on |
|----|--------------------------------------------|----------|------------|
| 01 | extract-research-gate-to-sibling-skill     | pending  | —          |
| 02 | build-hspec-ui-research-skill              | pending  | —          |
| 03 | wire-gatekeeper-and-grill-heuristics       | pending  | 01, 02     |

## Rationale

Three independently shippable slices (per decisions D1, D9, D10):

- **Phase 01** extracts the inline Step 1.5 research gate from `hspec-create-plan` into a standalone `/engineering:hspec-research` skill. State schema (`state.json.research`) consolidated. Preserves current behaviour end-to-end.
- **Phase 02** builds the greenfield `/engineering:hspec-ui-research` skill — Codex background dispatch + visual companion (ported brainstorming subset + scripts) + stamp-file sync + `UI-RESEARCH.md` synthesis artifact.
- **Phase 03** composes both via shared `check-gates.sh`, adds `state.json.ui` schema, plugs grill synthesis-check heuristic, wires `hspec-create-plan` blocking with `--skip-ui-phase` / `--skip-research` flags and handles state migration for existing tasks.

Phases 01 and 02 are independent and can be reviewed separately; phase 03 cannot start until both sibling skills exist.
