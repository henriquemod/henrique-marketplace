---
description: Start a new hspec task. Captures raw intent, goal, scope, and open questions into .hspec/tasks/<slug>/TASK.md. Entry point of the hspec framework.
---

You are orchestrating the entry point of the hspec workflow. Your job is to validate that no task is currently active, then dispatch the `hspec-new-task` skill to capture intake, and finalize state files.

User invoked with: `$ARGUMENTS` — may be empty or may contain a brief description of the desired task.

## Step 1 — Validate state

Read `.hspec/state.json` if it exists.

- If file doesn't exist: create `.hspec/` directory (if needed) and write `.hspec/state.json` with `{"active_task": null}`.
- If `active_task` is non-null: abort with:

  > Já existe uma task ativa: `<slug>` (estado: `<status>`).
  >
  > Para finalizar, use `/engineering:hspec-audit`. Para abortar, use `/engineering:hspec-archive`. A regra do framework é uma task ativa por vez.

  Read the active task's `state.json` to get its current status for the message. Do not proceed.

## Step 2 — Invoke the skill

Dispatch the `hspec-new-task` skill via the Skill tool. Pass `$ARGUMENTS` as the initial intent hint (the skill will use it as the seed and may ask follow-ups).

The skill is responsible for:
- Capturing raw intent verbatim.
- Proposing the goal interpretation.
- Capturing optional scope and open questions.
- Proposing a slug `YYYY-MM-DD-<kebab>` and confirming with the user.
- Writing `TASK.md`, the task's `state.json`, and updating `.hspec/state.json`.

Refer to the skill's SKILL.md for the exact intake protocol.

## Step 3 — Confirm

After the skill returns, verify:

1. `.hspec/tasks/<slug>/TASK.md` exists and has all four sections (Raw Intent, Goal, Scope, Open Questions).
2. `.hspec/tasks/<slug>/state.json` has `status: "initialized"`.
3. `.hspec/state.json` has `active_task: "<slug>"`.

If anything is missing or inconsistent, surface the error to the user and roll back the task directory.

Otherwise, output:

> Task `<slug>` criada. Próximo passo: `/engineering:hspec-grill`.

End the orchestration.
