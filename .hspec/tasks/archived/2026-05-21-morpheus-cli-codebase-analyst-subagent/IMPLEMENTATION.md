---
task_slug: 2026-05-21-morpheus-cli-codebase-analyst-subagent
stage: implementation
generated: 2026-05-21
mode: multi-phase
---

# IMPLEMENTATION — Morpheus CLI as hspec hard requirement + codebase-analyst subagent

Three phases executed in dependency order on the legacy sequential-on-main lane (`use_worktrees=false`, `implement_plan_executor=claude`). 19 plan tasks → 19 atomic per-task commits via `hspec commit run --stage implement-plan`. No deviations escalated; the two minor verification-regex mismatches noted below are flagged for the auditor.

## Wave summary

### Phase 01 — doctor gate and sync invariant (3 waves, 7 tasks)

| Wave | Tasks                         | Notes                                                                                   |
|------|-------------------------------|-----------------------------------------------------------------------------------------|
| 1    | T-01, T-03                    | `cmd-doctor.sh` created; best-effort `morpheus sync` hooked into `commit-task-impl.sh`. |
| 2    | T-02, T-07                    | `doctor` namespace registered in `bin/hspec`; `test_commit_morpheus_sync.sh` (9/9 pass).|
| 3    | T-04, T-05, T-06              | `PRECONDITIONS.md` "Dependency preconditions" section; engineering README callout; `test_cmd_doctor.sh` (12/12 pass). |

### Phase 02 — codebase-analyst agent (4 sequential commits, 1 file)

Same file (`plugins/engineering/agents/codebase-analyst.md`) appended across four commits — scaffold + frontmatter, Morpheus command playbook, fallback + output contract, workflow + anti-patterns. Plugin test scripts (`test_*.sh`) run clean and none references the new agent.

### Phase 03 — caller integration (2 waves, 8 tasks)

| Wave | Tasks                         | Notes                                                                                   |
|------|-------------------------------|-----------------------------------------------------------------------------------------|
| 1    | T-01, T-02, T-03, T-04        | Shared snippet `agents/shared/MORPHEUS-DIRECT-CLI.md`; delegate-to-analyst waypoints injected into `hspec-grill`, `hspec-create-plan`, and (bundled) `hspec-implement-plan` + `hspec-audit` SKILL.md files. |
| 2    | T-05, T-06, T-07, T-08        | Direct-CLI Morpheus block injected into `plan-builder`, `plan-decomposer` (+ Bash added to tools — the only Phase 03 frontmatter delta), `plan-vs-code-verifier`, `debriefing-code-judge`. |

## Deviations

None escalated.

Two minor verification-regex mismatches in Phase 02 / T-04 are flagged here for the auditor — both are flaws in the verification criteria, not in the implementation:

- The `awk '/^## Workflow$/,/^## /'` range in the criterion matches and stops on `## Workflow` itself (the start pattern also matches the end pattern), so the step-count grep returns 0. The actual file has 6 numbered workflow steps (≥5 required).
- The forbidden-instruction regex `(run|invoke|execute) [^.]*morpheus (init|bootstrap|sync)` matches negative prohibitions like "you never run morpheus init" and "Do not run morpheus init" — both of which are explicit *prohibitions* of the agent running those commands, not instructions to run them.

Neither was promoted to a `major` deviation because the implementation matches the spirit of the plan and the file's behaviour matches every other criterion.

## Commits

Range: `6a3c355..682ebfa` (19 task commits, all via `hspec commit run --stage implement-plan`).

```
6a3c355 feat(doctor): add cmd-doctor.sh implementing dependency gate                              [P1 T-01]
e098bd7 feat(commits): hook best-effort morpheus sync into commit-task-impl                       [P1 T-03]
fb9ae8f feat(dispatcher): register doctor namespace in bin/hspec                                  [P1 T-02]
f4bb699 test(commits): cover best-effort morpheus sync hook                                       [P1 T-07]
effa404 docs(preconditions): advertise Morpheus dependency contract                               [P1 T-04]
613d095 docs(readme): add Morpheus dependency callout                                             [P1 T-05]
3d97b03 test(doctor): cover install, init, refusal, idempotence, standalone                       [P1 T-06]
5728729 feat(agents): scaffold codebase-analyst with locked frontmatter                           [P2 T-01]
9ffe330 feat(agents): add Morpheus command playbook to codebase-analyst                           [P2 T-02]
71d2f2d feat(agents): document fallback and output contract for codebase-analyst                  [P2 T-03]
0f53341 feat(agents): close codebase-analyst with workflow and anti-patterns                      [P2 T-04]
6b2ec0d docs(agents): add shared Morpheus direct-CLI rubric for narrow agents                     [P3 T-01]
9821913 docs(grill): delegate exploratory lookups to codebase-analyst                             [P3 T-02]
3c1fa4b docs(create-plan): delegate exploratory lookups to codebase-analyst                       [P3 T-03]
2f4a659 docs(skills): delegate exploratory lookups to codebase-analyst in implementer and auditor [P3 T-04]
b3a05e2 docs(agents): teach plan-builder direct Morpheus CLI for targeted lookups                 [P3 T-05]
f8c9f36 docs(agents): teach plan-decomposer Morpheus-based sizing                                 [P3 T-06]
f5e5e61 docs(agents): teach plan-vs-code-verifier targeted Morpheus lookups                       [P3 T-07]
682ebfa docs(agents): teach debriefing-code-judge targeted Morpheus lookups                       [P3 T-08]
```
