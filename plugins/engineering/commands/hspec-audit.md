---
description: Run audit on an implemented hspec task. Produces AUDIT.md (6-section causal trace) and DEBRIEFING.md (pt-BR PR defense, validated by parallel judges). Asks whether to archive at the end. Requires an active task in 'implemented' state.
---

You are orchestrating the audit phase of an active hspec task. Your job is to validate state and dispatch the `hspec-audit` skill.

User invoked with: `$ARGUMENTS` — usually empty.

## Step 1 — Validate state

Run `plugins/engineering/scripts/hspec-state.sh assert --expect implemented,auditing`. If the script exits non-zero, propagate its stderr as-is to the user and abort. The script handles the active-task check and produces canonical pt-BR error messages; no prose validation is duplicated here.

## Step 2 — Invoke the skill

Antes de dispatchar a skill, resolva o modelo canônico via wrapper:

```bash
plugins/engineering/scripts/dispatch-agent.sh --agent hspec-audit --tier sonnet
```

- stdout: `model=<canonical-name>` — passe ao Task tool quando dispatchar a skill.
- stderr: `[hspec] dispatching ...` é emitido pelo wrapper. Commands NÃO emitem o log de dispatch por conta própria — apenas o wrapper emite.
- `--tier` é obrigatório aqui (alvo é skill, não agent file).

A skill internamente dispatcha `code-judge` e `narrative-judge` em paralelo no loop do DEBRIEFING.md; cada dispatch interno também DEVE passar pelo `dispatch-agent.sh` (sem `--tier`, lendo `model_tier:` do frontmatter de cada agent).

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
