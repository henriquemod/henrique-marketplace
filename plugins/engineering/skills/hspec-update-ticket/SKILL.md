---
name: hspec-update-ticket
description: Gancho pós-ship — traduz DEBRIEFING.md em comentário Jira pt-BR de 4 seções e move o ticket para "Ready to Test". Append-only, idempotente, suporta --no-transition. Use quando a active task está em estado `shipped` com ticket Jira linkado e DEBRIEFING.md presente. Triggers (bilingual) "atualizar Jira", "comentar no Jira", "rodar update-ticket", "move o ticket para Ready to Test", "post DEBRIEFING to Jira", "publish task debriefing to Jira". NOT para abrir ticket (use hspec-open-ticket); NOT quando não há ticket Jira; NOT sem DEBRIEFING.md; NOT para comentários arbitrários.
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

> Language policy: see `plugins/engineering/shared/LANGUAGE-POLICY.md`.

## Overview

Hook pós-ship determinístico. Traduz arquivos→capacidades do `DEBRIEFING.md` num comentário pt-BR de 4 seções + transição de status no Jira. Mantém audit log append-only em `state.jira.updates[]`; idempotente — re-executar não duplica comentários nem transições já aplicadas.

## Orchestration recap

1. Verificar histórico (idempotência + sha-unchanged warning).
2. Construir draft 4-seções pt-BR + AskUserQuestion (Postar/Editar/Cancelar).
3. POST via `jira-add-comment.py` + append em `jira.updates`.
4. Resolver transição (cache, inferência LLM, AskUserQuestion em ambiguidade) + executar `jira-transition.py` (skip se `--no-transition` ou se `transitioned_to` já bate). Usa `jira-list-transitions.py` para listar candidatos.
5. Linha de sucesso pt-BR.

## Pre-conditions

- `.hspec/state.json` `active_task` non-null.
- Per-task `state.json.status` MUST equal `"shipped"`. Aborta com erro pt-BR apontando ao próximo comando válido se outro status.
- `state.json.jira.ticket != null`. Aborta com pt-BR explicando que a task não tem ticket Jira anexado.
- Env vars `JIRA_API_TOKEN`, `JIRA_USERNAME`, `JIRA_URL` exportadas — validação indireta via scripts da phase-01; Relay the diagnostic output to the user (scripts emit en-US; translate when surfacing), não duplique a checagem.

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
- **Como testar**: sintetizado em runtime a partir de `TASK.md` (critérios de aceite originais / Goal) combinado com sinais de aceitação do plano (`PLAN.md` ou `phases/*/PLAN.md`). Linguagem instrutiva orientada a QA/gestão (passos verificáveis), sem comandos internos do dev.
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

- Em `ok:false` ou exit code não-zero: relatar o diagnóstico JSON ao usuário (scripts emitem en-US; traduzir ao surfacing) e **aborta** a skill. NÃO acrescenta nada à `jira.updates` array.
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

Quando o POST retorna `ok:true` mas a mutação do `state.json` falha (orphan comment no Jira), surface o operador para [`FAILURE-RECOVERY.md`](./FAILURE-RECOVERY.md) — procedimento de reconciliação manual é lazy-loaded só no caminho-de-erro.

## Flags

- `--no-transition` — quando passado, pula o **Step 4 inteiro** (não lista, não infere, não transiciona) e segue direto para o Step 5. Útil para fluxos em que o ticket já está no status correto ou quando o usuário quer apenas postar o comentário.

## Step 4 — Transição Jira (pós-PR)

Esta etapa transiciona o ticket Jira para o status que representa "PR aberto / aguardando teste" (tipicamente "Ready to Test"). Pulada inteira se `--no-transition` foi passado (ver seção `## Flags`).

### 4.1 — Resolver transition_id (cache → inferência → ambiguidade)

Lê `state.jira.transitions_resolved` — objeto keyed por `intent`. Exemplo de shape:

```
{
  "post-pr": {
    "transition_id": "31",
    "to_status": "Ready to Test",
    "resolved_at": "<ISO8601>",
    "ticket_key": "AIP-1234"
  }
}
```

**Cache hit:** se existe entrada para intent `"post-pr"` E `ticket_key` bate com o ticket atual (`state.jira.ticket`): usa `transition_id` cacheado direto, **pula inferência** e segue para 4.2.

**Cache miss:** invoca:

```
python3 plugins/engineering/scripts/jira-list-transitions.py --ticket KEY
```

Parseia stdout como JSON no contrato D10: `{ok, transitions: [{id, name, to_status}, ...]}`. Em `ok:false` ou exit não-zero: Relay the diagnostic output to the user (scripts emit en-US; translate when surfacing) e aborta o step.

**Inferência semântica (LLM, NÃO regex):** com a lista de transições em mãos, o agente determina qual transição tem `to_status` que representa semanticamente "PR aberto / aguardando teste". Candidates típicos: `Ready to Test`, `Em Teste`, `QA`, `In Review`. Este é o **único** passo gerativo deste skill — criatividade LLM fora deste ponto específico (template do comentário, escolha de campos, reformulação de mensagens, etc.) é **proibida**.

**Ambiguidade:** se a inferência produz zero candidatos com confiança alta OU múltiplos candidatos empatados, dispatcha `AskUserQuestion` listando **cada transição retornada como uma opção discreta** (rótulo: `<name> → <to_status>`) mais a opção `Cancelar` (default). A escolha do usuário vira a transição resolvida; `Cancelar` aborta o step sem mutação.

### 4.2 — Persistir resolução ANTES de executar

Persiste a resolução em `state.jira.transitions_resolved["post-pr"]` via `jq` atomic (read → mutate → temp → `mv`), com shape:

```
{
  "transition_id": "<id>",
  "to_status": "<to_status>",
  "resolved_at": "<ISO8601 UTC now>",
  "ticket_key": "<state.jira.ticket>"
}
```

A persistência acontece **ANTES** da chamada a `jira-transition.py` — assim, mesmo que a transição falhe na rede, o cache de resolução fica disponível para o próximo rerun (evita re-inferir).

### 4.3 — No-op idempotente

Antes de invocar `jira-transition.py`, compara o `to_status` resolvido com `state.jira.transitioned_to`. Se forem **iguais**: emite linha pt-BR `Transição já aplicada (no-op) — ticket já está em "<to_status>".` e pula a chamada ao script. Segue para Step 5.

### 4.4 — Executar transição

Caso contrário, invoca:

```
python3 plugins/engineering/scripts/jira-transition.py --ticket KEY --transition-id ID
```

Parseia stdout JSON: `{ok, transition_id, from, to}`.

- **Sucesso (`ok:true`):** persiste `state.jira.transitioned_to = <to>` via `jq` atomic. Segue para Step 5.
- **Falha (`ok:false` ou exit não-zero):** relatar o diagnóstico ao usuário (scripts emitem en-US; traduzir ao surfacing) e **aborta o step**. O comentário do Step 3 **já foi postado** no Jira e permanece intacto; **NÃO retentar** a transição automaticamente (evita estados inconsistentes). O usuário pode rerun manualmente ou transicionar via UI do Jira.


## Step 5 — Output final

Emite uma única linha pt-BR de sucesso, no estilo terse de `hspec-ship` (ex.: `PR aberto: <URL>`).

Formato:

```
Ticket <KEY> atualizado: comentário <comment_id> postado, transição aplicada → <to_status>
```

Quando `--no-transition` foi passado, substituir o sufixo de transição pelo texto literal `(transição pulada)`:

```
Ticket <KEY> atualizado: comentário <comment_id> postado (transição pulada)
```

Sem markdown, sem múltiplas linhas, sem mencionar paths internos, scripts, ou IDs de task hspec. Apenas: ticket key, `comment_id` retornado pelo Step 3, e status final (ou marcador de skip).

## Step 6 — Commit do sync via commit-task.sh (mandatório)

Após o Step 5 emitir a linha de sucesso, este skill **DEVE** materializar o sync como um commit atômico via `hspec commit run --stage=update-ticket`. Commit protocol: see `plugins/engineering/shared/COMMIT-PROTOCOL.md`.

### 6.1 — Autor do body source (REQUIRED)

Escreve `.hspec/tasks/<slug>/.commit-bodies/ticket.md` (overwrite a cada rerun) usando exatamente este template — body é **obrigatório** (decisão 3, sem fallback opcional):

```
# update-ticket: <slug>

## Ticket reference
- system: linear or jira or github
- id: TICKET-ID
- url: <url if available>

## Sync summary
<one paragraph: what changed in the ticket as a result of this sync; or "no remote change, local mirror refreshed">

## Local artifacts touched
- <path>
```

Preencher determinísticamente a partir do state:

- `system` — `jira` neste skill (futuras variantes podem emitir `linear`/`github`).
- `id` — `state.jira.ticket`.
- `url` — `<JIRA_URL>/browse/<TICKET>` se disponível, caso contrário omitir a linha.
- `Sync summary` — uma frase: comment_id postado + transição aplicada (ou "transição pulada" / "no-op").
- `Local artifacts touched` — lista de paths efetivamente mutados (`.hspec/tasks/<slug>/state.json` sempre; outros conforme o run).

### 6.2 — Invocar commit-task.sh

Executa:

```
hspec commit run \
  --stage=update-ticket \
  --subject="sync ticket TICKET-ID for <slug>" \
  --body-file=.hspec/tasks/<slug>/.commit-bodies/ticket.md
```

Defaults para `--type=chore`. Substituir `TICKET-ID` e `<slug>` pelos valores reais do state. o diagnóstico do script é emitido em en-US; o agente traduz ao relatar ao usuário; falha aborta o skill.

### 6.3 — assert-clean-tree.sh (truly-final)

Como **último passo absoluto** do skill, invocar:

```
hspec tree assert-clean
```

Se a árvore não estiver limpa após o commit, surface a saída verbatim e aborta — sinaliza artefato não trackeado que escapou do commit.

## Hard rules

1. **Status DEVE ser `shipped`** antes de executar qualquer step (gate D9). Se `state.status != "shipped"`, abortar com erro claro antes do Step 1.
2. **`jira.ticket` é obrigatório** em `state.json`. Sem ticket key, abortar — esta skill não infere nem prompta por ticket.
3. **Append-only**: nunca editar (`PUT`/`PATCH`) um comentário Jira existente. Sempre `POST` novo comentário (D6).
4. **`state.jira.updates[]` é a única fonte de verdade da idempotência**. Decisões de "já postado?" / "qual foi o último comment_id?" leem dessa lista — nunca consultar Jira como fonte primária.
5. **Inferência semântica de transição é o ÚNICO passo gerativo** desta skill. Geração do corpo do comentário segue template fixo de 4 seções; tudo mais é determinístico.
6. **`--no-transition` desliga APENAS o Step 4** — Steps 1, 2 e 3 (resolve, draft, post) executam normalmente.
7. **Diagnóstico dos scripts Python é emitido em en-US** — o agente traduz para pt-BR ao relatar ao usuário, sem reformatar, resumir ou engolir o conteúdo. Language policy: see `plugins/engineering/shared/LANGUAGE-POLICY.md`.
8. **Never run `git commit` directly** — proibido invocar `git commit`/`git commit -m`/`git commit --amend` ou qualquer variação manual. O commit do sync **DEVE** passar por `commit-task.sh --stage=update-ticket` com `--body-file` apontando para `.hspec/tasks/<slug>/.commit-bodies/ticket.md`. Após o commit, `assert-clean-tree.sh` é o truly-final step e do NOT pular sob nenhuma circunstância.

## File outputs

- `.hspec/tasks/<SLUG>/state.json` — mutado atomicamente via `jq`:
  - `jira.updates[]` ganha nova entrada `{comment_id, posted_at, transition_applied, transitioned_to}` (append-only).
  - `jira.transitions_resolved` pode ganhar nova entrada `{<status_name>: <transition_id>}` (cache de resolução).
  - `jira.transitioned_to` é atualizado para o status final aplicado (quando Step 4 executou com sucesso).
- `.hspec/tasks/<SLUG>/.update-ticket-comment.txt` — tempfile throwaway com o corpo do comentário rascunhado no Step 2 e consumido pelo Step 3. **NÃO commitar** (deve estar coberto por `.gitignore` ou removido após o post).

## Anti-patterns

- **Editar comentário existente** em vez de adicionar novo (viola append-only / D6).
- **Pular `AskUserQuestion` antes do draft** quando `jira.updates[]` já tem entradas — usuário precisa confirmar contexto incremental antes de postar.
- **Inventar conteúdo** fora do template fixo de 4 seções (resumo, mudanças, decisões, próximos passos).
- **Mencionar paths internos, nomes de scripts, ou task IDs hspec** no corpo do comentário Jira — comentário é voltado a stakeholders, não a engenheiros do plugin.
- **Transicionar sem postar comentário primeiro** — Step 4 depende do `comment_id` do Step 3 já estar persistido em `state.json`.
- **Hardcode de `transition_id`** sem usar/popular o cache em `jira.transitions_resolved` — quebra portabilidade entre projetos Jira.
- **Retentar transição automaticamente** após falha do Step 4 — pode duplicar transições ou mascarar erro de configuração.
- **Rodar `git commit` direto** (ou `git commit --amend`, `git add` + `git commit`, etc.) para materializar o sync — proibido; obrigatório passar por `commit-task.sh --stage=update-ticket` com `--body-file` populado.
- **Pular `assert-clean-tree.sh`** como truly-final step — mesmo em re-runs idempotentes (no-op de comment ou transição), a verificação final é mandatória.
