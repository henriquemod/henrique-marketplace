### F-DUP-01 — Commit-protocol recipe replicated across every stage skill

- **Severity:** high
- **Effort:** M
- **Ref:** `plugins/engineering/skills/hspec-grill/SKILL.md:61-109`; `plugins/engineering/skills/hspec-create-plan/SKILL.md:235-313`; `plugins/engineering/skills/hspec-audit/SKILL.md:172-223`; `plugins/engineering/skills/hspec-implement-plan/SKILL.md:321-368,480-516`; `plugins/engineering/skills/hspec-update-ticket/SKILL.md:200-252`; `plugins/engineering/skills/hspec-new-task/SKILL.md` (terminal commit step)
- **Recommendation:** Extract the canonical `commit-task.sh --stage <X> [--body-file ...] && assert-clean-tree.sh` procedure (including the forbidden-flag list and "never run git commit directly" hard rule) into `plugins/engineering/skills/shared/COMMIT-PROTOCOL.md` and replace each per-skill block with a one-line reference. Keep stage-specific body composition local; share only the invocation contract.
- **Quick-win:** 9/10 — high severity (6 copies, drift-prone) and medium effort (mechanical extraction with one shared file).

### F-DUP-02 — Forbidden subject/body anti-pattern list drifts across four skills

- **Severity:** high
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-audit/SKILL.md:118-124`; `plugins/engineering/skills/hspec-create-plan/SKILL.md:348-358`; `plugins/engineering/skills/hspec-grill/SKILL.md:315-324`; `plugins/engineering/skills/hspec-implement-plan/SKILL.md:565-577`
- **Recommendation:** Move the forbidden-subject/forbidden-body list (no H2 sections, no filename bullets, no PASS lists, no `Spec-*` trailers) into `plugins/engineering/skills/shared/COMMIT-FORBIDDEN.md` (or fold into the COMMIT-PROTOCOL.md from F-DUP-01) and have all four skills reference it. Current wording drift ("Spec-…Task" vs "Spec-Task:" vs "Spec-Plan-Task:") proves the copies are diverging.
- **Quick-win:** 9/10 — high severity (semantic drift on a hard rule) and small effort (single shared list).

### F-DUP-03 — "Scripts emit en-US / translate when surfacing" boilerplate repeated 60+ times

- **Severity:** med
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-audit/SKILL.md:12,14,42,103-105,157,191`; `plugins/engineering/skills/hspec-create-plan/SKILL.md:18,26,42,56,64,191,215,271,279,312`; plus equivalent lines in every other stage SKILL.md (hspec-grill, hspec-implement-plan, hspec-update-ticket, hspec-pr-comments-review, hspec-research, web-research)
- **Recommendation:** Replace inline mantra with a single bullet in `LANGUAGE-POLICY.md` (already referenced) and remove repeated inline copies from each SKILL.md; surface the policy once at the top of each skill via a single canonical sentence. Reduces 60+ occurrences to ~14.
- **Quick-win:** 8/10 — medium severity but trivial sed-style cleanup with large line-count payoff (axis B benefit too).

### F-DUP-04 — Pre-conditions / state-transition block duplicated within the same SKILL.md

- **Severity:** med
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-audit/SKILL.md:8-23` vs `:36-43`; `plugins/engineering/skills/hspec-create-plan/SKILL.md:8-42` vs `:54-65`; `plugins/engineering/skills/hspec-new-task/SKILL.md:18-32` vs `:96-101`
- **Recommendation:** Collapse the two near-copies of the pre-conditions block in each affected skill to a single canonical block; keep only one location (preferably top-of-file) and remove the duplicate. Pure within-file dedup, no shared file needed.
- **Quick-win:** 8/10 — medium severity, very small effort (3 files, ~3 deletions).

### F-DUP-05 — Web-research scope/boundary disclaimer restated in five places

- **Severity:** med
- **Effort:** S
- **Ref:** `plugins/engineering/skills/web-research/SKILL.md:12-16`; `plugins/engineering/skills/hspec-create-plan/SKILL.md:407-415`; `plugins/engineering/skills/hspec-grill/SKILL.md:336-340`; `plugins/engineering/skills/hspec-audit/SKILL.md:275-279`; `plugins/engineering/skills/hspec-research/SKILL.md:15-17`
- **Recommendation:** Canonicalize the "web-research is ad-hoc Q&A, NOT the pre-plan research gate" boundary in `web-research/SKILL.md` only; replace the four consumer-side restatements with a single-line link reference. Wording already diverges across the five copies.
- **Quick-win:** 7/10 — medium severity, small effort.

### F-DUP-06 — Output schema for research dispatch asserted three times

- **Severity:** high
- **Effort:** M
- **Ref:** `plugins/engineering/scripts/research-dispatch.sh:401-427` (jq validators); `plugins/engineering/scripts/research-dispatch.sh:365-372` (claude-internal sentinel payload); `plugins/engineering/skills/web-research/SKILL.md:75,92` (canonical schema string consumers must paste into `briefing.output_schema`)
- **Recommendation:** Extract `{summary, findings, confidence, gaps}` schema to `plugins/engineering/scripts/lib/research-schema.json` and have both the bash validator and the SKILL.md reference it (script via `jq --slurpfile`, skill via "see lib/research-schema.json"). Eliminates the three-edit rename hazard.
- **Quick-win:** 8/10 — high severity (rename breaks silently in three places) and medium effort (need lib file + jq refactor).

### F-DUP-07 — Stage list duplicated within commit-task.sh and asserted from consuming skills

- **Severity:** med
- **Effort:** S
- **Ref:** `plugins/engineering/scripts/commit-task.sh:50,148,151,156`; consumed in `plugins/engineering/skills/hspec-grill/SKILL.md:89,98`; `plugins/engineering/skills/hspec-audit/SKILL.md:139,148,216`; `plugins/engineering/skills/hspec-create-plan/SKILL.md:350-354`
- **Recommendation:** Declare the stage enum once at top of `commit-task.sh` (e.g. `STAGES=(new-task grill create-plan ...)`) and reuse across validator + usage + error branches; remove restatements in skills (they should pass `--stage X` without enumerating peers).
- **Quick-win:** 7/10 — medium severity, small effort.

### F-DUP-08 — `find_hspec_root` and `die` re-implemented in scripts that don't source the lib

- **Severity:** med
- **Effort:** S
- **Ref:** `plugins/engineering/scripts/add-decision.sh:49-57`; `plugins/engineering/scripts/compute-waves.sh:25-31`; `plugins/engineering/scripts/extract-plan.sh:25-31`; canonical source `plugins/engineering/scripts/lib/hspec_common.sh` (used by `hspec-state.sh:88-89`, `commit-task.sh`, `check-gates.sh`, `research-dispatch.sh`)
- **Recommendation:** Have the three outlier scripts source `lib/hspec_common.{sh,py}` instead of inlining fallback copies. Library already exists and is adopted by four other scripts; this is partial-adoption cleanup.
- **Quick-win:** 8/10 — medium severity (silent drift hazard), small effort (3 imports).

### F-DUP-09 — Worktree stage enum + canonical sequence duplicated across script and skill

- **Severity:** high
- **Effort:** M
- **Ref:** `plugins/engineering/scripts/hspec-state.sh:32-39,132-170`; `plugins/engineering/skills/hspec-implement-plan/SKILL.md:232-245,301-311`
- **Recommendation:** Make `hspec-state.sh` the single source by exposing a `hspec-state.sh stages --json` subcommand (or a `lib/worktree-stages.json`) and have the SKILL.md reference it by path; the two sources currently disagree (script says `spawned → committed → rebased → merged → removed`, skill documents `dispatched → executor-finished-verifier-pending → verifier-passed/flagged-* → committed → merged`).
- **Quick-win:** 8/10 — high severity (already drifted into mutually incompatible chains), medium effort (touches both script header and one skill section).

### F-DUP-10 — Working-tree-clean precondition repeated across 4+ skills

- **Severity:** low
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-open-ticket/SKILL.md:32`; `plugins/engineering/skills/hspec-nuke/SKILL.md:19`; `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:43-44`; `plugins/engineering/skills/hspec-ship/SKILL.md` (preflight)
- **Recommendation:** Fold into the shared COMMIT-PROTOCOL.md (F-DUP-01) or a `PRECONDITIONS.md` companion; each skill keeps a single-line "preconditions: see shared/PRECONDITIONS.md" reference.
- **Quick-win:** 6/10 — low severity but trivial cleanup; piggyback on F-DUP-01.
