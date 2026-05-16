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
