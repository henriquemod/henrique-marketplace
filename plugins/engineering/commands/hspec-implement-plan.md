---
description: Execute an approved hspec plan via wave-based parallelization. Dispatches executor subagents per wave, runs plan-vs-code-verifier inline, handles deviations by severity, commits atomically per task. Requires an active task in 'planned' state.
---

You are orchestrating the implementation phase of an active hspec task. Your job is to validate state and dispatch the `hspec-implement-plan` skill.

User invoked with: `$ARGUMENTS` — usually empty.

## Step 1 — Validate state

Run:

```bash
plugins/engineering/scripts/hspec-state.sh assert --expect planned,implementing
```

The script reads `.hspec/state.json`, resolves the active task, and confirms its status is in the expected set (`planned` or `implementing` for re-entry). If the assertion fails, abort and surface the script's stderr verbatim to the user — it already contains the actionable next command. Do not re-implement validation prose here.

## Step 2 — Validate git state

Before invoking the skill:

1. Confirm we are inside a git repository (`git rev-parse --is-inside-work-tree`). Otherwise abort: "hspec-implement-plan requires a git repository — commits are part of the contract."
2. Warn the user if there are uncommitted changes on the working tree. The skill commits atomically per task, and mixing pre-existing dirty state with hspec commits will pollute the audit. AskUserQuestion: "Working tree has uncommitted changes. Stash and continue / Continue anyway / Abort."

## Step 3 — Invoke the skill

Antes de dispatchar a skill, resolva o modelo canônico via wrapper:

```bash
plugins/engineering/scripts/dispatch-agent.sh --agent hspec-implement-plan --tier sonnet
```

- stdout: `model=<canonical-name>` — passe ao Task tool quando dispatchar a skill.
- stderr: `[hspec] dispatching ...` vem do wrapper. Commands NÃO emitem o log de dispatch por conta própria — apenas o wrapper emite.
- `--tier` é obrigatório aqui (alvo é skill, não agent file).

A skill por sua vez dispatcha executores (`task-executor`, `plan-vs-code-verifier`) por wave; cada dispatch interno também DEVE passar pelo `dispatch-agent.sh` (sem `--tier`, lendo `model_tier:` do frontmatter de cada agent).

Dispatch the `hspec-implement-plan` skill via the Skill tool. The skill is responsible for:

- Transitioning state to `implementing` via `hspec-state.sh transition`.
- Extracting the plan and computing waves via `extract-plan.sh` / `compute-waves.sh`.
- Parsing `plan.md` (or ROADMAP + per-phase plans) and building the wave graph.
- For each wave: dispatching executor subagents in parallel, then `plan-vs-code-verifier` per task.
- Applying the hybrid deviation policy (minor → auto-record; major → AskUserQuestion).
- Committing per task with `[hspec/<slug>] <task-name>` prefix.
- Writing `IMPLEMENTATION.md` and updating state to `implemented`.

## Step 4 — Confirm

After the skill returns:

1. Verify `IMPLEMENTATION.md` exists with wave summary.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "implemented", ...}`.
3. Verify at least one commit with `[hspec/<slug>]` prefix exists in `git log`.

Output:

> Implementação concluída. N commits registrados. Próximo passo: `/engineering:hspec-audit`.

End the orchestration.
