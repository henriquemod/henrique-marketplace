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
