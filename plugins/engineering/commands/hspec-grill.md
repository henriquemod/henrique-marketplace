---
description: Run the hspec grill phase — relentless one-question interview that captures decisions atomically and synthesizes FINDINGS.md at conclusion. Requires an active task in 'initialized' state.
---

You are orchestrating the grill phase of an active hspec task. Your job is to validate state, dispatch the `hspec-grill` skill, and confirm the resulting artifacts.

User invoked with: `$ARGUMENTS` — usually empty. Any arguments are treated as additional context for the grill.

## Step 1 — Validate state

Run the state-machine gate via the deterministic script:

```bash
plugins/engineering/scripts/hspec-state.sh assert --expect initialized,grilling
```

The script encapsulates the canonical pt-BR error messages and the legal-status enumeration. If the assert fails, propagate the script's stderr to the user as-is and abort — do not rephrase, summarize, or supplement the message. The multi-value `--expect` allows re-entry from a previously interrupted grilling session.

If `active_task` is null (no active task) the script will surface the canonical "no active task" message; propagate as-is.

If status is `initialized` and `decisions.json` already exists with entries, the skill will ask via AskUserQuestion whether to continue (additive) or restart.

## Step 2 — Invoke the skill

Before dispatching the skill, transition the task into the active grilling state:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilling
```

Antes de invocar a skill, resolva o modelo canônico via wrapper de dispatch:

```bash
plugins/engineering/scripts/dispatch-agent.sh --agent hspec-grill --tier sonnet
```

- stdout: `model=<canonical-name>` — leia e passe esse modelo ao Task tool quando dispatchar a skill.
- stderr: `[hspec] dispatching ...` é emitido pelo próprio wrapper; NÃO duplique esse log no command. Commands NÃO emitem `[hspec] dispatching` por conta própria — apenas o wrapper emite.
- Como `hspec-grill` é uma skill (não um agent file em `agents/`), `--tier` é obrigatório aqui — o fallback de frontmatter só funciona para agents.

Then dispatch the `hspec-grill` skill via the Skill tool. The skill is responsible for:

- Loading TASK.md, decisions.json (if present), CONTEXT.md, ADRs.
- Running the interview, one question at a time.
- Calling `plugins/engineering/scripts/add-decision.sh` for each crystallized decision.
- Updating CONTEXT.md inline and creating ADRs sparingly.
- Triggering the closing AskUserQuestion when mutual understanding is reached.
- Writing FINDINGS.md.

When the skill returns successfully (user picked "Concluir sessão"), close the grilling phase by transitioning the task forward:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilled
```

stderr from any `hspec-state.sh` invocation is propagated as-is.

## Step 3 — Confirm

After the skill returns (user picked "Concluir sessão"):

1. Verify `FINDINGS.md` exists with all 4 sections.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "grilled", ...}`.
3. Verify `decisions.json` has at least one entry (a grill that locked zero decisions is suspicious — surface a warning).

Output:

> Grill concluído. N decisões registradas. Próximo passo: `/engineering:hspec-create-plan`.

End the orchestration.
