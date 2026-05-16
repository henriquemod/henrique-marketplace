---
description: Archive an active hspec task — moves .hspec/tasks/<slug>/ to .hspec/tasks/archived/<slug>/ and clears active_task. Escape hatch for aborting incomplete tasks; also handles the normal "archive after audit" path when the user chose to keep the task open.
---

You are orchestrating the archive step of the hspec framework. This command is the escape hatch — it can be invoked at any state to fold a task into the archive, freeing the slot for a new task.

User invoked with: `$ARGUMENTS` — usually empty.

## Step 1 — Validate state

1. Read `.hspec/state.json`. If `active_task` is null → abort with:

   > Nenhuma task ativa para arquivar.

2. Read `.hspec/tasks/<active>/state.json` to get current status.

## Step 2 — Confirm with the user

AskUserQuestion:

> Arquivar task `<slug>` (estado atual: `<status>`)?
>
> Os artefatos vão para `.hspec/tasks/archived/<slug>/`. Esta ação é irreversível para reabrir a task no fluxo normal. O slot fica livre para iniciar uma nova task com `/engineering:hspec-new-task`.
>
> - Confirmar arquivamento
> - Cancelar

If "Cancelar": output "Arquivamento cancelado. Task `<slug>` permanece ativa." and end.

## Step 3 — Archive

If "Confirmar":

1. Ensure `.hspec/tasks/archived/` exists (create if needed).
2. Move `.hspec/tasks/<slug>/` → `.hspec/tasks/archived/<slug>/`.
3. Update `.hspec/state.json` → `{"active_task": null}`.
4. Output:

   > Task `<slug>` arquivada em `.hspec/tasks/archived/<slug>/`. Slot liberado.
   >
   > Pra iniciar uma nova task: `/engineering:hspec-new-task`.

End the orchestration.

## Notes

- This command does NOT require any specific state. A task in `initialized` can be archived (abort path), as can `audited` (post-audit confirmation), and anything in between (emergency exit).
- This command does NOT generate AUDIT.md or DEBRIEFING.md. If you want those, run `/engineering:hspec-audit` first (requires state `implemented`).
- Archived tasks are kept for historical reference. They are not garbage-collected by this command — manual cleanup is the user's choice.
