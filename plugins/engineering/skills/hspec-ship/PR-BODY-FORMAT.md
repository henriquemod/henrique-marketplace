# HSPEC Default PR Body Format

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

This document is the prescriptive spec for the **fallback PR body** emitted by
`build-pr-body.sh` (T-07) when no repo-level PR template is detected
(`.github/PULL_REQUEST_TEMPLATE.md`, `.github/pull_request_template.md`,
`docs/pull_request_template.md`, etc.).

It is consumed by tooling, not humans — keep the structure stable. Slot
semantics for any `<!-- HSPEC:FILL <slot> -->` sentinel are defined in
[`SENTINELS.md`](./SENTINELS.md); only sentinels listed in that registry are
legal here.

## Header

A single header line precedes Section 1, carrying the originating ticket:

```
Ticket: <value or blank>
```

- The literal token is `Ticket:` followed by one space.
- `<value>` is the ticket key/URL resolved from task metadata
  (`.hspec/tasks/<slug>/TASK.md` front-matter or `state.json`). If unresolved,
  emit `Ticket: ` (trailing space, blank value) — the slot must still exist so
  reviewers can fill it in.
- No blank line between the header and the `## Summary` heading is required,
  but one is permitted.

## Section order (fixed)

The body MUST contain exactly these five H2 headings, in this order:

1. `## Summary`
2. `## Changes`
3. `## Key Decisions`
4. `## Verification`
5. `## Trace`

No additional top-level sections. Subsections (H3+) are allowed inside any
section as long as they do not introduce a sibling H2.

### 1. Summary

Prose, reviewer-facing. This is the only slot the LLM fills; everything else is
mechanically generated. The section body is exactly:

```
<!-- HSPEC:FILL summary -->
```

The sentinel is replaced in-place per `SENTINELS.md` — 1–2 short paragraphs in
the language chosen by the language detector. The comment itself is consumed.

### 2. Changes

Mechanical. The script runs:

```
git diff --stat <base>..HEAD
```

…where `<base>` is the merge-base with the target branch (typically `origin/main`).
The raw output is fenced as a code block. No editorial commentary.

### 3. Key Decisions

Pulled from `.hspec/tasks/<slug>/decisions.json`. Filter rule:

- **Include** entries where `phase != "grill"`.
- **Exclude** entries where `phase == "grill"` — grill-phase decisions are
  interview turns, not durable architectural choices, and must not appear in
  the PR body.

Each retained entry is rendered as a bullet of the form:

```
- **<decision title or id>** — <one-line rationale> ([AUDIT](./.hspec/tasks/<slug>/AUDIT.md#<anchor>))
```

The link target is always the task's `AUDIT.md` (relative to repo root). If a
decision has no matching audit anchor, link to `AUDIT.md` without a fragment.

If the filtered list is empty, emit a single line: `_No non-grill decisions
recorded._`

### 4. Verification

Two parts, in order:

1. **Audit status** — one line: `Audit: <PASS|FAIL|PENDING>` derived from
   `state.json`'s audit result.
2. **AUDIT.md section checklist** — a markdown checklist mirroring the
   AUDIT.md section headings, each marked `[x]` if present and non-empty in
   the audit doc, `[ ]` otherwise. Example:
   ```
   - [x] Intent
   - [x] Plan vs. Code
   - [x] Deviations
   - [x] Risk
   - [x] Verification
   - [x] Sign-off
   ```

### 5. Trace

Relative links (from repo root) to the canonical hspec artifacts:

```
- [TASK](./.hspec/tasks/<slug>/TASK.md)
- [FINDINGS](./.hspec/tasks/<slug>/FINDINGS.md)
- [PLAN](./.hspec/tasks/<slug>/PLAN.md)
- [AUDIT](./.hspec/tasks/<slug>/AUDIT.md)
- [DEBRIEFING](./.hspec/tasks/<slug>/DEBRIEFING.md)
```

Omit any line whose target file does not exist.

## Complete example

For a task `2026-05-16-hspec-ship-pr-stage` with ticket `ENG-1234`:

```markdown
Ticket: ENG-1234

## Summary

<!-- HSPEC:FILL summary -->

## Changes

```
 plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md | 142 ++++++++++++++++++
 plugins/engineering/skills/hspec-ship/build-pr-body.sh  |  87 +++++++++++
 2 files changed, 229 insertions(+)
```

## Key Decisions

- **Fallback body owns five fixed sections** — keeps reviewer expectations stable across repos without templates ([AUDIT](./.hspec/tasks/2026-05-16-hspec-ship-pr-stage/AUDIT.md#decisions))
- **Grill-phase decisions filtered out** — interview turns are not durable architectural choices ([AUDIT](./.hspec/tasks/2026-05-16-hspec-ship-pr-stage/AUDIT.md#decisions))

## Verification

Audit: PASS

- [x] Intent
- [x] Plan vs. Code
- [x] Deviations
- [x] Risk
- [x] Verification
- [x] Sign-off

## Trace

- [TASK](./.hspec/tasks/2026-05-16-hspec-ship-pr-stage/TASK.md)
- [FINDINGS](./.hspec/tasks/2026-05-16-hspec-ship-pr-stage/FINDINGS.md)
- [PLAN](./.hspec/tasks/2026-05-16-hspec-ship-pr-stage/PLAN.md)
- [AUDIT](./.hspec/tasks/2026-05-16-hspec-ship-pr-stage/AUDIT.md)
- [DEBRIEFING](./.hspec/tasks/2026-05-16-hspec-ship-pr-stage/DEBRIEFING.md)
```
