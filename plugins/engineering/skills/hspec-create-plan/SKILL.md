---
name: hspec-create-plan
description: Generate an executable plan for a grilled hspec task. Auto-detects single vs multi-phase; runs a 3-iteration revision loop with parallel feasibility + alignment judges. Requires an active task in 'grilled' state. Accepts --skip-ui-phase / --skip-research to bypass blocking gates explicitly.
---

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

## Pre-conditions and state transitions

Before doing any planning work, validate state and transition into `planning`:

1. **Assert the gate.** Invoke:

   ```bash
   plugins/engineering/scripts/hspec-state.sh assert --expect grilled,planning
   ```

   The script reads `.hspec/state.json` to locate the active task and validates its status; re-entry from a prior `planning` session is allowed. If no task is active or status is unexpected, it exits non-zero. relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) (pt-BR messages are canonical inside the script) and abort.

2. **Transition the task state to `planning` at skill start** by invoking:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planning
   ```

   relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)); abort the skill on non-zero exit.

3. **Re-entry on `grilled` with existing `PLAN.md`** → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva PLAN.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".

4. **Backward edge.** The only legal regression from `planning` is `transition --to grilled` (on user abort or BLOCK acceptance to re-grill):

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to grilled
   ```

5. **Forward edge.** On success (both judges PASS or user-forced acceptance), transition to `planned`:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planned
   ```

   relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)).

# hspec-create-plan

## Overview

This skill is the orchestrator for the planning phase. It does not write plans itself — it dispatches subagents and runs the revision loop. Plans are emitted in the canonical format documented in [PLAN-FORMAT.md](./PLAN-FORMAT.md) (YAML frontmatter at the top + `<task>` XML blocks under `## Tasks`). The output is one of:

- **Single-plan mode:** `.hspec/tasks/<slug>/PLAN.md` plus `plan-reviews/iter-N/`.
- **Multi-phase mode:** `.hspec/tasks/<slug>/ROADMAP.md` plus `phases/NN-<slug>/PLAN.md` and `phases/NN-<slug>/plan-reviews/iter-N/` per phase.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. The command (`/engineering:hspec-create-plan`) already ran `plugins/engineering/scripts/hspec-state.sh assert --expect grilled,planning` at Step 1; if you arrive here the gate has passed. relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) to the user on failure (no manual whitelist enumeration).
3. If re-entry on `grilled` with existing `PLAN.md` → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva PLAN.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".
4. **Transition the task state to `planning` at skill start** by invoking:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planning
   ```

   relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)); abort the skill on non-zero exit.

## Inputs to load

1. `TASK.md`, `decisions.json`, `FINDINGS.md` from the task folder.
2. `CONTEXT.md` at repo root.
3. `docs/adr/*.md`.

## Step 1 — Decomposition

Dispatch the `plan-decomposer` subagent with all inputs inlined. It returns:

```json
{
  "decomposition": "single" | "multi",
  "rationale": "...",
  "phases": [...]
}
```

Show the user the proposed shape via AskUserQuestion:

> Detectei N fase(s): [resumo]. O que fazer?
>
> - Confirmar
> - Forçar single-plan
> - Editar fases

If "Editar fases" → fall back to a short conversation to adjust, then proceed.

If multi-phase confirmed: write `ROADMAP.md` per the multi-phase variant in [PLAN-FORMAT.md](./PLAN-FORMAT.md).

## Step 1.5 — Gatekeeper (pre-planning)

Esta skill atua como **gatekeeper puro**: ela NAO dispara Codex nem o visual companion. Ela apenas consulta o estado declarativo dos gates (UI e research) e decide se prossegue para o loop de revisao do Step 2 ou aborta apontando para a skill irma responsavel.

### CLI surface (D12)

Duas flags individuais e explicitas, sem forma generica `--skip-gate <name>` (D12: descoberta sobre extensibilidade abstrata):

- `--skip-ui-phase` → mapeia para `check-gates.sh --skip ui`.
- `--skip-research` → mapeia para `check-gates.sh --skip research`.

Ambas sao puras decisoes de runtime — NUNCA persistidas em `state.json`. As flags `state.json.{ui,research}.required` sao escritas pela synthesis-check do grill (T-04 desta fase), nao por esta skill.

### Lazy schema migration

Tasks predando o schema podem nao ter os blocos `ui` / `research` em `state.json`. Antes do gatekeeper (proximo bloco), materialize os blocos com default `required: false` para que skills downstream e a synthesis-check do grill possam mutar idempotentemente sem branch especial de "create-on-write". O snippet abaixo eh idempotente — o operador `//` retorna o bloco existente quando ele ja existe:

```bash
# Lazy schema migration: backfill ui/research blocks with required:false
# for tasks predating the schema. Idempotent (jq // {required:false}).
TS=$(jq -r '.active_task' .hspec/state.json)
SF=".hspec/tasks/$TS/state.json"
TMP="$SF.tmp"
jq '
  .ui = (.ui // {required: false})
  | .research = (.research // (.research // {required: false}))
' "$SF" > "$TMP" && mv "$TMP" "$SF"
```

Este bloco roda incondicionalmente a cada invocacao (e barato e idempotente).

### Gatekeeper invocation

Apos a migration, chame `check-gates.sh`:

```bash
plugins/engineering/scripts/check-gates.sh \
  [--skip ui]    # quando --skip-ui-phase foi passado para hspec-create-plan
  [--skip research]  # quando --skip-research foi passado
```

Capture o stdout JSON em uma variavel e parse com `jq`:

- Se `.any_blocking == false` → siga para o Step 2 (revision loop).
- Se `.any_blocking == true` → ABORTAR. Para cada gate com `.blocking == true`, monte uma mensagem pt-BR usando `name`, `artifact_path` e `skill_to_invoke` do JSON:

  ```
  Gate bloqueante: <name> requer <artifact_path>.
  Rode <skill_to_invoke> primeiro, ou passe --skip-<gate-flag> para bypass explicito.
  ```

  Abortar significa: NAO transicione para `planning`, retorne ao usuario com contexto de exit nao-zero. O gatekeeper NUNCA muta state.

### Escape hatch (D4)

Mesmo apos um gate ter sido bypassado via `--skip-*`, ou em tasks cuja `required` ainda eh `false`, o usuario PODE invocar `/engineering:hspec-ui-research` ou `/engineering:hspec-research` manualmente — as skills irmas nao exigem a flag para rodar. O gatekeeper aqui governa unicamente a decisao "bloquear/seguir" do `hspec-create-plan`; ele nao impede execucoes ad-hoc das siblings.

## Step 2 — Per-plan revision loop

For single-plan mode, this loop runs once on `PLAN.md`.
For multi-phase mode, this loop runs once per phase, writing to `phases/NN-<slug>/PLAN.md`.

Each plan emitted by `plan-builder` MUST conform to [PLAN-FORMAT.md](./PLAN-FORMAT.md): a YAML frontmatter block (`plan_id`, `task_slug`, `mode`, `phase` when applicable, `generated`, `iteration`) followed by `## Tasks` containing one `<task id="T-NN+">` block per task (id width `T-\d{2,}`, matching `_ID_RE` in `extract-plan.sh:71`) with `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>`, and optional `<notes>`.

```
For iteration N in 1..3:
  1. Dispatch plan-builder with all inputs + previous-findings (if N > 1)
  2. Save the plan to <output-path>
  3. XML self-validation gate (pre-judge):
       plugins/engineering/scripts/extract-plan.sh --validate-only <output-path>
     - On exit 0: proceed to sub-step 4 (dispatch judges) normally.
     - On non-zero exit: SKIP dispatching BOTH judges this iteration. Capture stderr
       and write a SYNTHETIC REVISE verdict to plan-reviews/iter-N/feasibility.json
       with canonical shape (identical to a real LLM verdict so validate-verdict.sh
       and next-iteration previous-findings consume it unchanged):

         {
           "verdict": "REVISE",
           "summary": "<first line of stderr>",
           "issues": [
             {
               "severity": "major",
               "problem": "<full stderr>\n\nSuggestion: wrap prose fields (description, notes, verification_criteria) in CDATA sections (e.g. <description><![CDATA[ ... ]]></description>) so raw &, <, > characters do not break XML parsing."
             }
           ]
         }

       Do NOT write a synthetic alignment.json — the loop's existing logic treats a
       single REVISE as REVISE. This iteration still counts toward the cap of 3.
       Skip directly to sub-step 7 (inspect verdicts) for this iteration.
  4. Dispatch plan-feasibility-judge + plan-alignment-judge IN PARALLEL
  5. Save both verdicts to plan-reviews/iter-N/{feasibility.json, alignment.json}
  6. For EACH verdict JSON received, validate it BEFORE trusting it:
       plugins/engineering/scripts/validate-verdict.sh plan-reviews/iter-N/feasibility.json
       plugins/engineering/scripts/validate-verdict.sh plan-reviews/iter-N/alignment.json
     If validate-verdict.sh exits non-zero, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and treat that
     judge's verdict as REVISE for the purposes of loop control (do NOT trust the raw JSON).
  7. Inspect validated verdicts:
       - If both PASS → exit loop ✓
       - If any BLOCK → exit loop ✗ (surface to user)
       - Else (some REVISE) → next iteration
```

### After iteration 3 without PASS

AskUserQuestion:

> 3 iterações sem aprovação. Findings ativos: [bullets]. O que fazer?
>
> - Continuar mesmo assim (aceita findings pendentes — registra como decisão phase=planning)
> - Abortar planejamento (estado volta para `grilled`)
> - Fazer mais 1 round manual (eu te conto o que ajustar)

If the user picks "Abortar planejamento", run:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilled
```

This is the **only legal backward edge** from `planning`. relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)).

### After BLOCK

Surface the blocker to the user with the verdict's evidence. AskUserQuestion:

> Judge identificou um BLOCK fundamental: [issue]. O que fazer?
>
> - Voltar para grill (reverter status → grilled, re-grillar essa decisão)
> - Aceitar mesmo assim (registra como override em decisions.json)
> - Cancelar planejamento

If the user picks "Voltar para grill" or "Cancelar planejamento", run:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilled
```

(Same backward edge as above; the only legal one out of `planning`.)

## Step 3 — Commit the plan(s)

Immediately after the per-plan revision loop concludes with PASS (or user-forced acceptance) — and BEFORE the final `planned` state transition — the skill MUST commit the plan artifact(s) using `commit-task.sh`. Never run `git commit` directly.

### Single-plan mode

After `PLAN.md` is written and both judges return PASS (or user-forced acceptance):

1. **Compose a thematic subject.** Subject MUST follow `docs(<thematic-scope>): <thematic-description>`. The scope is drawn from the plan's topic (NOT the slug, NOT the word `plan`). The description summarizes the approach in prose. Example: `docs(commits): plano para enforcement mecânico do template de body`.

2. **Author the body source** at `.hspec/tasks/<slug>/.commit-bodies/PLAN.md`. The body is optional (0 bullets is legal) and capped at 3 prose bullets that explain WHY the approach was chosen. Never include H2 sections, never list filenames, never list tasks by ID, never include PASS/REVISE/BLOCK verdict lists, never include legacy `Spec-*` trailers (the old `Spec-{Task,Stage,Plan-Task}` lines are dead).

   Concrete example body (2-3 bullets):

   ```markdown
   - Escolhemos validar subject + body no próprio commit-task.sh porque qualquer enforcement em camada de skill é facilmente contornado.
   - Mantemos `.commit-bodies/<stage>.md` como canal primário para preservar a DX dos prompts atuais; `--body` inline é override pontual.
   - Cap mecânico de 5 bullets evita que o body volte a virar relatório de auditoria com o tempo.
   ```

3. **Transitionar o estado para `planned` ANTES do commit** (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`) e stage o per-task `state.json` para que o commit absorva a mutação:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planned
   git add .hspec/tasks/<slug>/state.json
   ```

4. **Invoke `commit-task.sh`** with the thematic subject and either the body file or an inline `--body`:

   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage plan \
     --subject "docs(<thematic-scope>): <thematic-description>" \
     [--body "<inline prose>" | --body-file .hspec/tasks/<slug>/.commit-bodies/PLAN.md]
   ```

   relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) on non-zero exit and stop.

5. **Truly-final step — assert clean tree:**

   ```bash
   plugins/engineering/scripts/assert-clean-tree.sh
   ```

   On non-zero exit, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and stop.

### Multi-phase mode

Commit **ONCE PER PHASE PLAN** written in this invocation, sequentially. Each phase plan that completes its revision loop with PASS gets its own commit, and each commit ends with `assert-clean-tree.sh` BEFORE the next phase's revision loop begins. Do NOT batch multiple phase plans into a single commit.

For each phase NN whose `phases/NN-<slug>/PLAN.md` has just passed:

1. **Author** `.hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md` following the same 0-3 prose-bullet contract described in single-plan mode (no H2 sections, no filename bullets, no verdict lists, no trailers). Bullets explain WHY this phase's approach was chosen, not what files it touches.

1.5. **Apenas no último commit da sequência multi-phase**, transicione o estado para `planned` e stage o per-task `state.json` ANTES do `commit-task.sh` (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`). Para os commits de phases intermediárias, o estado segue como `planning` e nenhuma transição ocorre:

   ```bash
   # Somente no commit do ÚLTIMO phase plan da sequência:
   plugins/engineering/scripts/hspec-state.sh transition --to planned
   git add .hspec/tasks/<slug>/state.json
   ```

2. **Invoke `commit-task.sh`** with a thematic subject that references the phase's substantive scope (NOT the slug, NOT the word `plan`, NOT the phase number standalone — phase context belongs in the description prose):

   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage plan \
     --subject "docs(<thematic-scope>): <thematic-description for phase NN>" \
     [--body "<inline prose>" | --body-file .hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md]
   ```

3. **Truly-final step for this phase — assert clean tree:**

   ```bash
   plugins/engineering/scripts/assert-clean-tree.sh
   ```

   On non-zero exit, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and stop (do NOT proceed to the next phase).

## Step 4 — Conclusion

After every plan artifact has been committed and its post-commit `assert-clean-tree.sh` returned clean:

1. **Validar** que o estado já está em `planned` — a transição agora acontece DENTRO do Step 3 (single-plan: antes do commit único; multi-phase: antes do commit do último phase plan) por D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`. Este step NÃO transiciona de novo; apenas confirma:

   ```bash
   plugins/engineering/scripts/hspec-state.sh assert --expect planned
   ```

   Se o assert falhar, propague stderr e pare — significa que o Step 3 não rodou a transição como contratado.
2. Show one-line summary: `Plano aprovado na iteração N. Ajustes: [comma-separated findings addressed]. M tasks no plano.`
3. Suggest: `Próximo passo: /engineering:hspec-implement-plan`.

## Hard rules

1. **Judges run in parallel.** Never sequence them — they are independent and parallelizing halves wall-clock time.

2. **Plan-builder reads previous findings.** On iterations 2 and 3, you MUST pass the prior verdict JSONs to plan-builder as `<previous-findings>`. Otherwise it has no way to know what to fix.

3. **Cap at 3 iterations per judge.** No silent 4th attempt. If iteration 3 fails, surface to user.

4. **BLOCK exits immediately.** Don't try one more iteration "just in case" — BLOCK means the issue is structural, another round won't fix it.

5. **Always validate verdict JSONs.** Every verdict produced by `plan-feasibility-judge` and `plan-alignment-judge` MUST pass `validate-verdict.sh` before the loop trusts its `verdict` field. An invalid JSON is treated as REVISE (never as PASS).

6. **Multi-phase iteration is per-phase.** A phase failing iteration 3 does not stop other phases that already passed — but it does block their downstream phases if `depends_on` chains exist.

7. **No code edits.** The planner produces `PLAN.md` only. Touching real source files is `hspec-implement-plan`'s job. Parsing the plan into a JSON shape or ordering tasks into waves is also `hspec-implement-plan`'s responsibility — this skill never inspects task ordering.

8. **Only one backward state edge.** From `planning`, the only legal regression is `transition --to grilled` (on user abort or BLOCK acceptance to re-grill). Forward edge is `planning → planned` after both judges PASS.

9. **Never run git commit directly.** All commits for plan artifacts MUST go through `plugins/engineering/scripts/commit-task.sh --stage plan` with a thematic `--subject` (form: `docs(<scope>): <description>`) and either `--body` inline or `--body-file .hspec/tasks/<slug>/.commit-bodies/plan*.md`. The truly-final step after every commit is `plugins/engineering/scripts/assert-clean-tree.sh`.

### Forbidden / Anti-patterns for the commit message

The following are hard-forbidden in the subject and body the skill emits — `commit-task.sh` rejects them mechanically and the skill must not try to produce them:

- ❌ Subject of the form `plan <slug>` or any subject containing the task slug as a substring.
- ❌ Subject containing the standalone token `plan` as the operation (e.g. `docs(plan): ...`). The scope must be thematic, not the stage name.
- ❌ Any other stage name as a standalone subject token: `grill`, `audit`, `implement-plan`, `implement`, `debrief`.
- ❌ H2 section headings in the body: `## Outcome`, `## Plan summary`, `## Task list`, `## Judge verdicts`, `## Artifacts written`, `## Files touched`, `## Wave summary`, `## Decisions`, or any other `^## `.
- ❌ Bulleted filename lists (`- src/foo.ts`, `- script.sh`) or path-with-slash bullets (`- plugins/engineering/...`).
- ❌ PASS / REVISE / BLOCK verdict lists in the body.
- ❌ Legacy `Spec-*` trailers (Spec dash Task, Spec dash Stage, Spec dash Plan dash Task) — they are dead and never reappear; the commit-task script rejects them mechanically.

10. **Multi-phase commits are per-phase, not batched.** In multi-phase mode commit ONCE PER PHASE PLAN, sequentially, each followed by `assert-clean-tree.sh` before the next phase's revision loop begins.

11. **Gatekeeper is read-only.** `state.json.{ui,research}.required` is set by the grill (synthesis-check), never by this skill. The Step 1.5 gatekeeper only READS `check-gates.sh` output; `--skip-ui-phase` / `--skip-research` are pure runtime decisions, never persisted.

## File outputs

Single-plan mode:

```
.hspec/tasks/<slug>/
├── PLAN.md
└── plan-reviews/
    ├── iter-1/
    │   ├── feasibility.json
    │   └── alignment.json
    ├── iter-2/
    └── iter-3/
```

Multi-phase mode:

```
.hspec/tasks/<slug>/
├── ROADMAP.md
└── phases/
    ├── 01-<slug>/
    │   ├── PLAN.md
    │   └── plan-reviews/iter-N/
    ├── 02-<slug>/
    └── ...
```

## Anti-patterns

- ❌ Skipping the decomposer step and writing a multi-phase plan directly — the user must confirm the shape.
- ❌ Running judges sequentially — wastes time, no correctness benefit.
- ❌ Trusting a verdict JSON without running `validate-verdict.sh` on it first.
- ❌ Ignoring BLOCK and looping anyway — wastes tokens, doesn't fix anything.
- ❌ Writing the plan yourself instead of dispatching `plan-builder` — defeats the purpose of having a planner subagent.
- ❌ Parsing `PLAN.md` here or ordering tasks by dependencies — that lives in `hspec-implement-plan` via `extract-plan.sh` + `compute-waves.sh`.
- ❌ Running `git commit` (or `git add` + `git commit`) directly to record the plan — always go through `commit-task.sh --stage plan`.
- ❌ Emitting a subject like `plan <slug>` or `docs(plan): ...` — see the Forbidden list above; subjects must be thematic.
- ❌ Writing the body as H2 sections (`## Plan summary`, `## Task list`, `## Judge verdicts`, `## Artifacts written`) or filename bullets — the body is 0-3 prose bullets explaining WHY.
- ❌ Batching multiple phase plans into a single commit in multi-phase mode — commit per phase, sequentially, each followed by `assert-clean-tree.sh`.
- ❌ Forgetting the truly-final `assert-clean-tree.sh` after each commit — it is the gate that proves no stray files leaked.
- ❌ Running Codex / visual companion inline from this skill — gates are sibling skills (`hspec-research`, `hspec-ui-research`). The Step 1.5 gatekeeper only consults `check-gates.sh`; it never dispatches the underlying research backends.

### External web research

Existem dois caminhos distintos para trazer fatos externos para o planning, e eles NAO se substituem:

1. **Skills irmas de pre-plan (`/engineering:hspec-research` e `/engineering:hspec-ui-research`).** Cada uma produz seu artefato proprio (`RESEARCH.md` com as 4 secoes fixas Contexto externo / Pegadinhas e armadilhas / Analise de codebase / Recomendacoes para o planner, e `UI-RESEARCH.md` com as secoes `## Programmatic` e `## Visual`). O Step 1.5 desta skill consulta `check-gates.sh` para decidir se bloqueia o planning quando `state.json.{ui,research}.required` eh `true` e o artefato esta ausente. Ver `plugins/engineering/skills/hspec-research/SKILL.md` e `plugins/engineering/skills/hspec-ui-research/SKILL.md`.

2. **Skill `web-research` ad-hoc.** Multi-backend (Codex / Gemini / fallback interno), disparada sob demanda em qualquer fase para Q&A pontual cuja resposta nao esta no codebase nem na conversa atual. Ver `plugins/engineering/skills/web-research/SKILL.md`. Util no plan-phase quando a viabilidade de uma task isolada depende de uma API ou biblioteca externa cuja documentacao nao esta em contexto, mas o caso nao foi capturado em `### Needs external research`.

A skill `web-research` permanece intocada por esta mudanca; o gate de Step 1.5 nao chama nem substitui ela.
