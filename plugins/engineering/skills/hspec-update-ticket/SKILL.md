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

## Step 2 — Construir draft do comentário (4 seções pt-BR)

Template fixo, EXATAMENTE 4 seções na ordem: **Resumo**, **O que mudou**, **Como testar**, **Links**.

Regras de síntese:

- **Resumo** e **O que mudou**: sintetizados em runtime a partir de `.hspec/tasks/SLUG/DEBRIEFING.md`, traduzidos de arquivos/módulos/scripts/task IDs do plano para capacidades observáveis pelo negócio. É **proibido** mencionar: paths (ex. `plugins/...`, `.hspec/...`), nomes de scripts internos, IDs de task do plano (`T-NN`), nomes de funções/classes, ou qualquer referência ao framework hspec. O leitor é PM/QA — fala-se de comportamento entregue, não de implementação.
- **Como testar**: sintetizado em runtime a partir de `TASK.md` (critérios de aceite originais / Goal) combinado com sinais de aceitação do plano (`plan.md` ou `phases/*/plan.md`). Linguagem instrutiva orientada a QA/gestão (passos verificáveis), sem comandos internos do dev.
- **Links**: seção determinística — `state.pr_url` renderizado com rótulo "PR"; opcionalmente `state.jira.ticket` renderizado como `JIRA_URL/browse/TICKET` com rótulo "Ticket". Ambos são obrigatórios quando presentes no state. Se `pr_url` estiver ausente do state, **aborta** com erro pt-BR explícito sinalizando state shipped corrompido (o gancho exige um PR já criado).

Após gerar o draft, exibir ao usuário via `AskUserQuestion` com três opções:

- **Postar** — avança ao Step 3 e publica o comentário.
- **Editar** — usuário fornece instrução em linguagem natural; regenera o draft respeitando as mesmas regras e reexibe.
- **Cancelar** (default) — encerra sem postar e sem alterar state.

Apenas a opção **Postar** prossegue para o Step 3.

O corpo do comentário é texto pt-BR plano (Markdown leve aceito: headings, listas, links). A conversão para ADF é responsabilidade exclusiva do script de postagem; esta etapa entrega Markdown.
