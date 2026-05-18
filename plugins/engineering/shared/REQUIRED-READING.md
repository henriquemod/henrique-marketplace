# REQUIRED-READING convention

## Purpose

Each `SKILL.md` declares the `shared/` references it assumes are pre-loaded by
placing a single `<required_reading>` block at the very top of its body —
immediately after the YAML frontmatter and before any prose. The block tells
both the human reader and the Phase 06 lint which canonical references the
skill leans on, so individual skills can stay short and stop re-stating shared
protocol inline.

This mirrors GSD's `mandatory-initial-read.md` model: a declarative include
list anchored at a fixed location in the document, machine-checkable, with no
prose drift.

## Block syntax

- **Tag**: literal `<required_reading>` open tag and `</required_reading>`
  close tag. Lower-case, underscore-separated, no attributes.
- **Body**: a markdown bullet list. One bullet per reference. Each bullet is a
  path relative to the repo root, e.g.
  `- plugins/engineering/shared/COMMIT-PROTOCOL.md`. No descriptions, no
  inline comments — just the path.
- **Placement**: the block MUST be the first non-frontmatter element in the
  `SKILL.md` body. Nothing (not even a heading) precedes it.
- **Resolution**: every bullet path is resolved relative to the repository
  root. Phase 06 lint enforces that each resolved path exists on disk and
  that every `SKILL.md` carries the block.

## Reference catalog

| Path | Origin |
| --- | --- |
| `plugins/engineering/shared/COMMIT-PROTOCOL.md` | Phase 04, F-DUP-01 |
| `plugins/engineering/shared/COMMIT-FORBIDDEN.md` | Phase 04, F-DUP-02 |
| `plugins/engineering/shared/LANGUAGE-POLICY.md` | Phase 04, F-DUP-03 |
| `plugins/engineering/shared/PRECONDITIONS.md` | Phase 04, F-DUP-04/05/10 |
| `plugins/engineering/shared/lib/research-schema.json` | Phase 04, F-DUP-06 |
| `plugins/engineering/shared/CONTEXT-BUDGET.md` | Phase 05, T-01 |
| `plugins/engineering/shared/GATES.md` | Phase 05, T-02 |
| `plugins/engineering/shared/REQUIRED-READING.md` | Phase 05, T-03 (self-reference) |
| `plugins/engineering/shared/TRIGGER-SURFACE.md` | Phase 05, T-04 |

## Selection rules

Default minimum for every skill (always cite):

- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`

Conditional additions:

- Skills that **commit** to git: cite `COMMIT-PROTOCOL.md` and
  `COMMIT-FORBIDDEN.md`.
- Skills with **gates** (status transitions, blocking checks): cite
  `GATES.md`.
- Skills with **preconditions** (clean tree, active task, status checks):
  cite `PRECONDITIONS.md`.
- **Bilingual** skills (pt-BR user-facing output, English internals): cite
  `LANGUAGE-POLICY.md`.
- Skills that **consume research artifacts** conforming to the shared
  schema: cite `lib/research-schema.json`.

## Resolution and lint

Phase 06 lint will:

1. Parse each `SKILL.md` body.
2. Find the first `<required_reading>` block.
3. Resolve every bullet path against the repository root.
4. **Fail lint** if any resolved path does not exist on disk.
5. **Fail lint** if a `SKILL.md` is missing the block entirely.

There is no allow-list of empty blocks: every skill must declare at least the
default minimum.

## Worked example

The following is the literal block that ships at the top of
`plugins/engineering/skills/hspec-nuke/SKILL.md`:

```
<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/COMMIT-PROTOCOL.md
- plugins/engineering/shared/COMMIT-FORBIDDEN.md
- plugins/engineering/shared/PRECONDITIONS.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
</required_reading>
```

Why each reference is appropriate for `hspec-nuke`:

- `REQUIRED-READING.md`, `CONTEXT-BUDGET.md`, `TRIGGER-SURFACE.md` — default
  minimum required of every skill.
- `COMMIT-PROTOCOL.md` + `COMMIT-FORBIDDEN.md` — `hspec-nuke` records a
  dedicated commit when wiping the active task directory; both the protocol
  and the forbidden-pattern list apply.
- `PRECONDITIONS.md` — `hspec-nuke` refuses to run past certain status values
  (implementing/implemented/auditing/audited/shipped) and requires an active
  task; precondition checks are shared.
- `LANGUAGE-POLICY.md` — the destructive-confirmation prompt is pt-BR with
  `Cancelar` as the default-safe choice, so the bilingual policy governs.

Provenance: derived from F-EXT-01 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.
