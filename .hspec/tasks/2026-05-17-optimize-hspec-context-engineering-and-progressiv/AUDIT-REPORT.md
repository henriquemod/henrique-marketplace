# AUDIT-REPORT — Context engineering & progressive disclosure (2026-05-17)

## Finding schema

Every finding across axes A–E MUST follow this schema.

ID prefix conventions per axis:
- Axis A (Duplication): `F-DUP-NN`
- Axis B (Progressive disclosure): `F-PD-NN`
- Axis C (Dead weight): `F-DW-NN`
- Axis D (Cross-skill inconsistency): `F-XS-NN`
- Axis E (External reference): `F-EXT-NN`

Required fields per finding:
- **severity**: `high` | `med` | `low`
- **effort**: `S` | `M` | `L`
- **ref**: `file:line` (multiple allowed; one per line)
- **recommendation**: 1–3 sentences describing the concrete change
- **quick-win**: numeric or qualitative score derived from severity descending + effort ascending (higher severity and lower effort → higher quick-win)

Each finding is rendered as a level-3 subsection: `### <ID> — <short title>`.

## 1. Executive summary

Across 56 findings, duplication is concentrated in commit-protocol and forbidden-subject boilerplates replicated 4–6 times across every stage skill, with the central anti-pattern lists already drifting in wording. Progressive-disclosure opportunities are dominated by four to five oversized `SKILL.md` files (hspec-implement-plan at 576 lines, hspec-create-plan at 415, hspec-grill at 340, hspec-update-ticket at 283, hspec-audit at 279), all of which embed sub-procedures that fit the existing `*-FORMAT.md` companion convention. The biggest dead-weight cluster is unused CLI flags (`--background`, `--strict`, `--validate-only`, `pr-review` stage) and the legacy worktree stage enum in `hspec-state.sh` that still acts as the authoritative reference inside `hspec-implement-plan/SKILL.md`. Cross-skill drift centers on the worktree stage chain (script vs SKILL), the broken `commit-task.sh` path in `hspec-update-ticket`, and two skills (hspec-nuke, hspec-open-ticket) that bypass the commit gateway entirely with the abolished `[hspec/<slug>]` prefix. External-axis findings recommend adopting GSD-style `<required_reading>` declarative includes, a shared `references/` library (context-budget doctrine, gate taxonomy, dead-weight rubric, trigger-surface descriptions), and a centralized `hspec-sdk` CLI plus context/loop instrumentation hooks.

| ID | Axis | Severity | Effort | Quick-win | Recommendation |
|---|---|---|---|---|---|
| F-DUP-02 | A | high | S | 29 | Move forbidden-subject/body list to shared `COMMIT-FORBIDDEN.md`; reference from four skills. |
| F-DW-15 | C | high | S | 29 | Remove `--background` from `hspec-ui-research` call until script supports it. |
| F-XS-02 | D | high | S | 29 | Fix `hspec-update-ticket` paths to drop the wrong `lib/` segment. |
| F-EXT-03 | E | high | S | 29 | Author `shared/CONTEXT-BUDGET.md` codifying read-depth and alarm thresholds. |
| F-DUP-01 | A | high | M | 28 | Extract canonical commit-task.sh recipe into `shared/COMMIT-PROTOCOL.md`. |
| F-DUP-06 | A | high | M | 28 | Extract research-dispatch JSON schema into `lib/research-schema.json`. |
| F-DUP-09 | A | high | M | 28 | Expose stage enum via `hspec-state.sh stages --json`; drop skill copy. |
| F-PD-01 | B | high | M | 28 | Split hspec-implement-plan into WORKTREE-LANE / LEGACY-LANE / EXECUTOR-PROMPT companions. |
| F-PD-02 | B | high | M | 28 | Extract Gatekeeper sub-procedure and shared forbidden-list out of hspec-create-plan. |
| F-DW-12 | C | high | M | 28 | Remove legacy worktree stages from `hspec-state.sh` and purge from skill docs. |
| F-XS-01 | D | high | M | 28 | Rewrite hspec-implement-plan stage chain to point at canonical `hspec-state.sh`. |
| F-XS-03 | D | high | M | 28 | Route hspec-nuke and hspec-open-ticket through `commit-task.sh`; drop `[hspec/<slug>]`. |
| F-XS-04 | D | high | M | 28 | Harmonize `ui` and `research` state.json blocks; align gating preconditions. |
| F-XS-06 | D | high | M | 28 | Source `find_hspec_root` from lib; cite ADR enum; fix env-var docstring. |
| F-EXT-02 | E | high | M | 28 | Create `shared/` reference files for language, transitions, commits, state. |
| F-EXT-05 | E | high | M | 28 | Author `shared/GATES.md` with gate taxonomy, prompt patterns, stall detection. |
| F-EXT-06 | E | high | M | 28 | Rewrite skill descriptions as WHAT+WHEN+positive+negative trigger surfaces. |
| F-XS-08 | D | high | L | 27 | Add `post_transition_commit_required` column to `legal_transitions` table. |
| F-EXT-01 | E | high | L | 27 | Introduce `<required_reading>` include block; move detail to companions. |
| F-DUP-03 | A | med | S | 19 | Replace 60+ "scripts emit en-US" copies with single LANGUAGE-POLICY pointer. |
| F-DUP-04 | A | med | S | 19 | Collapse duplicate pre-conditions blocks within each affected SKILL.md. |
| F-DUP-05 | A | med | S | 19 | Canonicalize web-research scope disclaimer in one file; link from four. |
| F-DUP-07 | A | med | S | 19 | Declare stage enum once in `commit-task.sh`; remove skill restatements. |
| F-DUP-08 | A | med | S | 19 | Source `lib/hspec_common.sh` from add-decision, compute-waves, extract-plan. |
| F-PD-03 | B | med | S | 19 | Extract synthesis-check and UI anchor regex into companion/shared files. |
| F-PD-05 | B | med | S | 19 | Lift hspec-update-ticket transition resolution into `TRANSITION-PROTOCOL.md`. |
| F-PD-06 | B | med | S | 19 | Lift hspec-audit Step 5 archive-commit into `ARCHIVE-COMMIT.md`. |
| F-PD-07 | B | med | S | 19 | Move Jira shape blocks into shared `JIRA-SHAPES.md`; reference from three skills. |
| F-PD-08 | B | med | S | 19 | Extract Agent A/B prompts and verdict-tier table into companion files. |
| F-PD-09 | B | med | S | 19 | Add TOC or split oversized `VISUAL-COMPANION.md` by brainstorming step. |
| F-DW-01 | C | med | S | 19 | Remove architectural-ambiguity TODO from hspec-audit SKILL.md. |
| F-DW-02 | C | med | S | 19 | Remove hspec-implement-plan bootstrap caveat; relocate to debriefing if needed. |
| F-DW-03 | C | med | S | 19 | Remove "Reversão da decisão #6" callout; preserve rationale in ADR/debriefing. |
| F-DW-07 | C | med | S | 19 | Trim hspec-pr-comments-review trigger-phrase bloat to one canonical sentence. |
| F-DW-13 | C | med | S | 19 | Remove unused `pr-review` stage from `commit-task.sh` validator. |
| F-DW-14 | C | med | S | 19 | Delete dead `_emit_stub` and `vault_adr_path` helpers in grill_vault.py. |
| F-XS-05 | D | med | S | 19 | Cite `_REQUIRED_CHILDREN` tuple and align T-id regex with `commit-task.sh`. |
| F-EXT-04 | E | med | S | 19 | Add four-signal dead-weight rubric to context-budget doctrine. |
| F-PD-11 | B | med | M | 18 | Split hspec-state.sh monolithic header into per-subcommand `--help` chunks. |
| F-XS-07 | D | med | M | 18 | Encode per-stage Conventional-Commit type whitelist in `commit-task.sh`. |
| F-EXT-07 | E | med | L | 17 | Plan `bin/hspec-sdk` consolidation as a follow-on phase. |
| F-EXT-08 | E | med | L | 17 | Record context/loop instrumentation hooks as follow-on after refactor. |
| F-DUP-10 | A | low | S | 9 | Fold working-tree-clean precondition into shared COMMIT-PROTOCOL/PRECONDITIONS. |
| F-PD-10 | B | low | S | 9 | Move hspec-ship sentinel-fill prose into existing `SENTINELS.md` companion. |
| F-PD-12 | B | low | S | 9 | Extract research-dispatch pinned model IDs into `lib/research-config.sh`. |
| F-DW-04 | C | low | S | 9 | Remove hspec-new-task defensive "state oracle" section. |
| F-DW-05 | C | low | S | 9 | Relocate hspec-nuke Recovery section to lazy-load `RECOVERY.md`. |
| F-DW-06 | C | low | S | 9 | Relocate hspec-open-ticket failure-semantics to `FAILURE-RECOVERY.md`. |
| F-DW-08 | C | low | S | 9 | Remove restated hard rule 8 in hspec-ship; keep Step 10 source of truth. |
| F-DW-09 | C | low | S | 9 | Demote or remove hspec-ui-research manual-invocation tolerance section. |
| F-DW-10 | C | low | S | 9 | Relocate hspec-update-ticket state-write-failure recovery to companion. |
| F-DW-11 | C | low | S | 9 | Remove cascade-disclaimer gloss in web-research; keep normative pseudocode. |
| F-DW-16 | C | low | S | 9 | Remove unused `--strict` flag from research-dispatch.sh. |
| F-DW-17 | C | low | S | 9 | Remove unused `--validate-only` flag from extract-plan.sh. |
| F-DW-18 | C | low | S | 9 | Relocate T-07 investigation comment to originating task's notes. |
| F-PD-04 | B | low | L | 7 | Adopt `*-FORMAT.md`/`*-PROTOCOL.md` convention as the template for future splits. |

## 2. Axis A — Duplication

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


## 3. Axis B — Progressive disclosure

### F-PD-01 — Split hspec-implement-plan SKILL.md (576 lines) into lane-specific sub-files

- **Severity:** High
- **Effort:** M
- **Ref:** `plugins/engineering/skills/hspec-implement-plan/SKILL.md:131-411` (Step 2 worktree dispatch, ~280 lines), `:413-478` (executor subagent prompt skeleton, ~65 lines), `:480-516` (terminal commit), `:565-577` (forbidden subjects/bodies).
- **Recommendation:** Move Step 2.0–2.5 worktree dispatch sub-procedure (lines 131-411) from `plugins/engineering/skills/hspec-implement-plan/SKILL.md` to `plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md` and replace with a one-paragraph pointer. Move the legacy/no-worktree branch (interleaved within Step 2) to `plugins/engineering/skills/hspec-implement-plan/LEGACY-LANE.md`. Move the executor subagent prompt skeleton (`:413-478`) to `plugins/engineering/skills/hspec-implement-plan/EXECUTOR-PROMPT.md` and reference it from SKILL.md as the lazy-loaded prompt source.
- **Quick-win:** Lift just the 65-line executor prompt skeleton (`:413-478`) into `EXECUTOR-PROMPT.md` first — bounded, self-contained, no other skill consumes it, and immediately trims ~11% of the largest SKILL.md.

### F-PD-02 — Split hspec-create-plan SKILL.md (415 lines): extract gatekeeper sub-procedure and inline anti-pattern list

- **Severity:** High
- **Effort:** M
- **Ref:** `plugins/engineering/skills/hspec-create-plan/SKILL.md:96-151` (Gatekeeper Step 1.5 in pt-BR), `:235-313` (Step 3 single-plan + multi-phase commit), `:348-358` (Forbidden / Anti-patterns inline list), `:411-415` (web-research scope note).
- **Recommendation:** Move the Gatekeeper Step 1.5 block (`:96-151`) to `plugins/engineering/skills/hspec-create-plan/GATEKEEPER.md` and link from SKILL.md as the lazy-load source. Move the "Forbidden in commit subject/body" anti-pattern catalog at `:348-358` to a shared `plugins/engineering/shared/COMMIT-FORBIDDEN.md` referenced from SKILL.md (also resolves the four cross-skill copies — see Axis A).
- **Quick-win:** Extract `:348-358` (10-line forbidden-subject list) into `plugins/engineering/shared/COMMIT-FORBIDDEN.md`; one-line link replaces it. Reusable across hspec-audit, hspec-grill, hspec-implement-plan immediately.

### F-PD-03 — Split hspec-grill SKILL.md (340 lines): extract synthesis-check sub-procedure

- **Severity:** Medium
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-grill/SKILL.md:227-274` (synthesis-check that writes `ui.required`/`research.required` flags), `:235` (UI heuristic regex anchor-term list).
- **Recommendation:** Move section "synthesis-check" (`:227-274`) from `plugins/engineering/skills/hspec-grill/SKILL.md` to `plugins/engineering/skills/hspec-grill/SYNTHESIS-CHECK.md` and link from SKILL.md. The UI anchor-term regex at `:235` should be promoted to a shared `plugins/engineering/shared/UI-HEURISTICS.md` so `hspec-ui-research` can reference the same definition (currently the "what counts as UI" definition lives in only one of two skills that act on it).
- **Quick-win:** Lift just the regex anchor-term list at `:235` into `plugins/engineering/shared/UI-HEURISTICS.md` — minimal, fixes a cross-skill drift, single-line replacement.

### F-PD-04 — Positive example: hspec-grill already uses `*-FORMAT.md` companions well; replicate pattern for protocols

- **Severity:** Low (informational/anchor)
- **Effort:** —
- **Ref:** `plugins/engineering/skills/hspec-grill/ADR-FORMAT.md` (49 lines), `CONTEXT-FORMAT.md` (79), `DECISIONS-FORMAT.md` (76), `FINDINGS-FORMAT.md` (108); `plugins/engineering/skills/shared/VERDICT-FORMAT.md` (88 lines, referenced by hspec-create-plan + hspec-audit judges); `plugins/engineering/skills/hspec-audit/AUDIT-FORMAT.md` (117) + `DEBRIEFING-FORMAT.md` (136); `plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md` (162) + `SENTINELS.md` (39).
- **Recommendation:** Use the existing `*-FORMAT.md` convention as the template for ALL future splits. Where the artifact is a *protocol* rather than a *format*, mirror the convention with `<NAME>-PROTOCOL.md` (e.g. `COMMIT-PROTOCOL.md`, `TRANSITION-PROTOCOL.md`, `ARCHIVE-COMMIT.md`). Co-locate companions in the same skill directory; only promote to `plugins/engineering/skills/shared/` when ≥2 skills reference them (precedent: `shared/VERDICT-FORMAT.md`).
- **Quick-win:** N/A — this is the convention-anchor finding the other F-PD items build on.

### F-PD-05 — Split hspec-update-ticket SKILL.md (283 lines): extract transition-resolution sub-protocol

- **Severity:** Medium
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-update-ticket/SKILL.md:117-179` (Step 4: transition resolution with cache + LLM inference + ambiguity AskUserQuestion, ~62 lines), `:200-252` (Step 6 terminal-commit recipe — sixth copy of the same pattern).
- **Recommendation:** Move Step 4 (`:117-179`) from `plugins/engineering/skills/hspec-update-ticket/SKILL.md` to `plugins/engineering/skills/hspec-update-ticket/TRANSITION-PROTOCOL.md` and link from SKILL.md. Step 6 terminal-commit recipe (`:200-252`) should be replaced by a one-line reference to a shared `plugins/engineering/shared/COMMIT-PROTOCOL.md` (see F-PD-02 / Axis A).
- **Quick-win:** Pull just `:117-179` into `TRANSITION-PROTOCOL.md` — bounded, self-contained, no other skill consumes it, immediately removes ~22% of the SKILL.

### F-PD-06 — Split hspec-audit SKILL.md (279 lines): extract Step 5 archive-commit sub-procedure

- **Severity:** Medium
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-audit/SKILL.md:172-223` (Step 5 archive commit B.1–B.6 sub-procedure, ~52 lines), `:118-124` (forbidden-list anti-pattern catalog).
- **Recommendation:** Move Step 5 archive-commit B.1–B.6 (`:172-223`) from `plugins/engineering/skills/hspec-audit/SKILL.md` to `plugins/engineering/skills/hspec-audit/ARCHIVE-COMMIT.md` and link from SKILL.md. The forbidden-list at `:118-124` should be replaced by a reference to the shared `plugins/engineering/shared/COMMIT-FORBIDDEN.md` proposed in F-PD-02.
- **Quick-win:** Lift `:172-223` into `ARCHIVE-COMMIT.md` — the section is already structured as B.1–B.6 numbered sub-steps, near-zero translation cost.

### F-PD-07 — Split hspec-new-task SKILL.md (274 lines): extract Jira-shapes appendix

- **Severity:** Medium
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-new-task/SKILL.md:46-83` (Jira state shape + `origin` enum) and `:139-164` (Jira-link folder/state mutation), ~80 lines combined.
- **Recommendation:** Move both Jira shape blocks (`:46-83` and `:139-164`) from `plugins/engineering/skills/hspec-new-task/SKILL.md` to a shared `plugins/engineering/shared/JIRA-SHAPES.md` and link from SKILL.md. Same companion should be referenced from `hspec-open-ticket/SKILL.md` and `hspec-update-ticket/SKILL.md` (resolves the decentralized-schema flag — Jira `origin` enum currently lives in only two of three sibling skills).
- **Quick-win:** Lift just `:46-83` (the closed enum block) into `plugins/engineering/shared/JIRA-SHAPES.md` and add a one-line pointer in all three Jira-touching skills.

### F-PD-08 — Split hspec-pr-comments-review SKILL.md (297 lines): extract agent prompts and verdict-tier table

- **Severity:** Medium
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:70-103` (Agent A / Agent B prompt skeletons inlined), `:120-131` (verdict-tier table + decision rules), `:3` (600+ char frontmatter trigger-phrase description — also Axis C dead-weight).
- **Recommendation:** Move Agent A / Agent B prompt skeletons (`:70-103`) from `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` to `plugins/engineering/skills/hspec-pr-comments-review/AGENT-PROMPTS.md` and link from SKILL.md. Move the verdict-tier table + decision rules (`:120-131`) to `plugins/engineering/skills/hspec-pr-comments-review/TIERS.md` (mirrors the `*-FORMAT.md` companion convention).
- **Quick-win:** Pull `:120-131` (12-line verdict-tier table) into `TIERS.md` — stable reference data, near-zero risk, one-line replacement.

### F-PD-09 — hspec-ui-research: companion `VISUAL-COMPANION.md` (287 lines) larger than parent SKILL.md (111) — split or add TOC

- **Severity:** Medium
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` (287 lines) vs `plugins/engineering/skills/hspec-ui-research/SKILL.md` (111 lines).
- **Recommendation:** Companion already follows progressive-disclosure pattern but is itself over-inflated. Split `plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` along the brainstorming-steps boundary into `VISUAL-COMPANION-STEP-2.md`, `VISUAL-COMPANION-STEP-3.md`, `VISUAL-COMPANION-STEP-4.md` and add a 15-line `VISUAL-COMPANION.md` index that links each. Lazy-loaded only when the operator is actually in a given step.
- **Quick-win:** Add a top-of-file TOC to `VISUAL-COMPANION.md` with explicit line ranges per step so readers can target-jump without loading the rest; deferred actual split until needed.

### F-PD-10 — hspec-ship: under-used `SENTINELS.md` (39 lines) should absorb inline sentinel semantics from SKILL.md

- **Severity:** Low
- **Effort:** S
- **Ref:** `plugins/engineering/skills/hspec-ship/SKILL.md` (167 lines, sentinel-fill semantics inline) + `plugins/engineering/skills/hspec-ship/SENTINELS.md` (only 39 lines) + `plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md` (162 lines).
- **Recommendation:** Move the sentinel-fill multi-template handling prose currently inline in `plugins/engineering/skills/hspec-ship/SKILL.md` (the `<!-- HSPEC:FILL ... -->` semantics) into `plugins/engineering/skills/hspec-ship/SENTINELS.md` (currently under-used at 39 lines). SKILL.md keeps only a one-line pointer to the SENTINELS companion.
- **Quick-win:** This skill already has the companion file infrastructure in place — just relocate the existing inline prose; no new file to create.

### F-PD-11 — hspec-state.sh: 83-line front-matter is monolithic prompt-payload; split into per-subcommand `--help` chunks

- **Severity:** Medium
- **Effort:** M
- **Ref:** `plugins/engineering/scripts/hspec-state.sh:1-83` (monolithic header — subcommands, exit codes 0/2/3/4/5/6/10-15, worktree-record fields, `research`/`ui` block schemas), `:114-129` (`next_command_for` table — literal LLM prompt text), `:276-285` (`emit_next_step_hint` echoing prompt text to stderr).
- **Recommendation:** Split the 83-line front-matter of `plugins/engineering/scripts/hspec-state.sh` into per-subcommand `--help` payloads emitted only when `<subcommand> --help` is invoked. The worktree-record and `research`/`ui` schema blocks should move to `plugins/engineering/scripts/lib/hspec-state-schemas.md` (or `.txt`) referenced from the script header by single-line pointer. The `next_command_for` table at `:114-129` is LLM-facing instruction text — move to `plugins/engineering/scripts/lib/next-step-hints.md`.
- **Quick-win:** Lift just the `next_command_for` table (`:114-129`, 16 lines of prompt strings) into `plugins/engineering/scripts/lib/next-step-hints.md` and load via `cat`/`grep` at runtime; trims the script's static instruction-payload immediately.

### F-PD-12 — research-dispatch.sh: pinned model IDs and tuning constants pollute dispatch logic

- **Severity:** Low
- **Effort:** S
- **Ref:** `plugins/engineering/scripts/research-dispatch.sh:13-26` (`GEMINI_MODEL_ID`, `CODEX_MODEL_ID`, `CODEX_REASONING_EFFORT`, `CODEX_SERVICE_TIER` + multi-line refresh-procedure comments), `:259-277` (`compose_prompt` heredoc — literal LLM prompt template), `:401-428` (`validate_schema` — verbatim re-impl of schema in `web-research/SKILL.md:92`).
- **Recommendation:** Move pinned model IDs and tuning constants (`:13-26`) from `plugins/engineering/scripts/research-dispatch.sh` to `plugins/engineering/scripts/lib/research-config.sh` and `source` it from the dispatcher. The `compose_prompt` heredoc at `:259-277` should move to `plugins/engineering/scripts/lib/research-prompt.tmpl` (loaded via `cat`); the schema validator's contract should reference the single source-of-truth in `plugins/engineering/skills/web-research/CONTRACTS.md` rather than re-asserting jq predicates.
- **Quick-win:** Extract `:13-26` (the 14-line config block + refresh-procedure comments) into `plugins/engineering/scripts/lib/research-config.sh`; one-line `source` replaces it.


## 4. Axis C — Dead weight

### F-DW-01 — Architectural-ambiguity TODO in hspec-audit

- **Location:** `plugins/engineering/skills/hspec-audit/SKILL.md:269-273`
- **Type:** Outdated meta-commentary / known-bug note
- **Evidence:** `## Notes — known architectural ambiguity` section documents an unresolved question about phase 01 `commit-task.sh --slug` flag. It is author-to-author commentary, not operator instructions, yet ships in every load of the audit skill.
- **Impact:** Token cost on every audit invocation; no behavioral path consumes it; presence implies "still being figured out", undermining the skill's authority.
- **Recommendation:** **Remove** the section from `SKILL.md`. If the TODO is still live, relocate to a `.hspec/` issues backlog or to the canonical commit-task.sh tracker — not into a runtime skill.

### F-DW-02 — Bootstrap caveat in hspec-implement-plan

- **Location:** `plugins/engineering/skills/hspec-implement-plan/SKILL.md:8-15`
- **Type:** Historical meta-note about an already-completed bootstrap task
- **Evidence:** `## Bootstrap caveat` describes how the worktree bootstrap was once a chicken-and-egg problem. Bootstrap has shipped; the caveat now narrates archaeology that no operator action depends on.
- **Impact:** ~8 lines of dead context in the largest SKILL.md (576 lines).
- **Recommendation:** **Remove**. If preservation is desired for institutional memory, move to `.hspec/tasks/<bootstrap-task>/DEBRIEFING.md` (which is the canonical place for past-decision archaeology), not to the live executor skill.

### F-DW-03 — "Reversão da decisão #6" callout in hspec-implement-plan

- **Location:** `plugins/engineering/skills/hspec-implement-plan/SKILL.md:133-138`
- **Type:** Decision-history meta-commentary
- **Evidence:** Callout block narrating that an earlier decision (#6) was reversed. The current behavior is described elsewhere in the file; the callout only explains "why we are not doing the old thing".
- **Impact:** Dead context surviving every invocation; signals indecision to the LLM.
- **Recommendation:** **Remove**. Reversal rationale belongs in the originating task's DEBRIEFING.md or in an ADR — not as a permanent callout in the executor skill.

### F-DW-04 — "State oracle" defensive section in hspec-new-task

- **Location:** `plugins/engineering/skills/hspec-new-task/SKILL.md:251-253`
- **Type:** Defensive doc against a foot-gun that cannot occur
- **Evidence:** The section exists only to remind the reader that TASK.md has no `Status:` field. Nothing in the surrounding contract suggests one would expect such a field — pure preemptive warning.
- **Impact:** Three lines of "do not look for X" instruction in load context every intake.
- **Recommendation:** **Remove**. The warning protects against a misconception that the surrounding TASK.md schema definition already precludes.

### F-DW-05 — Recovery section in hspec-nuke

- **Location:** `plugins/engineering/skills/hspec-nuke/SKILL.md:48-56`
- **Type:** Recovery instructions only relevant post-destruction
- **Evidence:** The `Recovery` section is only ever consulted *after* the operator regrets nuking; yet it loads into context on every invocation, *before* the destructive action.
- **Impact:** 9 lines of context that, by construction, are read at the wrong time.
- **Recommendation:** **Relocate** to a companion file `RECOVERY.md` referenced only when the script detects post-nuke recovery is needed (or simply linked from the post-action stderr message).

### F-DW-06 — Failure-semantics section in hspec-open-ticket

- **Location:** `plugins/engineering/skills/hspec-open-ticket/SKILL.md:144-147`
- **Type:** Corner-case partial-failure recovery guidance
- **Evidence:** "Failure semantics" describes what to do if the API call succeeds but state-write fails. The case is rare; the instructions are dead 99% of invocations.
- **Impact:** Persistent load cost for a branch that almost never fires.
- **Recommendation:** **Relocate** to a companion `FAILURE-RECOVERY.md`, surfaced only when the script returns the corresponding non-zero exit code.

### F-DW-07 — Trigger-phrase bloat in hspec-pr-comments-review description

- **Location:** `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:3` (frontmatter `description`)
- **Type:** SEO-style trigger-phrase list in frontmatter
- **Evidence:** The frontmatter `description` runs ~600 chars enumerating trigger phrases ("corrigir comentários", "endereçar feedback", "tratar reviews", "rodar nova rodada de review", "passar pelo PR", …) intended to game skill auto-selection.
- **Impact:** Loaded into every skill-routing pass; far longer than peer skill descriptions.
- **Recommendation:** **Remove** the trigger-phrase bait. Keep one short canonical sentence (mirroring peer skills) and rely on routing logic, not keyword stuffing.

### F-DW-08 — Hard rule 8 in hspec-ship restating Step 10

- **Location:** `plugins/engineering/skills/hspec-ship/SKILL.md:140` (hard rule 8); cross-ref Step 10 sub-step 6 at `:99-103`
- **Type:** Defensive restatement of an instruction already in the step list
- **Evidence:** Hard rule 8 says "Jira suggestion is non-blocking". Step 10 sub-step 6 already encodes the same non-blocking behavior. Pure restatement.
- **Impact:** Redundant load; suggests the same rule must be enforced twice.
- **Recommendation:** **Remove** hard rule 8. The step-list location is the operational source of truth.

### F-DW-09 — Manual-invocation tolerance section in hspec-ui-research

- **Location:** `plugins/engineering/skills/hspec-ui-research/SKILL.md:101-103`
- **Type:** Edge-case note elevated to a top-level section
- **Evidence:** Three-line section titled "Tolerância a invocação manual" covers what happens if the gate is invoked with `required=false`. Top-level section weight for footnote-level content.
- **Impact:** Disproportionate prominence given to a rarely-hit branch.
- **Recommendation:** **Relocate** the content into the surrounding gating step as a parenthetical, or **remove** if the underlying script already no-ops gracefully (which it does per `check-gates.sh`).

### F-DW-10 — State-write-failure recovery section in hspec-update-ticket

- **Location:** `plugins/engineering/skills/hspec-update-ticket/SKILL.md:104-110` (Step 3.3 "Falha de state-write após POST bem-sucedido")
- **Type:** Corner-case partial-failure recovery
- **Evidence:** Sibling to F-DW-06: long recovery branch for a post-API state-write failure that is rare and already detectable from script exit codes.
- **Impact:** Persistent load for a branch almost never executed.
- **Recommendation:** **Relocate** to a companion `FAILURE-RECOVERY.md` referenced only on the corresponding error exit.

### F-DW-11 — Cascade-disclaimer gloss in web-research

- **Location:** `plugins/engineering/skills/web-research/SKILL.md:123`
- **Type:** Restatement of a rule already enforced 5 lines earlier
- **Evidence:** The "sem cascata automatica entre CLIs externas" gloss repeats a constraint already encoded in the failure-handling pseudocode immediately above. The pseudocode is normative; the gloss is decorative.
- **Impact:** One redundant line; pattern proliferates across siblings (also surfaces in hspec-research, hspec-create-plan, hspec-grill, hspec-audit per skills-coverage.md).
- **Recommendation:** **Remove** the gloss. Where the rule needs surfacing, a single canonical statement in `CONTRACTS.md` (already an established companion) suffices.

### F-DW-12 — Legacy worktree stages in hspec-state.sh

- **Location:** `plugins/engineering/scripts/hspec-state.sh:134-147` (enum) + `:151-153` (comment labeling them "legados … permissivos para retrocompatibilidade") + `:164-167` (permissive transitions)
- **Type:** Dead code path — explicitly labeled legacy
- **Evidence:** Stages `dispatched | executor-finished-verifier-pending | verifier-passed | verifier-flagged-minor | verifier-flagged-major` are flagged in-code as legacy with permissive any-stage transitions; canonical chain is `spawned → committed → rebased → merged → removed` (`:32-35`).
- **Impact:** Maintains two parallel state vocabularies; `hspec-implement-plan/SKILL.md:242-244` still documents the legacy chain as active (cross-references F-DI-* in axis D), perpetuating drift.
- **Recommendation:** **Remove** the legacy stages and their permissive transitions from `hspec-state.sh`, then purge the matching documentation in `hspec-implement-plan/SKILL.md`. If retrocompatibility is needed for in-flight tasks, gate behind a one-shot migration, not a permanent enum.

### F-DW-13 — `pr-review` stage in commit-task.sh without consumer

- **Location:** `plugins/engineering/scripts/commit-task.sh:148` (validator) — also listed in usage `:50` and error messages `:151, :156`
- **Type:** Unused enum value
- **Evidence:** Stage `pr-review` appears in the validator and usage block, but no SKILL.md (including `hspec-pr-comments-review`, the only plausible consumer) invokes `commit-task.sh --stage=pr-review`. Per scripts-coverage.md §2 axis C: "Either the stage was added speculatively or the skill stopped using it."
- **Impact:** Dead branch in the central commit gateway; expands the surface area new contributors must learn.
- **Recommendation:** **Remove** the `pr-review` stage from the validator and surrounding strings unless a consumer is wired up in the same PR.

### F-DW-14 — `_emit_stub` and `vault_adr_path` in grill_vault.py

- **Location:** `plugins/engineering/scripts/grill_vault.py:137-147` (`_emit_stub` + docstring "Real behavior … lands in P2-T-02/03/04" at `:23-25, :141`); `:92-94` (`vault_adr_path`)
- **Type:** Dead helpers — scaffolding never wired up; one helper superseded by inline construction
- **Evidence:** Every real subcommand handler is implemented; no subparser routes to `_emit_stub`. `vault_adr_path` is defined but never called — the actual path is built inline at `_vault_adr_dir` + filename concat (`:535`).
- **Impact:** Dead code paths in a 672-line script; the "P2-T-02/03/04" comment also dates the file to abandoned milestones.
- **Recommendation:** **Remove** `_emit_stub` (and its dated docstring block) and `vault_adr_path`. Inline construction at `:535` becomes the single source.

### F-DW-15 — `--background` flag referenced by skill but absent in research-dispatch.sh

- **Location:** Skill call site `plugins/engineering/skills/hspec-ui-research/SKILL.md:36`; script argparse `plugins/engineering/scripts/research-dispatch.sh:82-123` (no `--background` branch)
- **Type:** Unused CLI flag — actually worse: a *broken* reference, not merely unused
- **Evidence:** `hspec-ui-research` passes `--background`, but the script's argument parser has no such flag and would route it to the "argumento desconhecido" abort path at `:118-120`. Either the flag was dropped from the script or never implemented.
- **Impact:** The advertised UI-research background lane is non-functional as wired.
- **Recommendation:** **Remove** the `--background` argument from the skill call (and reconcile the skill prose) — OR add the flag to the script. Per the task contract (recommendation = removal/relocation), drop the flag from the skill until the script supports it.

### F-DW-16 — `--strict` flag in research-dispatch.sh with no caller

- **Location:** `plugins/engineering/scripts/research-dispatch.sh:77, :478-480`
- **Type:** Unused CLI flag — unreachable in current call graph
- **Evidence:** `STRICT=0` flag is implemented but no surveyed consumer SKILL.md (`web-research`, `hspec-research`, `hspec-ui-research`) passes `--strict`.
- **Impact:** Dead branch in a 510-line dispatcher; complicates the fallback-vs-strict mental model.
- **Recommendation:** **Remove** the `--strict` flag and its conditional. If strict mode is desired in the future, reintroduce alongside a consumer in the same change.

### F-DW-17 — `--validate-only` flag in extract-plan.sh with no caller

- **Location:** `plugins/engineering/scripts/extract-plan.sh:155-158`
- **Type:** Unused CLI flag
- **Evidence:** Flag returns exit 0 without emitting JSON. The only known consumer (`compute-waves.sh:38-50`) invokes the script for stdout JSON, never for validation-only.
- **Impact:** Dead branch; expands extract-plan's surface area without serving any current pipeline.
- **Recommendation:** **Remove** the `--validate-only` flag.

### F-DW-18 — T-07 investigation-log comment in research-dispatch.sh

- **Location:** `plugins/engineering/scripts/research-dispatch.sh:316-324`
- **Type:** In-code investigation notes with no runtime effect
- **Evidence:** Multi-line comment block titled `T-07 — validacao empirica de sandbox/workdir (2026-05-17)` documents an investigation result inline in the dispatcher.
- **Impact:** Investigation prose lives in the runtime path of every research dispatch.
- **Recommendation:** **Relocate** to the originating task's notes (`.hspec/tasks/<that-task>/notes/`) and **remove** from the script body.


## 5. Axis D — Cross-skill inconsistency

### F-XS-01 — Worktree stage chain: canonical script vs legacy skill documentation

- **Sites:**
  - `plugins/engineering/scripts/hspec-state.sh:32-39` (canonical chain `spawned → committed → rebased → merged → removed`)
  - `plugins/engineering/scripts/hspec-state.sh:134-147` (`WORKTREE_STAGES` enum, including legacy permissive members)
  - `plugins/engineering/scripts/hspec-state.sh:151-153` (comment marking the permissive set "legados ... retrocompatibilidade")
  - `plugins/engineering/skills/hspec-implement-plan/SKILL.md:232-245` and `:301-311` (documents `dispatched → executor-finished-verifier-pending → verifier-passed/flagged-* → committed → merged` as the active chain)
- **Evidence:** scripts-coverage notes flag (#1 §Flags D) — the script keeps the legacy stages live only for retrocompatibility, but hspec-implement-plan SKILL.md still presents them as the canonical sequence; the two chains are mutually incompatible for a fresh task. skills-coverage §4 (hspec-implement-plan) confirms 576-line SKILL re-states stage semantics.
- **Why it matters:** Implementers reading the SKILL produce state writes the script considers legacy. Maintainers updating the FSM must guess which doc is authoritative; gate-checking against a "verifier-passed" stage that the script no longer treats as canonical will silently keep tasks on a deprecated path. Worktree-lane debugging starts from a contradictory map.
- **Suggested category:** D — cross-skill inconsistency (stage chain discrepancy, exactly the case T-02 surfaced).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/hspec-state.sh:32-39` (canonical chain) plus the `WORKTREE_STAGES` table at `:134-147`. Rewrite `plugins/engineering/skills/hspec-implement-plan/SKILL.md:232-245` and `:301-311` to point at the script (or a generated `STATE.md` reference) and to drop the legacy chain from the operating instructions; if any legacy stage must remain, mark it explicitly as "legacy / read-only" in the SKILL too. Optionally delete the permissive legacy entries from `hspec-state.sh:134-170` once no in-flight task depends on them.

### F-XS-02 — Commit-task.sh path drift in hspec-update-ticket

- **Sites:**
  - `plugins/engineering/skills/hspec-update-ticket/SKILL.md:236` and `:249` (references `plugins/engineering/scripts/lib/commit-task.sh` and `plugins/engineering/scripts/lib/assert-clean-tree.sh`)
  - Every other stage skill (e.g. `plugins/engineering/skills/hspec-grill/SKILL.md:61-109`, `plugins/engineering/skills/hspec-audit/SKILL.md:139-148`, `plugins/engineering/skills/hspec-create-plan/SKILL.md:235-313`, `plugins/engineering/skills/hspec-implement-plan/SKILL.md:321-368`) references the scripts without the `lib/` segment
  - Actual script lives at `plugins/engineering/scripts/commit-task.sh` (skills-coverage §12 D, scripts-coverage §2)
- **Evidence:** skills-coverage §12 (hspec-update-ticket) flag D explicitly catches the `lib/` injection; scripts-coverage §2 documents the real location `plugins/engineering/scripts/commit-task.sh`. Six other skills cite the correct path.
- **Why it matters:** Following hspec-update-ticket's instructions yields a `No such file or directory` failure at the terminal commit step — the highest-stakes operation of the skill. The wrong path is in two consecutive lines, so even copy-paste cannot self-correct without grep.
- **Suggested category:** D — cross-skill inconsistency (broken cross-reference between SKILL.md and script).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/commit-task.sh` (real filesystem path, confirmed at scripts-coverage §2). Fix `plugins/engineering/skills/hspec-update-ticket/SKILL.md:236` and `:249` to drop the `lib/` segment for both `commit-task.sh` and `assert-clean-tree.sh`.

### F-XS-03 — `hspec-nuke` and `hspec-open-ticket` bypass `commit-task.sh` with legacy `[hspec/<slug>]` subject prefix

- **Sites:**
  - `plugins/engineering/skills/hspec-nuke/SKILL.md:35-44` (raw `git commit -m "$(cat <<'EOF' …)"`, subject `[hspec/<slug>] nuke`)
  - `plugins/engineering/skills/hspec-open-ticket/SKILL.md:117-122` (same pattern, subject `[hspec/<NEW>] rename folder …`)
  - `plugins/engineering/scripts/commit-task.sh:1-65` defines the Conventional-Commits contract and `usage()` block; the script was rewritten specifically to abolish the `[hspec/<slug>]` prefix
  - "Never run `git commit` directly" hard rule is restated in 8 of 14 skills (e.g. `plugins/engineering/skills/hspec-update-ticket/SKILL.md:263`, `plugins/engineering/skills/hspec-grill/SKILL.md:61-109`)
- **Evidence:** skills-coverage §6 (hspec-nuke) flag D and §7 (hspec-open-ticket) flag D explicitly call out both the raw `git commit` usage and the legacy subject literal. scripts-coverage §2 documents that `commit-task.sh` is the single sanctioned entry point and forbids `--amend|--no-verify|--no-gpg-sign|-c`.
- **Why it matters:** Two skills publicly opt out of the protocol every other stage skill enforces. Conventional-Commits validation, dirty-tree post-warning, and the `.commit-bodies/<stage>.md` default-body channel (scripts-coverage §2 D) are silently disabled. The "exception" is never justified in either SKILL.md, so a maintainer copying the pattern into a new skill propagates the legacy prefix and bypasses CI-relevant guards.
- **Suggested category:** D — cross-skill inconsistency (gate-ordering contradiction between skills and the script that enforces the global contract).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/commit-task.sh:1-65` plus the global "never run `git commit` directly" rule. Rewrite `plugins/engineering/skills/hspec-nuke/SKILL.md:35-44` and `plugins/engineering/skills/hspec-open-ticket/SKILL.md:117-122` to invoke `commit-task.sh` with a `nuke` / `open-ticket` stage (adding those stages to the validator at `commit-task.sh:50,148,151,156` if they do not yet exist) and to drop the `[hspec/<slug>]` subject literal. If a documented exception is required, state it explicitly in both SKILLs AND in `commit-task.sh`'s header so the bypass is visible from either direction.

### F-XS-04 — Two `*-research` siblings disagree on gating contract and persistence schema

- **Sites:**
  - `plugins/engineering/skills/hspec-research/SKILL.md:24-28` (asserts task status `grilled`)
  - `plugins/engineering/skills/hspec-ui-research/SKILL.md:29-30` (explicitly asserts no status)
  - `plugins/engineering/skills/hspec-research/SKILL.md:106-114` (defines a 6-field `state.json.research` block including `status/ran_at/backend/skipped_reason`)
  - `plugins/engineering/skills/hspec-ui-research/SKILL.md` (only references `ui.required` boolean; no parallel persistence block)
  - `plugins/engineering/scripts/hspec-state.sh:54-69` (`ui` declared as flat top-level block while `research` declared nested with `status/ran_at/backend/...`)
  - `plugins/engineering/scripts/check-gates.sh:42-54, :150` (reads `.${g}.required` uniformly across both gates)
- **Evidence:** skills-coverage §9 (hspec-research) flag D and §11 (hspec-ui-research) flag D both surface the divergence. scripts-coverage §3 (check-gates.sh) flag D confirms the schema asymmetry lives only in `hspec-state.sh` comments; the gate-reader assumes parity. scripts-coverage §1 (hspec-state.sh) confirms `hspec-state.sh` is the schema oracle.
- **Why it matters:** Same product, two contradictory contracts. A maintainer enabling UI research has no SKILL-level schema to write into state.json, so worktree-stage hooks and downstream gate checks pick up an underspecified blob. `check-gates.sh` happens to work today because it only reads `.required`, but any future check that reads `.status` or `.backend` will fire only against `research`. Decisions about "what counts as gated" are made in three places with three different shapes.
- **Suggested category:** D — cross-skill inconsistency (schema drift between producers and consumers, plus contradictory gating preconditions).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/hspec-state.sh:54-69` (the FSM owns state.json schema) and `plugins/engineering/scripts/check-gates.sh:42-54` (the gate read contract). First, harmonize the `ui` block in `hspec-state.sh` to mirror the `research` block (`status/ran_at/backend/skipped_reason/required`). Then update `plugins/engineering/skills/hspec-ui-research/SKILL.md` to (a) assert the same `grilled` precondition that `hspec-research/SKILL.md:24-28` enforces, or document in the SKILL why it deliberately diverges, and (b) carry the same 6-field persistence block that `hspec-research/SKILL.md:106-114` carries. Both research SKILLs should then point at `hspec-state.sh` as the canonical schema, not re-declare it.

### F-XS-05 — PLAN.md producer/consumer schema and id-width drift

- **Sites:**
  - `plugins/engineering/scripts/extract-plan.sh:73` (`_REQUIRED_CHILDREN` tuple = `<name>, <description>, <files_to_touch>, <depends_on>, <verification_criteria>`)
  - `plugins/engineering/scripts/extract-plan.sh:71` (task id regex `^T-\d{2,}$`, accepts `T-99` and `T-100+`)
  - `plugins/engineering/skills/hspec-create-plan/SKILL.md` (planning orchestrator; templates the PLAN.md authored by the LLM — skills-coverage §2)
  - `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (companion format file, 184 lines)
  - `plugins/engineering/scripts/commit-task.sh:8` (`--plan-task T-XX` usage, "XX" implying exactly 2 digits)
- **Evidence:** scripts-coverage §8 (extract-plan.sh) flag A (required-tag list mirrored only in skill template, no compile-time check) and flag D (id regex accepts T-100 but commit-task.sh documents only 2-digit form). skills-coverage §2 documents hspec-create-plan as the PLAN.md producer.
- **Why it matters:** Two coupled drifts. (i) Adding or renaming a required `<task>` child requires editing both the parser AND the SKILL template with no automated check; the only signal is a runtime exit-code 8 from `extract-plan.sh:97`. (ii) A plan that legitimately scales past T-99 parses fine in `extract-plan.sh` but its commits cannot follow the documented `--plan-task T-XX` notation in `commit-task.sh:8`, breaking traceability between PLAN.md and the git log.
- **Suggested category:** D — cross-skill inconsistency (schema drift between PLAN.md producer hspec-create-plan and the consumer `extract-plan.sh`; secondary drift between `extract-plan.sh` regex and `commit-task.sh` flag documentation).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/extract-plan.sh:71-73` (the parser is the executable contract). Update `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` and any PLAN.md template inside `plugins/engineering/skills/hspec-create-plan/SKILL.md` to (a) cite the `_REQUIRED_CHILDREN` tuple by name with a "must match `extract-plan.sh:73`" pointer, and (b) document the id width as `T-\d{2,}` to match `extract-plan.sh:71`. Separately, update `plugins/engineering/scripts/commit-task.sh:8` to replace `T-XX` with `T-NN+` (or whatever notation matches the regex) so the two scripts agree on id width.

### F-XS-06 — `decisions.json` producer/consumer drift: helper duplication and frozen-phase guard

- **Sites:**
  - `plugins/engineering/scripts/add-decision.sh:49-57` (rolls its own `find_hspec_root`)
  - `plugins/engineering/scripts/hspec-state.sh:88-89`, plus `commit-task.sh`, `check-gates.sh`, `research-dispatch.sh` (source `lib/hspec_common.sh` for `find_hspec_root`)
  - `plugins/engineering/scripts/add-decision.sh:85-94` (phase inference table; `auditing|audited` are guarded with exit 8)
  - `plugins/engineering/scripts/grill_vault.py:552` (`ADR_SECTIONS = ("Status", "Context", "Decision", "Consequences")`)
  - `plugins/engineering/skills/hspec-grill/SKILL.md:198-222` (invokes `grill_vault.py --section <name>` without re-stating the enum)
  - `plugins/engineering/scripts/grill_vault.py:127` (env var `SPEC_OBSIDIAN_VAULT`) vs `grill_vault.py:10-14` docstring claiming `HSPEC_VAULT_ROOT`
- **Evidence:** scripts-coverage §6 (add-decision.sh) flag A (duplicated `find_hspec_root`) and flag C (redundant frozen-phase branches); §4 (grill_vault.py) flag A (ADR enum mirrored implicitly in `hspec-grill/SKILL.md`) and flag D (docstring lies about the env var name). skills-coverage §3 confirms hspec-grill as the decisions.json producer.
- **Why it matters:** `decisions.json` and ADR vault writes are the most schema-fragile artifacts in the system because they are produced by an LLM (hspec-grill) following a SKILL and consumed by two scripts that each carry their own private schema. The duplicated `find_hspec_root` in `add-decision.sh` means a future fix to root detection in `lib/hspec_common.sh` silently skips this script. The `grill_vault.py` docstring naming a non-existent env var means any operator copying the doc-comment phrasing sets the wrong variable and writes to `~`, not the vault. The ADR section enum is enforced only at runtime via `grill_vault.py:552`.
- **Suggested category:** D — cross-skill inconsistency (schema drift between decisions.json / ADR producers and consumers, plus broken cross-reference inside `grill_vault.py` itself).
- **Recommendation:** Source of truth for root detection = `plugins/engineering/scripts/lib/hspec_common.sh::find_hspec_root` (already shared by four scripts). Replace the inline duplicate at `plugins/engineering/scripts/add-decision.sh:49-57` with a `source` of `lib/hspec_common.sh`. Source of truth for the ADR section enum = `plugins/engineering/scripts/grill_vault.py:552`; update `plugins/engineering/skills/hspec-grill/SKILL.md:198-222` to cite the enum by name with a file:line pointer instead of leaving it implicit. Source of truth for the vault env var name = the actual code `plugins/engineering/scripts/grill_vault.py:127` (`SPEC_OBSIDIAN_VAULT`); fix the docstring at `grill_vault.py:10-14` to match the code (do NOT rename the variable to match the docstring without a coordinated migration). Optionally collapse the `auditing|audited` branches at `add-decision.sh:85-94` into a single "decisions frozen past `implemented`" guard.

### F-XS-07 — Conventional-commit type whitelist diverges between commit-emitting skills

- **Sites:**
  - `plugins/engineering/skills/hspec-implement-plan/SKILL.md:345` (whitelist `feat|fix|refactor|test|docs|chore|perf`)
  - `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:172` (whitelist `fix|refactor|chore|perf` for fix commits) and `:243` (allows `docs` for the round-NN.md commit)
  - `plugins/engineering/scripts/commit-task.sh:43-65` (usage block validating Conventional Commits header; no explicit type whitelist surfaced)
  - Stage list `new-task|grill|create-plan|plan|implement-plan|implement|audit|debrief|archive|update-ticket|pr-review` at `commit-task.sh:50, :148, :151, :156` is the only registry the script ships
- **Evidence:** skills-coverage §8 (hspec-pr-comments-review) flag D explicitly contrasts the two whitelists. scripts-coverage §2 (commit-task.sh) confirms the script enforces Conventional-Commits but does not publish a canonical type set — the type whitelist lives only in SKILL.md prose.
- **Why it matters:** A new skill author copying the pattern has no single registry to consult; the choice of allowed types depends on which sibling skill they happen to read first. CI rules built on top of `commit-task.sh` cannot enforce per-stage type rules because the rules are not encoded in the script. Pr-review commits that legitimately want `feat` or `test` (e.g. adding a regression test asked for by a reviewer) are silently outside the documented whitelist.
- **Suggested category:** D — cross-skill inconsistency (no shared registry of allowed Conventional-Commits types per stage).
- **Recommendation:** Source of truth should become `plugins/engineering/scripts/commit-task.sh` (the script that already gates commits). Add an explicit `--stage <name>` → allowed-types mapping in `commit-task.sh` (alongside the existing stage validator at `commit-task.sh:50,148`), then update `plugins/engineering/skills/hspec-implement-plan/SKILL.md:345` and `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:172, :243` to cite that table by name instead of re-stating their own. Until the script encodes the table, designate `commit-task.sh` as the planned home and add a TODO comment there referencing both call sites so future drift is visible from the script side.

### F-XS-08 — Post-transition commit behavior diverges across stage skills

- **Sites:**
  - `plugins/engineering/skills/hspec-implement-plan/SKILL.md:490-495` (transitions to `implemented` BEFORE the terminal commit)
  - `plugins/engineering/skills/hspec-audit/SKILL.md:126-133` (transitions to `audited` BEFORE the audit commit)
  - `plugins/engineering/skills/hspec-ship/SKILL.md:105-107` ("Gap consciente: ship não comita" — explicitly leaves a dirty tree for hspec-audit Step 5 / B.3 to absorb)
  - `plugins/engineering/scripts/hspec-state.sh:97-112` (`legal_transitions` table — single source of FSM truth, but says nothing about whether the transition should be followed by a commit)
  - `plugins/engineering/scripts/hspec-state.sh:276-285` (`emit_next_step_hint`, the LLM-facing "Next step: rode /clear …" prompt template)
- **Evidence:** skills-coverage §4 (hspec-implement-plan) flag D and §10 (hspec-ship) flag D both surface the divergence. Three sibling skills implement three different post-transition disciplines: commit-after-transition (implement-plan, audit) vs deliberate-no-commit (ship). scripts-coverage §1 confirms `hspec-state.sh` owns the transition contract but not the commit contract.
- **Why it matters:** Operators chaining skills via the next-step hint can land in a state where `state.json` says `shipped` but the working tree is dirty; the next skill (hspec-audit Step 5) must absorb that dirt, which is fine when it runs but breaks if a third skill (or `assert-clean-tree.sh`) runs first. The "gap consciente" is intentional, but it is documented only in `hspec-ship/SKILL.md:105-107` — the FSM script that drives the chain has no comment marking ship as the no-commit exception.
- **Suggested category:** D — cross-skill inconsistency (gate-ordering contradiction between sibling skills, partially enforced and partially undocumented at the script level).
- **Recommendation:** Source of truth = `plugins/engineering/scripts/hspec-state.sh:97-112` (legal_transitions) extended with a parallel `post_transition_commit_required` boolean column, so the FSM script encodes which transitions must be followed by a `commit-task.sh` call and which deliberately leave the tree dirty. Once that table exists in `hspec-state.sh`, simplify `plugins/engineering/skills/hspec-implement-plan/SKILL.md:490-495`, `plugins/engineering/skills/hspec-audit/SKILL.md:126-133`, and `plugins/engineering/skills/hspec-ship/SKILL.md:105-107` to cite the script's table instead of each restating its own rule. The "gap consciente" then lives as a single comment next to the `shipped` row in the script.


## 6. Axis E — External reference

#### E.1 GSD side-by-side

Patterns adopted in GSD that are absent (or weak) in hspec:

| # | GSD pattern | hspec gap | Citation |
|---|---|---|---|
| 1 | `<required_reading>` block + `@`-include progressive disclosure; skill bodies stay thin (gsd-plan-phase 3.7 KB vs hspec-create-plan 23.7 KB) | hspec inlines body content in `SKILL.md`; `shared/` has a single file and no declarative include mechanism | `~/.claude/get-shit-done/references/mandatory-initial-read.md:1-3`; `~/.claude/get-shit-done/workflows/plan-phase.md:1-20` |
| 2 | Canonical four-gate taxonomy (Pre-flight / Revision / Escalation / Abort) + Gate Matrix + reusable gate prompts (`approve-revise-abort`, `yes-no`, `stale-continue`, ≤4 options, ≤12-char headers) | hspec has gate scripts but no shared taxonomy file and no shared prompt patterns; gate UX reinvented per skill | `~/.claude/get-shit-done/references/gates.md:1-15,42-52`; `~/.claude/get-shit-done/references/gate-prompts.md:1-30` |
| 3 | Explicit agent-contracts registry with mandatory completion markers (`## PLANNING COMPLETE`, `## VERIFICATION PASSED`, `## ISSUES FOUND`) used for handoff pattern-match | hspec has dispatch scripts but no central registry of subagent completion markers | `~/.claude/get-shit-done/references/agent-contracts.md:13-33` |
| 4 | Named, citable context-budget doctrine: "never read agent definition files"; "never inline large files into subagent prompts"; read-depth table by context window; degradation warning signs; MCP pre-phase audit | No equivalent doctrine file in hspec; budget discipline is implicit per-skill | `~/.claude/get-shit-done/references/context-budget.md:11-18,20-25,42-46,50-80` |
| 5 | Single shared CLI surface `gsd-sdk query …` replacing ~50 inline bash patterns (state load, model resolution, config getters, init-bootstrap) | hspec scatters logic across `hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, `add-decision.sh`, `compute-waves.sh`, `extract-plan.sh` — no single query registry | `~/.claude/get-shit-done/bin/gsd-tools.cjs:1-22`; `~/.claude/get-shit-done/workflows/plan-phase.md:24-37` |
| 6 | Stall-detection rule codified ("escalates early if issue count does not decrease between consecutive iterations") | hspec has a 3-iteration revision loop but stall detection is not documented as a shared rule | `~/.claude/get-shit-done/references/gates.md:23-25` |
| 7 | Two-tier decision ledger: 3–5 recent decisions in STATE.md, full log in PROJECT.md | hspec persists `decisions.json` atomically (stronger raw discipline) but has no "recent vs full" summary surface | `~/.claude/get-shit-done/templates/state.md:52,154,179` |
| 8 | Standardized continuation/handoff block ("▶ Next Up", `/clear` then …) printed at end of every command | hspec ends each skill with bespoke output structure | `~/.claude/get-shit-done/references/continuation-format.md` (referenced in gsd-comparison T-03 §2.10) |
| 9 | Context monitor + read-guard hooks (warn at 35%/25% remaining; prevent edit-without-read loops) | hspec has no framework-level hook instrumentation for context or loop safety | `~/.claude/hooks/gsd-context-monitor.js:14-18,158-178`; `~/.claude/hooks/gsd-read-guard.js:3-19,82-93` (cited in RESEARCH.md:36) |

Patterns hspec has that GSD does not (justified divergences, listed for symmetry, no recommendation to drop): atomic per-task workspace `.hspec/tasks/<slug>/`; strict state-machine assertion via `hspec-state.sh assert --expect`; first-class `hspec-grill` phase with atomic per-decision commits; `LANGUAGE-POLICY.md` bilingual policy; mandatory `hspec-audit` + `DEBRIEFING.md` terminal gate; `web-research/SKILL.md` swap-in backend protocol with fixed schema; `hspec-pr-comments-review` first-class skill (T-03 §3.1–3.8).

#### E.2 Web research appendix

Named best practices for context engineering and progressive disclosure in spec-driven LLM frameworks (sourced from RESEARCH.md, which carries upstream URLs):

1. **Three-level progressive disclosure** (Anthropic Agent Skills + LangChain Deep Agents): frontmatter always-on; `SKILL.md` body when relevant; `references/`/`scripts/`/`assets/` on demand. Failure symptom: "all content loaded instead of progressive disclosure". Citations: `RESEARCH.md:7-8`; recommendation echoed at `RESEARCH.md:41`.

2. **Always-on minimal core + on-demand workflow modules** (LangChain Deep Agents): minimal `memory` for ever-relevant conventions; focused `skills` per capability; subagents for heavy-context isolation; filesystem offload to keep active context small. Citation: `RESEARCH.md:9`.

3. **Single source of truth in attached files, NOT textual includes** (LangSmith): contracts, schemas, templates, workflows, deterministic scripts live outside the main prompt and are referenced by name. Anti-pattern: one "shared monolithic" skill reintroduces eager loading. Citations: `RESEARCH.md:12`, `RESEARCH.md:25`, `RESEARCH.md:53`.

4. **Trigger-surface engineering for description/frontmatter** (Anthropic): treat `description` as recall+precision surface — WHAT + WHEN + concrete positive triggers + negative triggers. Under/over-trigger are the primary mis-design signals. Citations: `RESEARCH.md:13`, `RESEARCH.md:18`, `RESEARCH.md:43`.

5. **Context-budget alarms** (Anthropic + OpenAI): initial thresholds — `SKILL.md` > 5,000 words; >20–50 skills simultaneously enabled; >20 functions exposed up front (defer rest via tool search). Citations: `RESEARCH.md:21`, `RESEARCH.md:46`.

6. **Static-first ordering for cache + long-context reading** (Anthropic): static blocks at the prompt start to maximize prefix-cache reuse; long data at the top with the question at the end; wrap blocks in tags and anchor answers in quotes. Citations: `RESEARCH.md:11`, `RESEARCH.md:23`.

7. **Four-signal dead-weight rubric** (Anthropic + ablation supplement): over-trigger, under-trigger, instruction-not-followed-despite-load, removal-without-loss in eval/artifact. Citations: `RESEARCH.md:13`, `RESEARCH.md:24`, `RESEARCH.md:45`.

8. **Centralize vocabulary and gates in deterministic single sources** (cross-validated against local pattern): hspec `check-gates.sh` already exemplifies this; generalize to language policy, legal backward edges, recurring message formats. Citations: `RESEARCH.md:35`, `RESEARCH.md:49`.

---

### F-EXT-01 — Adopt GSD-style `<required_reading>` declarative include block for hspec skills

- **Evidence:** GSD skill bodies stay ≤3.7 KB by declaring `@$HOME/...` includes in a `<required_reading>` block governed by `mandatory-initial-read.md` (`~/.claude/get-shit-done/references/mandatory-initial-read.md:1-3`; `~/.claude/get-shit-done/workflows/plan-phase.md:1-20`). hspec inlines body content: `hspec-create-plan/SKILL.md` is 23.7 KB / 415 lines; `hspec-implement-plan/SKILL.md` is 576 lines (`RESEARCH.md:32`).
- **Impact:** Bodies that exceed Anthropic's 5,000-word alarm (`RESEARCH.md:21,46`) suffer "all content loaded instead of progressive disclosure" degradation (`RESEARCH.md:8`); every hspec skill invocation pays the full inline cost even when only a subset of the workflow applies.
- **Confidence:** HIGH — direct file-size comparison + named upstream best practice.
- **Recommendation:** Introduce a declarative `<required_reading>` (or equivalent) header convention for hspec skills. Move procedure detail, troubleshooting and format specs out of `SKILL.md` bodies into companion files loaded by reference. Cross-refs internal F-PD-* (progressive-disclosure axis) and F-DUP-* (duplication axis).
- **Cross-refs:** F-PD-*, F-DUP-*, F-XS-* (cross-skill consistency).

### F-EXT-02 — Extract transversal hspec policies into a shared `references/` library

- **Evidence:** Concrete textual duplication of language/diagnostics-relay policy across `hspec-create-plan` (10 occurrences: lines 18,26,42,56,64,191,215,271,279,312), `hspec-grill` (22,103,105,296), `hspec-audit` (12,157), plus `hspec-ship`, `hspec-new-task`, `hspec-implement-plan` (`RESEARCH.md:33`). LangSmith's "extract into a reusable skill repo" pattern (`RESEARCH.md:12`) and Anthropic's "buried instructions" anti-pattern (`RESEARCH.md:19`) both apply.
- **Impact:** Sibling-rule drift risk; audit cost grows linearly with skill count; any policy change requires N coordinated edits.
- **Confidence:** HIGH — file-line evidence plus named upstream pattern.
- **Recommendation:** Create `plugins/engineering/skills/shared/` reference files for: (a) language/diagnostics-relay policy, (b) state-transition semantics, (c) commit-body convention, (d) single-source-of-truth-for-state rule. Avoid the "shared monolithic" anti-pattern (`RESEARCH.md:53`) — keep each shared file domain-scoped. Cross-refs F-DUP-*.
- **Cross-refs:** F-DUP-*, F-XS-*.

### F-EXT-03 — Codify a context-budget doctrine file analogous to GSD's `context-budget.md`

- **Evidence:** GSD ships `references/context-budget.md` with universal rules, a read-depth table by `context_window`, degradation warning signs, and an MCP pre-phase audit (`~/.claude/get-shit-done/references/context-budget.md:11-18,20-25,42-46,50-80`). hspec has no equivalent doctrine file (T-03 §2.4). Upstream thresholds exist in literature: `SKILL.md` >5,000 words; >20–50 skills; >20 functions (`RESEARCH.md:21,46`).
- **Impact:** Without a citable budget doctrine, individual skills make ad-hoc decisions about read depth and inline-vs-reference; no shared alarm threshold to trigger refactor.
- **Confidence:** HIGH.
- **Recommendation:** Author `plugins/engineering/skills/shared/CONTEXT-BUDGET.md` with: (a) read-depth rules tied to context window, (b) named alarm thresholds from `RESEARCH.md:21,46`, (c) "never inline agent definition files" rule, (d) MCP per-turn schema tax guidance.
- **Cross-refs:** F-PD-*, F-DW-*.

### F-EXT-04 — Adopt four-signal dead-weight rubric per skill

- **Evidence:** Anthropic skills guide names three behavioral signals (under-trigger, over-trigger, instruction-not-followed-despite-load); ablation literature adds removal-without-loss as the fourth (`RESEARCH.md:13,24,45`). hspec currently has no codified rubric (T-04 §c.7).
- **Impact:** Dead-weight instructions persist by inertia; refactor work risks being aesthetic rather than measurable (`RESEARCH.md:24`).
- **Confidence:** MEDIUM-HIGH — upstream guidance cited; quantitative thresholds remain [ASSUMED] (`RESEARCH.md:14`).
- **Recommendation:** Add a "dead-weight rubric" section to the shared context-budget doctrine. Tie it to instrumentation (`RESEARCH.md:48` [ASSUMED]): size per skill, references-actually-read rate, retry/revision rate, sibling contradiction rate.
- **Cross-refs:** F-DW-*, F-PD-*.

### F-EXT-05 — Adopt GSD's canonical gate taxonomy and reusable gate-prompt patterns

- **Evidence:** GSD's `references/gates.md:1-15,42-52` defines four gate types + Gate Matrix; `gate-prompts.md:1-30` defines reusable prompt patterns with hard constraints (≤4 options, ≤12-char headers); stall-detection rule at `gates.md:23-25`. hspec has gate scripts but reinvents gate UX per skill (T-03 §2.2).
- **Impact:** Cross-skill inconsistency in gate prompts (one of OpenAI's three named failure modes — contradictions, unclear formats, instruction/example mismatch, `RESEARCH.md:22`); no stall-detection convention to short-circuit thrashing revision loops.
- **Confidence:** HIGH.
- **Recommendation:** Author `plugins/engineering/skills/shared/GATES.md` formalizing hspec's gate taxonomy and prompt patterns; codify stall-detection (issue-count-non-decreasing → escalate). Cross-refs F-XS-*.
- **Cross-refs:** F-XS-*, F-DW-*.

### F-EXT-06 — Rewrite skill `description` frontmatter as a trigger-surface (WHAT + WHEN + positive + negative triggers)

- **Evidence:** Anthropic guidance: vague metadata causes over-trigger; recommended shape is WHAT + WHEN + concrete positive triggers + negative triggers (`RESEARCH.md:18,43`). Under/over-trigger are primary mis-design signals (`RESEARCH.md:13`).
- **Impact:** Skills loaded on irrelevant queries inflate context; skills not loaded on relevant queries silently degrade output. Both are invisible without trigger telemetry.
- **Confidence:** HIGH.
- **Recommendation:** Audit each hspec skill's `description` field against the WHAT/WHEN/positive/negative-triggers schema; rewrite as part of the same refactor that introduces `<required_reading>` (F-EXT-01).
- **Cross-refs:** F-PD-*, F-DW-*.

### F-EXT-07 — Centralize the shell-script surface behind a single CLI (hspec-sdk) analogous to `gsd-tools.cjs`

- **Evidence:** GSD's `~/.claude/get-shit-done/bin/gsd-tools.cjs:1-22` replaces ~50 inline bash patterns; workflows call `gsd-sdk query init.plan-phase "$PHASE"` for one-shot bootstrap (`~/.claude/get-shit-done/workflows/plan-phase.md:24-37`). hspec scatters logic across `hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, `add-decision.sh`, `compute-waves.sh`, `extract-plan.sh` (T-03 §2.6).
- **Impact:** Each skill re-imports arg-parsing and JSON-handling boilerplate; no single registry of available operations; high duplication cost mirrors the F-DUP-* axis at the script layer.
- **Confidence:** MEDIUM — orthogonal to context engineering proper, but reduces per-skill body size by eliminating inline shell snippets that document script usage.
- **Recommendation:** Plan a `bin/hspec-sdk` consolidation as a follow-on phase; out of scope for the immediate context-engineering refactor but recorded as a directional finding.
- **Cross-refs:** F-DUP-*, F-PD-*.

### F-EXT-08 — Adopt context/loop instrumentation hooks analogous to GSD's `gsd-context-monitor.js` and `gsd-read-guard.js`

- **Evidence:** `~/.claude/hooks/gsd-context-monitor.js:14-18,158-178` injects warnings at 35% / 25% context remaining; `~/.claude/hooks/gsd-read-guard.js:3-19,82-93` prevents edit-without-read loops (`RESEARCH.md:36`).
- **Impact:** hspec has no framework-level safety net for context exhaustion or edit-loop pathologies; failures degrade silently per Anthropic's degradation warning signs (`~/.claude/get-shit-done/references/context-budget.md:42-46`).
- **Confidence:** MEDIUM — implementable but requires hook-system integration decisions outside this audit's scope.
- **Recommendation:** Record as a follow-on; the immediate refactor should leave hook entry points clean enough for a later instrumentation pass.
- **Cross-refs:** F-DW-*.


## 7. Coverage checklist

### Skills (14)

- [x] hspec-audit
- [x] hspec-create-plan
- [x] hspec-grill
- [x] hspec-implement-plan
- [x] hspec-new-task
- [x] hspec-nuke
- [x] hspec-open-ticket
- [x] hspec-pr-comments-review
- [x] hspec-research
- [x] hspec-ship
- [x] hspec-ui-research
- [x] hspec-update-ticket
- [x] shared
- [x] web-research

### Critical scripts (8)

- [x] hspec-state.sh
- [x] commit-task.sh
- [x] check-gates.sh
- [x] grill_vault.py
- [x] research-dispatch.sh
- [x] add-decision.sh
- [x] compute-waves.sh
- [x] extract-plan.sh

## 8. Backlog

Prioritized follow-up TASK suggestions, ordered by highest quick-win score among covered findings (matching the executive-summary ordering: high/S → high/M → high/L → med/S → med/M → med/L → low/S → low/L). Text-only — no TASK.md stubs are created.

### B-01 — Fix broken paths, drop bypass prefixes, and route every stage through `commit-task.sh`

- **Title:** Reconcile stage chain and `commit-task.sh` path/prefix drift.
- **Raw intent:**
  > Three stage skills are off the commit gateway: `hspec-update-ticket` calls `commit-task.sh` via a non-existent `lib/` path, while `hspec-nuke` and `hspec-open-ticket` shell out to raw `git commit` with the abolished `[hspec/<slug>]` subject prefix. Fix the path, retire the legacy prefix, and route both bypass skills through `commit-task.sh` (introducing a `--stage=nuke|rename-folder` if needed). Align `hspec-implement-plan`'s documented worktree stage chain with the canonical sequence in `hspec-state.sh` so the two stop citing mutually incompatible enums.
- **Covered finding IDs:** F-XS-01, F-XS-02, F-XS-03, F-XS-04, F-XS-05, F-XS-06.
- **Priority:** high (quick-win 29, F-XS-02).

### B-02 — Eliminate unused CLI flags and legacy enum surface

- **Title:** Remove dead flags, dead stages, and dead helpers across scripts and skills.
- **Raw intent:**
  > Several CLI surfaces are documented but unwired: `hspec-ui-research` calls `research-dispatch.sh --background` which has no parser entry; `research-dispatch.sh --strict` and `extract-plan.sh --validate-only` are unused; `commit-task.sh` validates a `pr-review` stage no skill invokes; `hspec-state.sh` still defines the legacy permissive worktree stages (`dispatched`, `executor-finished-verifier-pending`, `verifier-passed`, `verifier-flagged-*`) that `hspec-implement-plan/SKILL.md` cites as active; and `grill_vault.py` retains `_emit_stub` and `vault_adr_path` as orphan helpers. Remove the unused surface, purge legacy enum references from skills, and trim accompanying TODO/architectural-ambiguity callouts.
- **Covered finding IDs:** F-DW-01, F-DW-02, F-DW-03, F-DW-04, F-DW-05, F-DW-06, F-DW-07, F-DW-08, F-DW-09, F-DW-10, F-DW-11, F-DW-12, F-DW-13, F-DW-14, F-DW-15, F-DW-16, F-DW-17, F-DW-18.
- **Priority:** high (quick-win 29, F-DW-15).

### B-03 — Extract shared instruction payload into a `shared/` reference library

- **Title:** Centralize commit-protocol, forbidden-subject list, language policy, JSON schema, and stage enum.
- **Raw intent:**
  > The same blocks are restated four to six times across stage skills and scripts: the `commit-task.sh + assert-clean-tree.sh` recipe, the forbidden-subject/body anti-pattern list, the "scripts emit en-US; translate when surfacing" boilerplate, per-skill pre-conditions blocks, the web-research scope disclaimer, the `commit-task.sh` stage enum, the `lib/hspec_common.sh`-style helpers across `add-decision.sh`/`compute-waves.sh`/`extract-plan.sh`, the research-dispatch JSON schema, and the worktree stage enum. Create `shared/COMMIT-PROTOCOL.md`, `shared/COMMIT-FORBIDDEN.md`, `shared/LANGUAGE-POLICY.md`, `shared/PRECONDITIONS.md`, and `lib/research-schema.json`; expose stage enums via `hspec-state.sh stages --json` and `commit-task.sh`; replace embedded copies with pointers.
- **Covered finding IDs:** F-DUP-01, F-DUP-02, F-DUP-03, F-DUP-04, F-DUP-05, F-DUP-06, F-DUP-07, F-DUP-08, F-DUP-09, F-DUP-10.
- **Priority:** high (quick-win 29, F-DUP-02).

### B-04 — Adopt declarative `<required_reading>` and context-budget doctrine

- **Title:** Bring GSD-style declarative includes, context-budget rules, gate taxonomy, and trigger-surface format into hspec.
- **Raw intent:**
  > External comparison shows hspec lacks four GSD-grade scaffolds: declarative `<required_reading>` blocks that pull companions on demand, a `shared/CONTEXT-BUDGET.md` doctrine with read-depth and alarm thresholds plus a four-signal dead-weight rubric, a `shared/GATES.md` documenting gate taxonomy and stall detection, and skill descriptions rewritten as WHAT+WHEN+positive+negative trigger surfaces. Author these shared reference files and refactor existing SKILL.md preambles to consume them. Plan `bin/hspec-sdk` consolidation and context/loop instrumentation hooks as follow-on phases.
- **Covered finding IDs:** F-EXT-01, F-EXT-02, F-EXT-03, F-EXT-04, F-EXT-05, F-EXT-06, F-EXT-07, F-EXT-08.
- **Priority:** high (quick-win 29, F-EXT-03).

### B-05 — Split oversized SKILL.md files via progressive disclosure

- **Title:** Break the five largest SKILL.md files into stage + companion files following the `*-FORMAT.md`/`*-PROTOCOL.md` convention.
- **Raw intent:**
  > Five SKILL.md files dominate the context budget: `hspec-implement-plan` (576 lines), `hspec-create-plan` (415), `hspec-grill` (340), `hspec-update-ticket` (283), `hspec-audit` (279). Each embeds self-contained sub-procedures (executor prompt, gatekeeper sub-flow, synthesis-check, UI anchor regex, transition resolution, archive commit, Jira shape blocks, Agent A/B prompts, sentinel-fill prose, oversized `VISUAL-COMPANION.md`). Extract them into companion files (`WORKTREE-LANE.md`, `LEGACY-LANE.md`, `EXECUTOR-PROMPT.md`, `GATEKEEPER.md`, `SYNTHESIS-CHECK.md`, `TRANSITION-PROTOCOL.md`, `ARCHIVE-COMMIT.md`, `JIRA-SHAPES.md`), chunk `hspec-state.sh`'s 83-line header into per-subcommand `--help` payloads, externalize research-dispatch model IDs into `lib/research-config.sh`, and add `post_transition_commit_required` + per-stage Conventional-Commit-type metadata to the canonical transition tables.
- **Covered finding IDs:** F-PD-01, F-PD-02, F-PD-03, F-PD-04, F-PD-05, F-PD-06, F-PD-07, F-PD-08, F-PD-09, F-PD-10, F-PD-11, F-PD-12, F-XS-07, F-XS-08.
- **Priority:** high (quick-win 28, F-PD-01).

