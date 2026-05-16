---
name: hspec-grill
description: Run the hspec grill phase — relentless one-question interview that captures decisions atomically and synthesizes FINDINGS.md at conclusion. Requires an active task in 'initialized' state.
---

## Pre-conditions and state transitions

You are orchestrating the grill phase of an active hspec task. Your job is to validate state, run the interview, and confirm the resulting artifacts.

User invocation arguments (if any) are treated as additional context for the grill.

### Step 1 — Validate state

Run the state-machine gate via the deterministic script:

```bash
plugins/engineering/scripts/hspec-state.sh assert --expect initialized,grilling
```

The script encapsulates the canonical pt-BR error messages and the legal-status enumeration. If the assert fails, propagate the script's stderr to the user as-is and abort — do not rephrase, summarize, or supplement the message. The multi-value `--expect` allows re-entry from a previously interrupted grilling session.

If `active_task` is null (no active task) the script will surface the canonical "no active task" message; propagate as-is.

If status is `initialized` and `decisions.json` already exists with entries, ask via AskUserQuestion whether to continue (additive) or restart.

### Step 2 — Transition into grilling

Before running the interview, transition the task into the active grilling state:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilling
```

Then run the grill as described below. You are responsible for:

- Loading TASK.md, decisions.json (if present), CONTEXT.md, ADRs.
- Running the interview, one question at a time.
- Calling `plugins/engineering/scripts/add-decision.sh` for each crystallized decision.
- Updating CONTEXT.md inline and creating ADRs sparingly.
- Triggering the closing AskUserQuestion when mutual understanding is reached.
- Writing FINDINGS.md.

When the user picks "Concluir sessão", close the grilling phase by transitioning the task forward:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilled
```

stderr from any `hspec-state.sh` invocation is propagated as-is.

### Step 3 — Confirm

After conclusion:

1. Verify `FINDINGS.md` exists with all 4 sections.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "grilled", ...}`.
3. Verify `decisions.json` has at least one entry (a grill that locked zero decisions is suspicious — surface a warning).

Output:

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
