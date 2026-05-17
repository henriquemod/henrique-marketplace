---
name: hspec-new-task
description: Use when starting a new engineering task with the hspec framework — no active task exists in .hspec/state.json and the user has a goal to spec out. Captures raw intent verbatim, agent-interpreted goal, scope hints, and open questions into TASK.md so the next command (hspec-grill) starts with a well-formed point of departure.
---

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

## Pre-conditions and state transitions

This skill is the entry point of the hspec flow — there is no prior task state to assert against. Instead, it bootstraps the workspace and registers a new active task.

> Nota: este skill **não** invoca a máquina de estado para uma transição (não há task ativa ainda). A validação de "task ativa em curso" é feita lendo `.hspec/state.json` diretamente após o bootstrap.

> Propagação de erros: o diagnóstico de qualquer script invocado abaixo é emitido em en-US (ver [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)); o agente traduz ao relatar ao usuário.

### Bootstrap

1. Run `plugins/engineering/scripts/init-hspec.sh --idempotent`.
   - Garante que `.hspec/` existe com a estrutura mínima (`.hspec/state.json` com `{"active_task": null}` se ausente, `.hspec/tasks/` etc.).
   - É idempotente: rodar múltiplas vezes não destrói estado existente.
   - Se falhar, propague a stderr e aborte.

2. Leia `.hspec/state.json`. Se `active_task` for não-nulo:
   - Leia `.hspec/tasks/<active_task>/state.json` para obter o `status` atual (via `plugins/engineering/scripts/hspec-state.sh get`).
   - Aborte com:

     > Já existe uma task ativa: `<slug>` (estado: `<status>`).
     >
     > Para finalizar, use `/engineering:hspec-audit`. Para abortar, use `/engineering:hspec-archive`. A regra do framework é uma task ativa por vez.

   - Não prossiga.

### Slug generation

3. Obtenha um título inicial (use o argumento de invocação se não-vazio; caso contrário, peça ao usuário uma frase curta descrevendo a task).

4. Run `plugins/engineering/scripts/gen-slug.sh "<title>"` para obter o slug determinístico (a parte `<kebab>` do nome). Use a stdout do script como o slug final — **não** reaplique qualquer transformação (lowercasing, dedup, kebab-casing, etc.) no slug retornado. Toda essa lógica vive dentro do script. O **prefixo** do diretório é decidido aqui no SKILL conforme a regra D4 (ver "Folder naming" abaixo): `TICKET-slug/` quando há ticket validado, `YYYY-MM-DD-slug/` caso contrário. O `gen-slug.sh` continua dono da normalização do slug — apenas o prefixo do diretório varia.

### Folder naming (D4 cenário A) — regra dura

> **Hard rule (pt-BR):** quando há ticket validado, o nome da pasta segue o padrão `TICKET-slug/`; quando não há, segue `YYYY-MM-DD-slug/`. Nunca persista o slug como dado em TASK.md nem em state.json (D4).

A mesma string usada como nome de diretório é também o valor de `active_task` em `.hspec/state.json`.

### Initial state write

Ao final do intake (após escrever `TASK.md`), grave o estado inicial da task escrevendo `.hspec/tasks/<dirname>/state.json` com:

```json
{
  "status": "initialized",
  "updated_at": "<ISO timestamp>",
  "jira": { ... }
}
```

O bloco `jira` é escrito atomicamente via `update_state_jira` (em `plugins/engineering/scripts/lib/jira_common.py`), que aceita chaves desconhecidas (forward-compat) — isto permite gravar o campo irmão `suggest_open_after_grill` ou `opted_out` ao lado de `origin` na mesma escrita.

Shapes possíveis do bloco `jira` na escrita inicial:

- **Com key fornecida (flag `--ticket` OU opção (a) `Já tenho a key`):**
  ```json
  "jira": {"ticket": "<KEY>", "summary": "<str-or-null>", "origin": "provided-at-new-task"}
  ```
  `suggest_open_after_grill` **NÃO** deve ser gravado (ou explicitamente `false`).

- **Opção (b) `Vou criar depois (no fim do grill)`:**
  ```json
  "jira": {"ticket": null, "summary": null, "origin": null, "suggest_open_after_grill": true}
  ```

- **Opção (c) `Não vou usar ticket`:**
  ```json
  "jira": {"ticket": null, "summary": null, "origin": null, "opted_out": true}
  ```
  `suggest_open_after_grill` **NÃO** deve ser gravado (ou explicitamente `false`).

> O enum de `jira.origin` permanece **fechado** literalmente como `{provided-at-new-task, created-by-open-ticket, null}`. **Não** introduza novos valores no enum. O sentinela "criar depois" é o campo irmão booleano `jira.suggest_open_after_grill=true`, não um valor de `origin`.

Esta é a criação inicial do arquivo de estado por-task — `hspec-state.sh` (state-machine) **não** é invocado para transição aqui, já que não há estado anterior. A partir das skills seguintes (`hspec-grill` em diante), todas as mudanças de status são feitas exclusivamente via `hspec-state.sh transition --to <next>`.

Em seguida, atualize `.hspec/state.json` com `{"active_task": "<dirname>"}` (onde `<dirname>` é `TICKET-slug` ou `YYYY-MM-DD-slug` conforme a regra acima).

### Post-conditions

- `.hspec/tasks/<slug>/TASK.md` existe e tem todas as quatro seções (Raw Intent, Goal, Scope, Open Questions).
- `.hspec/tasks/<slug>/state.json` tem `status: "initialized"`.
- `.hspec/state.json` tem `active_task: "<slug>"`.

Se algo estiver faltando ou inconsistente, surface o erro ao usuário e role back o diretório da task.

# hspec-new-task

## Overview

This skill is the entry point of the hspec workflow. It is intentionally lightweight — its only job is to capture **just enough** structured context that the grill can begin meaningfully. The grill is where deep exploration happens; this skill should not duplicate that work.

## Pre-conditions

1. Bootstrap the workspace by calling `plugins/engineering/scripts/init-hspec.sh --idempotent`. This creates `.hspec/` and `.hspec/state.json` (with `{"active_task": null}`) if missing, and is a no-op otherwise. relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) on failure.
2. Read `.hspec/state.json`. If `active_task` is non-null → abort with: "Task `<slug>` is currently active (state: <status>). Use `/engineering:hspec-audit` to finish it or `/engineering:hspec-archive` to abort before starting a new one."

## Inputs you collect

Ask the user a SHORT round of questions — at most 5 total. The aim is L2 minimal-viable context, not L3 deep exploration.

### Required — Raw intent

Capture the user's **own words** verbatim. If the user provided a one-liner with the command, that IS the raw intent — do not paraphrase it. If they did not, ask:

> "Em uma ou duas frases, o que você quer atingir com essa task? (vou guardar suas palavras literais.)"

### Required — Goal interpretation

Write 1–3 sentences of your own interpretation of the goal. Mark it clearly as agent interpretation. Do not over-reach — the grill will refine this.

### Optional — Scope hints

If the user already has a sense of "in" / "out" scope, capture it. If not, leave blank with a single italic line: `*A definir durante o grill.*`

### Optional — Open questions

Ask:

> "Tem alguma pergunta ou área de incerteza que você já sabe que vai precisar de discussão?"

If none, leave the section with `*Nenhuma identificada de cara — o grill vai descobrir.*`

## Slug proposal

Generate the slug deterministically by calling `plugins/engineering/scripts/gen-slug.sh "<title>"`, where `<title>` is a short human title derived from the goal (e.g. "evolve engineering plugin"). The script owns all normalization rules and collision handling — do not reimplement them here. relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) on failure.

Example: `gen-slug.sh "evolve engineering plugin"` → `2026-05-16-evolve-engineering-plugin`.

Show the proposed slug and let the user edit. The final slug becomes the directory name (`.hspec/tasks/<slug>/`).

## Invocation flags

### Optional — `--ticket KEY`

A skill aceita o flag opcional `--ticket <KEY>` na invocação. Quando presente:

1. **Validação local de formato.** A key DEVE casar com a regex literal `^[A-Z][A-Z0-9]+-[0-9]+$`. Em caso de mismatch, **abortar** com mensagem pt-BR pedindo o shape esperado, por exemplo:

   > A key informada não está no formato esperado. Use o padrão `PROJETO-123` (regex `^[A-Z][A-Z0-9]+-[0-9]+$`). Tente novamente.

2. **Validação remota opcional.** Chame `plugins/engineering/scripts/jira-get-issue.py --ticket KEY`:
   - Em `ok=true`: capture `summary` para o bloco `jira` em `state.json`.
   - Em **qualquer falha** (auth, rede, not-found, etc.): **não** falhe duro. Dispare `AskUserQuestion` em pt-BR com exatamente duas opções:
     - **`Continuar mesmo assim`** — persiste o ticket com `summary=null`.
     - **`Cancelar`** — aborta a criação da task.

3. **Persistência.** Grave o bloco `jira` em `state.json` com `origin: "provided-at-new-task"` conforme o shape "com key fornecida" descrito acima. **Não** grave `suggest_open_after_grill` (ou explicitamente `false`).

### Fallback `AskUserQuestion` quando o flag está ausente

Quando `--ticket` **não** é passado, o skill DEVE perguntar via `AskUserQuestion` com exatamente três opções (pt-BR):

- **(a) `Já tenho a key`** — input free-form. A key é validada pela mesma regex `^[A-Z][A-Z0-9]+-[0-9]+$` (mismatch → reabra a pergunta com mensagem de formato). Em seguida, segue **o mesmo fluxo de validação remota** do flag (chamada a `jira-get-issue.py`, mesmo fallback `Continuar mesmo assim` / `Cancelar`). Persistência idêntica à do flag: `jira.origin="provided-at-new-task"`, sem `suggest_open_after_grill`.

- **(b) `Vou criar depois (no fim do grill)`** — nenhum ticket é persistido agora. O bloco `jira` é gravado com `ticket=null`, `summary=null`, `origin=null`, **e** o campo irmão booleano `jira.suggest_open_after_grill=true`. Esse campo irmão (e **não** um novo valor do enum `origin`) é o sentinela que skills downstream vão ler para sugerir abertura de ticket ao fim do grill. O enum `jira.origin` permanece fechado em `{provided-at-new-task, created-by-open-ticket, null}` — não amplie.

- **(c) `Não vou usar ticket`** — nenhum ticket é persistido. `jira.origin=null`, `jira.suggest_open_after_grill` **NÃO** deve ser gravado (ou explicitamente `false`), e `jira.opted_out=true` é persistido para silenciar sugestões futuras.

## What you write

After capturing inputs and confirming the slug:

1. Decida o `<dirname>` do diretório da task aplicando a regra D4:
   - Com ticket validado (flag ou opção (a)): `<dirname> = "<TICKET>-<slug>"` (pattern `TICKET-slug`).
   - Sem ticket validado (opções (b) e (c)): `<dirname> = "<YYYY-MM-DD>-<slug>"`.
2. Create directory `.hspec/tasks/<dirname>/`.
3. Write `TASK.md` (format below).
4. Write `.hspec/tasks/<dirname>/state.json` com `status: "initialized"`, `updated_at: "<ISO timestamp>"` e o bloco `jira` no shape correspondente (ver "Initial state write" acima). Esta é a criação inicial do arquivo de estado por-task — o state-machine script não é invocado aqui.
5. Update `.hspec/state.json` with `{"active_task": "<dirname>"}`.
6. Output: "Task `<dirname>` criada. Próximo passo: `/engineering:hspec-grill`."

## Final step — commit and assert clean tree

Once `TASK.md` and both `state.json` files have been written **and the user did not cancel the flow**, perform these steps in order. This is the truly-final phase of the skill.

### 1. (Optional) Author a commit body

If the user provided non-trivial intent worth capturing in the commit message, author a body file at `.hspec/tasks/<dirname>/.commit-bodies/new-task.md` using this template:

```markdown
# new-task: <slug>

## Raw intent
<one-line paraphrase of the user's raw intent>

## Files created
- .hspec/tasks/<dirname>/TASK.md
- (any other files this skill created)
```

The body is **optional** for `new-task` — skip it for trivial scaffolds. When present, it MUST live at the exact path `.hspec/tasks/<dirname>/.commit-bodies/new-task.md`.

### 2. Invoke `commit-task.sh`

Run:

```bash
plugins/engineering/scripts/commit-task.sh \
  --stage=new-task \
  --subject="scaffold task <slug>"
```

When the body file from step 1 exists, append `--body-file=.hspec/tasks/<dirname>/.commit-bodies/new-task.md`. Do **NOT** pass `--type` — it defaults to `chore`, which is correct for new-task.

If `commit-task.sh` exits non-zero, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and stop. Do not retry with raw `git commit`.

### 3. Assert clean tree (truly-final)

As the last action of this skill, invoke:

```bash
plugins/engineering/scripts/assert-clean-tree.sh
```

If it exits non-zero, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and stop — do **NOT** fall back to `git add` + `git commit`.

## TASK.md format

```markdown
# TASK: <slug>

**Created:** YYYY-MM-DD

## Raw Intent

<user's exact words, unedited — preserve line breaks, quotes, emphasis>

## Goal (agent interpretation)

<1-3 sentences — your reading of what the user wants, clearly marked as your reading not theirs>

## Scope

**In:**
- <bullets or *A definir durante o grill.*>

**Out:**
- <bullets or *A definir durante o grill.*>

## Open Questions (for grill)

- <bullets or *Nenhuma identificada de cara — o grill vai descobrir.*>
```

## State oracle

`TASK.md` does **not** carry a `Status:` field. The single source of truth for task status is `.hspec/tasks/<slug>/state.json`, managed exclusively by `plugins/engineering/scripts/hspec-state.sh`. To read the current status, call `hspec-state.sh get` — never infer it from `TASK.md` or any other document.

## Hard rules

1. **Raw intent is verbatim.** No paraphrasing, no smoothing. If the user typed in pt-BR with typos, keep the typos. The grill will use this as the ground truth of original intent.

2. **Goal is clearly marked as interpretation.** Future audits compare Raw Intent vs Goal — if you smuggle interpretation into Raw Intent, you destroy that audit signal.

3. **Do not over-question.** Maximum 5 questions, prefer 2-3. The grill is where deep questioning happens.

4. **Do not start exploring the codebase yet.** That's the grill's job. This skill is purely intake.

5. Never run git commit, git commit --amend, or git add followed by git commit. Always commit through commit-task.sh --stage=new-task. If commit-task.sh rejects your invocation, read its diagnostic output (scripts emit en-US) and re-invoke with the correction.

6. If the user cancels the new-task flow before any file is written, do NOT invoke commit-task.sh and do NOT invoke assert-clean-tree.sh. There is nothing to commit; no tree mutation occurred. This is the only valid no-commit exit from this skill.

## Anti-patterns

- ❌ Asking "what files will you touch?" — that's an implementation detail, not intake.
- ❌ Rewriting raw intent to be "clearer" — destroys the audit signal.
- ❌ Skipping the slug confirmation — the slug is the user's task identifier for the whole lifecycle.
- ❌ Creating `TASK.md` before the user confirms the slug — leaves orphan directories on cancellation.
