---
name: hspec-grill
description: Use when an hspec task is in 'initialized' state and needs domain modeling, terminology sharpening, and decision capture before planning. Persists each resolved decision atomically to decisions.json and synthesizes FINDINGS.md at conclusion.
model_tier: opus
---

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
plugins/engineering/scripts/add-decision.sh \
  --question "..." \
  --decision "..." \
  --rationale "..." \
  --alternatives "alt1, alt2" \
  --links "decision:3, task:scope"
```

(Find the script by walking up from `.hspec/` to the plugin root, or use the absolute path from the plugin install location. The script auto-resolves the active task and infers `phase: grill` from state.)

See [DECISIONS-FORMAT.md](./DECISIONS-FORMAT.md) for the schema and when-to-call rules.

### Update CONTEXT.md inline

When a domain term is resolved, update `CONTEXT.md` immediately. Format in [CONTEXT-FORMAT.md](./CONTEXT-FORMAT.md). `CONTEXT.md` is a glossary — do NOT put implementation details there.

### Offer ADRs sparingly

Only offer to create an ADR when ALL three are true:

1. **Hard to reverse** — meaningful cost to change later.
2. **Surprising without context** — a future reader would wonder "why this way?"
3. **Result of a real trade-off** — genuine alternatives, picked one for specific reasons.

Use the format in [ADR-FORMAT.md](./ADR-FORMAT.md). When unsure, skip — ADRs are precious.

## When to conclude

When you judge that mutual understanding has been reached — open questions resolved, scope clear, decisions locked, no obvious gaps left — trigger the closing AskUserQuestion:

> Acredito que chegamos em um entendimento sólido aqui. O que fazer?
>
> - Concluir sessão de grill
> - Continuar discutindo algo que não ficou claro

If the user picks "Continuar", keep grilling. If "Concluir":

1. Write `FINDINGS.md` per [FINDINGS-FORMAT.md](./FINDINGS-FORMAT.md). Four sections: narrative thread, out-of-scope, open-for-planner, suggested entry points.
2. Verify `CONTEXT.md` reflects all resolved terms (catch-up pass if any were missed inline).
3. Update `.hspec/tasks/<slug>/state.json` → `{"status": "grilled", "updated_at": "..."}`.
4. Output: "Grill concluído. N decisões registradas. Próximo passo: `/engineering:hspec-create-plan`."

## Hard rules

1. **One question at a time.** Never stack 3 questions in one message — the user can't respond to a flood.

2. **Decisions go to JSON immediately, not in a final pass.** Crash safety relies on append-on-confirm.

3. **CONTEXT.md is a glossary, not a spec.** Anything with implementation detail does NOT belong there.

4. **The grill does not plan.** If you find yourself listing tasks or files-to-modify, stop — that's `hspec-create-plan`'s job. The grill's output is decisions and FINDINGS, never tasks.

5. **Do not write `FINDINGS.md` incrementally.** It is a synthesis pass written once at conclusion. Writing it earlier means it goes stale as the grill continues.

6. **Closing AskUserQuestion is mandatory.** Never auto-conclude. The user must explicitly confirm the session is over.

## Anti-patterns

- ❌ Batching decision captures ("I'll save all the decisions at the end") — defeats crash safety.
- ❌ Writing `FINDINGS.md` mid-grill — it becomes outdated and creates two sources of truth.
- ❌ Asking questions whose answers are already in `decisions.json` — re-litigates locked decisions, wastes the user's time.
- ❌ Putting implementation choices in `CONTEXT.md` — pollutes the glossary.
- ❌ Suggesting `/engineering:hspec-create-plan` before the user picks "Concluir" in the AskUserQuestion.
