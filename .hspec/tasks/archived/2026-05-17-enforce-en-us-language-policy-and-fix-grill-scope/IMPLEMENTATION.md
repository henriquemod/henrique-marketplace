# IMPLEMENTATION: Enforce en-US language policy and fix grill scope-population

**Mode:** Sequential-on-main (user choice — `max_wave_width=2` did not justify worktree overhead).
**Waves executed:** 7 (one task per wave after sequential expansion).
**Tasks executed:** 9 of 9 (T-01 … T-09).
**Commit range:** `0ab707b..cc36342`.

## Per-wave summary

| Wave | Tasks | Commits | Notes |
|------|-------|---------|-------|
| W1 | T-01 | `0ab707b` | Enumerated 22 target files into `.scratch/policy-pointer-targets.txt`. |
| W1 | T-02 | `d0bb25a` | Authored `plugins/engineering/LANGUAGE-POLICY.md` (Matrix / Exceptions / Enforcement / Retroactivity). |
| W2 | T-03 | `cb8269e` | Locked pointer-line phrasing and placement at `.scratch/pointer-spec.md`. |
| W3 | T-04 | `422affd` | Inserted pointer line into all 22 enumerated files (frontmatter-only files received pointer after the frontmatter close). |
| W4 | T-05 | `51fb675` | Reframed stderr prose in 12 files: scripts emit en-US, agent translates when surfacing. |
| W4 | T-06 | `84b41af` | Added `## 2. Scope (resolved)` section to FINDINGS-FORMAT.md and renumbered downstream sections. |
| W5 | T-07 | `7c6bb29` | Added the two literal-Edits step to hspec-grill closing checklist with citations to decisions #6 / #7. |
| W6 | T-08 | `6184c9e` | Replaced `- <bullets or *A definir durante o grill.*>` with the byte-identical literal placeholder in hspec-new-task template. |
| W7 | T-09 | `cc36342` | Final consistency sweep — all 7 invariants confirmed via `.scratch/final-sweep.md`. |

## Deviations

None recorded. No `decisions.json` entries with `phase=implementation` were added; the implementation followed the plan as written.

Two notable execution-time observations:

- **T-01 enumeration extended T-04's `files_to_touch`.** The plan's grill-time list of ~18 targets was extended to the 22 found by the authoritative `find` (the plan's note explicitly authorized this); the additional files were `AUDIT-FORMAT.md`, `DEBRIEFING-FORMAT.md`, `PLAN-FORMAT.md`, `PR-BODY-FORMAT.md`, and `VERDICT-FORMAT.md`. `shared/SKILL.md` was dropped from the list because no such file exists.
- **T-04 pointer placement required a frontmatter-aware variant** for four files with no top-level H1 (`hspec-nuke`, `hspec-open-ticket`, `hspec-research`, `web-research`): the pointer was inserted immediately after the closing `---` of the YAML frontmatter, preserving the same visual position relative to the document body.

## Verification artifacts

- `.hspec/tasks/<slug>/.scratch/policy-pointer-targets.txt` — authoritative target enumeration (T-01).
- `.hspec/tasks/<slug>/.scratch/pointer-spec.md` — locked pointer literal and placement rule (T-03).
- `.hspec/tasks/<slug>/.scratch/final-sweep.md` — read-only verification gate result (T-09).

## Next step

`/engineering:hspec-audit`.
