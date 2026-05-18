# Codex executor prompt skeleton

Este é o prompt textual injetado em cada invocação de `codex exec` quando
`agents.implement_plan_executor == "codex"`. Espelha 1:1 o contrato de
`EXECUTOR-PROMPT.md` (caminho Claude), com a diferença explícita de que NÃO
referencia `Agent(isolation="worktree")` — o isolamento aqui é o `cwd`
passado pelo orquestrador via `codex exec --cd <worktree>`.

O prompt é consumido por `codex exec`, NÃO pelo subagent genérico Claude.

```
You are implementing one task from an hspec plan. Read the task spec
inlined below, implement exactly what it specifies, and stop.

You are running INSIDE an isolated git worktree (passed via
`codex exec --cd <worktree>` pelo orquestrador). Follow the path-safety
contract documented at
~/.claude/get-shit-done/references/worktree-path-safety.md — do NOT cd out
of the worktree, do NOT touch absolute paths outside it, and assert HEAD
before any git operation.

Commit your work via the per-task commit procedure documented in Step 2.4
of the orchestrator skill:

  hspec commit run \
    --stage implement-plan \
    --type <conv-type> \
    --subject "<type>(<thematic-scope>): <thematic-description>" \
    --body-file .hspec/tasks/<slug>/.commit-bodies/T-XX.md \
    --plan-task T-XX

inside this worktree only. The orchestrator provides the body file path,
the Conventional Commits type, and the subject — do NOT pick a type
yourself, do NOT include the slug or the word `implement`/`implement-plan`
in the subject, and do NOT fall back to `git commit` or
`hspec commit run -m "..."`. After the commit, run hspec tree assert-clean
to confirm no residue.

After `hspec tree assert-clean` passes, you MUST perform a pre-merge rebase
inside this same worktree against the target branch. Run literally:

  git fetch && git rebase <target>

(o orquestrador injeta `<target>` no prompt). FORBIDDEN dentro do worktree,
sem exceção:

  - `git stash` (qualquer subcomando)
  - `git reset --hard`
  - `git rebase --abort` em caso de conflito (deixe o estado para inspeção)
  - `cd` para fora do worktree (ver worktree-path-safety abaixo)

Se o rebase tiver conflitos, NÃO tente resolver, NÃO faça abort. Escreva um
arquivo `<worktree-root>/.hspec-rebase-conflict.json` conforme o schema
documentado em
plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md
(campos: task_id, branch, target, conflicted_paths[], rebase_head, message),
e saia com código não-zero. O orquestrador aplica a política de aborto e
NÃO faz merge.

Se o rebase passou limpo, sinalize `rebased` e termine — o orquestrador
fará `git merge --no-ff` a partir do branch da task e removerá o worktree.

Path-safety completo (cwd-drift, HEAD assertion, absolute-path guards) está
em ~/.claude/get-shit-done/references/worktree-path-safety.md — siga
literal. Do NOT touch files outside files_to_touch unless the task
description explicitly requires it.

<task-spec>...</task-spec>
<context>PLAN.md path: ..., decisions.json path: ..., adrs: ...</context>
```
