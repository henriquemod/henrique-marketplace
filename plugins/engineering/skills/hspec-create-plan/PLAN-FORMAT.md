# Plan Format

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

Canonical structure for `.hspec/tasks/<slug>/PLAN.md` (single-plan mode) or `.hspec/tasks/<slug>/phases/NN-<slug>/PLAN.md` (multi-phase mode). Produced by the `plan-builder` agent and audited by `plan-feasibility-judge` + `plan-alignment-judge`.

> **Source of truth:** `plugins/engineering/scripts/extract-plan.sh`. Any PLAN.md that doesn't parse cleanly via that script is invalid by definition. Every rule below is enforced (or enforceable) against the JSON that script emits.

## File anatomy

A PLAN.md is exactly two things, in this order:

1. A **YAML frontmatter block** delimited by `---` on its own line at the top and another `---` line that closes it.
2. A **body** containing one or more `<task id="T-NN+">…</task>` XML blocks — id width is two-or-more digits, matching the regex `T-\d{2,}` enforced by `extract-plan.sh:71` (typically under a `## Tasks` heading, though only the blocks themselves are parsed).

Anything else (prose, headings, summaries) is allowed but ignored by the parser.

## Frontmatter spec

```yaml
---
plan_id: <stable string, e.g. "2026-05-16-revisar-engineering-plugin/phase-02">
task_slug: <slug used in .hspec/tasks/>
mode: single-plan          # or: multi-phase
phase: 02-scripts-utils    # REQUIRED when mode == multi-phase; OMIT when single-plan
generated: 2026-05-16      # ISO date (YYYY-MM-DD)
iteration: 1               # integer, 1..3 (revision loop cap)
---
```

Field reference:

| Field        | Type    | Required                       | Notes                                                |
|--------------|---------|--------------------------------|------------------------------------------------------|
| `plan_id`    | string  | yes                            | Stable across iterations of the same plan.           |
| `task_slug`  | string  | yes                            | Matches the directory name under `.hspec/tasks/`.    |
| `mode`       | enum    | yes                            | `single-plan` or `multi-phase`.                      |
| `phase`      | string  | only when `mode: multi-phase`  | Phase directory name (e.g. `02-scripts-utils`).      |
| `generated`  | string  | yes                            | ISO date the plan was last generated.                |
| `iteration`  | integer | yes                            | 1-based; capped at 3 by the revision loop.           |

## `## Tasks` section

The body should contain a `## Tasks` heading followed by one `<task>` block per unit of work. Each block looks like:

```xml
<task id="T-NN">
  <name>Short imperative name</name>
  <description>One paragraph: what to build and why it traces to TASK.md / FINDINGS.md.</description>
  <files_to_touch>
- path/to/file_a.ts
- path/to/file_b.ts
  </files_to_touch>
  <depends_on>T-01, T-02</depends_on>
  <verification_criteria>
- Concrete, mechanically checkable assertion #1
- Concrete, mechanically checkable assertion #2
  </verification_criteria>
  <notes>Optional. Gotchas, decisions.json refs, ADR pointers, etc.</notes>
</task>
```

Required children: `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>` — must match `_REQUIRED_CHILDREN` in `extract-plan.sh:73`.
Optional child: `<notes>`.

`<files_to_touch>` and `<verification_criteria>` carry a markdown bullet list as text content (one `- item` per line). `<depends_on>` is a CSV of task ids (`T-01, T-02`) or empty (`<depends_on></depends_on>`) — never omitted.

**Prose-bearing children (`<description>`, `<notes>`, and any `<verification_criteria>` bullet that embeds a code snippet) SHOULD wrap their content in a `<![CDATA[ ... ]]>` section** to avoid having to escape `&`, `<`, and `>`. `xml.etree.ElementTree` reads CDATA transparently via `.text`, so the parser contract in `extract-plan.sh` is unchanged. Never inject a raw `<` or `&` outside a CDATA wrapper — the parser will reject the file. (Meta-rule: do not place the literal CDATA terminator inside a CDATA body.)

## Hard rules (audited by `plan-feasibility-judge`)

These are **syntactic gates**. Violation → verdict `REVISE` (or `BLOCK` if it makes the file unparseable).

1. **Frontmatter present and well-formed.** Two `---` delimiters; valid YAML mapping in between.
2. **All required frontmatter fields present** with the right shapes (see table above).
3. **`phase` field present iff `mode == multi-phase`.**
4. **Every task id matches `^T-\d{2,}$`** (e.g. `T-01`, `T-12`).
5. **Ids are unique and sequential** within the file (no gaps, no reuse).
6. **All required `<task>` children present and non-empty** — except `<depends_on>`, which may be empty.
7. **`<files_to_touch>` and `<verification_criteria>` are non-empty bullet lists.** Prose-only content fails (the parser extracts zero bullets → empty array → REVISE).
8. **Every `depends_on` reference resolves** to another task id defined in the same plan.
9. **No cyclical `depends_on`** in the dependency graph.
10. **Plan parses successfully via `extract-plan.sh`** with exit code 0. If it doesn't parse, no further audit is possible.

## Alignment rules (audited by `plan-alignment-judge`)

These are **semantic gates**. Violation → verdict `REVISE` or `BLOCK` depending on severity.

1. **Goal coverage.** Every Goal item from TASK.md is addressed by at least one task, or explicitly listed as already-satisfied in the plan prose (e.g. a `## Pre-conditions` section).
2. **Respect decisions.** No task contradicts an entry in `decisions.json`. Contradiction → `BLOCK`.
3. **Respect ADRs.** No task violates an architectural decision in `docs/adr/*.md` (or wherever the project keeps them). Violation → `BLOCK`.
4. **Scope discipline.** Tasks do not widen the scope beyond what was grilled in FINDINGS.md. New scope must be deferred or escalated, not silently absorbed.
5. **Entry points honored.** Suggested entry points from FINDINGS.md appear in the relevant task's `<files_to_touch>` unless the plan documents a reason to diverge.

## Verdicts

The revision loop and the judges speak a three-value vocabulary, consistent with `plugins/engineering/scripts/validate-verdict.sh`:

- `PASS` — plan is accepted as-is; proceed to execute.
- `REVISE` — fixable defects; `plan-builder` re-runs with feedback (up to 3 iterations).
- `BLOCK` — irrecoverable conflict (typically alignment with decisions/ADRs); human must intervene before re-planning.

## Multi-phase variant

When the task is large enough that `plan-decomposer` chose multi-phase mode, the on-disk layout becomes:

```
.hspec/tasks/<slug>/
  ROADMAP.md            # phase index, statuses, ordering
  phases/
    01-<slug>/PLAN.md   # frontmatter has mode: multi-phase, phase: 01-<slug>
    02-<slug>/PLAN.md
    ...
```

Each phase has its own `PLAN.md` following the frontmatter + `<task>` schema above. `ROADMAP.md` tracks phase status (`pending` | `planned` | `implementing` | `done`) and the inter-phase dependency order. Task ids restart at `T-01` inside each phase; globally they are addressed as `<phase>:T-NN` (e.g. `02-scripts-utils:T-06`).

## Anti-patterns

- **Anti-pattern: prose-only `files_to_touch`.** Writing `Touch the executor file` inside `<files_to_touch>` yields zero parsed bullets → REVISE. Always use `- path/to/file` lines.
- **Anti-pattern: vague verification criteria.** Bullets like `- works correctly` or `- looks good` are not mechanically checkable by `plan-vs-code-verifier`. Prefer `- grep -q 'foo' bar.md` or `- file X exports symbol Y`.
- **Anti-pattern: cyclical `depends_on`.** `T-01 → T-02 → T-01` deadlocks the wave executor; rejected at parse-time logic.
- **Anti-pattern: empty `depends_on` on every task** when real dependencies exist — defeats wave-based parallelization.
- **Anti-pattern: bundling "implement and test" in one task** — split, or make verification criteria explicit per concern.
- **Anti-pattern: summary that paraphrases TASK.md** instead of stating *this plan's* approach.
- **Anti-pattern: `<task>` children with embedded XML/markup that breaks `xml.etree.ElementTree`.** Prose fields (`<description>`, `<notes>`, and any `<verification_criteria>` bullet containing a code snippet) MUST be wrapped in a `<![CDATA[ ... ]]>` section. Never inject a raw `<` or `&` outside CDATA — the parser will reject the file. Keep non-prose children as plain text + bullet lines.

## Complete copyable example

The block below is a full valid plan with two tasks where `T-02` depends on `T-01`. It parses via `extract-plan.sh` and is the canonical reference any tooling can extract for self-test.

```markdown
---
plan_id: example-plan/phase-01
task_slug: example-plan
mode: multi-phase
phase: 01-example
generated: 2026-05-16
iteration: 1
---

# PLAN: Example phase

## Summary

Illustrative two-task plan showing the canonical frontmatter and task-block schema.

## Tasks

<task id="T-01">
  <name>Create greeter module</name>
  <description><![CDATA[Add a small module that exports a greet(name) function returning "Hello, <name>!". This is the foundation that T-02 will consume.]]></description>
  <files_to_touch>
- src/greeter.ts
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- File src/greeter.ts exists and exports a function named greet
- <![CDATA[Running `node -e "require('./src/greeter').greet('world') && process.exit(0)"` exits 0]]>
  </verification_criteria>
  <notes><![CDATA[Keep the API surface minimal; no I/O. Avoid generics like Array<T> in the public signature.]]></notes>
</task>

<task id="T-02">
  <name>Wire greeter into CLI entry point</name>
  <description><![CDATA[Import greet from src/greeter.ts in the CLI bootstrap and call it with argv[2], printing the result to stdout. Depends on T-01 because the symbol must exist.]]></description>
  <files_to_touch>
- src/cli.ts
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
- <![CDATA[Running `node src/cli.ts hspec` prints "Hello, hspec!" to stdout]]>
- <![CDATA[grep -q "from './greeter'" src/cli.ts && echo ok]]>
  </verification_criteria>
</task>
```

This single fenced ```` ```markdown ```` block is the one extracted by tooling via:

```
awk '/^```markdown$/,/^```$/' PLAN-FORMAT.md | sed '1d;$d'
```

There is exactly one ```` ```markdown ```` block in this file. Other inline examples above use untagged or non-`markdown` fences on purpose.
