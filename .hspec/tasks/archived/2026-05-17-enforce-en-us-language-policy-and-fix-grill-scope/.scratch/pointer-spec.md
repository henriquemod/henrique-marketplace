# Pointer Spec (locked)

## Canonical phrasing

The pointer line is a single Markdown blockquote line, byte-identical across every target file:

```
> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.
```

## Placement rule

- Insert the pointer line as the first non-empty line after the H1 heading.
- If the file has a one-line italicized subtitle immediately after the H1 (e.g. `*Loaded by: ...*`), insert the pointer line immediately after that subtitle.
- The pointer line is separated by a blank line above and a blank line below.
- Do not add a `## Language` section header. Do not duplicate the matrix.
- Idempotency: if the file already contains `LANGUAGE-POLICY.md`, skip it.

## Relative-path note

Every enumerated target file lives at `plugins/engineering/skills/<skill-dir>/<file>.md`, so the relative link `../../LANGUAGE-POLICY.md` resolves to `plugins/engineering/LANGUAGE-POLICY.md`. The T-01 enumeration confirms all targets are at this two-level depth; if a future target lives at a different depth, T-04 (or its successor) must adjust the link.
