# COMMIT-FORBIDDEN — anti-pattern catalogue for hspec stage commits

Single source of truth for forbidden patterns in hspec commit subjects
and bodies. Skills MUST cite this file with a one-line pointer rather
than restating the catalogue inline. Patterns listed here are
mechanically rejected by the SDK (`hspec commit run` →
`hspec_validate_subject` / `hspec_validate_body`).

## Forbidden in subject

- **H2 sections in the subject.** Subjects are a single Conventional
  Commits header line; they never contain `## ` headings.
- **Slug-in-scope.** Subjects like
  `docs(2026-05-17-revisar-enforcement-de-commits-hspec): ...` are
  forbidden. The scope is thematic
  (e.g. `docs(commits): ...`), never the task slug.
- **Stage-name-in-subject.** The standalone tokens `grill`, `audit`,
  `implement`, `implement-plan`, `plan`, `debrief`, and `pr-review`
  MUST NOT appear as bare words in the subject. The stage flag
  (`--stage <X>`) is an internal trigger; it never bleeds into message
  text.
- **Subjects of the form `<stage> T-XX: ...` or `<stage>: ...`.** Use
  `<type>(<thematic-scope>): <thematic-description>` exclusively.
- **Subjects containing bare filenames** (e.g.
  `docs(commits): COMMIT-PROTOCOL.md`). Subjects describe intent, not
  artifacts.

## Forbidden in body

- **Any `^## ` H2 section.** The body is prose bullets only — no
  headings of any level. Specifically forbidden across the audit
  sources: `## Verdict`, `## Findings`, `## Recommendations`,
  `## Outcome`, `## Decisions`, `## Decisions revisited`,
  `## Verification trail`, `## Follow-ups`, `## Files touched`,
  `## Wave summary`, `## Summary`, `## Locked decisions`,
  `## Open for planner`, `## Artifacts written`, `## Plan task`,
  `## Intent`, `## Acceptance / verification`.
- **Bulleted file lists.** A bullet of the form
  `- path/to/file.ext` or `- bare_filename.ext` is forbidden. `git
  show --stat` already surfaces touched files; body bullets describe
  WHY, not WHAT.
- **PASS / PASS / PASS or PASS / FAIL lists.** Verification check-lists
  belong in the audit artifact (`AUDIT.md`, `IMPLEMENTATION.md`),
  never in the commit body.
- **Bodies exceeding three bullets.** The contract is 0–3 prose
  bullets; a 0-bullet body is legal when the subject alone carries the
  rationale. The current runtime warns on 4–5 bullets and hard-rejects
  6+, so live docs and skills MUST stay within the 0–3 contract.

## Canonical trailer format

**There is no canonical `Spec-*` trailer.** The entire
`Spec-…Task` / `Spec-Task:` / `Spec-Stage:` / `Spec-Plan-Task:` family
of trailers is abolished. Do not append `Spec-` lines of any kind via
heredoc, `git commit --trailer`, or any other channel. The SDK owns
prefix derivation from `active_task`; trailers are no longer part of
the commit contract.

This finalises the drift the audit flagged in F-DUP-02 between
`Spec-…Task` (hspec-implement-plan), `Spec-Task:` (hspec-audit), and
`Spec-Plan-Task:` (hspec-create-plan). Tie-breaker chosen: the form
actually emitted by the SDK's `hspec commit run` template, which is
**no trailer at all**. The four source skills are converging on
abolition rather than picking one of the three variants; the SDK no
longer emits trailer metadata as part of the commit contract.

## Examples

**Subject — do:**

```
feat(shared): extract canonical COMMIT-PROTOCOL.md from six skill duplicates
docs(commits): registrar decisões sobre filosofia de commit bodies
refactor(commits): consolidate body validation in lib
```

**Subject — don't:**

```
docs(2026-05-17-act-on-context-engineering-audit-backlog): T-01
implement-plan T-01: create shared/COMMIT-PROTOCOL.md
chore: COMMIT-PROTOCOL.md
```

**Body — do** (0–3 prose bullets explaining WHY):

```
- Centraliza o commit ceremony em um único arquivo para que skills deixem de carregar cópias divergentes.
- Reconcilia o drift de chain do worktree escolhendo a versão mais granular como canônica.
```

**Body — don't:**

```
## Outcome
- src/foo.ts
- src/bar.ts
- plan task T-01: PASS
- plan task T-02: PASS

Spec-Task: 2026-05-17-...
```

## Provenance

This document resolves the following finding from the
`2026-05-17-context-engineering` audit
(`docs/hspec/audits/2026-05-17-context-engineering.md`):

- **F-DUP-02** — Forbidden subject/body anti-pattern list drifted
  across four skills. Sources reconciled here:
  `plugins/engineering/skills/hspec-audit/SKILL.md:118-124`,
  `plugins/engineering/skills/hspec-create-plan/SKILL.md:348-358`,
  `plugins/engineering/skills/hspec-grill/SKILL.md:315-324`,
  `plugins/engineering/skills/hspec-implement-plan/SKILL.md:565-577`.
  The `Spec-*` trailer family is abolished (decision recorded in the
  "Canonical trailer format" section above) — this is the most recent
  unambiguous wording, present verbatim in `hspec-implement-plan`'s
  catalogue and consistent with the SDK template's behaviour.
