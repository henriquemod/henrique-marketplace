# Verdict Format

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

Canonical output contract for hspec judge agents (`plan-feasibility-judge`, `plan-alignment-judge`, `debriefing-code-judge`, `debriefing-narrative-judge`). Orchestrators inline this file's contents into judge prompts under a `<verdict-schema>` block. Judges MUST return JSON matching this schema — no prose preamble, no markdown fences, no surrounding text. Orchestrators parse the response as JSON directly.

## Schema

```json
{
  "verdict": "PASS" | "REVISE" | "BLOCK",
  "issues": [
    {
      "severity": "blocker" | "major" | "minor",
      "location": "<section heading or task id or 'global'>",
      "problem": "<one-line description of what is wrong>",
      "evidence": "<verbatim quote or path:line reference>",
      "suggested_fix": "<optional — short prescription>"
    }
  ],
  "summary": "<1-2 sentences for orchestrator logging>"
}
```

## Verdict rules

- **`PASS`** — zero `blocker` or `major` issues. The artifact is good enough to proceed. `minor` issues are acceptable.
- **`REVISE`** — at least one `major` issue exists, but the artifact is fixable in another iteration. Orchestrator re-loops with these issues as feedback for the next pass.
- **`BLOCK`** — at least one `blocker` issue exists indicating a fundamental flaw that another iteration won't fix (e.g., plan contradicts a locked decision, debriefing claims something not in the diff). Orchestrator halts the loop and surfaces to the user.

## Severity rules

- **`blocker`** — fundamental issue. For plan judges: contradicts a locked decision, violates an ADR, references nonexistent code. For debriefing judges: fabricates content not in the diff/decisions.
- **`major`** — important issue that needs fixing but can be addressed in another iteration. Missing pieces, ambiguous task definitions, weak rationale, missing `depends_on` fields, etc.
- **`minor`** — imperfection worth noting but not disqualifying.

## Field rules

- **`location`** — section heading in the audited doc, task id from PLAN.md, or `"global"` for structural issues.
- **`problem`** — one sentence, plain language. State what is concretely wrong.
- **`evidence`** — verbatim quote from the artifact being audited paired (where applicable) with the source-of-truth contradiction (diff, decision JSON, ADR, TASK.md).
- **`suggested_fix`** — optional. When provided, the next iteration's builder agent will see this prescription.
- **`summary`** — holistic read, not a repeat of the issue list.

## Example: PASS

```json
{
  "verdict": "PASS",
  "issues": [],
  "summary": "Plan tasks are well-decomposed with explicit depends_on graphs. All tasks align with grill decisions #3 and #7."
}
```

## Example: REVISE

```json
{
  "verdict": "REVISE",
  "issues": [
    {
      "severity": "major",
      "location": "task:T-04",
      "problem": "Task T-04 has no depends_on field but mutates files created by T-02.",
      "evidence": "PLAN.md T-04: files_to_touch: ['src/foo.ts']; T-02 creates src/foo.ts",
      "suggested_fix": "Add depends_on: ['T-02'] to T-04."
    }
  ],
  "summary": "Plan is mostly correct but the dependency graph is incomplete in one task."
}
```

## Example: BLOCK

```json
{
  "verdict": "BLOCK",
  "issues": [
    {
      "severity": "blocker",
      "location": "task:T-01",
      "problem": "Task T-01 proposes Redis for caching, but decision #5 (phase: grill) explicitly locked SQLite cache.",
      "evidence": "PLAN.md T-01: 'add Redis client'; decisions.json #5: 'SQLite chosen over Redis to avoid runtime dependency'"
    }
  ],
  "summary": "Plan contradicts a locked grill decision. Cannot be salvaged by revision — needs re-planning with corrected premise."
}
```
