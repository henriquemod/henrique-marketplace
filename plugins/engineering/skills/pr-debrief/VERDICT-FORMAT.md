# Verdict Format

Canonical output contract for `pr-debrief-code-judge` and `pr-debrief-narrative-judge`. The `/engineering:pr-debrief` orchestrator reads this file once per run and inlines its contents into both judge prompts under a `<verdict-schema>` block. Both agents MUST return JSON matching this schema, with no prose preamble, no markdown code fences, no surrounding text. The orchestrator parses the response as JSON directly.

## Schema

```json
{
  "verdict": "approved" | "rejected",
  "issues": [
    {
      "severity": "blocker" | "warning",
      "location": "<section heading from the document, or 'global'>",
      "problem": "<one-line description of what is wrong>",
      "evidence": "<verbatim quote from doc/code/chat, or path:line reference>"
    }
  ],
  "summary": "<1-2 sentences describing the overall judgement, for orchestrator logging>"
}
```

## Field rules

- **`verdict`**: `"approved"` iff there are zero issues with severity `"blocker"`. Warnings do not affect the verdict.
- **`issues`**: array, may be empty. Order does not matter. Each issue must include all four fields.
- **`severity`**:
  - `"blocker"` — the document is materially wrong in a way that would damage the user's credibility in PR review. For the code-judge: a fabrication (claim with no support in the diff). For the narrative-judge: a missing important decision, a misrepresented rationale, or fundamentally wrong tone.
  - `"warning"` — imperfection worth noting but not disqualifying. The user can ship as-is and edit later.
- **`location`**: the heading of the affected section in the document (e.g. `"O que pode pegar > Cache de sessão"`), or `"global"` if the issue is structural/tonal across the whole doc.
- **`problem`**: one sentence, plain language. Avoid abstract critique — state what is concretely wrong.
- **`evidence`**: a verbatim snippet from the document being audited, paired (where possible) with a quote from the source of truth (code diff or chat) that contradicts or omits it. For pure tonal issues, quote the offending document passage.
- **`summary`**: one or two sentences. Used by the orchestrator to log a human-readable trace of the iteration. Do not repeat the issue list — give a holistic read.

## Example: approved verdict

```json
{
  "verdict": "approved",
  "issues": [],
  "summary": "Document accurately reflects the diff. All highlighted decisions are supported by the code. No fabrications detected."
}
```

## Example: approved with warnings

```json
{
  "verdict": "approved",
  "issues": [
    {
      "severity": "warning",
      "location": "O que pode pegar > Escolha do índice",
      "problem": "Claims the index 'covers the most common query' but the diff does not include any query measurement; the rationale may be inferred rather than verified.",
      "evidence": "doc: 'cobre a query mais comum'; diff shows CREATE INDEX with no benchmark context"
    }
  ],
  "summary": "Document is factually consistent with the diff. One unverifiable rationale claim worth flagging but not blocking."
}
```

## Example: rejected verdict

```json
{
  "verdict": "rejected",
  "issues": [
    {
      "severity": "blocker",
      "location": "O que pode pegar > Refactor do middleware de auth",
      "problem": "Document describes a refactor to the authentication middleware, but the diff does not modify any file under auth/ or any middleware-related code.",
      "evidence": "doc: 'a gente reescreveu o middleware de auth para...'; diff touches only src/billing/ and src/reports/"
    },
    {
      "severity": "warning",
      "location": "Ficou em aberto",
      "problem": "Lists a deferred test as open, but the diff includes the test under tests/billing/test_reports.py.",
      "evidence": "doc: 'teste do cálculo de imposto ficou para depois'; diff adds tests/billing/test_reports.py::test_tax_calculation"
    }
  ],
  "summary": "Document fabricates a major decision (auth middleware refactor) that does not appear in the diff. Rejected pending regeneration."
}
```
