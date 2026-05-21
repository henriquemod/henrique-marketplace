---
task_slug: 2026-05-21-morpheus-cli-codebase-analyst-subagent
mode: multi-phase
generated: 2026-05-21
---

# ROADMAP: Morpheus CLI codebase-analyst subagent

Multi-phase decomposition rationale: breadth (~11 files), explicit sequencing (doctor gate must exist before agent can assume `status:ready`; agent must exist before callers can delegate to it), and a breaking-change rollout (Morpheus becomes a hard requirement per ADR-0001).

## Phases

| #  | Slug                              | Status   | Depends on | Goal                                                                                                                  |
|----|-----------------------------------|----------|------------|-----------------------------------------------------------------------------------------------------------------------|
| 01 | doctor-gate-and-sync-invariant    | pending  | —          | Land `hspec doctor` (install check + per-repo `morpheus init`), wire `morpheus sync` into `hspec commit run`, update PRECONDITIONS.md and the engineering README so ADR-0001's hard-requirement invariant is enforceable. |
| 02 | codebase-analyst-agent            | pending  | 01         | Author `plugins/engineering/agents/codebase-analyst.md` (sonnet, en-US, Bash/Read/Grep/Glob) with the Morpheus-first playbook and fallback heuristics, assuming the doctor gate guarantees a ready repo.                  |
| 03 | caller-integration                | pending  | 01, 02     | Inject doctor preamble + delegate-to-`codebase-analyst` waypoints into the four broad-scope orchestrator skills and `hspec-new-task`; inject direct Morpheus CLI instructions into the four narrow agents.               |

## Phase directories

- `phases/01-doctor-gate-and-sync-invariant/PLAN.md`
- `phases/02-codebase-analyst-agent/PLAN.md`
- `phases/03-caller-integration/PLAN.md`

## Key references

- `docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md` — Morpheus as hard requirement.
- `FINDINGS.md` §Scope and §4 (Open for planner) — locked constraints inherited by every phase.
- `decisions.json` — decisions #1-#14 (notably #11 supersedes #4; #10 keeps doctor as sole owner of `morpheus init`).
