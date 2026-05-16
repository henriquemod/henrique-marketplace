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

## Step 3 — Postar comentário e registrar update

Esta etapa só executa quando o usuário aprovou **Postar** no Step 2.

### 3.1 — POST via script

Invoca:

```
python3 plugins/engineering/scripts/jira-add-comment.py --ticket KEY --body-file TEMPFILE
```

O draft aprovado é passado via tempfile em `.hspec/tasks/SLUG/.update-ticket-comment.txt` — arquivo throwaway, overwrite a cada rerun, **NÃO commitar** (já coberto por `.gitignore` do `.hspec/`).

Parseia stdout como JSON no contrato D10: `{ok, comment_id}`.

- Em `ok:false` ou exit code não-zero: surface stderr JSON verbatim ao usuário e **aborta** a skill. NÃO acrescenta nada à `jira.updates` array.
- Em sucesso (`ok:true` + `comment_id` presente): prossegue para 3.2.

### 3.2 — Registrar update em state.json (append-only)

Em sucesso, append uma nova entrada em `.hspec/tasks/SLUG/state.json` no path `jira.updates[]` com shape literal:

```
{
  "ts": "<ISO8601 UTC now>",
  "kind": "comment",
  "comment_id": "<id retornado pelo script>",
  "triggered_by": "hspec-update-ticket",
  "sha": "<git rev-parse HEAD>"
}
```

Campos obrigatórios:

- `"ts"` — timestamp ISO8601 UTC do momento do POST bem-sucedido.
- `"kind"` — sempre o literal `"comment"` nesta skill (futuras skills poderão emitir outros kinds).
- `"comment_id"` — id retornado pelo script.
- `"triggered_by"` — sempre `"hspec-update-ticket"`.
- `"sha"` — saída de `git rev-parse HEAD` no momento do POST.

A mutação é feita via `jq` de forma atômica (read → mutate → write to temp → `mv`), espelhando o padrão usado em `hspec-state.sh set-ship-fields`. Esta operação é **append-only** — nunca editar nem remover entradas existentes em `jira.updates[]`.

### 3.3 — Falha de state-write após POST bem-sucedido

Se o POST retornou `ok:true` mas a mutação do `state.json` falhar (jq error, disco cheio, permissão, etc.):

- Surface um warning pt-BR **ALTO e visível** nomeando explicitamente o `comment_id` órfão (orphan) que ficou no Jira sem registro local.
- Instruir o usuário a reconciliar manualmente — adicionar a entrada à mão em `jira.updates[]` usando o `comment_id` reportado.
- **NÃO retentar o POST** sob nenhuma circunstância (evita comentário duplicado no ticket).
