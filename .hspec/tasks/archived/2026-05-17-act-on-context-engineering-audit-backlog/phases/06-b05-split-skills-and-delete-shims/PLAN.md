---
plan_id: 2026-05-17-act-on-context-engineering-audit-backlog/phase-06
task_slug: 2026-05-17-act-on-context-engineering-audit-backlog
mode: multi-phase
phase: 06-b05-split-skills-and-delete-shims
generated: 2026-05-17
iteration: 2
---

# PLAN: Phase 06 — B-05 split oversized SKILL.md, three-layer validation, delete SDK shims

## Phase summary

Final phase of the six-phase backlog. The five oversized `SKILL.md` files plus the inverted `hspec-ui-research/VISUAL-COMPANION.md` are split into parent + companions per the `*-FORMAT.md`/`*-PROTOCOL.md` convention. Additionally, this iteration adds two splits the iter-1 plan silently dropped: F-PD-07 (extract Jira-shapes appendix from `hspec-new-task/SKILL.md` into `shared/JIRA-SHAPES.md`, since prior phases never actually wrote that shared file) and F-PD-08 (split `hspec-pr-comments-review/SKILL.md` into parent + `AGENT-PROMPTS.md` + `TIERS.md`, since that file's 297-line body is larger than two of the five files we already split, so the prior scope-calibration excuse was unprincipled). The `hspec-state.sh` 83-line front-matter is chunked into per-subcommand `--help` payloads (now routed through `bin/hspec state --help` thanks to Phase 03); `research-dispatch.sh` model IDs are externalized into `lib/research-config.sh`. The additive halves of `F-XS-07` (Conventional-Commit type whitelist per stage) and `F-XS-08` (`post_transition_commit_required` column) are landed as register files. The phase closes with three mechanical validation layers (D5) and the SDK deprecation-shim deletion (D7 final cutover).

### Coverage map (F-PD-01..12 + F-XS-07/08 additive)

- F-PD-01 — T-01 (split `hspec-implement-plan/SKILL.md`).
- F-PD-02 — T-02 (split `hspec-create-plan/SKILL.md`).
- F-PD-03 — T-03 (split `hspec-grill/SKILL.md`).
- F-PD-04 — observational anchor; no separate task. The split tasks reuse the existing `*-FORMAT.md` / `*-PROTOCOL.md` convention as their template; the phase notes record the choice explicitly.
- F-PD-05 — T-04 (split `hspec-update-ticket/SKILL.md`).
- F-PD-06 — T-05 (split `hspec-audit/SKILL.md`).
- F-PD-07 — T-07 (NEW this iter — extract Jira-shapes appendix from `hspec-new-task/SKILL.md` into `plugins/engineering/shared/JIRA-SHAPES.md` and wire `hspec-new-task` + `hspec-open-ticket` + `hspec-update-ticket` consumers). Iter-1 falsely claimed Phase 04 had done this; verified by grep that no prior phase PLAN.md mentions JIRA-SHAPES.md, so the work is landed here.
- F-PD-08 — T-08 (NEW this iter — split `hspec-pr-comments-review/SKILL.md` (297 lines) into parent + `AGENT-PROMPTS.md` (Agent A/B prompt skeletons originally :70-103) + `TIERS.md` (verdict-tier table originally :120-131)). Iter-1 deferred this with a scope-calibration excuse, which D2 does not permit; landed here as a dedicated split.
- F-PD-09 — T-06 (split `hspec-ui-research/VISUAL-COMPANION.md` into per-step companions).
- F-PD-10 — T-09 (absorb inline sentinel prose from `hspec-ship/SKILL.md` into the existing under-used `SENTINELS.md`).
- F-PD-11 — T-10 (chunk `hspec-state.sh` 83-line header into per-subcommand `--help`; coordinate with `bin/hspec state` from Phase 03).
- F-PD-12 — T-11 (externalize `research-dispatch.sh` model IDs into `lib/research-config.sh`).
- F-XS-07 additive — T-12 (register Conventional-Commit type whitelist consumed by all commit-emitting skills).
- F-XS-08 additive — T-13 (register `post_transition_commit_required` per stage).
- D5 layer a (lint structural) — T-14.
- D5 layer b (trigger-surface diff regressive) — T-15.
- D5 layer c (E2E smoke) — T-16.
- D7 final cutover — T-17 (delete the nine SDK deprecation shims).

### Judgement calls (one-line each)

- **F-PD-04 handling.** Observational only — referenced in the split tasks' `<notes>` and in T-14 lint as the "companion naming convention is `*-FORMAT.md` or `*-PROTOCOL.md`" check.
- **F-PD-07 placement.** Dedicated split task T-07. The Jira-shape blocks live at `hspec-new-task/SKILL.md:46-83` and `:139-164`; promoting to `plugins/engineering/shared/JIRA-SHAPES.md` is justified by ≥2 consumers (`hspec-new-task`, `hspec-open-ticket`, `hspec-update-ticket` all reference Jira issue shapes). No frontmatter rewrites — only body extraction + reference wiring.
- **F-PD-08 placement.** Dedicated split task T-08. Two companions: `AGENT-PROMPTS.md` (Agent A and Agent B prompt skeletons originally :70-103) and `TIERS.md` (verdict-tier table originally :120-131). Companion shape matches T-01's `EXECUTOR-PROMPT.md` (prompt-shaped companion is precedented) and `shared/VERDICT-FORMAT.md` (table-shaped companion is precedented).
- **F-PD-10 handling.** Standalone task T-09, not folded into `hspec-ship` body (the SENTINELS companion already exists; this is relocation, not creation).
- **F-XS-07 / F-XS-08 placement.** Dedicated register tasks (option a from the phase prompt) — `plugins/engineering/shared/COMMIT-TYPES.md` (F-XS-07) and `plugins/engineering/shared/POST-TRANSITION-COMMITS.md` (F-XS-08). Wire into SDK assertions via `bin/hspec commit` validator extensions in the same task. Rationale: keeps register file revertable independently of skill body splits.
- **Shim deletion vs smoke sequencing.** T-17 depends on T-16 (smoke green) and on every split / register task. The shims live until E2E smoke proves the SDK-only happy path is intact; deleting earlier would surrender the only fallback while the validation is still in flight.
- **Trigger-diff fixture path.** `plugins/engineering/tests/trigger-surface.fixtures.yml`. Sibling to `plugins/engineering/tests/cmd-*.bats` (the SDK's existing test home from Phase 03 T-01).
- **E2E smoke target task.** The archived audit task itself: `.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/`. Real artefacts (TASK.md, FINDINGS.md, decisions.json, PLAN.md, AUDIT-REPORT.md, DEBRIEFING.md), all stages already populated, no PII; perfect smoke harness for every affected skill.

### Wave layout

- **Wave 1 (parallel, no inter-dependencies):** T-01..T-11. Eight body splits (T-01..T-08, including the two new ones for F-PD-07 and F-PD-08) + ship sentinels relocation (T-09) + state header chunk (T-10) + research config externalization (T-11). Each touches a disjoint file set; the two new splits (T-07, T-08) follow the same Wave-1 shape with empty `depends_on`.
- **Wave 2 (depends on Wave 1):** T-12, T-13. The two register files (F-XS-07/08 additive). Sequential after Wave 1 because the SKILL.md bodies were just split; the registers point at the now-canonical parents.
- **Wave 3 (validation triad, depends on Waves 1 + 2):** T-14 (lint), T-15 (trigger-diff), T-16 (smoke). Sequential by intent — lint cheapest, smoke most expensive — but all gate T-17.
- **Wave 4 (final cutover, depends on T-16 explicitly):** T-17 (delete the nine SDK shims).

Total: 17 tasks (was 15 in iter-1; +2 from F-PD-07 and F-PD-08 landings). The phase prompt suggested ~9 ± 5; D8 says ~9; the audit's F-PD list plus the two additive F-XS items plus the three validation layers plus the shim-deletion naturally expand to 17. Each task remains atomic and revertable.

## Tasks

<task id="T-01">
  <name>Split hspec-implement-plan/SKILL.md into parent + WORKTREE-LANE / LEGACY-LANE / EXECUTOR-PROMPT companions (F-PD-01)</name>
  <description><![CDATA[
Per audit F-PD-01: extract the three large sub-procedures embedded in `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (current 576 lines, after Phases 01/04/05 touches) into co-located companions, leaving one-paragraph pointers in the parent.

Concretely:
1. Move Step 2 worktree-dispatch sub-procedure (the ~280-line span originally at SKILL.md:131-411) into `plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`. Replace with a one-paragraph pointer.
2. Move the legacy/no-worktree branch interleaved within Step 2 into `plugins/engineering/skills/hspec-implement-plan/LEGACY-LANE.md`. Replace with a one-paragraph pointer.
3. Move the executor subagent prompt skeleton (originally :413-478) into `plugins/engineering/skills/hspec-implement-plan/EXECUTOR-PROMPT.md`. Reference from SKILL.md as the lazy-load prompt source.

Convention (per F-PD-04 anchor): companions live next to the parent SKILL.md, named `<NAME>-PROTOCOL.md` for protocols and `<NAME>-FORMAT.md` for formats. The three companions here are protocol-shaped — `WORKTREE-LANE.md`, `LEGACY-LANE.md`, `EXECUTOR-PROMPT.md` are the audit's mandated names, kept verbatim.

Hard rules:
- Do NOT touch the frontmatter `description:` (B-04 already finalized it in Phase 05).
- Do NOT change semantics during the move. Pure extraction.
- Every companion must be inbound-referenced from the parent (no orphans — T-14 lint catches this).
- Use the SDK invocation surface (`hspec <ns> <cmd>`); do not reintroduce legacy script paths.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md
    - plugins/engineering/skills/hspec-implement-plan/LEGACY-LANE.md
    - plugins/engineering/skills/hspec-implement-plan/EXECUTOR-PROMPT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Three new companion files exist and are non-empty: `for f in plugins/engineering/skills/hspec-implement-plan/{WORKTREE-LANE,LEGACY-LANE,EXECUTOR-PROMPT}.md; do test -s "$f" || { echo "MISSING/EMPTY: $f"; exit 1; }; done`.]]>
    - <![CDATA[Parent SKILL.md shrinks substantially: `wc -l < plugins/engineering/skills/hspec-implement-plan/SKILL.md` is less than 350 (down from 576).]]>
    - <![CDATA[Each companion is inbound-referenced from parent: `grep -q 'WORKTREE-LANE.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md && grep -q 'LEGACY-LANE.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md && grep -q 'EXECUTOR-PROMPT.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.]]>
    - <![CDATA[Frontmatter description unchanged from end-of-Phase-05: `git diff HEAD~ -- plugins/engineering/skills/hspec-implement-plan/SKILL.md | grep -E '^[+-]description:' | wc -l` equals 0.]]>
    - <![CDATA[Zero legacy script paths reintroduced: `grep -RE 'plugins/engineering/scripts/(hspec-state|commit-task|extract-plan|compute-waves|add-decision|research-dispatch|assert-clean-tree|check-gates|validate-verdict)\.sh' plugins/engineering/skills/hspec-implement-plan/` is empty.]]>
  </verification_criteria>
  <notes><![CDATA[Pure split, no semantic change. Companion names come straight from F-PD-01 in the audit; do not invent new names. Coordinate with T-14 lint — the lint task will catch any orphan companion or broken inbound reference.]]></notes>
</task>

<task id="T-02">
  <name>Split hspec-create-plan/SKILL.md into parent + GATEKEEPER companion (F-PD-02)</name>
  <description><![CDATA[
Per audit F-PD-02: extract the Gatekeeper Step 1.5 sub-procedure (originally `plugins/engineering/skills/hspec-create-plan/SKILL.md:96-151`) into `plugins/engineering/skills/hspec-create-plan/GATEKEEPER.md`. Replace with a one-paragraph pointer.

The forbidden-subject/body inline catalog at the original :348-358 is already addressed: Phase 04 created `shared/COMMIT-FORBIDDEN.md` and migrated hspec-create-plan to reference it (Phase 04 T-07). Verify the inline catalog is gone and the reference is intact — if it is, this task is body-split only.

Companion convention: protocol-shaped, named `GATEKEEPER.md` per the audit.

Hard rules:
- Do NOT touch frontmatter description (Phase 05 froze it).
- Do NOT touch `PLAN-FORMAT.md` (already maintained as a co-located companion).
- Pure extraction; no semantic change.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/GATEKEEPER.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[GATEKEEPER.md exists and is non-empty: `test -s plugins/engineering/skills/hspec-create-plan/GATEKEEPER.md`.]]>
    - <![CDATA[Parent SKILL.md shrinks: `wc -l < plugins/engineering/skills/hspec-create-plan/SKILL.md` is less than 320 (down from 415).]]>
    - <![CDATA[Inbound reference present: `grep -q 'GATEKEEPER.md' plugins/engineering/skills/hspec-create-plan/SKILL.md`.]]>
    - <![CDATA[Forbidden catalog already extracted (Phase 04): `grep -q 'shared/COMMIT-FORBIDDEN.md' plugins/engineering/skills/hspec-create-plan/SKILL.md && ! grep -qE '^- (Não|Never).{0,40}\[hspec/' plugins/engineering/skills/hspec-create-plan/SKILL.md`.]]>
    - <![CDATA[Frontmatter description unchanged: `git diff HEAD~ -- plugins/engineering/skills/hspec-create-plan/SKILL.md | grep -E '^[+-]description:' | wc -l` equals 0.]]>
  </verification_criteria>
  <notes><![CDATA[F-PD-02 also recommended moving the forbidden-subject catalog to `shared/COMMIT-FORBIDDEN.md` — that work landed in Phase 04. This task is body-split only.]]></notes>
</task>

<task id="T-03">
  <name>Split hspec-grill/SKILL.md into parent + SYNTHESIS-CHECK companion + shared/UI-HEURISTICS.md (F-PD-03)</name>
  <description><![CDATA[
Per audit F-PD-03: extract the synthesis-check sub-procedure (originally `plugins/engineering/skills/hspec-grill/SKILL.md:227-274`) into `plugins/engineering/skills/hspec-grill/SYNTHESIS-CHECK.md`. The UI anchor-term regex (originally :235) is promoted into the shared library at `plugins/engineering/shared/UI-HEURISTICS.md` so `hspec-ui-research` can reference the same definition.

Two artefacts created in this task:
1. `plugins/engineering/skills/hspec-grill/SYNTHESIS-CHECK.md` — local protocol companion.
2. `plugins/engineering/shared/UI-HEURISTICS.md` — promoted because two skills consume it (precedent: `shared/VERDICT-FORMAT.md` per F-PD-04 anchor).

Update inbound references in `hspec-grill/SKILL.md` (link both new files) and add a one-line pointer in `hspec-ui-research/SKILL.md` to consume `shared/UI-HEURISTICS.md`.

Hard rules:
- Frontmatter descriptions stay frozen.
- Promotion to `shared/` justified by ≥2 consumers (grill + ui-research) — D6/D7 do not change this; F-XS-04 already harmonized the two research skills' contracts in Phase 02.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
    - plugins/engineering/skills/hspec-grill/SYNTHESIS-CHECK.md
    - plugins/engineering/shared/UI-HEURISTICS.md
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Both new files exist and are non-empty: `test -s plugins/engineering/skills/hspec-grill/SYNTHESIS-CHECK.md && test -s plugins/engineering/shared/UI-HEURISTICS.md`.]]>
    - <![CDATA[Parent SKILL.md shrinks: `wc -l < plugins/engineering/skills/hspec-grill/SKILL.md` is less than 280 (down from 340).]]>
    - <![CDATA[Both inbound references present in hspec-grill: `grep -q 'SYNTHESIS-CHECK.md' plugins/engineering/skills/hspec-grill/SKILL.md && grep -q 'shared/UI-HEURISTICS.md' plugins/engineering/skills/hspec-grill/SKILL.md`.]]>
    - <![CDATA[hspec-ui-research consumes shared/UI-HEURISTICS.md: `grep -q 'shared/UI-HEURISTICS.md' plugins/engineering/skills/hspec-ui-research/SKILL.md`.]]>
    - <![CDATA[Frontmatter descriptions unchanged for both touched skills: `git diff HEAD~ -- plugins/engineering/skills/hspec-grill/SKILL.md plugins/engineering/skills/hspec-ui-research/SKILL.md | grep -E '^[+-]description:' | wc -l` equals 0.]]>
  </verification_criteria>
  <notes><![CDATA[Cross-skill promotion to `shared/` justified by ≥2 consumers (grill + ui-research) per F-PD-04 anchor.]]></notes>
</task>

<task id="T-04">
  <name>Split hspec-update-ticket/SKILL.md into parent + TRANSITION-PROTOCOL companion (F-PD-05)</name>
  <description><![CDATA[
Per audit F-PD-05: extract Step 4 (transition resolution with cache + LLM inference + ambiguity AskUserQuestion, originally :117-179) from `plugins/engineering/skills/hspec-update-ticket/SKILL.md` into `plugins/engineering/skills/hspec-update-ticket/TRANSITION-PROTOCOL.md`. Replace with a one-paragraph pointer.

Step 6 (terminal-commit recipe, originally :200-252) was the sixth copy of the same pattern; Phase 04 replaced it with a reference to `shared/COMMIT-PROTOCOL.md`. Verify that reference is still intact and no inline recipe remains.

Hard rules:
- Frontmatter description stays frozen.
- F-XS-02 (broken `lib/commit-task.sh` path) was fixed in Phase 02; verify the path drift has not regressed.
- Pure extraction; no semantic change.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
    - plugins/engineering/skills/hspec-update-ticket/TRANSITION-PROTOCOL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[TRANSITION-PROTOCOL.md exists and is non-empty: `test -s plugins/engineering/skills/hspec-update-ticket/TRANSITION-PROTOCOL.md`.]]>
    - <![CDATA[Parent SKILL.md shrinks: `wc -l < plugins/engineering/skills/hspec-update-ticket/SKILL.md` is less than 220 (down from 283).]]>
    - <![CDATA[Inbound reference present: `grep -q 'TRANSITION-PROTOCOL.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md`.]]>
    - <![CDATA[Phase-02 path-drift fix preserved: `! grep -q 'plugins/engineering/scripts/lib/' plugins/engineering/skills/hspec-update-ticket/SKILL.md`.]]>
    - <![CDATA[Phase-04 commit-protocol reference preserved: `grep -q 'shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md`.]]>
  </verification_criteria>
  <notes><![CDATA[F-PD-08 is now landed in a dedicated task (T-08) this iteration — no longer deferred.]]></notes>
</task>

<task id="T-05">
  <name>Split hspec-audit/SKILL.md into parent + ARCHIVE-COMMIT companion (F-PD-06)</name>
  <description><![CDATA[
Per audit F-PD-06: extract Step 5 archive-commit B.1–B.6 sub-procedure (originally :172-223) from `plugins/engineering/skills/hspec-audit/SKILL.md` into `plugins/engineering/skills/hspec-audit/ARCHIVE-COMMIT.md`. Replace with a one-paragraph pointer.

The forbidden-list at the original :118-124 was already replaced with a `shared/COMMIT-FORBIDDEN.md` reference in Phase 04 (T-08). Verify the reference is intact and no inline catalog remains.

Hard rules:
- Frontmatter description stays frozen.
- Pure extraction; no semantic change.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
    - plugins/engineering/skills/hspec-audit/ARCHIVE-COMMIT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[ARCHIVE-COMMIT.md exists and is non-empty: `test -s plugins/engineering/skills/hspec-audit/ARCHIVE-COMMIT.md`.]]>
    - <![CDATA[Parent SKILL.md shrinks: `wc -l < plugins/engineering/skills/hspec-audit/SKILL.md` is less than 230 (down from 279).]]>
    - <![CDATA[Inbound reference present: `grep -q 'ARCHIVE-COMMIT.md' plugins/engineering/skills/hspec-audit/SKILL.md`.]]>
    - <![CDATA[Phase-04 forbidden-list reference preserved: `grep -q 'shared/COMMIT-FORBIDDEN.md' plugins/engineering/skills/hspec-audit/SKILL.md`.]]>
    - <![CDATA[B.1–B.6 numbered sub-steps live in the companion, not the parent: `grep -qE 'B\.[1-6]' plugins/engineering/skills/hspec-audit/ARCHIVE-COMMIT.md && ! grep -qE '^### B\.[1-6]' plugins/engineering/skills/hspec-audit/SKILL.md`.]]>
  </verification_criteria>
  <notes><![CDATA[The section is already numbered B.1–B.6 in the source — near-zero translation cost.]]></notes>
</task>

<task id="T-06">
  <name>Split hspec-ui-research/VISUAL-COMPANION.md into per-step sub-companions with index (F-PD-09)</name>
  <description><![CDATA[
Per audit F-PD-09: the existing companion `plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` is 287 lines — larger than its parent SKILL.md (111 lines). Split it along the brainstorming-steps boundary into `VISUAL-COMPANION-STEP-2.md`, `VISUAL-COMPANION-STEP-3.md`, `VISUAL-COMPANION-STEP-4.md`. Convert the original `VISUAL-COMPANION.md` into a ~15-line index file that links each step, so lazy-loading targets just the relevant step.

The parent `hspec-ui-research/SKILL.md` should keep its existing pointer to `VISUAL-COMPANION.md` (the index) and additionally reference the three per-step files if any are linked directly from the SKILL prose.

Hard rules:
- Index file MUST be substantially smaller than the original (< 50 lines).
- Frontmatter description stays frozen.
- Pure split + index; no semantic change.
- Coordinate with T-03 — `hspec-ui-research/SKILL.md` is also edited in T-03 to add the `shared/UI-HEURISTICS.md` reference. Sequence with care or merge edits manually if T-03 is committed first.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md
    - plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION-STEP-2.md
    - plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION-STEP-3.md
    - plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION-STEP-4.md
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Three per-step companions exist and are non-empty: `for f in plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION-STEP-{2,3,4}.md; do test -s "$f" || { echo "MISSING/EMPTY: $f"; exit 1; }; done`.]]>
    - <![CDATA[Index is small: `wc -l < plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` is less than 50 (down from 287).]]>
    - <![CDATA[Index links each per-step file: `for n in 2 3 4; do grep -q "VISUAL-COMPANION-STEP-$n.md" plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md || exit 1; done`.]]>
    - <![CDATA[Parent SKILL.md still references the index: `grep -q 'VISUAL-COMPANION.md' plugins/engineering/skills/hspec-ui-research/SKILL.md`.]]>
    - <![CDATA[Frontmatter description unchanged: `git diff HEAD~ -- plugins/engineering/skills/hspec-ui-research/SKILL.md | grep -E '^[+-]description:' | wc -l` equals 0.]]>
  </verification_criteria>
  <notes><![CDATA[Coordinate with T-03 — both edit hspec-ui-research/SKILL.md. If T-03 lands first, T-06 layers on top; if T-06 lands first, T-03 layers on top. Both edits are additive (different lines) so merge cleanly.]]></notes>
</task>

<task id="T-07">
  <name>Split hspec-new-task/SKILL.md into parent + shared/JIRA-SHAPES.md and wire hspec-open-ticket + hspec-update-ticket consumers (F-PD-07)</name>
  <description><![CDATA[
Per audit F-PD-07: extract the Jira-shapes appendix from `plugins/engineering/skills/hspec-new-task/SKILL.md` (the issue-shape blocks originally at :46-83 and the related shape examples at :139-164) into `plugins/engineering/shared/JIRA-SHAPES.md` and wire three consumer skills (`hspec-new-task`, `hspec-open-ticket`, `hspec-update-ticket`) to reference the canonical shape file.

Iter-1 of this plan falsely asserted that Phase 04 had already done this work. A grep across the five prior phase PLAN.md files shows zero references to JIRA-SHAPES.md and zero references to the F-PD-07 finding ID. The work is landed here as a dedicated split task.

Concretely:
1. Create `plugins/engineering/shared/JIRA-SHAPES.md` containing the Jira issue-shape blocks (Story, Bug, Task, Epic shapes with the field schemas the skills currently embed inline). The shape definitions are the canonical source; consumer skills reference but do not duplicate.
2. Trim `plugins/engineering/skills/hspec-new-task/SKILL.md`: remove the now-extracted shape blocks at :46-83 and :139-164, replace each with a one-paragraph pointer to `shared/JIRA-SHAPES.md`.
3. Wire `plugins/engineering/skills/hspec-open-ticket/SKILL.md` to reference `shared/JIRA-SHAPES.md` (add a one-line pointer in its issue-creation step).
4. Wire `plugins/engineering/skills/hspec-update-ticket/SKILL.md` to reference `shared/JIRA-SHAPES.md` for the post-transition body update step.

Companion convention: promotion to `shared/` is justified by ≥3 consumers (hspec-new-task, hspec-open-ticket, hspec-update-ticket), matching the precedent set by `shared/COMMIT-PROTOCOL.md` and `shared/VERDICT-FORMAT.md` (F-PD-04 anchor).

Hard rules:
- Do NOT touch the frontmatter `description:` of any of the three touched skills (B-04 / Phase 05 froze them).
- Do NOT change semantics during the move. Pure extraction + reference wiring.
- Each consumer skill must have an inbound reference to `shared/JIRA-SHAPES.md` after the change (T-14 lint catches missing references).
- The shape blocks must not be duplicated — after this task there is exactly one authoritative copy at `shared/JIRA-SHAPES.md`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/JIRA-SHAPES.md
    - plugins/engineering/skills/hspec-new-task/SKILL.md
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[shared/JIRA-SHAPES.md exists and is non-empty: `test -s plugins/engineering/shared/JIRA-SHAPES.md`.]]>
    - <![CDATA[All three consumer skills reference the shared file: `for s in hspec-new-task hspec-open-ticket hspec-update-ticket; do grep -q 'shared/JIRA-SHAPES.md' "plugins/engineering/skills/$s/SKILL.md" || { echo "missing JIRA-SHAPES reference in $s"; exit 1; }; done`.]]>
    - <![CDATA[Parent hspec-new-task/SKILL.md shrinks (the shape blocks were extracted): `wc -l < plugins/engineering/skills/hspec-new-task/SKILL.md` is less than its pre-task line count by at least 40 lines (the two shape blocks together totaled ~75 lines).]]>
    - <![CDATA[Frontmatter descriptions unchanged for all three touched skills: `git diff HEAD~ -- plugins/engineering/skills/hspec-new-task/SKILL.md plugins/engineering/skills/hspec-open-ticket/SKILL.md plugins/engineering/skills/hspec-update-ticket/SKILL.md | grep -E '^[+-]description:' | wc -l` equals 0.]]>
    - <![CDATA[No duplicated shape blocks: after the task, the body content unique to JIRA-SHAPES.md (a distinctive phrase chosen during execution, e.g. the Story-shape field list header) appears in `shared/JIRA-SHAPES.md` exactly once and does not appear in any of the three consumer SKILL.md files.]]>
  </verification_criteria>
  <notes><![CDATA[NEW in iter-2 of this PLAN.md, addressing iter-1 alignment-judge issue #1. Three consumers (hspec-new-task, hspec-open-ticket, hspec-update-ticket) justify the `shared/` promotion. Coordinate with T-04 — both edit hspec-update-ticket/SKILL.md, but the edits are additive (T-04 extracts TRANSITION-PROTOCOL.md and references shared/COMMIT-PROTOCOL.md; T-07 adds a reference to shared/JIRA-SHAPES.md). Sequence merges if needed.]]></notes>
</task>

<task id="T-08">
  <name>Split hspec-pr-comments-review/SKILL.md into parent + AGENT-PROMPTS.md + TIERS.md companions (F-PD-08)</name>
  <description><![CDATA[
Per audit F-PD-08: the 297-line `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` carries two large embedded blocks that the audit calls out for extraction:
- Agent A / Agent B prompt skeletons originally at :70-103 — move to `plugins/engineering/skills/hspec-pr-comments-review/AGENT-PROMPTS.md`.
- The verdict-tier table originally at :120-131 — move to `plugins/engineering/skills/hspec-pr-comments-review/TIERS.md`.

Iter-1 deferred this split under a scope-calibration excuse. D2 ("Cobertura total dos 56 findings; descarte só admitido em execução se o finding se revelar falso positivo") does not permit calibration-based skips. The 297-line file is in fact larger than two of the five files this plan already splits (`hspec-update-ticket` at 283 and `hspec-audit` at 279), so the calibration argument was unprincipled. Landed here as a dedicated split task following the same shape as T-01..T-05.

Concretely:
1. Create `plugins/engineering/skills/hspec-pr-comments-review/AGENT-PROMPTS.md` containing the Agent A prompt (review-pass agent) and Agent B prompt (consolidation agent) skeletons currently embedded inline. Companion shape mirrors the prompt-skeleton precedent set by `hspec-implement-plan/EXECUTOR-PROMPT.md` (T-01).
2. Create `plugins/engineering/skills/hspec-pr-comments-review/TIERS.md` containing the verdict-tier table (Tier 1/Tier 2/Tier 3 / criteria / examples). Companion shape mirrors the table-shaped precedent set by `shared/VERDICT-FORMAT.md`.
3. Replace each extracted block in the parent SKILL.md with a one-paragraph pointer to the relevant companion.

Hard rules:
- Do NOT touch the frontmatter `description:` (Phase 01 F-DW-07 trimmed trigger-phrase bloat in the frontmatter; Phase 05 B-04 froze the final description). Body-only split.
- Do NOT change semantics during the move. Pure extraction.
- Both companions must be inbound-referenced from the parent (T-14 lint catches orphans).
- Use the SDK invocation surface (`hspec <ns> <cmd>`); do not reintroduce legacy script paths.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
    - plugins/engineering/skills/hspec-pr-comments-review/AGENT-PROMPTS.md
    - plugins/engineering/skills/hspec-pr-comments-review/TIERS.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Both companions exist and are non-empty: `for f in plugins/engineering/skills/hspec-pr-comments-review/{AGENT-PROMPTS,TIERS}.md; do test -s "$f" || { echo "MISSING/EMPTY: $f"; exit 1; }; done`.]]>
    - <![CDATA[Parent SKILL.md shrinks substantially: `wc -l < plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` is less than 240 (down from 297).]]>
    - <![CDATA[Both inbound references present in parent: `grep -q 'AGENT-PROMPTS.md' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md && grep -q 'TIERS.md' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.]]>
    - <![CDATA[Frontmatter description unchanged: `git diff HEAD~ -- plugins/engineering/skills/hspec-pr-comments-review/SKILL.md | grep -E '^[+-]description:' | wc -l` equals 0.]]>
    - <![CDATA[Verdict-tier table moved out of parent body: `! grep -qE '^\| ?Tier ?[123]' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md && grep -qE 'Tier ?[123]' plugins/engineering/skills/hspec-pr-comments-review/TIERS.md`.]]>
    - <![CDATA[Agent A/B prompt skeletons moved out of parent body: `! grep -qE '^(### )?Agent [AB]' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md && grep -qE 'Agent [AB]' plugins/engineering/skills/hspec-pr-comments-review/AGENT-PROMPTS.md`.]]>
  </verification_criteria>
  <notes><![CDATA[NEW in iter-2 of this PLAN.md, addressing iter-1 alignment-judge issue #2. Follows the same shape as T-01..T-05 (parent + companion(s), line-count shrink assertion, references resolve, frontmatter UNCHANGED). The 297-line source is larger than two files already split (hspec-update-ticket 283, hspec-audit 279) — the iter-1 calibration excuse is rejected.]]></notes>
</task>

<task id="T-09">
  <name>Absorb inline sentinel semantics from hspec-ship/SKILL.md into SENTINELS.md companion (F-PD-10)</name>
  <description><![CDATA[
Per audit F-PD-10: the `plugins/engineering/skills/hspec-ship/SENTINELS.md` companion is under-used at 39 lines while `hspec-ship/SKILL.md` (167 lines) carries the sentinel-fill multi-template handling prose inline. Move the inline sentinel prose (the HSPEC-FILL marker semantics) into `SENTINELS.md`. The parent `SKILL.md` keeps only a one-line pointer to the SENTINELS companion.

Hard rules:
- No new file — the companion already exists.
- Frontmatter description stays frozen.
- Phase 01 F-DW-08 already removed hard rule 8 (restated Step 10) — verify that earlier change did not regress.
- Pure relocation; no semantic change.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SKILL.md
    - plugins/engineering/skills/hspec-ship/SENTINELS.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[SENTINELS.md grows (absorbs the inline prose): `wc -l < plugins/engineering/skills/hspec-ship/SENTINELS.md` is greater than 60.]]>
    - <![CDATA[SKILL.md shrinks: `wc -l < plugins/engineering/skills/hspec-ship/SKILL.md` is less than 150.]]>
    - <![CDATA[Inbound reference present: `grep -q 'SENTINELS.md' plugins/engineering/skills/hspec-ship/SKILL.md`.]]>
    - <![CDATA[Inline sentinel prose no longer in parent (at most one mention of the marker name remains, in the pointer paragraph): `count=$(grep -c 'HSPEC:FILL' plugins/engineering/skills/hspec-ship/SKILL.md || true); test "$count" -le 1`.]]>
    - <![CDATA[Frontmatter description unchanged: `git diff HEAD~ -- plugins/engineering/skills/hspec-ship/SKILL.md | grep -E '^[+-]description:' | wc -l` equals 0.]]>
  </verification_criteria>
  <notes><![CDATA[Recommended by the audit as "no new file" — the relocation target already exists.]]></notes>
</task>

<task id="T-10">
  <name>Chunk hspec-state.sh 83-line header into per-subcommand --help payloads via lib/cmd-state.sh (F-PD-11)</name>
  <description><![CDATA[
Per audit F-PD-11: the 83-line front-matter of `plugins/engineering/scripts/hspec-state.sh` is now historically located inside the legacy shim (Phase 03 converted that script into a deprecation shim). The SDK equivalent lives at `plugins/engineering/lib/cmd-state.sh` and is invoked as `bin/hspec state`. Coordinate with the Phase 03 namespace: per-subcommand `--help` text must surface through `bin/hspec state <subcommand> --help`.

Concretely:
1. Move the schema/worktree-record/research-block/ui-block payload from the legacy header into `plugins/engineering/scripts/lib/hspec-state-schemas.md` (or `.txt`) — a markdown reference file loaded via cat/grep at runtime from `cmd-state.sh`.
2. Move the `next_command_for` table (originally :114-129 — the literal LLM prompt text) into `plugins/engineering/scripts/lib/next-step-hints.md`, loaded via cat from `cmd-state.sh`.
3. Refactor `plugins/engineering/lib/cmd-state.sh` so each subcommand has its own `<subcommand>_help()` function that emits just its slice of the original 83-line payload. The top-level `hspec state --help` emits a short usage block + the subcommand list (NOT the schemas — those move to the lib files).
4. Update `plugins/engineering/tests/cmd-state.bats` to assert that each subcommand `--help` exits 0 and contains its subcommand name in stdout.
5. The legacy shim at `plugins/engineering/scripts/hspec-state.sh` is unchanged — it still execs `bin/hspec state`.

Hard rules:
- bats tests must stay green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-state.bats` exits 0.
- No behavior change for callers: `hspec state assert <stage>` still works identically; only `--help` output is partitioned.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-state.sh
    - plugins/engineering/scripts/lib/hspec-state-schemas.md
    - plugins/engineering/scripts/lib/next-step-hints.md
    - plugins/engineering/tests/cmd-state.bats
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Both lib files exist and are non-empty: `test -s plugins/engineering/scripts/lib/hspec-state-schemas.md && test -s plugins/engineering/scripts/lib/next-step-hints.md`.]]>
    - <![CDATA[Each subcommand has its own help function: `for sub in assert advance get set stages; do grep -q "${sub}_help" plugins/engineering/lib/cmd-state.sh || { echo "missing help for $sub"; exit 1; }; done`.]]>
    - <![CDATA[bats green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-state.bats` exits 0.]]>
    - <![CDATA[Per-subcommand help exits 0 and mentions its name: `plugins/engineering/bin/hspec state assert --help 2>&1 | grep -q assert`.]]>
    - <![CDATA[cmd-state.sh references the externalized lib files: `grep -q 'hspec-state-schemas.md' plugins/engineering/lib/cmd-state.sh && grep -q 'next-step-hints.md' plugins/engineering/lib/cmd-state.sh`.]]>
  </verification_criteria>
  <notes><![CDATA[Subcommand list (assert, advance, get, set, stages) derived from Phase 03 T-05 (cmd-state.sh). Adjust the verification loop if the actual subcommand set differs.]]></notes>
</task>

<task id="T-11">
  <name>Externalize research-dispatch model IDs into lib/research-config.sh (F-PD-12)</name>
  <description><![CDATA[
Per audit F-PD-12: pinned model IDs and tuning constants (originally `plugins/engineering/scripts/research-dispatch.sh:13-26`) currently pollute dispatch logic. The legacy script is now a Phase 03 shim; the SDK equivalent is `plugins/engineering/lib/cmd-research.sh` invoked as `bin/hspec research dispatch`.

Concretely:
1. Create `plugins/engineering/lib/research-config.sh` containing the model IDs (`GEMINI_MODEL_ID`, `CODEX_MODEL_ID`, `CODEX_REASONING_EFFORT`, `CODEX_SERVICE_TIER`) plus the refresh-procedure comments.
2. Source `plugins/engineering/lib/research-config.sh` from `plugins/engineering/lib/cmd-research.sh`.
3. The `compose_prompt` heredoc (originally :259-277) moves to `plugins/engineering/lib/research-prompt.tmpl` (loaded via cat from `cmd-research.sh`).
4. Update `plugins/engineering/tests/cmd-research.bats` to assert the externalized config is sourced (a smoke test that the model ID variables are non-empty after sourcing).
5. The legacy shim at `plugins/engineering/scripts/research-dispatch.sh` is unchanged.

Hard rules:
- bats tests must stay green.
- No behavior change for callers: `bin/hspec research dispatch ...` produces the same output as before.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/research-config.sh
    - plugins/engineering/lib/research-prompt.tmpl
    - plugins/engineering/lib/cmd-research.sh
    - plugins/engineering/tests/cmd-research.bats
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[research-config.sh exists and defines the model IDs: `grep -qE 'GEMINI_MODEL_ID=' plugins/engineering/lib/research-config.sh && grep -qE 'CODEX_MODEL_ID=' plugins/engineering/lib/research-config.sh`.]]>
    - <![CDATA[research-prompt.tmpl exists and is non-empty: `test -s plugins/engineering/lib/research-prompt.tmpl`.]]>
    - <![CDATA[cmd-research.sh sources the config: `grep -q 'research-config.sh' plugins/engineering/lib/cmd-research.sh`.]]>
    - <![CDATA[Model IDs no longer hardcoded in cmd-research.sh body: `! grep -E '^(GEMINI_MODEL_ID|CODEX_MODEL_ID|CODEX_REASONING_EFFORT|CODEX_SERVICE_TIER)=' plugins/engineering/lib/cmd-research.sh`.]]>
    - <![CDATA[bats green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-research.bats` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Per Phase 03 T-09, the research namespace already absorbed validate-verdict.sh and check-gates.sh. This task only externalizes config; it does not re-touch validators.]]></notes>
</task>

<task id="T-12">
  <name>Register Conventional-Commit type whitelist per stage in shared/COMMIT-TYPES.md and wire bin/hspec commit (F-XS-07 additive)</name>
  <description><![CDATA[
Per audit F-XS-07 additive half (the deletive half — dead `pr-review` stage — landed in Phase 01 T-13 / F-DW-13): register a per-stage Conventional-Commit type whitelist that all commit-emitting skills consume.

Concretely:
1. Create `plugins/engineering/shared/COMMIT-TYPES.md` declaring the per-stage type whitelist as a table. Rows are stages (e.g. `spawned`, `committed`, `merged`, `audit`, `update-ticket`, etc.), columns are the allowed Conventional-Commit types (e.g. `feat`, `fix`, `docs`, `refactor`, `chore`, `test`). Include a short "how to consume" preamble.
2. Wire `plugins/engineering/lib/cmd-commit.sh` to read the whitelist at validation time. The function should reject a commit whose `--type` argument is not in the whitelist row for the `--stage` argument. Fail with a clear error message that points to `shared/COMMIT-TYPES.md`.
3. Add `plugins/engineering/tests/cmd-commit.bats` assertions: positive case (allowed type passes), negative case (disallowed type fails with exit code != 0 and the error mentions `COMMIT-TYPES.md`).
4. Insert a one-line reference to `shared/COMMIT-TYPES.md` in `shared/COMMIT-PROTOCOL.md` (the canonical commit recipe authored in Phase 04 T-01) so every commit-emitting skill picks it up transitively via its existing `COMMIT-PROTOCOL.md` reference.

Hard rules:
- No frontmatter rewrites in any SKILL.md.
- Stage list must match `plugins/engineering/lib/cmd-state.sh` worktree stages + the legal_transitions stages — single source of truth, no parallel enum.
- bats green.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/COMMIT-TYPES.md
    - plugins/engineering/lib/cmd-commit.sh
    - plugins/engineering/tests/cmd-commit.bats
    - plugins/engineering/shared/COMMIT-PROTOCOL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04,T-05,T-06,T-07,T-08,T-09,T-10,T-11</depends_on>
  <verification_criteria>
    - <![CDATA[COMMIT-TYPES.md exists, non-empty, has a table with stage rows: `test -s plugins/engineering/shared/COMMIT-TYPES.md && grep -qE '^\| ?stage' plugins/engineering/shared/COMMIT-TYPES.md`.]]>
    - <![CDATA[COMMIT-PROTOCOL.md cross-references the register: `grep -q 'COMMIT-TYPES.md' plugins/engineering/shared/COMMIT-PROTOCOL.md`.]]>
    - <![CDATA[cmd-commit.sh consumes the register: `grep -q 'COMMIT-TYPES.md' plugins/engineering/lib/cmd-commit.sh`.]]>
    - <![CDATA[bats green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-commit.bats` exits 0.]]>
    - <![CDATA[Negative-case test exists: `grep -q 'disallowed type' plugins/engineering/tests/cmd-commit.bats`.]]>
  </verification_criteria>
  <notes><![CDATA[The deletive half of F-XS-07 (the dead `pr-review` stage) was completed in Phase 01 T-13 / F-DW-13. This task only adds the type whitelist.]]></notes>
</task>

<task id="T-13">
  <name>Register post_transition_commit_required table in shared/POST-TRANSITION-COMMITS.md and wire bin/hspec state (F-XS-08 additive)</name>
  <description><![CDATA[
Per audit F-XS-08 additive half (the deletive half — legacy worktree stages — landed in Phase 01 T-12 / F-DW-12): register a `post_transition_commit_required` column / table so post-transition commit behavior is uniform across stage skills.

Concretely:
1. Create `plugins/engineering/shared/POST-TRANSITION-COMMITS.md` declaring the per-stage post-transition-commit-required flag. Rows are stages (mirroring the same source list as T-12), columns are: `from_stage`, `to_stage`, `commit_required` (yes/no), `notes`. Include a short "how to consume" preamble.
2. Wire `plugins/engineering/lib/cmd-state.sh` (the `advance` subcommand) to read the register at advance time and emit a non-fatal warning on stderr if the transition required a commit but `git status --porcelain` is clean for the worktree (suggesting the commit was skipped).
3. Add `plugins/engineering/tests/cmd-state.bats` assertions: positive case (transition requiring commit emits no warning when commit present), negative case (transition requiring commit emits the warning when commit is absent).
4. Insert a one-line reference to `shared/POST-TRANSITION-COMMITS.md` in `shared/COMMIT-PROTOCOL.md` so the stage skills pick it up via their existing reference.

Hard rules:
- No frontmatter rewrites.
- Stage list must match `cmd-state.sh` (single source of truth).
- The wiring is a non-fatal warning, NOT a hard gate — this is observability, not enforcement; the audit recommendation is "add column", not "block on missing commit".
- bats green.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/POST-TRANSITION-COMMITS.md
    - plugins/engineering/lib/cmd-state.sh
    - plugins/engineering/tests/cmd-state.bats
    - plugins/engineering/shared/COMMIT-PROTOCOL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04,T-05,T-06,T-07,T-08,T-09,T-10,T-11</depends_on>
  <verification_criteria>
    - <![CDATA[POST-TRANSITION-COMMITS.md exists, non-empty, has the expected columns: `test -s plugins/engineering/shared/POST-TRANSITION-COMMITS.md && grep -qE 'from_stage' plugins/engineering/shared/POST-TRANSITION-COMMITS.md && grep -qE 'commit_required' plugins/engineering/shared/POST-TRANSITION-COMMITS.md`.]]>
    - <![CDATA[COMMIT-PROTOCOL.md cross-references the register: `grep -q 'POST-TRANSITION-COMMITS.md' plugins/engineering/shared/COMMIT-PROTOCOL.md`.]]>
    - <![CDATA[cmd-state.sh advance subcommand consumes the register: `grep -q 'POST-TRANSITION-COMMITS.md' plugins/engineering/lib/cmd-state.sh`.]]>
    - <![CDATA[Negative-case warning test exists: `grep -q 'post_transition_commit_required' plugins/engineering/tests/cmd-state.bats || grep -q 'commit_required' plugins/engineering/tests/cmd-state.bats`.]]>
    - <![CDATA[bats green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-state.bats` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[The deletive half of F-XS-08 (legacy worktree stages) was completed in Phase 01 T-12 / F-DW-12. This task only adds the post-transition-commit register and the non-fatal warning.]]></notes>
</task>

<task id="T-14">
  <name>D5 layer a — lint structural validation (frontmatter + references + orphan-companions) + PHASE-NOTES.md</name>
  <description><![CDATA[
Per decision D5 layer (a): author a structural lint script and run it across the entire `plugins/engineering/skills/` tree. The lint must mechanically check:

1. **Frontmatter validity.** Every `SKILL.md` must have a valid YAML frontmatter block delimited by `---` lines, parseable by `yq` (or a small Python yaml snippet), with at least the `name:` and `description:` keys present.
2. **Reference resolution.** Every relative reference (e.g. `WORKTREE-LANE.md`, `shared/COMMIT-PROTOCOL.md`) found inside a `SKILL.md` or any of its companions must resolve to an existing file. Broken references are an error.
3. **Zero orphan companions.** Every `*.md` file under a skill folder (excluding `SKILL.md` and `README.md`) MUST be inbound-referenced from at least one other file inside the same skill folder OR from a `shared/` file. Companions with zero inbound references are orphans and must be deleted or wired.
4. **Convention compliance.** Companion filenames must match the `*-FORMAT.md`, `*-PROTOCOL.md`, or other audit-anchored names (`WORKTREE-LANE.md`, `LEGACY-LANE.md`, `EXECUTOR-PROMPT.md`, `GATEKEEPER.md`, `SYNTHESIS-CHECK.md`, `TRANSITION-PROTOCOL.md`, `ARCHIVE-COMMIT.md`, `JIRA-SHAPES.md`, `AGENT-PROMPTS.md`, `TIERS.md`, `SENTINELS.md`, `RECOVERY.md`, `FAILURE-RECOVERY.md`, `VISUAL-COMPANION*.md`, `PR-BODY-FORMAT.md`, etc.). Unknown filenames produce a warning (not an error) for human review.

Deliverable: `plugins/engineering/tests/lint-skills.sh` (bash, zero dependencies beyond standard tooling) that exits 0 on clean tree, non-zero with a list of issues otherwise. Run it as part of the bats suite (add a tiny bats wrapper `plugins/engineering/tests/lint-skills.bats` that just `run`s the script and asserts exit 0).

Additionally: this task authors the phase-level note file `phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md` with substantive content (not stub markers). The file must contain:
- An F-PD-04 section with at least one paragraph documenting the `*-FORMAT.md` / `*-PROTOCOL.md` companion-naming convention and at least three concrete examples of companions that adhere to it (cite the file path of each).
- An F-PD-07 section documenting that this iteration adds dedicated split task T-07 (JIRA-SHAPES extraction), with at least one paragraph explaining why iter-1's "already done in Phase 04" claim was incorrect (cite the grep verification).
- An F-PD-08 section documenting that this iteration adds dedicated split task T-08 (AGENT-PROMPTS + TIERS extraction), with at least one paragraph rejecting the iter-1 scope-calibration excuse and explaining the size-vs-precedent justification.
- A "preserved historical references" section (used by T-17 to capture any archive-bound legacy script names that survive the cleanup).

Hard rules:
- The lint must run in under 10 seconds across the full skills tree.
- False positives are bugs in the lint — capture and fix them before merging the task.
- PHASE-NOTES.md must be substantive (per the verification criteria below), not contentless stub markers.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/tests/lint-skills.sh
    - plugins/engineering/tests/lint-skills.bats
    - .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04,T-05,T-06,T-07,T-08,T-09,T-10,T-11,T-12,T-13</depends_on>
  <verification_criteria>
    - <![CDATA[lint-skills.sh exists, is executable, and exits 0 on clean tree: `test -x plugins/engineering/tests/lint-skills.sh && plugins/engineering/tests/lint-skills.sh`.]]>
    - <![CDATA[lint-skills.sh detects orphan companions (negative test): create a temp orphan file, assert exit code != 0, delete the temp file. The negative case can be encoded as a bats test inside lint-skills.bats.]]>
    - <![CDATA[bats wrapper passes: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/lint-skills.bats` exits 0.]]>
    - <![CDATA[Phase notes file exists and is substantive (>= 60 lines, not stub): `notes=.hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md; test -s "$notes" && test "$(wc -l < "$notes")" -ge 60`.]]>
    - <![CDATA[PHASE-NOTES.md contains the F-PD-04 section with concrete examples: `notes=.hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md; awk '/^##.*F-PD-04/,/^## /' "$notes" | grep -c '\.md' | awk '{exit ($1>=3?0:1)}'` (at least three .md filenames cited under the F-PD-04 heading).]]>
    - <![CDATA[PHASE-NOTES.md F-PD-07 section references T-07 and the iter-1 grep verification rationale: `notes=.hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md; awk '/^##.*F-PD-07/,/^## /' "$notes" | grep -q 'T-07' && awk '/^##.*F-PD-07/,/^## /' "$notes" | grep -qE 'grep|prior phase|iter-1'`.]]>
    - <![CDATA[PHASE-NOTES.md F-PD-08 section references T-08 and rejects the scope-calibration excuse: `notes=.hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md; awk '/^##.*F-PD-08/,/^## /' "$notes" | grep -q 'T-08' && awk '/^##.*F-PD-08/,/^## /' "$notes" | grep -qiE 'calibrat|D2|297'`.]]>
    - <![CDATA[PHASE-NOTES.md includes a non-empty paragraph (>= 40 words) immediately following each of the F-PD-04, F-PD-07, F-PD-08 headings — checked by extracting the section bodies and counting words: `notes=.hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md; for tag in F-PD-04 F-PD-07 F-PD-08; do body=$(awk -v t="$tag" 'BEGIN{p=0} $0~("^##.*"t){p=1;next} p&&/^## /{exit} p{print}' "$notes"); words=$(echo "$body" | wc -w); test "$words" -ge 40 || { echo "$tag section has only $words words"; exit 1; }; done`.]]>
    - <![CDATA[Wall-clock runtime is under 10 seconds: `time plugins/engineering/tests/lint-skills.sh` reports real time less than 10s on a clean tree (manual check, captured in the commit message).]]>
  </verification_criteria>
  <notes><![CDATA[Layer (a) of D5. Cheapest validation, runs first. Tightened in iter-2 to assert substantive content for the F-PD-04 / F-PD-07 / F-PD-08 PHASE-NOTES.md sections (addressing iter-1 alignment-judge minor issue #3 — string-presence grep can no longer pass on stub content).]]></notes>
</task>

<task id="T-15">
  <name>D5 layer b — trigger-surface diff regressive fixture and skill-router-tester subagent contract</name>
  <description><![CDATA[
Per decision D5 layer (b): author the trigger-surface diff fixture and the `skill-router-tester` subagent contract that confirms the rewritten descriptions (B-04) plus the split bodies (B-05) still route correctly.

Concretely:
1. Author `plugins/engineering/tests/trigger-surface.fixtures.yml` — a YAML fixture listing canonical invocation scenarios, one positive and one negative per skill. Schema (illustrative):

   - scenarios is a top-level list.
   - Each entry has `skill`, `positive` (list of objects with `user_utterance` + `expected_invocation`), and `negative` (list of objects with `user_utterance` + `expected_invocation_not`).

   The fixture covers: hspec-new-task, hspec-grill, hspec-research, hspec-ui-research, hspec-create-plan, hspec-implement-plan, hspec-audit, hspec-update-ticket, hspec-ship, hspec-nuke, hspec-open-ticket, hspec-pr-comments-review, web-research. (13 skills, two scenarios each — 26 scenarios minimum, plus negatives.)

2. Author the `skill-router-tester` subagent contract at `plugins/engineering/agents/skill-router-tester.md` (or under the directory the repo's subagent contracts already live in — pick precedent and follow). Contract sections:
   - **Input.** Path to the fixture YAML.
   - **Output.** JSON report with passed/failed counts and failure details emitted to stdout.
   - **Pass criteria.** Every positive scenario routes to the expected skill; every negative scenario does NOT route to the forbidden skill.
   - **Mechanism.** The subagent reads each `SKILL.md` frontmatter description, simulates the routing decision, and compares to the fixture's expectation. Implementation detail belongs to the subagent — the contract names only the IO.
   - **Failure threshold.** Zero tolerance: any single failure produces a non-zero exit.

3. Author `plugins/engineering/tests/run-trigger-diff.sh` — a thin orchestrator that invokes the `skill-router-tester` subagent (via the same mechanism the hspec dispatch uses) and asserts the JSON report shows zero failures.

4. Wire into bats: `plugins/engineering/tests/trigger-diff.bats` calls `run-trigger-diff.sh` and asserts exit 0.

Hard rules:
- The fixture path is fixed: `plugins/engineering/tests/trigger-surface.fixtures.yml` (locked judgement call in phase summary).
- Negative scenarios are mandatory — positive-only fixtures cannot catch over-broad descriptions.
- The subagent itself runs against the post-Phase-05 descriptions; no further description rewrites in this phase.
- bats green.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/tests/trigger-surface.fixtures.yml
    - plugins/engineering/agents/skill-router-tester.md
    - plugins/engineering/tests/run-trigger-diff.sh
    - plugins/engineering/tests/trigger-diff.bats
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04,T-05,T-06,T-07,T-08,T-09,T-10,T-11,T-12,T-13</depends_on>
  <verification_criteria>
    - <![CDATA[Fixture exists and parses as YAML: `python3 -c "import yaml; yaml.safe_load(open('plugins/engineering/tests/trigger-surface.fixtures.yml'))"` exits 0.]]>
    - <![CDATA[Fixture covers at least 13 skills with both positive and negative scenarios: `python3 -c "import yaml; d=yaml.safe_load(open('plugins/engineering/tests/trigger-surface.fixtures.yml')); s=d['scenarios']; assert len(s)>=13; assert all('positive' in x and 'negative' in x for x in s)"`.]]>
    - <![CDATA[Subagent contract exists: `test -s plugins/engineering/agents/skill-router-tester.md` (or wherever the repo's subagent dir lives — adjust path if precedent differs).]]>
    - <![CDATA[Subagent contract names input, output, pass criteria, mechanism, failure threshold: `for k in Input Output 'Pass criteria' Mechanism 'Failure threshold'; do grep -q "$k" plugins/engineering/agents/skill-router-tester.md || exit 1; done`.]]>
    - <![CDATA[Orchestrator script is executable: `test -x plugins/engineering/tests/run-trigger-diff.sh`.]]>
    - <![CDATA[bats green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/trigger-diff.bats` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Layer (b) of D5. The fixture path and subagent contract come straight from FINDINGS "Trigger-diff fixture content" open-for-planner.]]></notes>
</task>

<task id="T-16">
  <name>D5 layer c — E2E smoke run of every affected skill against the archived audit task</name>
  <description><![CDATA[
Per decision D5 layer (c): author and run an end-to-end smoke harness that exercises the happy-path of every affected skill against a real archived hspec task. The target task is the audit's own archive: `.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/` (locked judgement call — real artifacts, no PII, every stage already populated).

Concretely:
1. Author `plugins/engineering/tests/smoke-e2e.sh` — a bash script that:
   - Copies the archived task into a scratch directory (so the smoke does not mutate the archive).
   - For each affected skill (the 13 listed in T-15's fixture), invokes the happy-path entry point via `bin/hspec` where applicable, OR reads the SKILL.md and confirms its first SDK invocation succeeds in dry-run / `--help` mode where a true happy-path needs side effects we cannot smoke without a writable Jira/git.
   - Asserts every invocation exits 0 and produces non-empty stdout where the contract requires it.
   - Emits a per-skill PASS/FAIL line to stdout; final exit code 0 iff all pass.

2. Skill-by-skill smoke definitions live in `plugins/engineering/tests/smoke-cases.yml` (one entry per skill listing the invocation, expected exit code, and a stdout regex).

3. Wire into bats: `plugins/engineering/tests/smoke-e2e.bats` calls `smoke-e2e.sh` and asserts exit 0.

Smoke target rules:
- DO NOT mutate the archive — always copy to scratch first.
- Each per-skill case may legitimately be `--help`-shaped if the happy-path requires Jira API or git push (those are out of smoke scope). Document the choice per case in `smoke-cases.yml`.
- If any case fails, the task fails — the operator fixes the underlying skill/companion, not the smoke.

Hard rules:
- bats green.
- The skill list in `smoke-cases.yml` MUST match the skill list in T-15's fixture exactly (no smoke-orphan skills).
- This task gates T-17 (shim deletion); only after smoke green do the shims die.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/tests/smoke-e2e.sh
    - plugins/engineering/tests/smoke-cases.yml
    - plugins/engineering/tests/smoke-e2e.bats
  </files_to_touch>
  <depends_on>T-14,T-15</depends_on>
  <verification_criteria>
    - <![CDATA[Smoke script is executable: `test -x plugins/engineering/tests/smoke-e2e.sh`.]]>
    - <![CDATA[smoke-cases.yml parses and covers at least 13 skills: `python3 -c "import yaml; d=yaml.safe_load(open('plugins/engineering/tests/smoke-cases.yml')); assert len(d['cases'])>=13"`.]]>
    - <![CDATA[Smoke runs green against the archived task: `plugins/engineering/tests/smoke-e2e.sh` exits 0.]]>
    - <![CDATA[bats green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/smoke-e2e.bats` exits 0.]]>
    - <![CDATA[Smoke does not mutate the archive: `git status --porcelain .hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/` is empty after the smoke runs.]]>
    - <![CDATA[Skill list parity with T-15 fixture: `python3 -c "import yaml; a=set(c['skill'] for c in yaml.safe_load(open('plugins/engineering/tests/smoke-cases.yml'))['cases']); b=set(s['skill'] for s in yaml.safe_load(open('plugins/engineering/tests/trigger-surface.fixtures.yml'))['scenarios']); assert a==b, (a-b, b-a)"`.]]>
  </verification_criteria>
  <notes><![CDATA[Layer (c) of D5. Gates T-17. Smoke target is the audit's own archive — best fit because every stage already populated.]]></notes>
</task>

<task id="T-17">
  <name>Delete the nine SDK deprecation shims — final cutover (D7)</name>
  <description><![CDATA[
Per decision D7 final cutover: now that T-16 has proved every affected skill's happy-path works against the SDK exclusively, the nine deprecation shims authored in Phase 03 W3 (T-12) can die. The shims have lived through Phases 03, 04, 05, and 06; their job was to soft-cutover while skills migrated. The skills are migrated.

Concretely:
1. Delete the nine legacy shim files:
   - `plugins/engineering/scripts/hspec-state.sh`
   - `plugins/engineering/scripts/commit-task.sh`
   - `plugins/engineering/scripts/add-decision.sh`
   - `plugins/engineering/scripts/extract-plan.sh`
   - `plugins/engineering/scripts/compute-waves.sh`
   - `plugins/engineering/scripts/research-dispatch.sh`
   - `plugins/engineering/scripts/check-gates.sh`
   - `plugins/engineering/scripts/validate-verdict.sh`
   - `plugins/engineering/scripts/assert-clean-tree.sh`

   `grill_vault.py` survives — it is invoked by `cmd-vault.sh` and is not a shim (per Phase 03 T-12 note).

2. Delete `plugins/engineering/lib/legacy-shim.sh` (the helper the shims sourced; no longer consumed).

3. Sweep the repo for any lingering callers and route them to `bin/hspec`. Concretely run a recursive grep across the whole `plugins/` tree and the `.hspec/` tree (excluding `archived/` and the audit fixture content) for the nine legacy script names; any hit outside of historical references (this PLAN.md, audit docs, archived tasks, debriefings) must be migrated to the `hspec <ns> <cmd>` invocation. Document any chosen historical-preservation exceptions in PHASE-NOTES.md.

4. Update `plugins/engineering/tests/lint-skills.sh` (from T-14) to add a new lint rule: zero references to any of the nine deleted script names in any live `SKILL.md` or companion (live = not under `.hspec/tasks/archived/`). The lint rule list is the same nine basenames.

5. Re-run the entire bats suite (`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/`) and the smoke harness from T-16. Both must remain green.

Hard rules:
- This is the LAST task of the LAST phase. Atomic commit.
- If T-16 smoke is not green at task start, this task does not start (depends_on enforces this).
- Do NOT delete `grill_vault.py` — it is the canonical implementation, not a shim.
- Historical references in archived tasks and audit reports are preserved AS-IS (no rewrites of archives).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
    - plugins/engineering/scripts/commit-task.sh
    - plugins/engineering/scripts/add-decision.sh
    - plugins/engineering/scripts/extract-plan.sh
    - plugins/engineering/scripts/compute-waves.sh
    - plugins/engineering/scripts/research-dispatch.sh
    - plugins/engineering/scripts/check-gates.sh
    - plugins/engineering/scripts/validate-verdict.sh
    - plugins/engineering/scripts/assert-clean-tree.sh
    - plugins/engineering/lib/legacy-shim.sh
    - plugins/engineering/tests/lint-skills.sh
    - .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md
  </files_to_touch>
  <depends_on>T-16</depends_on>
  <verification_criteria>
    - <![CDATA[All nine shims are gone: `for f in hspec-state commit-task add-decision extract-plan compute-waves research-dispatch check-gates validate-verdict assert-clean-tree; do test ! -e "plugins/engineering/scripts/${f}.sh" || { echo "STILL PRESENT: $f"; exit 1; }; done`.]]>
    - <![CDATA[legacy-shim.sh is gone: `test ! -e plugins/engineering/lib/legacy-shim.sh`.]]>
    - <![CDATA[grill_vault.py is preserved: `test -f plugins/engineering/scripts/grill_vault.py`.]]>
    - <![CDATA[No live references to any deleted shim under plugins/engineering/skills/: `! grep -RE 'plugins/engineering/scripts/(hspec-state|commit-task|add-decision|extract-plan|compute-waves|research-dispatch|check-gates|validate-verdict|assert-clean-tree)\.sh' plugins/engineering/skills/`.]]>
    - <![CDATA[lint-skills.sh enforces the deleted-shim rule: `grep -q 'hspec-state.sh\|commit-task.sh' plugins/engineering/tests/lint-skills.sh && plugins/engineering/tests/lint-skills.sh` exits 0.]]>
    - <![CDATA[Full bats suite green: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/` exits 0.]]>
    - <![CDATA[Smoke still green: `plugins/engineering/tests/smoke-e2e.sh` exits 0.]]>
    - <![CDATA[PHASE-NOTES.md records any preserved historical references with their justification: `grep -q 'historical preservation\|archive' .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/06-b05-split-skills-and-delete-shims/PHASE-NOTES.md`.]]>
  </verification_criteria>
  <notes><![CDATA[Final cutover. Per D7, shims die in B-05; per FINDINGS narrative, this closes the six-phase loop. If the orchestrator merges this commit and the smoke harness regresses afterwards, revert this single commit to restore the shims.]]></notes>
</task>
