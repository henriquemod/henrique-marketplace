# Decisions Format

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

Canonical schema for `.hspec/tasks/<slug>/decisions.json`. Single file per task. Decisions are appended atomically via `scripts/`hspec decision add`` — never edited by hand.

## Schema

```json
{
  "task_slug": "2026-05-16-evolve-engineering-plugin",
  "decisions": [
    {
      "id": 1,
      "question": "Where do framework artifacts live?",
      "decision": "Hidden .hspec/ folder, separate from docs/",
      "rationale": "Separates workflow artifacts (per-session, ephemeral) from project documentation (curated, permanent).",
      "alternatives_considered": [
        "docs/hspec/ explicit",
        "everything inside docs/"
      ],
      "phase": "grill",
      "decided_at": "2026-05-16T14:23:00Z",
      "links_to": []
    }
  ]
}
```

## Field rules

- **`id`** — auto-incremented integer, 1-based. Set by the script, never by the agent.
- **`question`** — the *exact* question that was being resolved. Phrase as a question, not as the answer.
- **`decision`** — the answer, in one sentence. No qualifiers, no "we should consider".
- **`rationale`** — why this answer over the alternatives. One or two sentences. Cite constraints, prior decisions, or empirical observations when possible.
- **`alternatives_considered`** — array of strings. Each string is a one-line description of an alternative that was on the table and rejected. Empty array allowed but discouraged — most real decisions had at least one alternative.
- **`phase`** — auto-set by the script from active task state. Never passed by the agent. Values: `grill`, `planning`, `implementation`.
- **`decided_at`** — ISO-8601 UTC. Set by the script.
- **`links_to`** — optional array of references to upstream artifacts that this decision depends on. Format: `"decision:<id>"`, `"task:<section>"` (e.g. `"task:scope"`), `"adr:<NNNN>"`, `"finding:<heading>"`. Empty array if no explicit upstream.

## When to call ``hspec decision add``

Call **the moment a decision crystallizes** — not at the end of a thread, not batched. Crash safety relies on immediate writes.

A decision crystallizes when:

1. The user has confirmed an answer to a real question (not a clarification).
2. The answer would change downstream artifacts (`PLAN.md`, code, ADRs) if reversed.
3. The choice was non-obvious — there was a real alternative worth recording.

Do NOT call for:

- Mechanical clarifications ("yes, in this file").
- Restating something already locked in TASK.md or an ADR.
- The agent's internal reasoning that the user did not endorse.

## Anti-patterns

- ❌ Calling once at the end with a summary of all decisions — defeats crash safety.
- ❌ Editing the JSON directly — breaks atomicity, invites format drift.
- ❌ Embedding markdown in `decision` or `rationale` fields — keep them plain strings.
- ❌ Vague `question` like "Architecture?" — write the real question being asked.

## Reading decisions downstream

Filter by phase using `jq`:

```bash
jq '.decisions[] | select(.phase=="grill")' .hspec/tasks/<slug>/decisions.json
```

Build causal chains by following `links_to`:

```bash
jq '.decisions[] | select(.links_to | index("decision:3"))' .hspec/tasks/<slug>/decisions.json
```
