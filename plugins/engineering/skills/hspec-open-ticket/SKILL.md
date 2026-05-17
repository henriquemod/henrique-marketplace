---
name: hspec-open-ticket
description: Use when an active hspec task has no Jira ticket yet and the user wants to open one — abre um ticket Jira a partir do TASK.md atual, persiste `jira.ticket`/`summary`/`origin` no state da task e renomeia a pasta para `<TICKET>-<slug>` num commit dedicado. Cobre o cenário D4 B (ticket criado a partir da task). Cancelar é o default-safe na confirmação.
---

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

## Overview

`hspec-open-ticket` cria um ticket Jira para a task ativa quando ela ainda não tem um (cenário **D4 B**). É um wrapper determinístico em torno de:

1. `plugins/engineering/scripts/build-jira-issue-body.py` — monta o corpo do issue a partir dos artefatos hspec.
2. `plugins/engineering/scripts/jira-create-issue.py` — chama a API do Jira e devolve JSON `{ok, ticket, url, code?}`.
3. `git mv` — renomeia `.hspec/tasks/<slug>/` para `.hspec/tasks/<TICKET>-<slug-sem-data>/`.
4. Mutação atômica de `state.json` via `jq` (apenas o bloco `jira`; nenhuma transição de status — D9).

O skill **não** transiciona o status da task. Ele só anexa metadados Jira e renomeia a pasta.

## Required flag

`--project KEY` — chave do projeto Jira (ex.: `DEVX`). **Sem default.** Se o usuário não passar, recusa com pt-BR:

> `--project <KEY>` é obrigatório. Informe o projeto Jira de destino (ex.: `--project DEVX`).

## Pre-conditions

Coletar **todas** as falhas antes de abortar (collect-then-fail). Mensagens canônicas em pt-BR:

- **(a) Active task.** `.hspec/state.json` → `active_task` MUST ser não-nulo. Sem tarefa ativa, não há contexto para gerar o ticket.
- **(b) Status allowlist.** `.hspec/tasks/<slug>/state.json` → `status` MUST ser um de **`grilled`, `planned`, `implemented`, `audited`, `shipped`** (allowlist literal nesta ordem). Statuses anteriores (`initialized`, `grilling`) não têm material suficiente; `archived` está fora do escopo.
- **(c) Sem ticket prévio.** `state.json.jira.origin == null`. Se já houver ticket, recusa citando `jira.ticket` e `jira.origin` existentes e oriente o usuário a usar Jira diretamente.
- **(d) Working tree limpo.** `git status --porcelain` MUST estar vazio. Recusa pedindo `git commit` ou `git stash` antes — o rename via `git mv` não funciona em árvore suja e o commit final precisa ficar isolado (D4 cenário B).

## Steps

### 1. Preflight

Rodar as quatro checagens acima, **coletando** todas as falhas, e abortar com a lista completa de mensagens pt-BR se qualquer uma falhar. Não prosseguir parcialmente.

### 2. Gerar draft do body

Invocar:

```bash
plugins/engineering/scripts/build-jira-issue-body.py --slug <SLUG>
```

Capturar stdout como o body draft. Em paralelo, derivar um **summary implícito** a partir do `## Goal (agent interpretation)` do `TASK.md`: pegar a primeira linha não-vazia da seção, normalizar whitespace e truncar em ~120 caracteres. Resultado: uma única linha, sem newline final.

### 3. Confirmar com o usuário

Mostrar:

- `Project: <KEY>`
- `Summary: <SUMMARY>`
- Body draft (inline se ≤ 4000 chars; senão escrever em `.hspec/tasks/<slug>/.open-ticket-preview.md` e referenciar o caminho).

AskUserQuestion em pt-BR com três opções **nesta ordem**:

- **Cancelar** — default-safe; sai sem tocar em nada.
- **Editar** — aceita edits ao summary e/ou body; re-mostra o preview até `Criar` ou `Cancelar`.
- **Criar** — prossegue para o Step 4.

Em `Editar`: o loop é interno ao skill; não persistir edits em arquivo até `Criar`.

### 4. Criar o ticket no Jira

Escrever o body final num tmpfile (`mktemp`) e invocar:

```bash
plugins/engineering/scripts/jira-create-issue.py \
  --project <KEY> \
  --summary "<SUMMARY>" \
  --body-file <TMP>
```

Parsear stdout como JSON com campos `ok`, `ticket`, `url`, `code?` (per D10).

- Se `ok: false`: mapear `code` para mensagem pt-BR canônica, surface o erro e **abortar**. NO state mutation, NO rename, NO commit. O tmpfile é descartado.
- Se `ok: true`: prosseguir.

### 5. Persistir bloco `jira` em state (sem transição)

Atualizar `.hspec/tasks/<slug>/state.json` via `jq` em arquivo temporário + `mv` atômico (nunca in-place):

```json
{
  "jira": {
    "ticket": "<KEY>",
    "summary": "<SUMMARY>",
    "origin": "created-by-open-ticket"
  }
}
```

**Não chamar `hspec-state.sh transition`.** D9 proíbe mudanças de máquina de estado neste skill — só o bloco `jira` é mutado.

### 6. Rename de pasta + commit dedicado (D4 cenário B)

Computar o novo nome da pasta:

- Pegar o nome atual `<OLD>` (basename de `.hspec/tasks/<slug>/`).
- Strip do prefixo `YYYY-MM-DD-` se presente (regex `^\d{4}-\d{2}-\d{2}-`).
- Novo nome: `<TICKET>-<resto-do-slug>`.

Executar:

```bash
git mv .hspec/tasks/<OLD>/ .hspec/tasks/<NEW>/
```

Atualizar `.hspec/state.json` setando `active_task = "<NEW>"` via `jq` atomic write.

`git add .hspec/state.json` e commitar via HEREDOC:

```bash
git commit -m "$(cat <<'EOF'
[hspec/<NEW>] rename folder to ticket key

Linked Jira <TICKET>. Folder renamed from <OLD> to <NEW>.
EOF
)"
```

Subject literal: `[hspec/<NEW>] rename folder to ticket key`.

### 7. Reportar sucesso

Imprimir:

```
Ticket criado: <URL>
Próximo passo: <next-command>
```

Onde `<next-command>` vem de:

```bash
plugins/engineering/scripts/hspec-state.sh next-command <STATUS>
```

(O status não mudou; o helper só resolve o próximo comando válido para orientação do usuário.)

## Failure semantics

- **Step 4 falha** (`ok: false` ou exit não-zero): state intocado, sem rename, sem commit. Tmpfile descartado. Usuário pode re-rodar após resolver o erro.
- **Step 6 falha após Step 5** (state já gravou `jira.*`): surface o erro do `git mv` ou do `jq`, instruir rename manual (`git mv .hspec/tasks/<OLD>/ .hspec/tasks/<NEW>/` + update do `active_task`). Os campos `jira.*` já persistidos ficam — são corretos e serão commitados na próxima ação manual do usuário.

## Hard rules

1. **`Cancelar` é o default no AskUserQuestion.** A inércia precisa ser segura.
2. **Pre-condition allowlist estrita: `{grilled, planned, implemented, audited, shipped}`.** Qualquer outro status recusa.
3. **Working tree limpo é obrigatório.** `git status --porcelain` não-vazio → recusa antes de qualquer outra coisa.
4. **Sem mudança de máquina de estado (D9).** Nunca invocar `hspec-state.sh transition` neste skill. Apenas mutar o bloco `jira` via `jq`.
5. **Rename usa `git mv`, não `mv`.** O rename precisa estar staged para entrar no commit dedicado.
6. **Body draft sempre vem de `build-jira-issue-body.py`.** Nunca montar ADF ou markdown inline à mão.
7. **`--project` é obrigatório.** Sem default silencioso.
8. **Tmpfile do body é descartado em qualquer caminho de saída.** Sucesso ou falha, não deixa lixo em `/tmp`.

## Anti-patterns

- Chamar `hspec-state.sh transition` "para registrar que o ticket foi aberto" — viola D9.
- Tentar abrir ticket sem `--project` assumindo um default — viola hard rule 7.
- Renomear via `mv` em vez de `git mv` — quebra o staging e o commit dedicado.
- Persistir `jira.*` antes da resposta de sucesso do `jira-create-issue.py` — strands metadata em caso de falha.
- Montar o body do issue inline em vez de chamar `build-jira-issue-body.py` — quebra o contrato determinístico.
- Inlinar body > 4000 chars no chat — escrever em `.open-ticket-preview.md` e referenciar.
