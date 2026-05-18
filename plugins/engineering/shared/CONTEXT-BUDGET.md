# Context Budget Doctrine

## Purpose

Every byte loaded into a Claude session steals from the working window the
model uses to reason. This doctrine exists so that every SKILL.md body, every
file under `plugins/engineering/shared/`, and every `<required_reading>`
citation respects a single, citable budget — instead of each author guessing.
It constrains three surfaces: (1) the always-on frontmatter (`description`)
that ships in every session, (2) the SKILL.md body loaded on trigger, and
(3) on-demand companions pulled via `<required_reading>` or explicit workflow
references. Enforcement is mechanical: Phase 06 lint measures line and char
counts, the trigger-diff harness flags over/under-trigger regressions, and
the skill-load smoke catches dead weight. Authors should treat the numbers
below as hard contracts, not suggestions.

## Read-depth rules

Read depth is indexed against a 200k-token Sonnet baseline (the floor the
hspec plugin targets). Three tiers, mirroring GSD's
`references/context-budget.md` (audit §6.E.1 row 4):

| Tier            | When loaded                                  | Size cap                  | Examples                                          |
|-----------------|----------------------------------------------|---------------------------|---------------------------------------------------|
| Frontmatter     | Always on, every session                     | description ≤ 500 chars   | SKILL.md YAML header                              |
| Body            | On skill trigger                             | ≤ 250 lines hard cap      | SKILL.md prose between `---` and EOF              |
| Companions      | On demand via `<required_reading>` / cite    | ≤ 300 lines alarm, no cap | `shared/GATES.md`, audit reports, schemas         |

The frontmatter tier is the only one paid by every conversation; treat it as
the most expensive real estate in the repo. The body tier is paid once per
trigger; keep it tight because revision-loop thrashing multiplies the cost.
The companion tier is free until cited — but a citation that is never
followed is dead weight (see the rubric below).

## Alarm thresholds

Concrete numbers. `alarm` means lint warns and a human should review; `hard
cap` means lint fails and the change is rejected unless explicitly waived.

- `description` frontmatter field: **alarm at 400 chars, hard cap at 600
  chars**.
- SKILL.md body (everything after the closing `---` of the frontmatter):
  **alarm at 200 lines, hard cap at 250 lines**.
- `shared/` reference file (this doctrine, GATES.md, etc.): **alarm at 300
  lines, hard cap at 400 lines**.
- Companions referenced from `<required_reading>` (audits, schemas,
  fixtures): **alarm at 300 lines per file, no hard cap** — but every file
  above the alarm must justify the size in its own header.
- Skill count enabled simultaneously in a single Claude session: **alarm at
  20, hard cap at 50** (Anthropic guidance; SDK namespacing assumed).
- Function/tool surface advertised up front: **alarm at 20** (Anthropic
  guidance; mitigated by SDK namespacing — keep flat surfaces below 20).

These numbers are the source of truth for Phase 06 lint. Do not duplicate
them into SKILL.md files; cite this doctrine by path.

## Never-inline rules

- **Never inline agent definition files into a prompt body.** Agent
  definitions live under `plugins/engineering/agents/` and are referenced by
  path; copy-pasting their YAML into a SKILL.md doubles the payload every
  time the skill triggers.
- **Never inline large fixtures or schemas.** If a schema is longer than ~50
  lines, move it to a companion file and reference it via
  `<required_reading>`. The same applies to JSON examples, JIRA payloads,
  and PR templates.
- **Never duplicate `shared/` doctrine into a SKILL.md.** If a skill needs
  to assert "every body ≤ 250 lines", it cites `shared/CONTEXT-BUDGET.md` —
  it does not restate the number. Duplication breeds drift; drift breeds
  silent breakage when the number changes.

## Four-signal dead-weight rubric

(Finding **F-EXT-04** of the audit at
`docs/hspec/audits/2026-05-17-context-engineering.md`.) Use these four
signals when triaging whether an instruction, paragraph, or whole skill
earns its place in the budget. Each signal maps to a remediation lever.

- **Over-trigger.** The skill loads on queries it has no business handling
  (e.g. `hspec-ship` activating during a brainstorming session). Detect via
  the trigger-diff harness: count false positives across a fixed prompt
  corpus. Remediation lever: tighten the frontmatter `description` — make
  the trigger phrases narrower, add explicit "SKIP when…" clauses.

- **Under-trigger.** The skill fails to load on queries that clearly need
  it (e.g. `hspec-audit` not firing when the user says "audit my task").
  Detect via the same trigger-diff harness measuring false negatives.
  Remediation lever: broaden the `description` with synonyms and concrete
  example phrases; do **not** broaden by inflating the body.

- **Instruction-not-followed-despite-load.** The skill loads correctly and
  the instruction is present in the body, but the model ignores it (e.g.
  "always run `hspec tree assert-clean`" silently skipped). Detect via behavior
  smoke tests over real runs. Remediation lever: hoist the instruction
  earlier in the body, restate it as a mechanical gate in `shared/GATES.md`,
  or move it into a hook so the harness — not the model — enforces it.

- **Removal-without-loss.** The instruction can be deleted and no behavior
  changes. Detect via differential runs (with vs without the line) on a
  task corpus. Remediation lever: delete. Dead weight in the body is the
  most expensive kind of dead weight because it ships on every trigger.

## Degradation warning signs

Mirrors GSD §6.E.1 row 4. When any of these appear, suspect the budget is
being violated upstream:

- **Revision-loop thrashing.** The plan-builder or audit revisor runs the
  maximum allowed iterations without converging. Usually means the body is
  too long for the model to hold the whole contract in working memory.
- **Plan-feasibility judge repeatedly flagging the same issue.** Indicates
  an instruction is present but unreachable from the body's narrative
  order — either move it earlier or promote to a gate.
- **Body line count crossing alarm.** When a SKILL.md crosses 200 lines,
  the next edit almost always makes it worse. Refactor at the alarm, not
  the cap.

## How to apply the budget

Three concrete steps any author can run before opening a PR:

1. **Measure body line counts.** From the repo root:
   `wc -l plugins/engineering/skills/*/SKILL.md`. Any result above 200 is
   yellow; above 250 is red and must be split before merge.
2. **Check the `description` char count.** Extract the frontmatter
   `description` field and run it through `awk '{ print length }'`. Above
   400 chars: trim. Above 600 chars: rewrite — the field is rejected.
3. **Audit `<required_reading>` references for resolution.** Grep for
   `<required_reading>` across `plugins/engineering/skills/`, then verify
   every cited path exists and is itself under its own alarm. A
   `<required_reading>` pointing at a 600-line file violates the doctrine
   even if the citing SKILL.md is small.

Phase 06 lint mechanizes all three checks — but authors should run them
locally first, because lint failures land in a slower feedback loop than a
30-second `wc -l`.

Provenance: derived from F-EXT-03, F-EXT-04 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.
