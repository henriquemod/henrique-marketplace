---
name: hspec-create-plan
description: Use when an hspec task is in 'grilled' state and needs an executable plan. Orchestrates plan-decomposer (single vs multi-phase detection), plan-builder, and a 3-iteration revision loop with parallel feasibility + alignment judges.
---

# hspec-create-plan

## Overview

This skill is the orchestrator for the planning phase. It does not write plans itself — it dispatches subagents and runs the revision loop. The output is one of:

- **Single-plan mode:** `.hspec/tasks/<slug>/plan.md` plus `plan-reviews/iter-N/`.
- **Multi-phase mode:** `.hspec/tasks/<slug>/ROADMAP.md` plus `phases/NN-<slug>/plan.md` and `phases/NN-<slug>/plan-reviews/iter-N/` per phase.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `grilled` OR `planning` (re-entry).
   - If anything else → abort with the next valid command.
   - If re-entry on `grilled` with existing `plan.md` → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva plan.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".
3. Set status to `planning`.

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

## Step 2 — Per-plan revision loop

For single-plan mode, this loop runs once on `plan.md`.
For multi-phase mode, this loop runs once per phase, writing to `phases/NN-<slug>/plan.md`.

```
For iteration N in 1..3:
  1. Dispatch plan-builder with all inputs + previous-findings (if N > 1)
  2. Save the plan to <output-path>
  3. Dispatch plan-feasibility-judge + plan-alignment-judge IN PARALLEL
  4. Save both verdicts to plan-reviews/iter-N/{feasibility.json, alignment.json}
  5. Inspect verdicts:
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

### After BLOCK

Surface the blocker to the user with the verdict's evidence. AskUserQuestion:

> Judge identificou um BLOCK fundamental: [issue]. O que fazer?
>
> - Voltar para grill (reverter status → grilled, re-grillar essa decisão)
> - Aceitar mesmo assim (registra como override em decisions.json)
> - Cancelar planejamento

## Step 3 — Conclusion

When the loop ends with PASS (or user-forced acceptance):

1. Update `.hspec/tasks/<slug>/state.json` → `{"status": "planned", "updated_at": "..."}`.
2. Show one-line summary: `Plano aprovado na iteração N. Ajustes: [comma-separated findings addressed]. M tasks no plano.`
3. Suggest: `Próximo passo: /engineering:hspec-implement-plan`.

## Hard rules

1. **Judges run in parallel.** Never sequence them — they are independent and parallelizing halves wall-clock time.

2. **Plan-builder reads previous findings.** On iterations 2 and 3, you MUST pass the prior verdict JSONs to plan-builder as `<previous-findings>`. Otherwise it has no way to know what to fix.

3. **Cap at 3 iterations.** No silent 4th attempt. If iteration 3 fails, surface to user.

4. **BLOCK exits immediately.** Don't try one more iteration "just in case" — BLOCK means the issue is structural, another round won't fix it.

5. **Multi-phase iteration is per-phase.** A phase failing iteration 3 does not stop other phases that already passed — but it does block their downstream phases if `depends_on` chains exist.

6. **No code edits.** The planner produces `plan.md` only. Touching real source files is `hspec-implement-plan`'s job.

## File outputs

Single-plan mode:

```
.hspec/tasks/<slug>/
├── plan.md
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
    │   ├── plan.md
    │   └── plan-reviews/iter-N/
    ├── 02-<slug>/
    └── ...
```

## Anti-patterns

- ❌ Skipping the decomposer step and writing a multi-phase plan directly — the user must confirm the shape.
- ❌ Running judges sequentially — wastes time, no correctness benefit.
- ❌ Ignoring BLOCK and looping anyway — wastes tokens, doesn't fix anything.
- ❌ Writing the plan yourself instead of dispatching `plan-builder` — defeats the purpose of having a planner subagent.
