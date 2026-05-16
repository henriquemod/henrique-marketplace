---
name: hspec-implement-plan
description: Use when an hspec task is in 'planned' state and ready for execution. Builds a dependency-ordered wave plan from depends_on fields, dispatches executor subagents in parallel per wave, runs plan-vs-code-verifier inline per task, handles deviations by severity, and commits atomically per task.
---

## Pre-conditions and state transitions

This section absorbs the state-gating and orchestration guarantees previously enforced by the `/engineering:hspec-implement-plan` command wrapper. The skill MUST perform these checks itself before any wave dispatch.

### State assertion

Run:

```bash
plugins/engineering/scripts/hspec-state.sh assert --expect planned,implementing
```

The script reads `.hspec/state.json`, resolves the active task, and confirms its status is in the expected set (`planned` or `implementing` for re-entry). If the assertion fails, abort and surface the script's stderr verbatim to the user — it already contains the actionable next command. Do not re-implement validation prose here.

### Git state validation

Before dispatching any executor:

1. Confirm we are inside a git repository (`git rev-parse --is-inside-work-tree`). Otherwise abort: "hspec-implement-plan requires a git repository — commits are part of the contract."
2. Warn the user if there are uncommitted changes on the working tree. The skill commits atomically per task, and mixing pre-existing dirty state with hspec commits will pollute the audit. AskUserQuestion: "Working tree has uncommitted changes. Stash and continue / Continue anyway / Abort."

### State transitions owned by the skill

- Transition to `implementing` via `plugins/engineering/scripts/hspec-state.sh transition --to implementing` before Step 1.
- Transition to `implemented` via `plugins/engineering/scripts/hspec-state.sh transition --to implemented` after `IMPLEMENTATION.md` is written.
- stderr from `hspec-state.sh` is propagated as-is and aborts the skill on non-zero exit.

### Post-conditions to confirm

After the last wave and state transition:

1. Verify `IMPLEMENTATION.md` exists with wave summary.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "implemented", ...}`.
3. Verify at least one commit with `[hspec/<slug>]` prefix exists in `git log`.

Final output to user:

> Implementação concluída. N commits registrados. Próximo passo: `/engineering:hspec-audit`.

# hspec-implement-plan

## Overview

This skill is the executor orchestrator. It does NOT write code itself — it dispatches subagents wave by wave. The critical invariants:

- **Wave-based parallelism** — independent tasks run together, computed by `compute-waves.sh`.
- **Verifier inline** — each task is checked against its plan spec immediately after the executor finishes.
- **Hybrid deviation policy** — `minor` deviations auto-record as decisions; `major` deviations pause for user.
- **Atomic commits per task** — performed exclusively via `plugins/engineering/scripts/commit-task.sh`.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `planned` OR `implementing` (re-entry).
   - Anything else → abort with next valid command.
   - Re-entry on `planned` with existing `IMPLEMENTATION.md` → AskUserQuestion: "Continuar (retoma waves não executadas) / Recomeçar do zero / Cancelar".
3. Transition state machine:
   ```
   plugins/engineering/scripts/hspec-state.sh transition --to implementing
   ```
   stderr from this script is propagated as-is and aborts the skill on non-zero exit.

## Inputs to load

1. Single-plan: `plan.md`.
2. Multi-phase: `ROADMAP.md` and each phase's `plan.md`.

## Step 1 — Build wave plan

The skill MUST NOT parse `plan.md` itself — no regex, no manual frontmatter/XML reading. The canonical sequence is:

1. Run:
   ```
   plugins/engineering/scripts/extract-plan.sh <plan.md>
   ```
   This emits canonical JSON to stdout. Pipe it into:
   ```
   plugins/engineering/scripts/compute-waves.sh
   ```
   which prints the wave-ordered task plan as JSON.

2. Single-call shortcut (equivalent, preferred when no intermediate JSON is needed):
   ```
   plugins/engineering/scripts/compute-waves.sh --from-plan <plan.md>
   ```

3. **Error propagation.** stderr from `extract-plan.sh` and `compute-waves.sh` — including cycle detection, invalid `depends_on` reference, broken YAML frontmatter, malformed `<task>` blocks — is propagated as-is to the user and aborts implementation. The skill never attempts to recover or re-parse.

For multi-phase: phases also have `depends_on`. Process phases in order; within a phase, run the canonical sequence above. Cross-phase parallelism is allowed only when phases declare no `depends_on` between them.

## Step 2 — Execute waves

For each wave returned by `compute-waves.sh`:

1. **Dispatch executor subagents in parallel** — one per task in the wave. Each executor receives the task spec and the path to the plan file.
2. **Wait for all executors in the wave to finish.**
3. **For each completed task, dispatch `plan-vs-code-verifier`** with the task spec and the executor's working tree. Verifier returns severity.
4. **Apply hybrid policy:**
   - **`severity: "none"`** → continue to commit step.
   - **`severity: "minor"`** → call `add-decision.sh` with the deviation as a planning-phase note (script auto-sets `phase: implementation` from state), then commit.
   - **`severity: "major"`** → STOP the wave. AskUserQuestion with the verifier's evidence:

     > Código divergiu do plano em `<task-id>`: <discrepancy>. O que fazer?
     >
     > - Aceitar desvio (registra como decisão e segue)
     > - Reverter task (faz `git revert`, re-dispatcha executor)
     > - Refazer task (descarta commit, dispatcha executor de novo com hint)

5. **Commit per task** via:
   ```
   plugins/engineering/scripts/commit-task.sh -m "<task-name>"
   ```
   The script owns the canonical commit-message prefix and slug resolution — the skill MUST NOT format the prefix itself. The executor does NOT commit — the orchestrator invokes `commit-task.sh` only after the verifier passes (or deviations are recorded).

### Executor subagent

Executors are NOT specialized hspec agents — use the generic `general-purpose` subagent (or a project-specific equivalent) with a task-scoped prompt:

```
You are implementing one task from an hspec plan. Read the task spec
inlined below, implement exactly what it specifies, and stop. Do NOT
commit — the orchestrator handles commits via commit-task.sh. Do NOT
touch files outside files_to_touch unless the task description explicitly
requires it.

<task-spec>...</task-spec>
<context>plan.md path: ..., decisions.json path: ..., adrs: ...</context>
```

## Step 3 — Conclusion

After the last wave completes:

1. Write `IMPLEMENTATION.md` summarizing:
   - Number of waves and tasks executed.
   - Per-wave timing (optional).
   - All deviations recorded (with link to decisions.json ids).
   - Final commit range (`<first-sha>..<last-sha>`).
2. Transition state machine:
   ```
   plugins/engineering/scripts/hspec-state.sh transition --to implemented
   ```
   stderr is propagated as-is.
3. Suggest: `Próximo passo: /engineering:hspec-audit`.

## Hard rules

1. **Executors do not commit.** The orchestrator commits via `commit-task.sh` after verifier approval. This guarantees no "broken" commits land in the history when a verifier catches a major deviation.

2. **Verifier runs inline.** Never batch all verifications at the end — the whole point of inline verification is catching deviations before they cascade.

3. **`major` deviation halts the wave.** Other tasks in the wave continue to completion (they were already dispatched), but the next wave does not start until the user resolves the deviation.

4. **Wave boundaries respect `depends_on`.** Trust the output of `compute-waves.sh` — never dispatch a task whose dependencies are not yet committed.

5. **Commit prefix is owned by `commit-task.sh`.** Do not hand-craft commit messages with literal prefixes; always go through the script.

6. **No silent file modifications outside `files_to_touch`.** The executor prompt enforces this; the verifier flags violations.

7. **No manual plan parsing.** Only `extract-plan.sh` / `compute-waves.sh` may read `plan.md`. Their stderr aborts the skill.

## File outputs

After execution:

```
.hspec/tasks/<slug>/
├── plan.md (or phases/*)
├── decisions.json (updated with phase=implementation entries)
├── IMPLEMENTATION.md
└── state.json (status: implemented)
```

Git history has N commits produced by `commit-task.sh`, one per task.

## Anti-patterns

- ❌ Parsing `plan.md` with regex/grep inside the skill — use `extract-plan.sh`.
- ❌ Recomputing wave ordering by hand — use `compute-waves.sh`.
- ❌ Running all tasks in sequence even when `depends_on` is empty — wastes parallelism.
- ❌ Letting executors commit — breaks the verifier gate.
- ❌ Hand-formatting commit prefixes — bypasses `commit-task.sh` and breaks audit's `git log` filter.
- ❌ Skipping the verifier on "obvious" tasks — that's exactly where bugs hide.
- ❌ Auto-accepting `major` deviations to "keep things moving" — destroys the audit trail.
- ❌ Cross-wave parallelism — violates dependency contract.
