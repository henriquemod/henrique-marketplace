---
name: hspec-new-task
description: Use when bootstrapping a new hspec task — captures raw intent verbatim, agent goal, scope, and open questions into TASK.md so hspec-grill has a well-formed start. WHEN .hspec/state.json has active_task=null and user has a goal to spec. Trigger phrases: "começar nova task hspec", "abrir task nova no hspec", "spec out a new engineering task", "create a new hspec task", "spin up a new task", or raw goal with no active_task. Não acione/Do NOT trigger when a task is already active (use hspec-grill or stage skill), to file a bug from a GitHub issue (use github-to-jira-bug), or to resume a task.
---

<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/PRECONDITIONS.md
</required_reading>

> Language policy: see `plugins/engineering/shared/LANGUAGE-POLICY.md`.

## Pre-conditions and state transitions

Preconditions: see `plugins/engineering/shared/PRECONDITIONS.md`. Stage-specific notes for this skill:

This skill is the entry point of the hspec flow — there is no prior task state to assert against. Instead, it bootstraps the workspace and registers a new active task.

> Nota: este skill **não** invoca a máquina de estado para uma transição (não há task ativa ainda). A validação de "task ativa em curso" é feita lendo `.hspec/state.json` diretamente após o bootstrap.

### Bootstrap

1. Resolve the repository root first with `git rev-parse --show-toplevel`. If it fails, abort: this skill must run inside a git repository because the final step is an hspec commit.
2. Run `plugins/engineering/scripts/init-hspec.sh --idempotent` with the repo root as the working directory.
   - `init-hspec.sh` is intentionally **cwd-scoped**. It does NOT walk up to an existing `.hspec/`; the caller must point it at the repo root explicitly.
   - Garante que `.hspec/` existe com a estrutura mínima (`.hspec/state.json` com `{"active_task": null}` se ausente, `.hspec/tasks/` etc.).
   - É idempotente: rodar múltiplas vezes não destrói estado existente.
   - Se falhar, propague a stderr e aborte.

3. Leia `.hspec/state.json` no repo root. Se `active_task` for não-nulo:
   - Leia `.hspec/tasks/<active_task>/state.json` para obter o `status` atual (via `hspec state get`).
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

Shapes possíveis do bloco `jira` na escrita inicial (Shape A com key fornecida, Shape B "criar depois", Shape C opted-out) e o enum fechado de `jira.origin` vivem em `plugins/engineering/shared/JIRA-SHAPES.md` — consulte aquele arquivo como fonte autoritativa antes de gravar.

Esta é a criação inicial do arquivo de estado por-task — ``hspec state`` (state-machine) **não** é invocado para transição aqui, já que não há estado anterior. A partir das skills seguintes (`hspec-grill` em diante), todas as mudanças de status são feitas exclusivamente via ``hspec state` transition --to <next>`.

Em seguida, atualize `.hspec/state.json` com `{"active_task": "<dirname>"}` (onde `<dirname>` é `TICKET-slug` ou `YYYY-MM-DD-slug` conforme a regra acima).

### Post-conditions

- `.hspec/tasks/<slug>/TASK.md` existe e tem todas as quatro seções (Raw Intent, Goal, Scope, Open Questions).
- `.hspec/tasks/<slug>/state.json` tem `status: "initialized"`.
- `.hspec/state.json` tem `active_task: "<slug>"`.

Se algo estiver faltando ou inconsistente, surface o erro ao usuário e role back o diretório da task.

# hspec-new-task

## Overview

This skill is the entry point of the hspec workflow. It is intentionally lightweight — its only job is to capture **just enough** structured context that the grill can begin meaningfully. The grill is where deep exploration happens; this skill should not duplicate that work.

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

Generate the slug deterministically by calling `plugins/engineering/scripts/gen-slug.sh "<title>"`, where `<title>` is a short human title derived from the goal (e.g. "evolve engineering plugin"). The script owns all normalization rules and collision handling — do not reimplement them here. Relay its diagnostic output to the user on failure.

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

If the user provided non-trivial intent worth capturing in the commit message, author a body file at `.hspec/tasks/<dirname>/.commit-bodies/new-task.md` using 0-3 prose bullets:

```markdown
- Captures the user's raw intent verbatim so the grill starts from the original request.
- Seeds the task as initialized and records it as the active task for the workflow.
- Preserves any ticket choice that should influence the next hspec stages.
```

The body is **optional** for `new-task` — skip it for trivial scaffolds. When present, it MUST live at the exact path `.hspec/tasks/<dirname>/.commit-bodies/new-task.md`.

### 2. Stage the exact files created in this run

From the repo root, stage the precise artifacts this skill created before invoking `hspec commit run`:

```bash
git add .hspec/state.json .hspec/config.json
git add .hspec/tasks/<dirname>/TASK.md .hspec/tasks/<dirname>/state.json
```

If Step 1 wrote `.hspec/tasks/<dirname>/.commit-bodies/new-task.md`, stage it too:

```bash
git add .hspec/tasks/<dirname>/.commit-bodies/new-task.md
```

`hspec commit run` does **not** auto-stage and now exits `24` when the index is empty.

### 3. Invoke ``hspec commit run``

Run:

```bash
hspec commit run \
  --stage=new-task \
  --subject="chore(task): scaffold intake artifacts"
```

When the body file from step 1 exists, append `--body-file=.hspec/tasks/<dirname>/.commit-bodies/new-task.md`. Do **NOT** pass `--type` — it defaults to `chore`, which is correct for new-task.

If ``hspec commit run`` exits non-zero, relay its diagnostic output and stop. Do not retry with raw `git commit`. Commit protocol: see `plugins/engineering/shared/COMMIT-PROTOCOL.md`.

### 4. Assert clean tree (truly-final)

As the last action of this skill, invoke:

```bash
hspec tree assert-clean
```

If it exits non-zero, relay its diagnostic output and stop — do **NOT** fall back to `git add` + `git commit`.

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
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- <bullets or *Nenhuma identificada de cara — o grill vai descobrir.*>
```

## Hard rules

1. **Raw intent is verbatim.** No paraphrasing, no smoothing. If the user typed in pt-BR with typos, keep the typos. The grill will use this as the ground truth of original intent.

2. **Goal is clearly marked as interpretation.** Future audits compare Raw Intent vs Goal — if you smuggle interpretation into Raw Intent, you destroy that audit signal.

3. **Do not over-question.** Maximum 5 questions, prefer 2-3. The grill is where deep questioning happens.

4. **Do not start exploring the codebase yet.** That's the grill's job. This skill is purely intake.

5. Never run git commit, git commit --amend, or git add followed by git commit. Always commit through `hspec commit run` --stage=new-task. If `hspec commit run` rejects your invocation, read its diagnostic output (scripts emit en-US) and re-invoke with the correction.

6. If the user cancels the new-task flow before any file is written, do NOT invoke `hspec commit run` and do NOT invoke `hspec tree assert-clean`. There is nothing to commit; no tree mutation occurred. This is the only valid no-commit exit from this skill.

## Anti-patterns

- ❌ Asking "what files will you touch?" — that's an implementation detail, not intake.
- ❌ Rewriting raw intent to be "clearer" — destroys the audit signal.
- ❌ Skipping the slug confirmation — the slug is the user's task identifier for the whole lifecycle.
- ❌ Creating `TASK.md` before the user confirms the slug — leaves orphan directories on cancellation.
