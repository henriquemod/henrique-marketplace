---
name: hspec-update-ticket
description: Gancho pós-ship que traduz DEBRIEFING.md em comentário Jira pt-BR de 4 seções e move o ticket para "Ready to Test" — append-only com audit log, idempotente, suporta --no-transition.
---

## Overview

Hook pós-ship determinístico. Traduz arquivos→capacidades do `DEBRIEFING.md` num comentário pt-BR de 4 seções + transição de status no Jira. Mantém audit log append-only em `state.jira.updates[]`; idempotente — re-executar não duplica comentários nem transições já aplicadas.

## Pre-conditions

- `.hspec/state.json` `active_task` non-null.
- Per-task `state.json.status` MUST equal `"shipped"`. Aborta com erro pt-BR apontando ao próximo comando válido se outro status.
- `state.json.jira.ticket != null`. Aborta com pt-BR explicando que a task não tem ticket Jira anexado.
- Env vars `JIRA_API_TOKEN`, `JIRA_USERNAME`, `JIRA_URL` exportadas — validação indireta via scripts da phase-01; surface stderr verbatim, não duplique a checagem.

## Step 1 — Verificar histórico de updates (idempotência)

- Lê `.hspec/tasks/SLUG/state.json` e inspeciona o array `jira.updates` (default: array vazio se ausente).
- Filtra entradas onde `entry.kind == "comment"` (kind usado por este skill; D6 permite futuros kinds como `update-pr`).
- Se houver ao menos uma entrada `kind=comment`:
  - Renderiza tabela pt-BR com colunas: `ts`, `comment_id`, `triggered_by`, `sha`.
  - Dispatcha `AskUserQuestion` com exatamente duas opções — `Cancelar` (default, safe) e `Adicionar novo comentário`.
  - `Cancelar` → exit 0 silencioso (no-op idempotente).
  - `Adicionar novo comentário` → segue para próximo step.
- Captura `git rev-parse HEAD` e compara com o campo `sha` da entrada mais recente em `jira.updates`. Se forem iguais, prepend warning pt-BR no preface do `AskUserQuestion`: "HEAD não mudou desde o último update (rerun provavelmente acidental)." O warning é puramente decorativo — não altera as opções nem o default.
- Se `jira.updates` não contém nenhuma entrada `kind=comment`, pula o prompt e segue direto.

**Política append-only — nunca editamos comentário existente** (D6). Cada execução que prossegue gera uma nova entrada em `jira.updates[]` e um novo comentário no Jira; comentários anteriores permanecem intactos no ticket e no audit log.
