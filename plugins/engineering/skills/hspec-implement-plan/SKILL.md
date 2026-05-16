---
name: hspec-implement-plan
description: Use when an hspec task is in 'planned' state and ready for execution. Builds a dependency-ordered wave plan from depends_on fields, dispatches executor subagents in parallel per wave, runs plan-vs-code-verifier inline per task, handles deviations by severity, and commits atomically per task.
---

# hspec-implement-plan

## Overview

This skill is the executor orchestrator. It does NOT write code itself — it dispatches subagents wave by wave. The critical invariants:

- **Wave-based parallelism** — independent tasks run together.
- **Verifier inline** — each task is checked against its plan spec immediately after the executor finishes.
- **Hybrid deviation policy** — `minor` deviations auto-record as decisions; `major` deviations pause for user.
- **Atomic commits per task** — `[hspec/<task-slug>] <task-name>`.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `planned` OR `implementing` (re-entry).
   - Anything else → abort with next valid command.
   - Re-entry on `planned` with existing `implementation.md` → AskUserQuestion: "Continuar (retoma waves não executadas) / Recomeçar do zero / Cancelar".
3. Set status to `implementing`.

## Inputs to load

1. Single-plan: `plan.md`.
2. Multi-phase: `ROADMAP.md` and each phase's `plan.md`.

## Step 1 — Build wave plan

For each plan (single or per phase):

1. Parse tasks and their `depends_on` arrays.
2. Verify no cycles. If a cycle exists → abort with error.
3. Compute waves topologically: wave 1 = all tasks with `depends_on: []`. Wave N+1 = all tasks whose `depends_on` are all in waves 1..N.

For multi-phase: phases also have `depends_on`. Process phases in order; within a phase, run the wave plan above. Cross-phase parallelism is allowed only when phases declare no `depends_on` between them.

## Step 2 — Execute waves

For each wave:

1. **Dispatch executor subagents in parallel** — one per task in the wave. Each executor receives the task spec and the path to the plan file.
2. **Wait for all executors in the wave to finish.**
3. **For each completed task, dispatch `plan-vs-code-verifier`** with the task spec and the executor's commit SHA. Verifier returns severity.
4. **Apply hybrid policy:**
   - **`severity: "none"`** → continue to commit step.
   - **`severity: "minor"`** → call `add-decision.sh` with the deviation as a planning-phase note (script auto-sets `phase: implementation` from state), then commit.
   - **`severity: "major"`** → STOP the wave. AskUserQuestion with the verifier's evidence:

     > Código divergiu do plano em `<task-id>`: <discrepancy>. O que fazer?
     >
     > - Aceitar desvio (registra como decisão e segue)
     > - Reverter task (faz `git revert`, re-dispatcha executor)
     > - Refazer task (descarta commit, dispatcha executor de novo com hint)

5. **Commit per task** with message `[hspec/<task-slug>] <task-name>`. The executor should NOT commit — the orchestrator does, after the verifier passes/decisions are recorded.

### Executor subagent

Executors are NOT specialized hspec agents — use the generic `general-purpose` subagent (or a project-specific equivalent) with a task-scoped prompt:

```
You are implementing one task from an hspec plan. Read the task spec
inlined below, implement exactly what it specifies, and stop. Do NOT
commit — the orchestrator handles commits. Do NOT touch files outside
files_to_touch unless the task description explicitly requires it.

<task-spec>...</task-spec>
<context>plan.md path: ..., decisions.json path: ..., adrs: ...</context>
```

## Step 3 — Conclusion

After all waves complete:

1. Write `implementation.md` summarizing:
   - Number of waves and tasks executed.
   - Per-wave timing (optional).
   - All deviations recorded (with link to decisions.json ids).
   - Final commit range (`<first-sha>..<last-sha>`).
2. Update `.hspec/tasks/<slug>/state.json` → `{"status": "implemented", "updated_at": "..."}`.
3. Suggest: `Próximo passo: /engineering:hspec-audit`.

## Hard rules

1. **Executors do not commit.** The orchestrator commits after verifier approval. This guarantees no "broken" commits land in the history when a verifier catches a major deviation.

2. **Verifier runs inline.** Never batch all verifications at the end — the whole point of inline verification is catching deviations before they cascade.

3. **`major` deviation halts the wave.** Other tasks in the wave continue to completion (they were already dispatched), but the next wave does not start until the user resolves the deviation.

4. **Wave boundaries respect `depends_on`.** Never dispatch a task whose dependencies are not yet committed — even if the executors of the previous wave are mid-flight.

5. **`hspec/` commit prefix is literal.** Use the exact format `[hspec/<task-slug>] <task-name>`. The audit's `git log` filter relies on this.

6. **No silent file modifications outside `files_to_touch`.** The executor prompt enforces this; the verifier flags violations.

## File outputs

After execution:

```
.hspec/tasks/<slug>/
├── plan.md (or phases/*)
├── decisions.json (updated with phase=implementation entries)
├── implementation.md
└── state.json (status: implemented)
```

Git history has N commits with `[hspec/<slug>] *` prefix.

## Anti-patterns

- ❌ Running all tasks in sequence even when `depends_on` is empty — wastes parallelism.
- ❌ Letting executors commit — breaks the verifier gate.
- ❌ Skipping the verifier on "obvious" tasks — that's exactly where bugs hide.
- ❌ Auto-accepting `major` deviations to "keep things moving" — destroys the audit trail.
- ❌ Cross-wave parallelism — violates dependency contract.
