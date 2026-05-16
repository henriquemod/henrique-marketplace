---
name: hspec-audit
description: Use when an hspec task is in 'implemented' state and needs audit + debriefing. Assembles AUDIT.md (6-section causal trace from intent through code) and DEBRIEFING.md (pt-BR PR defense doc validated by parallel judges), then asks whether to archive.
---

## Pre-conditions and state transitions

Before doing any audit work, validate state and transition the task into `auditing`. This section absorbs the orchestration logic previously gated by `/engineering:hspec-audit`.

1. **Validate state.** Run `plugins/engineering/scripts/hspec-state.sh assert --expect implemented,auditing`. If the script exits non-zero, propagate its stderr as-is to the user and abort. The script handles the active-task check and produces canonical pt-BR error messages; no prose validation is duplicated here.
2. **Re-entry handling.** If status is already `auditing`, AskUserQuestion: "Continuar (regenera os dois docs) / Cancelar". Anything other than `implemented` or `auditing` → abort with next valid command.
3. **Transition to `auditing`.** Invoke `plugins/engineering/scripts/hspec-state.sh transition --to auditing` to set status. stderr é propagado as-is.

After both AUDIT.md and DEBRIEFING.md are written successfully, transition to `audited` via `plugins/engineering/scripts/hspec-state.sh transition --to audited` (see Step 3 below), then prompt via AskUserQuestion whether to archive immediately.

Confirmation after orchestration completes:

- Verify both `AUDIT.md` and `DEBRIEFING.md` exist in the task folder (or in `archived/<slug>/` if archived).
- Verify state is `audited` (or task is gone, meaning archived — check `.hspec/state.json` for `active_task: null`).
- If archived: output "Task arquivada. Você pode iniciar uma nova task com `/engineering:hspec-new-task`."
- If kept open: output "Audit completo. Use `/engineering:hspec-archive` quando quiser fechar a task."

# hspec-audit

## Overview

The audit is the closing phase of an hspec task. It produces two complementary documents:

- **`AUDIT.md`** — formal technical trail for future reference. Six sections, structured, links to artifacts. Audience: future-you, future engineers.
- **`DEBRIEFING.md`** — pt-BR narrative for defending the PR. Adapted from the original pr-debrief; the judges run against the structured artifacts (not raw chat).

At conclusion, asks via AskUserQuestion whether to archive the task immediately.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `implemented` OR `auditing` (re-entry).
   - Anything else → abort with next valid command.
   - Re-entry → AskUserQuestion: "Continuar (regenera os dois docs) / Cancelar".
3. Invoke `plugins/engineering/scripts/hspec-state.sh transition --to auditing` to set status. stderr é propagado as-is.

## Inputs to load

1. `TASK.md`, `decisions.json`, `FINDINGS.md`, `plan.md` (or `ROADMAP.md` + `phases/*/plan.md`), `IMPLEMENTATION.md`.
2. `CONTEXT.md` + `docs/adr/`.
3. Git: `git log --oneline --grep="^\[hspec/<slug>\]"` + `git diff <first-sha>..<last-sha>` (or HEAD).

## Step 1 — Write AUDIT.md

Dispatch an audit subagent (use `general-purpose` or a dedicated one if available) with all inputs inlined and the `AUDIT-FORMAT.md` spec. The subagent writes `.hspec/tasks/<slug>/AUDIT.md`.

The 6 sections (per [AUDIT-FORMAT.md](./AUDIT-FORMAT.md)):

1. **Intent** — verbatim from TASK.md.
2. **Grill phase** — decisions, CONTEXT.md/ADR deltas, deferred open-for-planner.
3. **Planning phase** — decisions, iterations to PASS, plan mode.
4. **Implementation phase** — decisions (deviations), waves, verifier findings, commits.
5. **Causal trace** — code → task → decision → intent, with **chain breaks** explicitly listed.
6. **Debrief summary** — bridge paragraph to DEBRIEFING.md.

## Step 2 — Write DEBRIEFING.md with judge loop

This mirrors the original pr-debrief loop, but with structured inputs instead of chat:

```
For attempt N in 1..3:
  1. Generate DEBRIEFING.md per DEBRIEFING-FORMAT.md
  2. Dispatch debriefing-code-judge + debriefing-narrative-judge IN PARALLEL
     - code-judge inputs: <document>, <diff>, <commit-log>, <verdict-schema>
     - narrative-judge inputs: <document>, <decisions-json>, <findings-md>,
       <task-md>, <audit-md>, <verdict-schema>
  3. Save verdicts to debriefing-reviews/iter-N/{code.json, narrative.json}
  4. Before trusting any judge verdict JSON, run
     `plugins/engineering/scripts/validate-verdict.sh <path-to-verdict.json>`
     on each file. If validate-verdict exits non-zero, the audit fails — stderr
     is propagated as-is (no swallowing, no retry on schema failure).
  5. If both PASS (and both passed validate-verdict) → exit ✓
  6. If any BLOCK → halt, surface to user (regeneration won't fix structural fabrication)
  7. Else regenerate with both verdicts' findings as input for next attempt
```

After 3 attempts without PASS → AskUserQuestion: "3 tentativas sem aprovação. Aceitar versão atual / Tentar mais um round / Pular DEBRIEFING.md (mantém AUDIT.md apenas)".

## Step 3 — Archive prompt

After both docs are written successfully:

1. Invoke `plugins/engineering/scripts/hspec-state.sh transition --to audited` to mark the task complete. stderr é propagado as-is.
2. AskUserQuestion:

   > Audit completo. AUDIT.md e DEBRIEFING.md prontos na pasta da task. O que fazer?
   >
   > - Arquivar task agora (libera slot para nova task) — recomendado
   > - Manter aberta para revisitar (você arquiva manualmente depois com `/engineering:hspec-archive`)

3. If "Arquivar":
   - Move `.hspec/tasks/<slug>/` → `.hspec/tasks/archived/<slug>/`.
   - Clear `.hspec/state.json` → `{"active_task": null}`.
   - Output: "Task arquivada. `.hspec/tasks/archived/<slug>/` contém todos os artefatos. Você pode iniciar uma nova task com `/engineering:hspec-new-task`."

4. If "Manter aberta":
   - Output: "Task `<slug>` permanece em estado `audited`. Use `/engineering:hspec-archive` quando estiver pronto."

## Hard rules

1. **AUDIT.md before DEBRIEFING.md.** The narrative-judge consumes AUDIT.md as one of its inputs.

2. **Judges run in parallel.** Halves wall-clock time.

3. **Source of truth precedence** (per DEBRIEFING-FORMAT.md): diff > decisions.json > FINDINGS.md > AUDIT.md > TASK.md. Never chat.

4. **No new decisions during audit.** Audits report, they don't decide.

5. **Section 5 of AUDIT.md (causal trace) must list chain breaks explicitly** — even if none, write "*Nenhum chain break identificado.*"

6. **DEBRIEFING.md regeneration is from scratch.** Don't edit a rejected version — discard and rebuild with judge findings as inputs.

## File outputs

```
.hspec/tasks/<slug>/
├── AUDIT.md
├── DEBRIEFING.md
└── debriefing-reviews/iter-N/{code.json, narrative.json}
```

After "Arquivar":

```
.hspec/tasks/archived/<slug>/
└── (all of the above)
```

## Anti-patterns

- ❌ Writing DEBRIEFING.md first — narrative-judge needs AUDIT.md to validate chain-break callouts.
- ❌ Using raw chat as input — hspec doesn't preserve chat; structured artifacts are the truth.
- ❌ Skipping the archive prompt — leaves orphan tasks in `.hspec/tasks/` blocking future `hspec-new-task`.
- ❌ Editing AUDIT.md or DEBRIEFING.md by hand — invalidates the audit signal. If something's wrong, regenerate.
