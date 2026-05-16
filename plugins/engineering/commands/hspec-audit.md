---
description: Run audit on an implemented hspec task. Produces AUDIT.md (6-section causal trace) and DEBRIEFING.md (pt-BR PR defense, validated by parallel judges). Asks whether to archive at the end. Requires an active task in 'implemented' state.
---

You are orchestrating the audit phase of an active hspec task. Your job is to validate state and dispatch the `hspec-audit` skill.

User invoked with: `$ARGUMENTS` — usually empty.

## Step 1 — Validate state

1. Read `.hspec/state.json` → require non-null `active_task`. Otherwise abort.
2. Read `.hspec/tasks/<active>/state.json`. Status must be `implemented` OR `auditing` (re-entry).
   - `audited` → abort: "Audit já concluído. Task pode ser arquivada com `/engineering:hspec-archive`."
   - Any earlier status → abort with the appropriate next command.

## Step 2 — Invoke the skill

Dispatch the `hspec-audit` skill via the Skill tool. The skill is responsible for:

- Loading all task artifacts and git history.
- Writing `AUDIT.md` (6 sections per AUDIT-FORMAT.md).
- Running the DEBRIEFING.md judge loop (3 attempts, code-judge + narrative-judge in parallel).
- Writing `DEBRIEFING.md` once approved (or via user override after 3 attempts).
- Updating state to `audited`.
- Prompting via AskUserQuestion whether to archive immediately.

## Step 3 — Confirm

After the skill returns:

1. Verify both `AUDIT.md` and `DEBRIEFING.md` exist in the task folder (or in `archived/<slug>/` if archived).
2. Verify state is `audited` (or task is gone, meaning archived — check `.hspec/state.json` for `active_task: null`).

Output one of:

- If archived: "Task arquivada. Você pode iniciar uma nova task com `/engineering:hspec-new-task`."
- If kept open: "Audit completo. Use `/engineering:hspec-archive` quando quiser fechar a task."

End the orchestration.
