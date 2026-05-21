---
name: hspec-create-plan
description: Generates an executable PLAN.md (auto-detects single vs multi-phase) for a grilled hspec task via a 3-iteration revision loop with parallel feasibility + alignment judges. Per-execution engine selector (Step 1.6) lets the user choose between Claude + gsd-planner (legacy path) and DeepSeek-v4-pro + Codex review (harness path via `hspec plan harness-pipeline`). Use when active task is in `grilled` state and research/ui gates are satisfied (or skipped via --skip-research / --skip-ui-phase). Triggers (bilingual): "criar plano", "create the plan", "build a plan", "rodar create-plan", "transformar findings em plano", "usar deepseek pra planejar", "rodar plan com harness". Do NOT trigger when state != grilled, to execute the plan (use hspec-implement-plan), or to revise a completed plan unless explicitly asked.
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

## Pre-conditions and state transitions

Preconditions: see `plugins/engineering/shared/PRECONDITIONS.md`. Stage-specific gates for this skill:

1. **Assert the gate.** `hspec state assert --expect grilled,planning` (re-entry from a prior `planning` session is legal).
2. **Transition to `planning`.** `hspec state transition --to planning` at skill start.
3. **Re-entry on `grilled` with existing `PLAN.md`** → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva PLAN.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".
4. **Backward edge.** Only legal regression from `planning` is `hspec state transition --to grilled` (on user abort or BLOCK acceptance).
5. **Forward edge.** On success, `hspec state transition --to planned`.

# hspec-create-plan

## Overview

This skill is the orchestrator for the planning phase. It does not write plans itself — it dispatches subagents and runs the revision loop. Plans are emitted in the canonical format documented in [PLAN-FORMAT.md](./PLAN-FORMAT.md) (YAML frontmatter at the top + `<task>` XML blocks under `## Tasks`). The output is one of:

- **Single-plan mode:** `.hspec/tasks/<slug>/PLAN.md` plus `plan-reviews/iter-N/`.
- **Multi-phase mode:** `.hspec/tasks/<slug>/ROADMAP.md` plus `phases/NN-<slug>/PLAN.md` and `phases/NN-<slug>/plan-reviews/iter-N/` per phase.

## Inputs to load

1. `TASK.md`, `decisions.json`, `FINDINGS.md` from the task folder.
2. Project glossary/context via `hspec vault context dump` (vault-first, local fallback; empty stdout means no context).
3. Architecture decisions via `hspec vault adr dump-all` (vault-first, local fallback; empty stdout means no ADRs).

Whenever the orchestrator needs to scan the codebase itself — to confirm a file path mentioned in FINDINGS still exists, count the modules a proposed phase would touch, or anchor a decomposition in real entry points — dispatch the `codebase-analyst` subagent (`plugins/engineering/agents/codebase-analyst.md`) rather than running `Read`/`Grep`/`Glob` inline. Single-file existence checks (`test -f <path>`) remain inline. Per decision #7, broad-scope skills delegate exploratory work to the analyst; the narrow subagents `plan-decomposer` and `plan-builder` get their own direct-CLI rubric documented in `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`. Send the analyst rich prompts per decision #1 — e.g. "List the call sites where `hspec plan extract` is invoked today, and identify which skill files would need updates if its signature changed. Return prose with `file:line` references."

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

The Gatekeeper protocol — schema and severity rules for the create-plan gatekeeper — is defined in `GATEKEEPER.md`. See that file for the full ladder.

## Step 1.6 — Engine selector (per-execution)

Before entering the revision loop, ask the user which engine to use for THIS execution. The choice is **per-execution** (por execução) and is **NOT persisted** to `state.json` or any config file (decision #7). Each invocation of this skill re-prompts.

AskUserQuestion (exact text):

> Qual engine usar para gerar este plano?
>
> - (A) Claude + gsd-planner (caminho legado — comportamento atual de Step 2 inalterado)
> - (B) DeepSeek-v4-pro + Codex review (harness)

Routing:

- If the user picks **(A) Claude + gsd-planner** → proceed to **Step 2** as today (byte-for-byte unchanged behavior).
- If the user picks **(B) DeepSeek-v4-pro + Codex review** → proceed to **Step 2-B** INSTEAD of Step 2.

## Step 2 — Per-plan revision loop

For single-plan mode, this loop runs once on `PLAN.md`.
For multi-phase mode, this loop runs once per phase, writing to `phases/NN-<slug>/PLAN.md`.

Each plan emitted by `plan-builder` MUST conform to [PLAN-FORMAT.md](./PLAN-FORMAT.md): a YAML frontmatter block (`plan_id`, `task_slug`, `mode`, `phase` when applicable, `generated`, `iteration`) followed by `## Tasks` containing one `<task id="T-NN+">` block per task (id width `T-\d{2,}`, matching `_ID_RE` in ``hspec plan extract`:71`) with `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>`, and optional `<notes>`.

```
For iteration N in 1..3:
  1. Dispatch plan-builder with all inputs + previous-findings (if N > 1)
  2. Save the plan to <output-path>
  3. XML self-validation gate (pre-judge):
       hspec plan extract --validate-only <output-path>
     - On exit 0: proceed to sub-step 4 (dispatch judges) normally.
     - On non-zero exit: SKIP dispatching BOTH judges this iteration. Capture stderr
       and write a SYNTHETIC REVISE verdict to plan-reviews/iter-N/feasibility.json
       with canonical shape (identical to a real LLM verdict so `hspec research verdict`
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
       hspec research verdict plan-reviews/iter-N/feasibility.json
       hspec research verdict plan-reviews/iter-N/alignment.json
     If `hspec research verdict` exits non-zero, relay its diagnostic output and treat that judge's verdict as REVISE for the purposes of loop control (do NOT trust the raw JSON).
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
hspec state transition --to grilled
```

This is the **only legal backward edge** from `planning`.

### After BLOCK

Surface the blocker to the user with the verdict's evidence. AskUserQuestion:

> Judge identificou um BLOCK fundamental: [issue]. O que fazer?
>
> - Voltar para grill (reverter status → grilled, re-grillar essa decisão)
> - Aceitar mesmo assim (registra como override em decisions.json)
> - Cancelar planejamento

If the user picks "Voltar para grill" or "Cancelar planejamento", run:

```bash
hspec state transition --to grilled
```

(Same backward edge as above; the only legal one out of `planning`.)

## Step 2-B — Harness revision loop (engine B)

Used ONLY when the user picked option (B) at Step 1.6. Replaces Step 2 for this execution; on PASS, flow rejoins at Step 3 (commit) unchanged.

Resolve paths from the decomposition result:

- **Single-plan:**
  - `output_plan_path=.hspec/tasks/<slug>/PLAN.md`
  - `reviews_dir=.hspec/tasks/<slug>/plan-reviews`
- **Multi-phase** (per phase NN-`<phase-slug>`):
  - `output_plan_path=.hspec/tasks/<slug>/phases/NN-<phase-slug>/PLAN.md`
  - `reviews_dir=.hspec/tasks/<slug>/phases/NN-<phase-slug>/plan-reviews`

Invoke the harness shim (it drives the 3-iteration PASS/REVISE/BLOCK loop internally — decision #9):

```bash
hspec plan harness-pipeline "$output_plan_path" "$reviews_dir" [--phase <phase-slug>]
```

The shim writes `PLAN.md` to `$output_plan_path` and per-iteration verdicts under `$reviews_dir/iter-N/`. The orchestrator only reads the final sentinel emitted by the shim. Plan format MUST conform to [PLAN-FORMAT.md](./PLAN-FORMAT.md); verdict shape MUST conform to [plugins/engineering/skills/shared/VERDICT-FORMAT.md](../shared/VERDICT-FORMAT.md).

### Sentinel handling

- **`PASS`** → proceed to Step 3 (commit) unchanged.
- **`BLOCK`** → reuse the existing "After BLOCK" AskUserQuestion block from Step 2 verbatim:

  > Judge identificou um BLOCK fundamental: [issue]. O que fazer?
  >
  > - Voltar para grill (reverter status → grilled, re-grillar essa decisão)
  > - Aceitar mesmo assim (registra como override em decisions.json)
  > - Cancelar planejamento

  Same gate rules as Step 2's BLOCK branch — cite `plugins/engineering/shared/GATES.md`. On "Voltar para grill" or "Cancelar planejamento", run `hspec state transition --to grilled` (only legal backward edge).

- **`CAP_EXHAUSTED`** (3 iterações sem PASS) → reuse the existing "After iteration 3 without PASS" AskUserQuestion block verbatim:

  > 3 iterações sem aprovação. Findings ativos: [bullets]. O que fazer?
  >
  > - Continuar mesmo assim (aceita findings pendentes — registra como decisão phase=planning)
  > - Abortar planejamento (estado volta para `grilled`)
  > - Fazer mais 1 round manual (eu te conto o que ajustar)

  Same gate rules as Step 2's cap branch — cite `plugins/engineering/shared/GATES.md`. On "Abortar planejamento", run `hspec state transition --to grilled`.

References: [PLAN-FORMAT.md](./PLAN-FORMAT.md), [plugins/engineering/skills/shared/VERDICT-FORMAT.md](../shared/VERDICT-FORMAT.md).

## Step 3 — Commit the plan(s)

Immediately after each per-plan revision loop concludes with PASS (or user-forced acceptance), commit via `hspec commit run --stage plan`.

Commit protocol: see `plugins/engineering/shared/COMMIT-PROTOCOL.md` for the invocation contract, hard rules, and stage list. Forbidden commit patterns: see `plugins/engineering/shared/COMMIT-FORBIDDEN.md`.

### Single-plan mode

After `PLAN.md` passes both judges:

1. Author `.hspec/tasks/<slug>/.commit-bodies/PLAN.md` (0-3 prose bullets, optional).
2. Transition state and stage the per-task `state.json` so the commit absorbs the mutation (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`):

   ```bash
   hspec state transition --to planned
   git add .hspec/tasks/<slug>/state.json
   ```

3. Invoke `hspec commit run --stage plan --subject "docs(<thematic-scope>): <thematic-description>" [--body "..." | --body-file .hspec/tasks/<slug>/.commit-bodies/PLAN.md]`. Example subject: `docs(commits): plano para enforcement mecânico do template de body`.
4. Truly-final step: `hspec tree assert-clean`.

### Multi-phase mode

Commit **ONCE PER PHASE PLAN** sequentially. Each phase commit ends with `hspec tree assert-clean` BEFORE the next phase's revision loop begins. Do NOT batch multiple phase plans into a single commit.

For each phase NN whose `phases/NN-<slug>/PLAN.md` has just passed:

1. Author `.hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md` (0-3 prose bullets).
2. **Only on the LAST phase commit of the sequence**, transition state and stage `state.json` before the commit (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`); intermediate-phase commits leave status as `planning`.

   ```bash
   # Only on the LAST phase plan commit:
   hspec state transition --to planned
   git add .hspec/tasks/<slug>/state.json
   ```

3. Invoke `hspec commit run --stage plan --subject "docs(<thematic-scope>): <thematic-description for phase NN>" [--body "..." | --body-file .hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md]`. The subject scope is the phase's substantive theme, NOT the slug, NOT the word `plan`, NOT the phase number standalone.
4. Truly-final step for this phase: `hspec tree assert-clean`.

## Step 4 — Conclusion

After every plan artifact has been committed and its post-commit ``hspec tree assert-clean`` returned clean:

1. **Validar** que o estado já está em `planned` — a transição agora acontece DENTRO do Step 3 (single-plan: antes do commit único; multi-phase: antes do commit do último phase plan) por D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`. Este step NÃO transiciona de novo; apenas confirma:

   ```bash
   hspec state assert --expect planned
   ```

   Se o assert falhar, propague stderr e pare — significa que o Step 3 não rodou a transição como contratado.
2. Show one-line summary: `Plano aprovado na iteração N. Ajustes: [comma-separated findings addressed]. M tasks no plano.`
3. Suggest: `Próximo passo: /engineering:hspec-implement-plan`.

## Hard rules

1. **Judges run in parallel.** Never sequence them — they are independent and parallelizing halves wall-clock time.

2. **Plan-builder reads previous findings.** On iterations 2 and 3, you MUST pass the prior verdict JSONs to plan-builder as `<previous-findings>`. Otherwise it has no way to know what to fix.

3. **Cap at 3 iterations per judge.** No silent 4th attempt. If iteration 3 fails, surface to user.

4. **BLOCK exits immediately.** Don't try one more iteration "just in case" — BLOCK means the issue is structural, another round won't fix it.

5. **Always validate verdict JSONs.** Every verdict produced by `plan-feasibility-judge` and `plan-alignment-judge` MUST pass ``hspec research verdict`` before the loop trusts its `verdict` field. An invalid JSON is treated as REVISE (never as PASS).

6. **Multi-phase iteration is per-phase.** A phase failing iteration 3 does not stop other phases that already passed — but it does block their downstream phases if `depends_on` chains exist.

7. **No code edits.** The planner produces `PLAN.md` only. Touching real source files is `hspec-implement-plan`'s job. Parsing the plan into a JSON shape or ordering tasks into waves is also `hspec-implement-plan`'s responsibility — this skill never inspects task ordering.

8. **Only one backward state edge.** From `planning`, the only legal regression is `transition --to grilled` (on user abort or BLOCK acceptance to re-grill). Forward edge is `planning → planned` after both judges PASS.

9. **Never run git commit directly.** All commits for plan artifacts go through `hspec commit run --stage plan`. Commit protocol: see `plugins/engineering/shared/COMMIT-PROTOCOL.md`. Forbidden commit patterns: see `plugins/engineering/shared/COMMIT-FORBIDDEN.md`.

10. **Multi-phase commits are per-phase, not batched.** In multi-phase mode commit ONCE PER PHASE PLAN, sequentially, each followed by `hspec tree assert-clean` before the next phase's revision loop begins.

11. **Gatekeeper is read-only.** `state.json.{ui,research}.required` is set by the grill (synthesis-check), never by this skill. The Step 1.5 gatekeeper only READS ``hspec research gates`` output; `--skip-ui-phase` / `--skip-research` are pure runtime decisions, never persisted.

12. **O orquestrador NÃO deve ler/cat o PLAN.md gerado para sintetizar — Codex review lê direto do disco (decisão #4).**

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
- ❌ Trusting a verdict JSON without running ``hspec research verdict`` on it first.
- ❌ Ignoring BLOCK and looping anyway — wastes tokens, doesn't fix anything.
- ❌ Writing the plan yourself instead of dispatching `plan-builder` — defeats the purpose of having a planner subagent.
- ❌ Parsing `PLAN.md` here or ordering tasks by dependencies — that lives in `hspec-implement-plan` via ``hspec plan extract`` + ``hspec plan waves``.
- ❌ Running `git commit` (or `git add` + `git commit`) directly to record the plan — always go through ``hspec commit run` --stage plan`.
- ❌ Emitting a subject like `plan <slug>` or `docs(plan): ...` — see the Forbidden list above; subjects must be thematic.
- ❌ Writing the body as H2 sections (`## Plan summary`, `## Task list`, `## Judge verdicts`, `## Artifacts written`) or filename bullets — the body is 0-3 prose bullets explaining WHY.
- ❌ Batching multiple phase plans into a single commit in multi-phase mode — commit per phase, sequentially, each followed by ``hspec tree assert-clean``.
- ❌ Forgetting the truly-final ``hspec tree assert-clean`` after each commit — it is the gate that proves no stray files leaked.
- ❌ Running Codex / visual companion inline from this skill — gates are sibling skills (`hspec-research`, `hspec-ui-research`). The Step 1.5 gatekeeper only consults ``hspec research gates``; it never dispatches the underlying research backends.

### External web research

Existem dois caminhos distintos para trazer fatos externos para o planning, e eles NAO se substituem:

1. **Skills irmas de pre-plan (`/engineering:hspec-research` e `/engineering:hspec-ui-research`).** Cada uma produz seu artefato proprio (`RESEARCH.md` com as 4 secoes fixas Contexto externo / Pegadinhas e armadilhas / Analise de codebase / Recomendacoes para o planner, e `UI-RESEARCH.md` com as secoes `## Programmatic` e `## Visual`). O Step 1.5 desta skill consulta ``hspec research gates`` para decidir se bloqueia o planning quando `state.json.{ui,research}.required` eh `true` e o artefato esta ausente.

2. **Skill `web-research` ad-hoc.** Multi-backend, disparada sob demanda para Q&A pontual cuja resposta nao esta no codebase nem na conversa atual.

Web-research scope: see `plugins/engineering/shared/PRECONDITIONS.md` (Web-research scope disclaimer).

## References

- [`plugins/engineering/skills/shared/VERDICT-FORMAT.md`](../shared/VERDICT-FORMAT.md) — canonical verdict schema for BOTH the existing plan judges (feasibility + alignment) AND the Codex review path. Do not fork variants.
