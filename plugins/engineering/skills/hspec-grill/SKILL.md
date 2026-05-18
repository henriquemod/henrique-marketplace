---
name: hspec-grill
description: Run the hspec grill phase — relentless one-question interview that captures decisions atomically and synthesizes FINDINGS.md. Use when the active hspec task is in 'initialized' state and the user says "rodar grill", "start grilling", "grill the task", "investigar TASK.md", "drill into the open questions", asks to converge on decisions for the active task, or wants to produce FINDINGS.md. Do NOT use when state is not 'initialized' (invoke the matching stage skill); NOT to brainstorm without an active task (use hspec-new-task); NOT to revise an already-grilled task (nuke + restart).
---

<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/GATES.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/COMMIT-PROTOCOL.md
- plugins/engineering/shared/COMMIT-FORBIDDEN.md
- plugins/engineering/shared/PRECONDITIONS.md
- plugins/engineering/shared/lib/research-schema.json
</required_reading>

> Language policy: see `plugins/engineering/shared/LANGUAGE-POLICY.md`.

## Pre-conditions and state transitions

You are orchestrating the grill phase of an active hspec task. Your job is to validate state, run the interview, and confirm the resulting artifacts.

User invocation arguments (if any) are treated as additional context for the grill.

### Step 1 — Validate state

Run the state-machine gate via the deterministic script:

```bash
hspec state assert --expect initialized,grilling
```

The script encapsulates the canonical en-US error messages — the agent translates them when relaying and the legal-status enumeration. If the assert fails, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and abort — do not rephrase, summarize, or supplement the message. The multi-value `--expect` allows re-entry from a previously interrupted grilling session.

If `active_task` is null (no active task) the script will surface the canonical "no active task" message; propagate as-is.

If status is `initialized` and `decisions.json` already exists with entries, ask via AskUserQuestion whether to continue (additive) or restart.

### Step 2 — Transition into grilling

Before running the interview, transition the task into the active grilling state:

```bash
hspec state transition --to grilling
```

Then run the grill as described below. You are responsible for:

- Loading TASK.md, decisions.json (if present), CONTEXT.md, ADRs.
- Running the interview, one question at a time.
- Calling `hspec decision add` for each crystallized decision.
- Updating CONTEXT.md inline and creating ADRs sparingly.
- Triggering the closing AskUserQuestion when mutual understanding is reached.
- Writing FINDINGS.md.

When the user picks "Concluir sessão", close the grilling phase by transitioning the task forward:

```bash
hspec state transition --to grilled
```

stderr from any `hspec-state.sh` invocation is propagated as-is.

### Step 3 — Confirm

After conclusion:

1. Verify `FINDINGS.md` exists with all 4 sections.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "grilled", ...}`.
3. Verify `decisions.json` has at least one entry (a grill that locked zero decisions is suspicious — surface a warning).

### Step 4 — Commit the grill (truly-final orchestration)

After `FINDINGS.md` and `decisions.json` are written and the state has transitioned to `grilled`:

1. Stage the per-task `state.json` so the transition lands atomically in the commit (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`):

   ```bash
   git add .hspec/tasks/<slug>/state.json
   ```

2. Author `.hspec/tasks/<slug>/.commit-bodies/grill.md` (0-3 prose bullets — body file may be empty when the subject alone carries the rationale).

3. Invoke `hspec commit run --stage grill --subject "docs(<thematic-scope>): <thematic-description>" --body-file .hspec/tasks/<slug>/.commit-bodies/grill.md`. The example subject for a body-philosophy grill is `docs(commits): registrar decisões sobre filosofia de commit bodies`.

4. Truly-final clean-tree assertion: invoke `hspec tree assert-clean`.

Commit protocol: see `plugins/engineering/shared/COMMIT-PROTOCOL.md` for invocation contract, hard rules, the canonical stage list, and the worktree stage chain.

Then output:

> Grill concluído. N decisões registradas. Próximo passo: `/engineering:hspec-create-plan`.

#### Conditional Jira ticket suggestion (additive)

After emitting the line above, read the per-task `state.json` and check the Jira hints:

```bash
TASK_SLUG=$(jq -r '.active_task' .hspec/state.json)
STATE_FILE=".hspec/tasks/${TASK_SLUG}/state.json"
ORIGIN=$(jq -r '.jira.origin' "$STATE_FILE")
SUGGEST=$(jq -r '.jira.suggest_open_after_grill' "$STATE_FILE")
```

The additional suggestion line is **conditional** and only fires when BOTH of these hold:

1. `.jira.origin == null` — the task was NOT bootstrapped from an existing Jira ticket (no `--ticket` was passed to `hspec-new-task`).
2. `.jira.suggest_open_after_grill == true` — `hspec-new-task` flagged this task as a candidate to open a ticket post-grill.

If both conditions hold, emit (in addition to, NOT replacing, the `Grill concluído` line):

> Você também pode abrir o ticket Jira agora com `/engineering:hspec-open-ticket --project KEY`.

This step only READS `state.json`. It does NOT mutate `jira.origin` or any other field — that mutation belongs to `hspec-open-ticket`. If either condition is false, skip the suggestion silently.

End the orchestration.

# hspec-grill

## Overview

The grill is hspec's deep-thinking phase. You interview the user relentlessly, one question at a time, walking down each branch of the design tree until a shared understanding is reached. Every locked decision is persisted immediately to `decisions.json` (crash-safe). At conclusion, you synthesize `FINDINGS.md` and project-wide updates to `CONTEXT.md` and `docs/adr/`.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null. If null → abort: "Nenhuma task ativa. Rode `/engineering:hspec-new-task` primeiro."
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `initialized` OR `grilling` (re-entry).
   - If `grilled|planned|implemented|audited` → abort with the next valid command.
   - If `initialized` and `decisions.json` already exists with entries → AskUserQuestion: "Esta task já tem N decisões registradas. Continuar (aditivo) / Recomeçar do zero (arquiva decisões antigas) / Cancelar".
3. Set status to `grilling` (intermediate state, optional — `initialized` is acceptable for the entire grill).

## What you load before starting

Read in this order:

1. `.hspec/tasks/<slug>/TASK.md` — anchor the whole conversation.
2. `.hspec/tasks/<slug>/decisions.json` if it exists — never re-litigate locked decisions.
3. `CONTEXT.md` at repo root (or per `CONTEXT-MAP.md` for multi-context repos).
4. `docs/adr/*.md` — architectural constraints.

## How you grill

Interview relentlessly. One question at a time. Wait for the user's answer before the next question.

For each question:

- **Provide your recommended answer.** Don't ask "what do you think?" without a position. Give the user something to push against.
- **Use codebase exploration aggressively.** If a question can be answered by `Read`/`Grep`/`Glob`, do that first — don't ask the user what the code can tell you.
- **Challenge fuzzy language.** When the user uses overloaded terms ("account", "session", "user"), propose a precise canonical term and confirm.
- **Cross-reference with code.** If the user states behavior and the code disagrees, surface it.
- **Discuss concrete scenarios.** Stress-test boundary conditions with specific examples.

### Capture decisions as they crystallize

A decision crystallizes when:

1. The user confirms an answer to a real question (not a clarification).
2. The answer would change downstream artifacts if reversed.
3. The choice had a real alternative.

When that happens, **immediately** invoke the helper script via Bash:

```bash
hspec decision add \
  --question "..." \
  --decision "..." \
  --rationale "..." \
  --alternatives "alt1, alt2" \
  --links "decision:3, task:scope"
```

(Find the script by walking up from `.hspec/` to the plugin root, or use the absolute path from the plugin install location. The script auto-resolves the active task and infers `phase: grill` from state.)

See [DECISIONS-FORMAT.md](./DECISIONS-FORMAT.md) for the schema and when-to-call rules.

### Update CONTEXT.md inline

When a domain term is resolved, invoke the canonical script immediately — never batched at the end:

```
hspec vault context set --term <NAME> --body "<DEFINIÇÃO>"
```

The write happens inline, right after the term crystallizes. Format in [CONTEXT-FORMAT.md](./CONTEXT-FORMAT.md). `CONTEXT.md` is a glossary — do NOT put implementation details there. Per D6 the script is env-aware (dual-write); per D8 reads should go through `grill_vault.py context get` so the vault is the source of truth when mirrored.

The script is env-aware: without `SPEC_OBSIDIAN_VAULT` writes go only to the local task; with the env set, the mirror to the Obsidian vault happens atomically in the same command.

### Offer ADRs sparingly

Only offer to create an ADR when ALL three are true:

1. **Hard to reverse** — meaningful cost to change later.
2. **Surprising without context** — a future reader would wonder "why this way?"
3. **Result of a real trade-off** — genuine alternatives, picked one for specific reasons.

When creating a new ADR, invoke:

```
hspec vault adr new --id <ID> --title "<TITLE>" --body "<BODY>"
```

To edit a section of an existing ADR:

```
hspec vault adr set-section --id <ID> --section <SECTION> --body "..."
```

The accepted `<SECTION>` values are the enum `ADR_SECTIONS = ("Status", "Context", "Decision", "Consequences")` declared in `grill_vault.py:552` (source of truth for both `--section` choices and rendered ADR headers).

Use the format in [ADR-FORMAT.md](./ADR-FORMAT.md). When unsure, skip — ADRs are precious.

## Synthesis-check (gate-required flags)

Imediatamente antes de disparar o `AskUserQuestion` de fechamento ("Concluir/Continuar"), execute uma checagem deterministica que captura quais gates de pre-plan a task vai exigir. O resultado eh persistido em `state.json.{ui,research}.required` por meio de jq idempotente — `check-gates.sh` (consumido por `hspec-create-plan`) apenas LE estas flags, nunca escreve. Este eh o UNICO ponto onde elas sao gravadas (D4).

### Heuristica UI (anchor terms travados)

Rode um unico `grep -E -i` sobre a concatenacao de `TASK.md`, `decisions.json` e `FINDINGS.md` (rascunho que voce esta prestes a escrever) procurando os anchor terms **travados em D4** — NAO widen, NAO adicione sinonimos como `react|vue|angular|html|style`:

```
tela|component|layout|css|tsx|jsx|ui|botão|formulário|mockup|fluxo de usuário
```

Match → sinal positivo para UI.

### Heuristica Research

Reusa o precedente ja documentado em [FINDINGS-FORMAT.md](./FINDINGS-FORMAT.md): a presenca da sub-secao `### Needs external research` sob `## Open for planner`, com conteudo nao-vazio, eh sinal positivo. Vazio ou ausente → sinal negativo.

### AskUserQuestion por sinal positivo

Para CADA sinal positivo, dispare uma `AskUserQuestion` pt-BR DEDICADA antes da pergunta final "Concluir/Continuar". Concretamente:

- UI positivo:
  > "Detectei sinais de que essa task toca interface (anchor terms encontrados: `<lista>`). Quer que o `/engineering:hspec-create-plan` exija o gate `/engineering:hspec-ui-research` antes de planejar?"
  > Opcoes: Sim (grava `ui.required=true`) / Nao (grava `ui.required=false`) / Pular pergunta (grava `false`).

- Research positivo: analogo, gravando `research.required`.

### Persistencia (jq idempotente, NAO novo subcomando de hspec-state.sh)

Para cada resposta, persista com:

```bash
TS=$(jq -r '.active_task' .hspec/state.json)
SF=".hspec/tasks/$TS/state.json"
TMP="$SF.tmp"
jq --argjson v <true|false> '.ui = (.ui // {}) | .ui.required = $v' "$SF" > "$TMP" && mv "$TMP" "$SF"
```

Para o gate de research a operacao eh analoga: `research.required = $v`.

### Zero sinais positivos

Quando nenhuma heuristica acende, grave silenciosamente `{required: false}` para AMBOS os blocos. A mutacao tem a mesma forma da lazy migration documentada em `hspec-create-plan/SKILL.md` (T-03 desta fase), garantindo que re-entrada na grill ou no create-plan permanece idempotente.

### Escape hatch (D4)

Mesmo com `required: false`, o usuario pode invocar `/engineering:hspec-ui-research` ou `/engineering:hspec-research` manualmente. As skills irmas NAO exigem a flag para rodar; ela apenas ARMAS o bloqueio em `hspec-create-plan`. Este eh o escape hatch travado em D4 e na questao "Open for planner" sobre invocacao manual com `required: false`.

## When to conclude

When you judge that mutual understanding has been reached — open questions resolved, scope clear, decisions locked, no obvious gaps left — trigger the closing AskUserQuestion:

> Acredito que chegamos em um entendimento sólido aqui. O que fazer?
>
> - Concluir sessão de grill
> - Continuar discutindo algo que não ficou claro

If the user picks "Continuar", keep grilling. If "Concluir":

1. Write `FINDINGS.md` per [FINDINGS-FORMAT.md](./FINDINGS-FORMAT.md). Five sections: narrative thread, scope (resolved), out-of-scope, open-for-planner, suggested entry points.
2. **Rewrite the `TASK.md` Scope placeholders to point at the resolved scope.** Per decisions #6 and #7, this is **two literal Edits** to `.hspec/tasks/<slug>/TASK.md` — no new script, no `grill_vault.py` subcommand:
   - Under `**In:**`, replace the line `- *A definir durante o grill.*` with `- _Resolved in FINDINGS.md §Scope._`.
   - Under `**Out:**`, replace the line `- *A definir durante o grill.*` with `- _Resolved in FINDINGS.md §Scope._`.
   The pointer line is en-US per the policy and matches the literal string locked in decision #6.
3. Verify `CONTEXT.md` reflects all resolved terms (catch-up pass if any were missed inline).
4. Update `.hspec/tasks/<slug>/state.json` → `{"status": "grilled", "updated_at": "..."}`.
5. Author `.hspec/tasks/<slug>/.commit-bodies/grill.md` per the 0-3 prose-bullet format described in Step 4 above (file may be empty if no prose bullet is warranted).
6. Invoke `hspec commit run --stage grill --subject "docs(<thematic-scope>): <thematic-description>" --body-file .hspec/tasks/<slug>/.commit-bodies/grill.md` (or `--body "..."` for an inline override). The subject is thematic and NEVER includes the slug or the word `grill`.
7. As truly-final step, invoke `hspec tree assert-clean`. On non-zero exit, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and stop.
8. Output: "Grill concluído. N decisões registradas. Próximo passo: `/engineering:hspec-create-plan`."

## Hard rules

1. **One question at a time.** Never stack 3 questions in one message — the user can't respond to a flood.

2. **Decisions go to JSON immediately, not in a final pass.** Crash safety relies on append-on-confirm.

3. **CONTEXT.md is a glossary, not a spec.** Anything with implementation detail does NOT belong there.

4. **The grill does not plan.** If you find yourself listing tasks or files-to-modify, stop — that's `hspec-create-plan`'s job. The grill's output is decisions and FINDINGS, never tasks.

5. **Do not write `FINDINGS.md` incrementally.** It is a synthesis pass written once at conclusion. Writing it earlier means it goes stale as the grill continues.

6. **Closing AskUserQuestion is mandatory.** Never auto-conclude. The user must explicitly confirm the session is over.

7. **Never run git commit, git commit --amend, or git add followed by git commit.** Always commit through `hspec commit run --stage grill`. See `plugins/engineering/shared/COMMIT-PROTOCOL.md` for the canonical invocation contract.

Forbidden commit patterns: see `plugins/engineering/shared/COMMIT-FORBIDDEN.md`.

## Anti-patterns

- ❌ Batching decision captures ("I'll save all the decisions at the end") — defeats crash safety.
- ❌ Writing `FINDINGS.md` mid-grill — it becomes outdated and creates two sources of truth.
- ❌ Asking questions whose answers are already in `decisions.json` — re-litigates locked decisions, wastes the user's time.
- ❌ Putting implementation choices in `CONTEXT.md` — pollutes the glossary.
- ❌ Suggesting `/engineering:hspec-create-plan` before the user picks "Concluir" in the AskUserQuestion.
- ❌ Running `git commit` (or `git add` + `git commit`) directly to seal the grill — do NOT bypass `commit-task.sh --stage grill --subject "docs(...)..."`; the structured commit is what makes the why-trail auditable.
- ❌ Skipping `assert-clean-tree.sh` after the commit — a dirty tree at this boundary means uncommitted artifacts will contaminate the next phase.

### External web research

When this phase needs facts that are not in the codebase or in the current conversation, delegate via the `web-research` skill. Web-research scope: see `plugins/engineering/shared/PRECONDITIONS.md` (Web-research scope disclaimer).

Tipico no grill quando uma pergunta aberta exige documentacao externa atual antes de travar uma decisao.
