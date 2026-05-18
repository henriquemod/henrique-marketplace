---
name: hspec-nuke
description: Use to destructively remove the active hspec task before implementation lands — wipes `.hspec/tasks/<slug>/`, clears `active_task`, records a single dedicated commit. Active task must be in early stage (`initialized`, `grilled`, `planned`); refuses on `implementing`, `implemented`, `auditing`, `audited`, `shipped`. Triggers: "abortar task", "nuke the task", "rodar nuke", "cancelar task hspec", "wipe a task without trace", "descartar essa task", abandon active task irreversibly. NOT to archive a completed task, NOT to pause work, NOT when no active task.
---
<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/GATES.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/COMMIT-PROTOCOL.md
- plugins/engineering/shared/PRECONDITIONS.md
</required_reading>

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

## Overview

`hspec-nuke` is the destructive escape hatch for an hspec task that should never have existed: it removes `.hspec/tasks/<slug>/` from disk, resets `active_task` to `null`, and lands a single dedicated commit so the deletion is auditable via git history alone. There is no "cemitério" on disk and no motivo capturado (D7) — recovery is git-native (`reflog` / `revert` / `checkout <sha>~1 -- path`).

Use this only **before** implementation has started. Anything past `planned` must go through `hspec-archive` or manual intervention.

## Pre-conditions

1. `.hspec/state.json` → `active_task` MUST be non-null. Sem tarefa ativa, não há o que nukear.
2. `.hspec/tasks/<slug>/state.json` → `status` MUST be one of `initialized`, `grilling`, `grilled`, `planned`.
   - If status is `implementing`, `implemented`, `auditing`, `audited`, `shipped`, or `archived`: **recusa** com mensagem pt-BR explicando que nuke está bloqueado nesse estágio e sugerindo `hspec-archive` ou intervenção manual em git.
3. `git status --porcelain` MUST be clean. Se houver mudanças não commitadas, recusa pedindo `git commit` ou `git stash` antes — nuke faz commit próprio e não pode misturar mudanças não relacionadas.

## Steps

1. **Read state.** Carregue slug de `.hspec/state.json` `active_task` e o `status` atual de `.hspec/tasks/<slug>/state.json`. Aplique a allowlist da seção Pre-conditions; aborte com mensagem pt-BR se violar.
2. **Confirmação destrutiva.** Use AskUserQuestion em pt-BR mostrando literalmente:
   - `Slug: <slug>`
   - `Status: <status>`
   - Pergunta: "Confirmar nuke desta task? Esta ação é destrutiva."
   - Opções:
     - **Cancelar** (default, safe) — sai reportando no-op, sem tocar em nada.
     - **Nukear** (destrutivo) — prossegue para o Step 3.
3. **Remove task tree.** Execute `git rm -rf .hspec/tasks/<slug>/`. Relay the diagnostic output to the user (scripts emit en-US; translate when surfacing) em caso de falha e aborte sem commitar.
4. **Reset active_task atomically.** Atualize `.hspec/state.json` setando `active_task = null` via `jq`, escrevendo num arquivo temporário e renomeando (`mv` / `os.rename`) por cima do destino. Nunca edite o arquivo in-place.
5. **Stage state.** `git add .hspec/state.json`.
6. **Commit dedicado.** Roteie pelo entry point estruturado `hspec commit run` com `--stage=nuke`. Subject Conventional Commits (sem prefixo `[hspec/<slug>]`, sem trailers). Body explicativo via `--body-file` apontando para `.hspec/tasks/<slug>/.commit-bodies/nuke.md` (preferido) OU inline via `--body`:

   ```bash
   hspec commit run \
     --stage=nuke \
     --subject "chore(hspec): nuke <slug>" \
     --body-file=.hspec/tasks/<slug>/.commit-bodies/nuke.md
   ```

   Alternativa inline (quando não há body file pré-existente):

   ```bash
   hspec commit run \
     --stage=nuke \
     --subject "chore(hspec): nuke <slug>" \
     --body "Destructive removal of pre-implementation hspec task. Recovery via git reflog / revert / checkout <sha>~1 -- .hspec/tasks/<slug>."
   ```

   Nunca misture este commit com outras mudanças. NÃO use `git commit` direto.

Após a destruição, o stderr aponta o operador para [`RECOVERY.md`](./RECOVERY.md) — procedimento detalhado de reflog/revert/checkout é lazy-loaded só quando reverter é necessário.

## Hard rules

1. **Status allowlist `{initialized, grilling, grilled, planned}`.** Nunca rodar em statuses posteriores (`implementing`, `implemented`, `auditing`, `audited`, `shipped`, `archived`) — recusa com pt-BR e encaminha para `hspec-archive` ou intervenção manual.
2. **Cancelar é a opção default** no AskUserQuestion. A escolha segura precisa ser a inércia.
3. **Sem motivo capturado (D7).** Não escrever `NUKE-REASON.md`, não criar diretório de quarentena, não persistir nenhum campo de justificativa em state. Histórico do git basta.
4. **Single dedicated commit.** O commit de nuke contém exclusivamente a remoção de `.hspec/tasks/<slug>/` e o reset de `active_task`. Nunca misturar com outras mudanças.
5. **Working tree limpo é pré-requisito.** Se `git status --porcelain` retornar não-vazio, recusa antes de prosseguir. Preconditions: see `plugins/engineering/shared/PRECONDITIONS.md`.

## Anti-patterns

- Rodar nuke em task `implemented` ou posterior — use `hspec-archive`.
- Pedir motivo ao usuário ou gravar justificativa em qualquer arquivo — viola D7.
- Misturar a remoção com fixes de código no mesmo commit — quebra a recuperabilidade.
- Force-push após nuke — apaga a única fonte de recovery.
