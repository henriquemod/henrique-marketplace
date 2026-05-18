# PHASE-NOTES — Phase 06 (b05: split skills and delete shims)

Companion-doc rationale, deviations from iter-1, and the convention
precedent set by the post-split tree. Authored under T-14 (D5 layer A) so
that the lint script (`plugins/engineering/tests/lint-skills.sh`) has a
human-readable counterpart explaining *why* the conventions exist.

## F-PD-04 — companion naming convention

Phase 06 standardised two suffix-based filename conventions for skill
companions: `*-FORMAT.md` for files that pin the exact on-disk schema of an
hspec artifact (template, headings, required fields), and `*-PROTOCOL.md`
for files that pin a multi-step procedure parents must execute verbatim.
Files that do not naturally fit either suffix because they describe a
single named anchor — a lane, a prompt, a check, a sentinel set — are
allowed to use bare ALL-CAPS names anchored in the SKILL.md prose. The
post-Phase-06 tree exemplifies all three shapes: `PR-BODY-FORMAT.md`
(schema-style), `TRANSITION-PROTOCOL.md` (procedure-style), and
named-anchor companions such as `WORKTREE-LANE.md`, `GATEKEEPER.md`,
`SYNTHESIS-CHECK.md`, `ARCHIVE-COMMIT.md`, and `EXECUTOR-PROMPT.md`. The
lint script treats the two suffix conventions as auto-pass and ships an
explicit allow-list for the named-anchor companions; anything outside both
buckets surfaces as a non-fatal W1 warning so future drift is visible
without blocking unrelated work.

## F-PD-07 — JIRA-SHAPES landed in iter-2

Iter-1 of the Phase 06 plan asserted that the Jira block shape
consolidation had already shipped in Phase 04 and could therefore be
skipped here. That claim was false: a `git log --all --oneline -- "**/PLAN.md"`
plus a `grep -r "JIRA-SHAPES" plugins/engineering/` on the pre-iter-2
tree confirmed zero prior PLAN.md mentions and zero existing
`shared/JIRA-SHAPES.md` file. The shape lived inline in three separate
SKILL.md files (`hspec-new-task`, `hspec-open-ticket`,
`hspec-update-ticket`) with ~19 lines of real duplication. T-07
(commit `295a7dd refactor(shared): promote Jira block shapes to single
source of truth`) closed the gap during iter-2 by creating
`plugins/engineering/shared/JIRA-SHAPES.md` and wiring all three consumers
to point at it from the step that actually mutates the block — not from
`<required_reading>`, because the shape only matters at one site per
skill. This deviation is recorded as decision #12 in the task's
decisions.json.

## F-PD-08 — AGENT-PROMPTS + TIERS landed in iter-2

Iter-1 also tried to defer the `hspec-pr-comments-review` split, invoking
a "scope calibration" argument that the 297-line parent did not warrant
extraction. D2 of this milestone forbids calibration-based skips on
finding-driven splits, and the calibration reasoning was empirically
unsound: 297 lines is larger than two parents that were already split
in the same phase — `hspec-update-ticket` at 283 lines (extracted to
`TRANSITION-PROTOCOL.md`) and `hspec-audit` at 279 lines (extracted to
`ARCHIVE-COMMIT.md`). T-08 (commit `2be6e59 refactor(hspec-pr-comments-review):
extract agent prompts and tier table`) closed F-PD-08 in iter-2 by lifting
the Agent A/B prompt skeletons and the Verdict-tier table into
`AGENT-PROMPTS.md` and `TIERS.md` respectively. Pure extraction: −57 lines
in the parent, two pointer paragraphs net-new, frontmatter untouched. The
real pre-extraction line count was 306, not 297 as iter-1 assumed —
captured as decision #13.

## Preserved historical references

This section is a stub. T-17 will populate it with the names of any legacy
scripts or companions that ship to `.hspec/tasks/...` archives during the
final cutover so that future readers can correlate archived artifact names
with the live-tree companions that replaced them. Until T-17 runs, treat
this list as intentionally empty.

- _(to be populated by T-17)_
