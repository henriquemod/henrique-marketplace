# AUDIT: 2026-05-17-act-on-context-engineering-audit-backlog

**Audited:** 2026-05-18
**Status:** audited
**Commits:** ~95 in scope across six phases (range: `7083047..fcc56db`, branch `refactor/hspec-overview`)

## 1. Intent

> vamos atuar naauditoria @.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/AUDIT-REPORT.md, vejs @.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/DEBRIEFING.md
>
> Escopo confirmado em follow-up: **Todos** os cinco backlog items (B-01 a B-05). Sem ticket Jira.

**Goal summary:** Execute the full 56-finding backlog produced by the archived context-engineering audit — the five backlog items B-01..B-05 plus the promoted SDK follow-on (F-EXT-07) — as one coherent refactor of the `plugins/engineering/` (hspec) plugin, leaving it leaner, more consistent, and cheaper in context.

**Scope (TASK.md / FINDINGS.md §Scope):**
- **In** — all 56 findings grouped into six dependency-ordered phases (B-02 → B-01 → SDK → B-03 → B-04 → B-05); SDK built TDD-first with bats-core; B-04/B-05 validated by the three mechanical layers (lint, trigger-diff, smoke); legacy scripts shimmed during SDK→B-04 and deleted in B-05.
- **Out** — F-EXT-08 (context/loop instrumentation, feature not refactor); `docs/hspec/audits/` mirror convention; net-new skills/ceremonies/stages; external callers of legacy scripts; rewriting hspec language policy itself.

## 2. Grill phase

**Decisions locked:** 9 (see `decisions.json`, phase=grill, ids #1–#9)

- #1: Multi-phase, 6 phases in order B-02 → B-01 → SDK → B-03 → B-04 → B-05 — dependency-driven (B-03 must precede B-04/B-05; B-02 shrinks surface first; B-01 fixes routing before extraction).
- #2: Cover all 56 findings; only execution-time false positives may be dropped, with justification — backlog items already partition the findings 1:1.
- #3: Promote F-EXT-07 (`bin/hspec` SDK) to its own phase; defer F-EXT-08 (instrumentation) — SDK is game-changing for agent invocation correctness; instrumentation is feature work for a future task.
- #4: SDK = Bash dispatcher `bin/hspec` with seven namespaces (`state`, `commit`, `decision`, `plan`, `research`, `vault`, `tree`), three waves (bootstrap → parallel per-namespace TDD → cutover) — keeps toolchain homogeneous; namespace surface aids discovery.
- #5: B-04/B-05 validated by three mechanical layers — (a) structural lint, (b) trigger-surface diff via fixture + skill-router-tester, (c) E2E smoke against an archived task — qualitative review alone misses regression.
- #6: `docs/hspec/audits/` mirror convention untouched — that meta-decision belongs to a separate task ("when the second audit runs").
- #7: bats-core for SDK tests, TDD-mandatory on Wave 2; shims live through SDK→B-04 then DELETED in B-05 — keeps SDK well-tested, finishes the cutover cleanly.
- #8: Per-phase granularity calibration: B-02 finding-level (~18), B-01 skill-level (~5), SDK wave/namespace (~15), B-03 file+consumer (~12), B-04 doctrine+per-skill (~16), B-05 SKILL.md + lint + trigger-diff + smoke + shim-delete (~9) — atomicity = reversibility, sized to the natural unit per phase.
- #9: B-04 owns frontmatter rewrites; B-05 owns body splits — frontmatter must stabilize before B-05's trigger-diff baseline; avoids merge-conflict-by-design.

**Glossary deltas (CONTEXT.md):** no CONTEXT.md was created for this task (the archived audit's vocabulary was already shared; no terms were ambiguous in grill).

**ADRs created:** no ADRs created (all decisions are recorded in `decisions.json` and ROADMAP.md per the multi-phase template).

**Open-for-planner items deferred:** 6 (see `FINDINGS.md` §"Open for planner")
SDK W2 commit coordination; bats-core provisioning; trigger-diff fixture content; context-budget thresholds; shim deprecation warning format; audit-storage-convention revisit (the last surfaces in DEBRIEFING).

## 3. Planning phase

**Decisions locked:** 0 grill-style records in `decisions.json` phase=planning — per-phase plans were authored by `hspec-create-plan` and converged on iter-1 or iter-2 PASS; no planner-level decisions needed promotion to `decisions.json` (only implementation deviations were recorded there, see §4).

**Plan mode:** multi-phase (6 phases). Per-phase PLAN.md task counts:

| Phase | Slug                                | Tasks | Iteration to PASS |
|-------|-------------------------------------|-------|-------------------|
| 1     | 01-b02-dead-weight-delete           | 20    | iter-1 (PLAN.md alone) |
| 2     | 02-b01-reconcile-stage-chain        | 5     | iter-1            |
| 3     | 03-sdk-hspec-dispatcher             | 15    | iter-1            |
| 4     | 04-b03-extract-shared               | 12    | iter-1            |
| 5     | 05-b04-required-reading-and-triggers| 17    | iter-1            |
| 6     | 06-b05-split-skills-and-delete-shims| 17    | iter-2 (see below)|

Phase 06 required iter-2: iter-1 of `06-b05-split-skills-and-delete-shims` asserted that JIRA-SHAPES consolidation had already shipped in Phase 04 and tried to skip the `hspec-pr-comments-review` split via a "scope calibration" argument. Both were rejected during plan review — F-PD-07 lived inline in three SKILL.md files (zero prior commit touched it), and D2 of this task forbids calibration-based skips on finding-driven splits (parents at 283 and 279 lines had already been split in the same phase, undermining the "297 too small" argument). Iter-2 added T-07 (JIRA-SHAPES promotion) and T-08 (AGENT-PROMPTS + TIERS extraction), then PASSED. Per-phase `plan-reviews/` directories exist for each phase; their content is the audit trail.

**Open-for-planner items resolved vs. still open:** all six were addressed during planning of their owning phase:
- SDK W2 commit coordination → resolved in `03-sdk-hspec-dispatcher/PLAN.md` (`lib/W2-COMMIT-PROTOCOL.md` plus serialize-on-bats-green protocol).
- bats-core provisioning → resolved by T-01 vendoring `tests/.bats/`.
- Trigger-diff fixture content → resolved in Phase 06 T-15 (commit `c9def06`).
- Context-budget thresholds → resolved in Phase 05 T-01 (commit `14210fc`).
- Shim deprecation warning format → resolved by `lib/legacy-shim.sh` (commit `412ca64`).
- Audit-storage-convention revisit → still open; carried forward into DEBRIEFING.md as future-task seed (per D6 and locked Out-of-scope).

## 4. Implementation phase

**Decisions locked:** 8 (see `decisions.json`, phase=implementation, ids #10–#17). All `minor` deviations; none triggered the verifier's halt-the-wave path.

- #10: T-14 (Phase 03) scope expanded to include 3 additional skill folders so global cutover grep returns empty.
- #11: T-04 (Phase 06) SKILL.md at 223 lines vs <220 target — threshold drift, pre-size was 287.
- #12: T-07 (Phase 06) `hspec-new-task` shrank 19 lines vs ≥40 — second "shape block" was procedural, not duplicate JSON.
- #13: T-08 (Phase 06) `hspec-pr-comments-review` SKILL.md at 249 vs <240 — pre-size was 306 not 297.
- #14: T-09 (Phase 06) Hard Rule 1 + two anti-patterns migrated to SENTINELS.md beyond pure relocation — content verbatim, parent kept inbound ref.
- #15: T-10 (Phase 06) `hspec-state-impl.sh` edited outside `files_to_touch` — mechanical complement of schema externalization, authorized by task text.
- #16: T-14 (Phase 06) plan's awk verifier criteria C5/C6/C7 have a range-on-heading bug — content satisfies semantic intent (validated by criterion 8 with correct awk).
- #17: T-17 (Phase 06) `files_to_touch` expanded to ~20 SKILL.md/companion + two `shared/` docs — pure text substitution required for lint rule E4 to pass.

**Waves executed (per phase):**

| Phase | Lane                       | Waves | Notes |
|-------|----------------------------|-------|-------|
| 1     | sequential-on-main         | 1 (20 serial)   | Worktree helper bug — `detect_intra_wave_overlap` / `compute_max_wave_width` abort on canonical JSON. Downgrade kept for Phases 02–04 and 06 by the same rationale. |
| 2     | sequential-on-main         | 2 (4 + 1)       | T-05 verifier minor on first pass; fix amended into same atomic commit (no `decisions.json` entry). |
| 3     | sequential-on-main         | 8 (15 serial)   | T-01..T-03 committed by prior orchestrator without `commit-task.sh` (deviation recorded in IMPLEMENTATION.md, not in decisions.json). T-12 inverted dependency (Strategy B: legacy bodies → `*-impl.sh`, scripts become shims). |
| 4     | sequential-on-main         | 2 (5 + 7)       | All 12 tasks DONE; no `decisions.json` entries. T-05/T-09/T-11 verifier ambiguities resolved structurally. |
| 5     | worktree-parallel          | 2 (4 + 13)      | 15/17 merged inline; T-13 + T-17 hit rebase conflicts (preserved worktrees), resolved in follow-up session (`f88d4e5`, `47c8f83`, `64389de`). |
| 6     | sequential-on-main         | 5 waves         | All 17/17 inline; seven `minor` decisions (#11–#17); D5 validation triad green at close. |

**Verifier findings:** see `decisions.json` ids #10–#17 above. Every deviation was `minor` and intent-preserving; the verifier never paused for user input on a `major` deviation.

**Commits:** 50 task/close commits in the audited range plus ~45 worktree-merge commits in Phase 05; full enumeration via `git log --oneline 7083047^..fcc56db` (output preserved in transcript, not duplicated here). Phase-by-phase commit anchors are in IMPLEMENTATION.md §Status.

## 5. Causal trace

The trace below indexes Phase → Task → planning anchor → grill decision id → backlog finding id → intent. Phases group by backlog item; tasks group by code surface.

### Phase 01 — B-02 dead-weight delete (`7083047..6583821`, 20 tasks)

- `plugins/engineering/skills/hspec-audit/SKILL.md` (TODO removal) → P01 T-01 → D8 (finding-level granularity) → D2 (full coverage) → F-DW-01 → intent "delete dead weight before SDK absorbs it".
- `hspec-implement-plan/SKILL.md` (bootstrap caveat + reversal-of-D6 callouts) → P01 T-02, T-03 (commits `771846c`, `db46f4d`) → D8 → F-DW-02, F-DW-03 → same intent.
- `hspec-new-task/SKILL.md` (state-oracle defensive note) → P01 T-04 (`50b7e00`) → F-DW-04.
- `hspec-nuke/SKILL.md` → recovery extracted to companion → P01 T-05 (`b8d7c97`) → F-DW-05.
- `hspec-open-ticket/SKILL.md` → failure semantics extracted → P01 T-06 (`5b4e377`) → F-DW-06.
- `hspec-pr-comments-review/SKILL.md` (trigger-phrase bait) → P01 T-07 (`eeba5f5`) → F-DW-07.
- `hspec-ship/SKILL.md` (restated jira-non-blocking) → P01 T-08 (`8c3afca`) → F-DW-08.
- `hspec-ui-research/SKILL.md` (manual-invocation tolerance) → P01 T-09 (`12fd284`) → F-DW-09.
- `hspec-update-ticket/SKILL.md` (state-write failure → companion) → P01 T-10 (`2ad82f2`) → F-DW-10.
- `web-research/SKILL.md` (no-cascade gloss) → P01 T-11 (`6dd3397`) → F-DW-11.
- `hspec-state.sh` (legacy worktree stage enum purge) → P01 T-12 (`d10b552`) → F-DW-12 + F-XS-08 dead-stage absorption (PHASE-NOTES §F-XS-08).
- `hspec-ui-research` `--background` flag → P01 T-15 (`dc5a64f`) → F-DW-15.
- `grill_vault.py` (`_emit_stub`, `vault_adr_path`) → P01 T-14 (`111ee58`) → F-DW-14.
- `research-dispatch.sh` (T-07 investigation comment) → P01 T-18 (`b75e571`) → F-DW-18.

**Chain breaks (Phase 01) — false positives recorded in `FALSE-POSITIVES.md`:**
- **Decision unimplemented** — F-DW-13 (`pr-review` stage) → live consumer in `hspec-pr-comments-review` SKILL.md:167/242 → no code change; FALSE-POSITIVES.md `0424c2c`.
- **Decision unimplemented** — F-DW-16 (`--strict` flag) → exercised by `test_research_dispatch.sh:215` and smoke harness → no code change; `6f2eb62`.
- **Decision unimplemented** — F-DW-17 (`--validate-only` flag) → live in `plan-builder.md:118-156`, `hspec-create-plan/SKILL.md:165`, and dedicated test → no code change; `0424c2c`.

### Phase 02 — B-01 reconcile stage chain (`71b5b83..02646bf`, 5 tasks)

- `hspec-nuke` commit routing through `commit-task.sh --stage=nuke` → P02 T-01 (`71b5b83`) → D8 → F-XS-03 (partial) → intent "stage routing fixed before shared protocol extraction".
- `hspec-open-ticket` rename routing → P02 T-02 (`a637867`) → F-XS-03 (partial).
- `hspec-update-ticket` reference path fix → P02 T-03 (`f408ff9`) → F-XS-02.
- `hspec-implement-plan/SKILL.md` worktree-chain narrative ↔ `hspec-state.sh:32-39` enum → P02 T-04 (`f2df5d0`) → F-XS-01.
- `hspec-state.sh` ui/research schema parity + `hspec-create-plan/SKILL.md` schema citations + `add-decision.sh` shared `find_hspec_root` + `grill_vault.py` env-var docstring + `hspec-grill/SKILL.md` ADR-section citation → P02 T-05 (`7f43146`) → F-XS-04, F-XS-05, F-XS-06.

**Chain breaks (Phase 02):**
- **Decision unimplemented** — F-XS-07 (Conventional-Commits per-stage whitelist) additive aspect deferred until Phase 06 T-12 (`aef0386`); Phase 02 only absorbed the dead-stage intersection. Closed downstream.
- **Decision unimplemented** — F-XS-08 (`post_transition_commit_required` column) additive aspect deferred until Phase 06 T-13 (`c4a81cb`). Closed downstream.

### Phase 03 — SDK `bin/hspec` dispatcher (`412ca64..3cf64f0`, 15 tasks)

- `tests/.bats/` (bats-core v1.11.0 vendor + helpers) → P03 T-01 (`21fae83`) → D7 (bats-core) → D4 (Bash dispatcher) → F-EXT-07 → intent "consolidate shell surface to reduce agent-invocation errors".
- `bin/hspec` dispatcher + 7 namespace stubs → P03 T-02 (`ca7123a`) → D4 → F-EXT-07.
- `lib/dispatch.sh` (4 helpers) + `tests/test_helper.bash` → P03 T-03 (`f12d5de`) → D4.
- `lib/legacy-shim.sh` + `lib/W2-COMMIT-PROTOCOL.md` → P03 T-04 (`412ca64`) → D7 (shim lifetime).
- `lib/cmd-state.sh` + `tests/cmd-state.bats` → P03 T-05 (`8ff5da6`) → D4 → namespace `state`.
- `lib/cmd-commit.sh` + bats → P03 T-06 (`06778a8`) → namespace `commit`.
- `lib/cmd-decision.sh` + bats → P03 T-07 (`701bb75`) → namespace `decision`.
- `lib/cmd-plan.sh` + bats → P03 T-08 (`5dbc0fb`) → namespace `plan`.
- `lib/cmd-research.sh` + bats → P03 T-09 (`21c74b7`) → namespace `research`.
- `lib/cmd-vault.sh` + bats → P03 T-10 (`bf7c88e`) → namespace `vault`.
- `lib/cmd-tree.sh` + bats → P03 T-11 (`0708c71`) → namespace `tree`.
- `scripts/*.sh` → deprecation shims; legacy bodies → `*-impl.sh` → P03 T-12 (`0752ad0`) → D7 → Wave-3 cutover.
- 2 skills (hspec-create-plan, hspec-grill) cutover → P03 T-13 (`a3dd3a3`).
- 11 skills cutover (decision #10 expansion) → P03 T-14 (`09b4d98`).
- Smoke walkthrough `SMOKE-REPORT-phase-03.md` → P03 T-15 (`3cf64f0`).

*No chain breaks for Phase 03 beyond the recorded T-12 Strategy-B inversion and the T-01..T-03 prefix divergence (both in IMPLEMENTATION.md §Phase 03 Deviations).*

### Phase 04 — B-03 extract `shared/` (`979654f..4d32a62`, 12 tasks)

- `shared/COMMIT-PROTOCOL.md` → P04 T-01 (`979654f`) → D1 ordering → F-DUP-01/07/09 → intent "single source of truth for cross-skill protocol".
- `shared/COMMIT-FORBIDDEN.md` → T-02 (`f8a22db`) → F-DUP-02.
- `shared/LANGUAGE-POLICY.md` → T-03 (`23f7b06`) → F-DUP-03.
- `shared/PRECONDITIONS.md` → T-04 (`187f6d4`) → F-DUP-04/05/10.
- `shared/lib/research-schema.json` → T-05 (`f2e6e89`) → F-DUP-06.
- Six SKILL.md migrations (grill, create-plan, audit, implement-plan, update-ticket+new-task, research-cluster) → T-06..T-11 (`2f7ddfb`, `943ac9a`, `49bc5b2`, `6de785b`, `a57f792`, `4686de8`) → each consumes its respective shared/ payload.
- Working-tree-clean gate pointer across 4 skills → T-12 (`4d32a62`) → F-DUP-04/05 reinforcement.

*No chain breaks for Phase 04. All ten F-DUP-* findings closed; verification ambiguities (T-05, T-09, T-11) resolved structurally.*

### Phase 05 — B-04 `<required_reading>` + doctrine + trigger-surface (`1f1dd11..64389de`, 17 tasks)

- `shared/CONTEXT-BUDGET.md` → P05 T-01 (`14210fc`) → D5 (trigger validation) → F-EXT-01..04 → intent "doctrine the agent reads before acting".
- `shared/GATES.md` → T-02 (`d032c0a`) → F-EXT-05.
- `shared/REQUIRED-READING.md` → T-03 (`1f1dd11`) → F-EXT-06.
- `shared/TRIGGER-SURFACE.md` → T-04 (`ee6d9b0`) → F-EXT-01 (format spec).
- 13 SKILL.md frontmatter rewrites (description = WHAT+WHEN+positive+negative) → T-05..T-17 (commits `8a94062`, `a7b90e8`, `c3c3989`, `2f49dac`, `7bf3e5f`, `8dcbae7`, `4ceb03a`, `1951b68`, `1d8eb05`, `80740a6`, `6b6d181`+`8cdab19`, plus `f88d4e5` for T-13 and `47c8f83`+`64389de` for T-17) → D9 (B-04 owns frontmatter) → F-EXT-01..06 across skills.

**Chain breaks (Phase 05):**
- **Plan task without code (resolved)** — T-13 (`hspec-pr-comments-review`) and T-17 (`web-research`) hit rebase conflicts in the worktree lane; both resolved in follow-up before Phase 06 dispatch, no code lost. Recorded in IMPLEMENTATION.md §Phase 05.

### Phase 06 — B-05 split + validation triad + shim delete (`3cea61a..fcc56db`, 17 tasks)

- `hspec-implement-plan/SKILL.md` body split → companions `WORKTREE-LANE.md`, `LEGACY-LANE.md`, `EXECUTOR-PROMPT.md` → P06 T-01 (`3cea61a`) → D8 (skill-level), D9 (body only) → F-PD-01 → intent "progressive disclosure on oversized skills".
- `hspec-create-plan/SKILL.md` → `GATEKEEPER.md` → T-02 (`549b4a6`) → F-PD-02.
- `hspec-grill/SKILL.md` → `SYNTHESIS-CHECK.md` + `shared/UI-HEURISTICS.md` promotion → T-03 (`217f943`) → F-PD-03.
- `hspec-update-ticket/SKILL.md` → `TRANSITION-PROTOCOL.md` → T-04 (`a807fbc`) → F-PD-04 → decision #11 minor.
- `hspec-audit/SKILL.md` → `ARCHIVE-COMMIT.md` → T-05 (`8e24251`) → F-PD-05.
- `hspec-ui-research/VISUAL-COMPANION.md` → per-step index → T-06 (`fae348e`) → F-PD-06.
- `hspec-new-task/SKILL.md` + `shared/JIRA-SHAPES.md` → T-07 (`295a7dd`) → F-PD-07 → decision #12 (19 lines vs ≥40, iter-2 finding).
- `hspec-pr-comments-review/SKILL.md` → `AGENT-PROMPTS.md` + `TIERS.md` → T-08 (`2be6e59`) → F-PD-08 → decision #13 (iter-2 added after rejecting calibration skip).
- `hspec-ship/SKILL.md` → `SENTINELS.md` → T-09 (`406b36f`) → F-PD-09 → decision #14.
- `hspec-state.sh` help chunk + externalized schemas → T-10 (`4dbd376`) → F-PD-10 → decision #15.
- `cmd-research.sh` config externalized → T-11 (`826e395`) → F-PD-11.
- `shared/COMMIT-TYPES.md` + cmd-commit enforcement → T-12 (`aef0386`) → F-XS-07 additive (closing the chain broken in Phase 02).
- `shared/POST-TRANSITION-COMMITS.md` + cmd-state observability warning → T-13 (`c4a81cb`) → F-XS-08 additive (closing the chain broken in Phase 02).
- `plugins/engineering/tests/lint-skills.sh` + PHASE-NOTES.md → T-14 (`c7167ba`) → D5 layer (a) → decision #16 (awk-range bug).
- `tests/trigger-surface.fixture.yaml` + `agents/skill-router-tester.md` + bats wrapper → T-15 (`c9def06`) → D5 layer (b).
- `tests/smoke-e2e.sh` against archived task → T-16 (`b809357`) → D5 layer (c).
- Delete 9 deprecation shims + `lib/legacy-shim.sh` + 2 legacy test harnesses; migrate all live callers → T-17 (`fcc56db`) → D7 → final cutover → decision #17 (~20-file expansion).

**Chain breaks (Phase 06):**
- **Code without decision (acknowledged residue)** — `plugins/engineering/scripts/tests/test_*.sh` and `scripts/test_commit_task_in_worktree.sh` still reference deleted shim basenames. NOT invoked by bats or `smoke-e2e.sh`; D7 cutover intact. Captured in PHASE-NOTES.md §"Preserved historical references" as follow-up sweep, not a blocker.

### Cross-phase chain breaks (rolled up)

**Chain breaks identified:** 5

- **Decision unimplemented** — F-DW-13, F-DW-16, F-DW-17 (Phase 01): originating audit was wrong; consumers exist. Recorded in `phases/01-b02-dead-weight-delete/FALSE-POSITIVES.md`. No code change is the correct outcome; finding-retro recommended.
- **Intent unfulfilled (by design)** — F-EXT-08 (instrumentation hooks): TASK.md open question routed to D3 → deferred to a future task. No code, by decision. Worth flagging in DEBRIEFING so the deferral is not lost.
- **Code without decision (acknowledged residue)** — legacy `scripts/tests/test_*.sh` harnesses reference deleted shim basenames post-T-17. Outside lint scope, not invoked; follow-up sweep tracked in Phase 06 PHASE-NOTES.

## 6. Debrief summary

The delivered scope matches the original intent precisely: all 56 audit findings were either resolved by a code change (53) or recorded as a false positive with evidence (3 — F-DW-13/16/17). The promoted SDK phase (F-EXT-07) shipped as a Bash dispatcher `bin/hspec` with seven namespaces, bats-core test coverage, and a clean three-wave cutover that culminated in deleting all nine legacy script shims plus `lib/legacy-shim.sh` in Phase 06 T-17. The three-layer validation contract (D5) closed green: structural lint exits 0 with one non-fatal warning, trigger-surface diff is green in static mode, and `smoke-e2e.sh` passes 13/13 against the archived audit task without mutating the archive. The bats suite ends at 83/83.

The two surprises worth recording for future tasks: (1) the worktree-parallel lane is genuinely fragile when the canonical JSON is array-shaped — the `detect_intra_wave_overlap` / `compute_max_wave_width` bug forced sequential-on-main for five of six phases and produced two real rebase deadlocks in Phase 05 that needed a follow-up session to resolve; this is its own follow-up task. (2) Iter-1 plans repeatedly over-trusted prior-phase claims — Phase 06 iter-1 asserted JIRA-SHAPES had landed in Phase 04 (it had not) and tried to skip the `hspec-pr-comments-review` split on calibration grounds that contradicted D2; iter-2 caught both. The plan-review loop is doing its job, but the heuristic "if a prior phase already touched this area, the artifact is probably done" is a known source of false confidence and should be checked mechanically (grep / file existence) before being asserted in plan text.

The audit-storage-convention revisit (the one fully unresolved open-for-planner item from FINDINGS) carries forward to DEBRIEFING and to whichever task runs the next audit, as locked by D6. Beyond that, the chain breaks are clean: three false-positive findings, one deferred-by-decision feature (F-EXT-08), and one residue sweep in legacy test harnesses outside lint scope. Nothing requires a corrective task before this PR merges.
