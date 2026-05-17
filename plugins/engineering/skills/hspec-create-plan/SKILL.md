---
name: hspec-create-plan
description: Generate an executable plan for a grilled hspec task. Auto-detects single vs multi-phase; runs a 3-iteration revision loop with parallel feasibility + alignment judges. Requires an active task in 'grilled' state.
---

## Pre-conditions and state transitions

Before doing any planning work, validate state and transition into `planning`:

1. **Assert the gate.** Invoke:

   ```bash
   plugins/engineering/scripts/hspec-state.sh assert --expect grilled,planning
   ```

   The script reads `.hspec/state.json` to locate the active task and validates its status; re-entry from a prior `planning` session is allowed. If no task is active or status is unexpected, it exits non-zero. Propagate its stderr to the user as-is (pt-BR messages are canonical inside the script) and abort.

2. **Transition the task state to `planning` at skill start** by invoking:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planning
   ```

   stderr from the script is propagated as-is; abort the skill on non-zero exit.

3. **Re-entry on `grilled` with existing `plan.md`** → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva plan.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".

4. **Backward edge.** The only legal regression from `planning` is `transition --to grilled` (on user abort or BLOCK acceptance to re-grill):

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to grilled
   ```

5. **Forward edge.** On success (both judges PASS or user-forced acceptance), transition to `planned`:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planned
   ```

   stderr propagated as-is on failure.

# hspec-create-plan

## Overview

This skill is the orchestrator for the planning phase. It does not write plans itself — it dispatches subagents and runs the revision loop. Plans are emitted in the canonical format documented in [PLAN-FORMAT.md](./PLAN-FORMAT.md) (YAML frontmatter at the top + `<task>` XML blocks under `## Tasks`). The output is one of:

- **Single-plan mode:** `.hspec/tasks/<slug>/plan.md` plus `plan-reviews/iter-N/`.
- **Multi-phase mode:** `.hspec/tasks/<slug>/ROADMAP.md` plus `phases/NN-<slug>/plan.md` and `phases/NN-<slug>/plan-reviews/iter-N/` per phase.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. The command (`/engineering:hspec-create-plan`) already ran `plugins/engineering/scripts/hspec-state.sh assert --expect grilled,planning` at Step 1; if you arrive here the gate has passed. stderr from the script is propagated as-is to the user on failure (no manual whitelist enumeration).
3. If re-entry on `grilled` with existing `plan.md` → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva plan.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".
4. **Transition the task state to `planning` at skill start** by invoking:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planning
   ```

   stderr from the script is propagated as-is; abort the skill on non-zero exit.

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

Each plan emitted by `plan-builder` MUST conform to [PLAN-FORMAT.md](./PLAN-FORMAT.md): a YAML frontmatter block (`plan_id`, `task_slug`, `mode`, `phase` when applicable, `generated`, `iteration`) followed by `## Tasks` containing one `<task id="T-NN">` block per task with `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>`, and optional `<notes>`.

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
     If validate-verdict.sh exits non-zero, propagate its stderr as-is and treat that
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

This is the **only legal backward edge** from `planning`. stderr is propagated as-is.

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

After `plan.md` is written and both judges return PASS (or user-forced acceptance):

1. **Author the body source** at `.hspec/tasks/<slug>/.commit-bodies/plan.md` using this template (body is REQUIRED):

   ```markdown
   # create-plan: <slug>

   ## Plan summary
   <one paragraph: the approach this plan takes; NOT a paraphrase of TASK.md>

   ## Task list
   - T-01: <name>
   - T-02: <name>
   - (one bullet per <task> block in the plan)

   ## Judge verdicts
   - plan-feasibility-judge: PASS | REVISE | BLOCK (iteration N)
   - plan-alignment-judge: PASS | REVISE | BLOCK (iteration N)

   ## Artifacts written
   - .hspec/tasks/<slug>/plan.md
   ```

2. **Invoke `commit-task.sh`** (do NOT pass `--type` — defaults to `docs`):

   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage=create-plan \
     --subject="plan <slug>" \
     --body-file=.hspec/tasks/<slug>/.commit-bodies/plan.md
   ```

   Propagate stderr as-is on non-zero exit and stop.

3. **Truly-final step — assert clean tree:**

   ```bash
   plugins/engineering/scripts/assert-clean-tree.sh
   ```

   On non-zero exit, surface stderr and stop.

### Multi-phase mode

Commit **ONCE PER PHASE PLAN** written in this invocation, sequentially. Each phase plan that completes its revision loop with PASS gets its own commit, and each commit ends with `assert-clean-tree.sh` BEFORE the next phase's revision loop begins. Do NOT batch multiple phase plans into a single commit.

For each phase NN whose `phases/NN-<slug>/plan.md` has just passed:

1. **Author** `.hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md` using the same template as single-plan mode, with:
   - Heading: `# create-plan: <slug> phase NN`
   - "Artifacts written" pointing at `.hspec/tasks/<slug>/phases/NN-<slug>/plan.md`.

2. **Invoke `commit-task.sh`**:

   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage=create-plan \
     --subject="plan <slug> phase NN" \
     --body-file=.hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md
   ```

3. **Truly-final step for this phase — assert clean tree:**

   ```bash
   plugins/engineering/scripts/assert-clean-tree.sh
   ```

   On non-zero exit, surface stderr and stop (do NOT proceed to the next phase).

## Step 4 — Conclusion

After every plan artifact has been committed and its post-commit `assert-clean-tree.sh` returned clean:

1. Transition the task state to `planned`:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planned
   ```

   stderr propagated as-is on failure.
2. Show one-line summary: `Plano aprovado na iteração N. Ajustes: [comma-separated findings addressed]. M tasks no plano.`
3. Suggest: `Próximo passo: /engineering:hspec-implement-plan`.

## Hard rules

1. **Judges run in parallel.** Never sequence them — they are independent and parallelizing halves wall-clock time.

2. **Plan-builder reads previous findings.** On iterations 2 and 3, you MUST pass the prior verdict JSONs to plan-builder as `<previous-findings>`. Otherwise it has no way to know what to fix.

3. **Cap at 3 iterations per judge.** No silent 4th attempt. If iteration 3 fails, surface to user.

4. **BLOCK exits immediately.** Don't try one more iteration "just in case" — BLOCK means the issue is structural, another round won't fix it.

5. **Always validate verdict JSONs.** Every verdict produced by `plan-feasibility-judge` and `plan-alignment-judge` MUST pass `validate-verdict.sh` before the loop trusts its `verdict` field. An invalid JSON is treated as REVISE (never as PASS).

6. **Multi-phase iteration is per-phase.** A phase failing iteration 3 does not stop other phases that already passed — but it does block their downstream phases if `depends_on` chains exist.

7. **No code edits.** The planner produces `plan.md` only. Touching real source files is `hspec-implement-plan`'s job. Parsing the plan into a JSON shape or ordering tasks into waves is also `hspec-implement-plan`'s responsibility — this skill never inspects task ordering.

8. **Only one backward state edge.** From `planning`, the only legal regression is `transition --to grilled` (on user abort or BLOCK acceptance to re-grill). Forward edge is `planning → planned` after both judges PASS.

9. **Never run git commit directly.** All commits for plan artifacts MUST go through `plugins/engineering/scripts/commit-task.sh --stage=create-plan` with a `--body-file` pointing at `.hspec/tasks/<slug>/.commit-bodies/plan*.md`. Do NOT pass `--type` — `create-plan` defaults to `docs`. The truly-final step after every commit is `plugins/engineering/scripts/assert-clean-tree.sh`.

10. **Multi-phase commits are per-phase, not batched.** In multi-phase mode commit ONCE PER PHASE PLAN, sequentially, each followed by `assert-clean-tree.sh` before the next phase's revision loop begins.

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
- ❌ Trusting a verdict JSON without running `validate-verdict.sh` on it first.
- ❌ Ignoring BLOCK and looping anyway — wastes tokens, doesn't fix anything.
- ❌ Writing the plan yourself instead of dispatching `plan-builder` — defeats the purpose of having a planner subagent.
- ❌ Parsing `plan.md` here or ordering tasks by dependencies — that lives in `hspec-implement-plan` via `extract-plan.sh` + `compute-waves.sh`.
- ❌ Running `git commit` (or `git add` + `git commit`) directly to record the plan — always go through `commit-task.sh --stage=create-plan`.
- ❌ Passing `--type=<something>` to `commit-task.sh` for `create-plan` — let it default to `docs`.
- ❌ Skipping the `.commit-bodies/plan*.md` body file — the body is REQUIRED, not optional.
- ❌ Batching multiple phase plans into a single commit in multi-phase mode — commit per phase, sequentially, each followed by `assert-clean-tree.sh`.
- ❌ Forgetting the truly-final `assert-clean-tree.sh` after each commit — it is the gate that proves no stray files leaked.

### External web research

When this phase needs facts that are not in the codebase or in the current conversation, do not search the web inline. Delegate via the shared skill: see `plugins/engineering/skills/web-research/SKILL.md`.

Util no plan-phase quando a viabilidade de uma task depende de uma API ou biblioteca externa cuja documentacao nao esta em contexto.
