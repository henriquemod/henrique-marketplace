---
description: Generate an executable plan for a grilled hspec task. Auto-detects single vs multi-phase; runs a 3-iteration revision loop with parallel feasibility + alignment judges. Requires an active task in 'grilled' state.
---

You are orchestrating the planning phase of an active hspec task. Your job is to validate state and dispatch the `hspec-create-plan` skill.

User invoked with: `$ARGUMENTS` — usually empty.

## Step 1 — Validate state

Invoke `plugins/engineering/scripts/hspec-state.sh assert --expect grilled,planning` (re-entry from a prior `planning` session is allowed). The script reads `.hspec/state.json` to locate the active task and validates its status; if no task is active or status is unexpected, it exits non-zero. Propagate its stderr to the user as-is (pt-BR messages are canonical inside the script) and abort.

## Step 2 — Invoke the skill

Antes de dispatchar a skill, resolva o modelo canônico via wrapper:

```bash
plugins/engineering/scripts/dispatch-agent.sh --agent hspec-create-plan --tier sonnet
```

- stdout: `model=<canonical-name>` — passe ao Task tool quando dispatchar a skill.
- stderr: `[hspec] dispatching ...` é emitido pelo wrapper. Commands NÃO emitem o log de dispatch por conta própria — apenas o wrapper emite.
- `--tier` é obrigatório aqui porque o alvo é uma skill (sem agent file para o fallback de frontmatter).

A skill internamente dispatcha subagents (`plan-decomposer`, `plan-builder`, `plan-feasibility-judge`, `plan-alignment-judge`); cada um desses dispatches dentro da skill DEVE também passar pelo `dispatch-agent.sh` (sem `--tier`, deixando o wrapper ler `model_tier:` do frontmatter de cada agent).

Dispatch the `hspec-create-plan` skill via the Skill tool. The skill is responsible for:

- Loading TASK.md, decisions.json, FINDINGS.md, CONTEXT.md, ADRs.
- Dispatching `plan-decomposer` and confirming shape via AskUserQuestion.
- For each plan/phase, running the 3-iteration loop:
  - Dispatch `plan-builder` (passing previous-findings on iterations 2 and 3).
  - Dispatch `plan-feasibility-judge` and `plan-alignment-judge` IN PARALLEL.
  - Decide PASS / REVISE / BLOCK from combined verdicts.
- Persisting all iteration artifacts under `plan-reviews/iter-N/`.
- Writing `ROADMAP.md` in multi-phase mode.
- Updating state to `planned` on success.

The skill handles iteration-3 exhaustion and BLOCK surfaces via its own AskUserQuestion prompts.

## Step 3 — Confirm

After the skill returns successfully:

1. Verify `plan.md` (single) or `ROADMAP.md` + `phases/*/plan.md` (multi) exist.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "planned", ...}`.

Output:

> Plano aprovado. Próximo passo: `/engineering:hspec-implement-plan`.

End the orchestration.
