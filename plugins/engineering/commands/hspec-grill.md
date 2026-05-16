---
description: Run the hspec grill phase — relentless one-question interview that captures decisions atomically and synthesizes FINDINGS.md at conclusion. Requires an active task in 'initialized' state.
---

You are orchestrating the grill phase of an active hspec task. Your job is to validate state, dispatch the `hspec-grill` skill, and confirm the resulting artifacts.

User invoked with: `$ARGUMENTS` — usually empty. Any arguments are treated as additional context for the grill.

## Step 1 — Validate state

1. Read `.hspec/state.json`. If `active_task` is null or `.hspec/state.json` doesn't exist → abort with:

   > Nenhuma task ativa. Rode `/engineering:hspec-new-task` primeiro.

2. Read `.hspec/tasks/<active>/state.json`. Status must be `initialized` OR `grilling` (re-entry).

   - `grilled` → abort: "Grill já concluído. Próximo passo: `/engineering:hspec-create-plan`."
   - `planned` / `implemented` / `audited` → abort with the appropriate next command.

3. If status is `initialized` and `decisions.json` already exists with entries, the skill will ask via AskUserQuestion whether to continue (additive) or restart.

## Step 2 — Invoke the skill

Dispatch the `hspec-grill` skill via the Skill tool. The skill is responsible for:

- Loading TASK.md, decisions.json (if present), CONTEXT.md, ADRs.
- Running the interview, one question at a time.
- Calling `plugins/engineering/scripts/add-decision.sh` for each crystallized decision.
- Updating CONTEXT.md inline and creating ADRs sparingly.
- Triggering the closing AskUserQuestion when mutual understanding is reached.
- Writing FINDINGS.md and updating state to `grilled`.

## Step 3 — Confirm

After the skill returns (user picked "Concluir sessão"):

1. Verify `FINDINGS.md` exists with all 4 sections.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "grilled", ...}`.
3. Verify `decisions.json` has at least one entry (a grill that locked zero decisions is suspicious — surface a warning).

Output:

> Grill concluído. N decisões registradas. Próximo passo: `/engineering:hspec-create-plan`.

End the orchestration.
