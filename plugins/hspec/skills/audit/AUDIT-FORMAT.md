# Audit Format

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

Canonical structure for `.hspec/tasks/<slug>/AUDIT.md`. Written by `hspec-audit` at the end of a task. The audit traces the **causal chain** from original intent to final code, exposing where the chain held and where it broke.

This is the technical companion to `DEBRIEFING.md`. Where DEBRIEFING is the narrative for defending the PR, AUDIT is the forensic trail for future reference.

## Structure

```markdown
# AUDIT: <task slug>

**Audited:** YYYY-MM-DD
**Status:** audited
**Commits:** N (range: <first-sha>..<last-sha>)

## 1. Intent

<Quote of Raw Intent from TASK.md, verbatim.>
<Goal summary, 1-2 sentences.>
<Scope as recorded in TASK.md.>

## 2. Grill phase

**Decisions locked:** N (see decisions.json, phase=grill)

<Compact list of grill decisions with one-line summaries:
- #1: <decision> — <one-line rationale>
- #2: <decision> — ...>

**Glossary deltas (CONTEXT.md):**
<bullets of terms added/refined; or "no changes">

**ADRs created:**
<list with paths; or "no ADRs created">

**Open-for-planner items deferred:** N
<reference to FINDINGS.md section 3>

## 3. Planning phase

**Decisions locked:** N (see decisions.json, phase=planning)

**Plan mode:** single-plan | multi-phase (N phases)

**Iterations to PASS:** N (of max 3)

<For each iteration: which judge raised which issue, how the next iteration addressed it.
Pull from plan-reviews/iter-N/{feasibility,alignment}.json.>

**Open-for-planner items resolved vs. still open:**
<table or bullets>

## 4. Implementation phase

**Decisions locked:** N (see decisions.json, phase=implementation)

**Waves executed:** N
<For each wave: task ids, duration, subagent dispatched.>

**Verifier findings:**
<Per task: minor deviations auto-recorded as decisions; major deviations that paused for user input.>

**Commits:**
<task-scoped git log output (for example `git log --oneline -- .hspec/tasks/<slug>`), or quoted summary>

## 5. Causal trace

<This is the heart of the audit. For each piece of code that changed,
trace it back through plan task → planning decisions → grill decisions → intent.

Format:
- `src/foo/bar.ts:42-58` → task `T-03` → planning decision #4 → grill decision #7 → intent "X"
- ...

End the section with **chain breaks** — things in the intent that did NOT trace to code,
or code changes that did NOT trace to a decision. These are the real audit findings.>

**Chain breaks identified:** N
<bullets describing each>

## 6. Debrief summary

<2-3 paragraphs: what was delivered vs. original intent. What surprises emerged.
What lessons apply to future tasks. This is the bridge to DEBRIEFING.md
(which is a different document, in pt-BR, with a different audience).>
```

## Hard rules

1. **All six sections must be present**, in this order. Empty sections write a single italic line ("*No decisions in this phase.*").

2. **Section 5 (Causal trace) is mandatory and non-trivial.** It must include at least:
   - One mapping per task in the plan (code → task → decision → intent).
   - Explicit listing of chain breaks, or a statement that none were found.

3. **Section 2-4 link to `decisions.json` ids**, not paraphrase them. The audit is an index over decisions.json, not a duplicate.

4. **Commit list reflects reality** — pulled from the task-scoped git history assembled by `hspec-audit` (for example `git log --oneline -- .hspec/tasks/<slug>`). Never fabricated.

5. **No new decisions in AUDIT.md.** Audit reports; it does not decide.

## Chain break categories

Use these labels when listing chain breaks in section 5:

- **Intent unfulfilled** — Goal item in TASK.md with no corresponding plan task and no code change. Worth flagging in DEBRIEFING.
- **Decision unimplemented** — Decision in `decisions.json` with no code reflecting it. Often valid (the decision was to *not* do something), but call it out.
- **Code without decision** — File change with no linkable plan task or decision. Indicates ad-hoc implementation that bypassed the framework.
- **Plan task without code** — Plan task that the verifier passed but produced no diff. Almost always a false positive in the verifier; flag for review.

## Anti-patterns

- ❌ Restating decisions.json in prose — audit indexes, doesn't duplicate.
- ❌ Skipping section 5 because "everything traced cleanly" — even then, the section must state so explicitly.
- ❌ Treating the audit as a celebration ("everything went well"). Audits surface friction; if there was none, write one sentence and move on.
