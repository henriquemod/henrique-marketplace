---
task_slug: 2026-05-17-act-on-context-engineering-audit-backlog
mode: multi-phase
generated: 2026-05-17
phase_count: 6
---

# ROADMAP — act on context-engineering audit backlog

This task executes the full 56-finding backlog from the archived audit
`docs/hspec/audits/2026-05-17-context-engineering.md`. Decomposition and ordering
are locked by the grill in `decisions.json` (D1, D3, D4, D8). Each phase has its
own `PLAN.md` under `phases/NN-<slug>/` with task ids restarting at `T-01`.

## Phase order

The order is dependency-driven (see `FINDINGS.md` §"Narrative thread"):

1. **B-02 first** — dead-weight delete reduces the surface before the SDK absorbs it.
2. **B-01 second** — stage routing is fixed before shared protocol docs are extracted.
3. **SDK third** — the dispatcher must exist before shared docs reference its CLI.
4. **B-03 fourth** — shared/ exists before `<required_reading>` consumes it.
5. **B-04 fifth** — frontmatter stabilizes before the B-05 trigger-diff baseline.
6. **B-05 last** — split SKILL.md files, validate three mechanical layers, delete shims.

## Phases

| # | Directory                                       | Goal (one line)                                                                 | ~Tasks | Depends on |
|---|-------------------------------------------------|---------------------------------------------------------------------------------|--------|------------|
| 1 | `phases/01-b02-dead-weight-delete/`             | Delete 18 dead flags / enums / helpers (F-DW-01..18 + F-XS-07/08).             | ~18    | —          |
| 2 | `phases/02-b01-reconcile-stage-chain/`          | Route 3 skills through `commit-task.sh`; align worktree enum drift.            | ~5     | 1          |
| 3 | `phases/03-sdk-hspec-dispatcher/`               | Build `bin/hspec` Bash dispatcher (7 namespaces, bats-core, 3 waves).          | ~15    | 2          |
| 4 | `phases/04-b03-extract-shared/`                 | Extract `shared/` reference library; consumers point at SDK surface.           | ~12    | 3          |
| 5 | `phases/05-b04-required-reading-and-triggers/`  | Declarative `<required_reading>`, doctrine docs, trigger-surface rewrite.      | ~16    | 4          |
| 6 | `phases/06-b05-split-skills-and-delete-shims/`  | Split 5 oversized SKILL.md, three-layer validation, delete SDK shims.          | ~9     | 5          |

Total: ~75 atomic tasks across 6 PLAN.md files. Each task is one atomic commit via
`commit-task.sh`.

## Status tracking

Phase statuses are tracked by the per-task `state.json` (single canonical
status across phases) plus the existence of each phase's `PLAN.md`. The
implement-plan skill records progress per task via the standard wave dispatcher.

| Phase | Initial status |
|-------|----------------|
| 1     | `pending`      |
| 2     | `pending`      |
| 3     | `pending`      |
| 4     | `pending`      |
| 5     | `pending`      |
| 6     | `pending`      |

## Out of scope (locked in FINDINGS.md §Scope)

- `F-EXT-08` (context/loop instrumentation) — feature, deferred to future task.
- Reorganizing `docs/hspec/audits/` mirror convention — meta-decision deferred.
- Net-new features, new skills, new ceremonies.
- Migration of external callers of legacy scripts outside this plugin.
- Rewriting hspec language policy itself (B-03 extracts the existing one verbatim).

## Decision references

- D1: 6-phase ordering, dependency rationale.
- D2: cover all 56 findings; only false-positives may be dropped in execution.
- D3: F-EXT-07 (SDK) promoted; F-EXT-08 deferred.
- D4: SDK = Bash, dispatcher `bin/hspec`, seven namespaces, 3 waves.
- D5: B-04+B-05 validated with three mechanical layers (lint, trigger-diff, smoke).
- D6: `docs/hspec/audits/` mirror convention untouched.
- D7: bats-core for SDK tests; shims deleted in B-05.
- D8: per-phase granularity calibration (~75 tasks total).
- D9: B-04 owns frontmatter rewrite; B-05 owns body split.
