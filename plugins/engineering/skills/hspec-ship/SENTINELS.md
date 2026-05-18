# HSPEC Sentinel Registry

This file enumerates every legal `<!-- HSPEC:FILL <slot> -->` sentinel an LLM may
encounter when filling an hspec-ship PR template. Only slots listed here are
authorized. Any other sentinel name must be treated as an error and surfaced —
never invented, never silently filled.

## Sentinel form

The exact, canonical form is:

```
<!-- HSPEC:FILL <slot> -->
```

- Single space on each side of `HSPEC:FILL` and `<slot>`.
- `<slot>` is one of the values in the registry table below.
- The sentinel must be replaced in-place by the generated content; the comment
  itself is consumed (not preserved) once filled.

## Registry

| slot                 | purpose                                                                                          | max_paragraphs | language                |
| -------------------- | ------------------------------------------------------------------------------------------------ | -------------- | ----------------------- |
| `summary`            | Reviewer-facing prose summary of the change; only prose slot in the default body.                | 2              | per language detector   |
| `summary-translated` | Reserved for future use (e.g. bilingual PRs). Currently unused — must not be emitted by callers. | 0              | reserved                |
| `risk-notes`         | Optional callouts of rollout risks / mitigations; emitted only when the template contains it.    | 1              | per language detector   |

## Behavior notes

- **`summary`**: 1–2 short paragraphs, reviewer-facing tone, written in the
  language chosen by the language detector. This is the only prose slot in the
  default body template.
- **`summary-translated`**: Reserved. Today the skill must leave it untouched
  and templates should not contain it. Listed here so future bilingual flows can
  adopt it without re-opening the registry contract.
- **`risk-notes`**: Optional. The LLM only fills this slot when the template
  actually contains the sentinel; absence means the template author opted out.
  Keep to a single tight paragraph (bulleted list allowed within that budget).

## Multi-template handling

If `build-pr-body.sh` stderr contains a line of the form `HSPEC_MULTI_TEMPLATE:<comma-separated paths>`, the repo has multiple PR templates and the script could not pick one unambiguously. Parse the paths and AskUserQuestion, presenting each path as a discrete option. Re-invoke `build-pr-body.sh --template <chosen-path> <slug>` with the user's choice.

The body skeleton conforms to [`PR-BODY-FORMAT.md`](./PR-BODY-FORMAT.md) when no repo template is present, or to the repo template otherwise. Both cases may contain `<!-- HSPEC:FILL <slot> -->` sentinels.

## Fill semantics (LLM step)

Filling sentinels is the **only** generative step in hspec-ship. The registry above is authoritative.

**Hard rule.** The LLM may **only** replace text inside `<!-- HSPEC:FILL <slot> -->` regions. Every other byte of the body — headers, code fences, mechanical sections (Changes, Key Decisions, Verification, Trace), repo-template prose, ticket header — is **frozen** and must pass through unchanged. The sentinel comment itself is consumed (replaced in-place).

Unknown sentinel slots (not in the registry above) → surface as an error, do not invent content.

## Anti-patterns

- ❌ Editing mechanical sections (Changes, Key Decisions, Verification, Trace) — they are deterministically generated. If wrong, fix the generator, not the output.
- ❌ Inventing sentinel slots not in the registry above — surface as an error instead.
- ❌ Filling `summary-translated` — reserved for future bilingual flows; templates must not emit it today.
- ❌ Filling `risk-notes` when the template does not contain the sentinel — absence is an opt-out signal.
- ❌ Preserving the `<!-- HSPEC:FILL <slot> -->` comment after fill — the sentinel is consumed in-place, not retained.
