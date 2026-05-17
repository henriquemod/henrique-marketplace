# Skills Coverage — hspec engineering plugin

Skim pass over 14 skills under `plugins/engineering/skills/`. Notes are provisional, feeding T-06..T-09 synthesis. Axes: **A**=duplication, **B**=progressive-disclosure (SKILL.md size), **C**=dead-weight, **D**=cross-skill inconsistency.

Line counts via `wc -l`. Paths abbreviated: prefix `plugins/engineering/skills/` is implicit.

---

## 1. hspec-audit

- Files read:
  - `hspec-audit/SKILL.md` — 279 lines
  - `hspec-audit/AUDIT-FORMAT.md` — 117 lines
  - `hspec-audit/DEBRIEFING-FORMAT.md` — 136 lines
- Purpose: closing phase — writes AUDIT.md (6-section causal trace) + DEBRIEFING.md (pt-BR PR defense) with parallel judges, then archive-commit sequence.
- Flags:
  - **A — duplication.** Pre-conditions block (`hspec-audit/SKILL.md:8-23`) restates the same gating + state-transition that the script `hspec-state.sh` already encapsulates; ditto repeated almost verbatim under `## Pre-conditions` at `hspec-audit/SKILL.md:36-43`. Two near-copies inside the same file.
  - **A — duplication.** "Relay diagnostic / scripts emit en-US / translate when surfacing" boilerplate appears ~7 times in this single SKILL.md (`hspec-audit/SKILL.md:12,14,42,103-105,157,191,279…`-equivalent). Same sentence is replicated in essentially every other hspec SKILL.md (see cross-skill flag below).
  - **B — progressive disclosure.** 279 lines, with Step 5 (archive commit) at `hspec-audit/SKILL.md:172-223` being a self-contained sub-procedure (B.1–B.6) that could live in a referenced sub-file (e.g. `ARCHIVE-COMMIT.md`).
  - **C — dead-weight.** `## Notes — known architectural ambiguity` (`hspec-audit/SKILL.md:269-273`) is a TODO/known-bug note about phase 01 `commit-task.sh --slug` flag; it is meta-commentary, not operating instructions — survives forever in load context.
  - **D — cross-skill inconsistency.** Forbidden-list of subject anti-patterns at `hspec-audit/SKILL.md:118-124` overlaps but is NOT identical to the equivalent list in `hspec-create-plan/SKILL.md:348-358` and `hspec-grill/SKILL.md:315-324` — wording drifts (e.g. "Spec-…Task" vs "Spec-Task:" vs "Spec-Plan-Task:").

---

## 2. hspec-create-plan

- Files read:
  - `hspec-create-plan/SKILL.md` — 415 lines
  - `hspec-create-plan/PLAN-FORMAT.md` — 184 lines
- Purpose: planning orchestrator — decomposer, gatekeeper (UI/research gates), parallel feasibility+alignment judge loop (≤3 iters), per-plan commits.
- Flags:
  - **B — progressive disclosure.** 415 lines is the second-largest SKILL.md after hspec-implement-plan. The whole Step 3 (single-plan commit + multi-phase variant) at `hspec-create-plan/SKILL.md:235-313` plus the "Forbidden / Anti-patterns" list at `:348-358` is the same commit-protocol pattern repeated in every stage skill — strong candidate for split into a shared `COMMIT-PROTOCOL.md` referenced from all stage skills.
  - **A — duplication.** Pre-conditions block `:8-42` and `## Pre-conditions` block `:54-65` carry the same state-transition instructions twice in one file (same anti-pattern as hspec-audit).
  - **A — duplication.** The `relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see LANGUAGE-POLICY.md)` mantra appears 10+ times (`:18,26,42,56,64,191,215,271,279,312…`).
  - **C — dead-weight.** Lazy schema migration jq snippet at `:111-123` is operationally important the first time a task hits the gate, but is documented in-prose with redundant explanation when a one-liner `# idempotent backfill` reference to a script would suffice.
  - **D — cross-skill inconsistency.** Gatekeeper Step 1.5 (`:96-151`) prose is in pt-BR while surrounding orchestration prose is in en-US — language switch mid-file. The same gating concept is described differently in `hspec-research/SKILL.md` and `hspec-ui-research/SKILL.md` (see below) — three definitions of `state.json.{ui,research}.required` semantics across siblings.
  - **D — cross-skill inconsistency.** Forbidden subject/body rules at `:348-358` overlap with `hspec-audit/SKILL.md:118-124`, `hspec-grill/SKILL.md:315-324`, `hspec-implement-plan/SKILL.md:565-577` — four near-copies, each with slight wording drift.

---

## 3. hspec-grill

- Files read:
  - `hspec-grill/SKILL.md` — 340 lines
  - `hspec-grill/ADR-FORMAT.md` — 49 lines
  - `hspec-grill/CONTEXT-FORMAT.md` — 79 lines
  - `hspec-grill/DECISIONS-FORMAT.md` — 76 lines
  - `hspec-grill/FINDINGS-FORMAT.md` — 108 lines
- Purpose: relentless one-question interview, atomic decision capture, FINDINGS.md synthesis, synthesis-check that writes `ui/research.required` flags.
- Flags:
  - **B — progressive disclosure.** 340 lines, with synthesis-check (`hspec-grill/SKILL.md:227-274`) and commit-protocol Step 4 (`:61-109`) both being self-contained sub-procedures that could be referenced. Skill already uses companion `*-FORMAT.md` files well — the *protocol* sub-sections are the remaining inflation.
  - **A — duplication.** Step 4 (commit terminal) at `:61-109` is structurally identical to the equivalent step in every other stage skill (hspec-audit Step 3, hspec-create-plan Step 3, hspec-implement-plan Step 3, hspec-update-ticket Step 6). Five copies of the same commit-task.sh + assert-clean-tree.sh recipe.
  - **A — duplication.** The "When to conclude" closing-block instructions at `:276-297` partially restate Step 4 (commit + clean-tree).
  - **C — dead-weight.** "Forbidden in the commit subject and body" block at `:315-324` and the immediately-following Anti-patterns at `:326-334` substantially overlap — both list "no H2 sections / no filename bullets / no PASS lists" with slightly different prose.
  - **D — cross-skill inconsistency.** UI heuristic regex at `:235` is locked to a specific anchor-term list ("tela|component|layout|css|tsx|jsx|ui|botão|formulário|mockup|fluxo de usuário"); `hspec-ui-research/SKILL.md` does not surface or reference this list anywhere, so the "what counts as UI" definition lives in only one of the two skills that act on it.

---

## 4. hspec-implement-plan

- Files read:
  - `hspec-implement-plan/SKILL.md` — 576 lines (LARGEST)
  - `hspec-implement-plan/rebase-conflict-report.md` — 50 lines
- Purpose: executor orchestrator — wave-based dispatch, worktree-aware lane, inline verifier, hybrid deviation policy, per-task atomic commits + pre-merge rebase + merge-back.
- Flags:
  - **B — progressive disclosure.** 576 lines is by far the largest SKILL.md. Step 2 (`:131-411`) covers 280 lines of worktree dispatch with sub-steps 2.0–2.5 — clear candidate to split into `WORKTREE-LANE.md` + `LEGACY-LANE.md`. Executor subagent prompt skeleton (`:413-478`) is a 65-line inline prompt that should live in its own file.
  - **A — duplication.** Per-task commit procedure (`:321-368`) repeats the same commit-task.sh + assert-clean-tree.sh pattern; Step 3 conclusion (`:480-516`) repeats it again as a "terminal commit". Two commit recipes in the same file.
  - **A — duplication.** "Forbidden in commit bodies and subjects" block at `:565-577` is the fourth copy of the cross-skill anti-pattern list.
  - **C — dead-weight.** `## Bootstrap caveat` at `:8-15` is a meta-historical note about the worktree bootstrap task — relevant for archaeology, not for operation; pure dead-weight in the operating context window.
  - **C — dead-weight.** The "Reversão da decisão #6" callout block at `:133-138` is decision-history meta-commentary that lives forever in load context.
  - **D — cross-skill inconsistency.** Reference to external doc `~/.claude/get-shit-done/references/worktree-path-safety.md` (`:240, 425, 461, 471`) is the ONLY cross-skill pointer to a file outside `plugins/engineering/` — every other skill keeps companion docs co-located. Convention drift.
  - **D — cross-skill inconsistency.** State-transition ordering differs: hspec-implement-plan transitions to `implemented` BEFORE the terminal commit (`:490-495`), hspec-audit transitions to `audited` BEFORE the audit commit (`hspec-audit/SKILL.md:126-133`) — both labelled "D1 da task 2026-05-17-evitar-state-json-sujo…", same pattern — BUT hspec-ship deliberately does NOT commit after its transition (gap consciente at `hspec-ship/SKILL.md:105-107`). Three different post-transition behaviors across three sibling skills.

---

## 5. hspec-new-task

- Files read:
  - `hspec-new-task/SKILL.md` — 274 lines
- Purpose: entry-point intake — bootstrap `.hspec/`, capture raw intent + goal + scope hints, write TASK.md + initial per-task state.json, optional `--ticket` flag for Jira linkage.
- Flags:
  - **B — progressive disclosure.** 274 lines is heavier than warranted for an "intake-only" skill. Jira-related shapes (`:46-83, 139-164`) account for ~80 lines and could move to a `JIRA-SHAPES.md` reference (same content is implicitly mirrored in hspec-open-ticket and hspec-update-ticket).
  - **A — duplication.** The `init-hspec.sh --idempotent` invocation and "active_task non-null abort" pre-condition appear twice (`:18-32` and `:96-101`), in different languages (pt-BR vs en-US) — same instruction, two phrasings, two locations.
  - **C — dead-weight.** Section `## State oracle` at `:251-253` exists purely to remind the reader that TASK.md has no `Status:` field — defensive doc against a foot-gun that never appears in operating instructions.
  - **D — cross-skill inconsistency.** The Jira `origin` enum is declared closed here (`:78`: `{provided-at-new-task, created-by-open-ticket, null}`) but the third sibling, `hspec-update-ticket`, never restates that enum; only this skill and hspec-open-ticket carry it. Schema definition is decentralized.

---

## 6. hspec-nuke

- Files read:
  - `hspec-nuke/SKILL.md` — 71 lines
- Purpose: destructive escape hatch — `git rm -rf` task tree, clear `active_task`, single dedicated commit, refuses past `planned`.
- Flags:
  - **D — cross-skill inconsistency.** Uses `git commit -m "$(cat <<'EOF' … EOF)"` directly (`hspec-nuke/SKILL.md:36-44`) — explicitly bypasses `commit-task.sh`. Every other stage skill has a "never run git commit directly" hard rule; this one is the documented exception. The why is implicit (no per-task body needed for a destructive op) but never stated.
  - **D — cross-skill inconsistency.** Subject literal `[hspec/<slug>] nuke` (`:35`) follows the LEGACY prefix convention that `commit-task.sh` was rewritten to abolish — yet here it is hardcoded. (Same legacy-prefix usage in `hspec-open-ticket/SKILL.md:117-122`.)
  - **C — dead-weight.** "Recovery" section (`:48-56`) is operationally never read until the user has already done the destructive thing — but lives in the load context every invocation. Candidate for split into `RECOVERY.md`.
  - **A — duplication** — minimal here; the file is small enough that internal duplication is not a concern.

---

## 7. hspec-open-ticket

- Files read:
  - `hspec-open-ticket/SKILL.md` — 167 lines
- Purpose: open a Jira ticket from current TASK.md, persist `jira.{ticket,summary,origin}` in state, rename folder `<TICKET>-<slug>` in a dedicated commit.
- Flags:
  - **D — cross-skill inconsistency.** Same as hspec-nuke: uses raw `git commit -m "$(cat <<'EOF' …)"` (`:117-122`) and the legacy `[hspec/<NEW>] rename folder…` subject prefix — bypasses `commit-task.sh`, violates the global hard rule that the other 9 stage skills enforce.
  - **A — duplication.** "Working tree clean is a precondition" check (`:32`) is identical-in-spirit to the same precondition in hspec-nuke (`:19`), hspec-pr-comments-review (`:43-44`), hspec-ship preflight, etc. — 4+ copies.
  - **D — cross-skill inconsistency.** Status allowlist `{grilled, planned, implemented, audited, shipped}` (`:30`) differs from hspec-nuke's `{initialized, grilling, grilled, planned}` (`:17`) — the two "ticket lifecycle hooks" each define their own legal-status set with no shared registry.
  - **C — dead-weight.** "Failure semantics" section (`:144-147`) is partial-failure recovery guidance — important when triggered, dead-weight 99% of the time. Could live in companion file.

---

## 8. hspec-pr-comments-review

- Files read:
  - `hspec-pr-comments-review/SKILL.md` — 297 lines
  - companion script `hspec-pr-comments-review/scripts/fetch_unresolved_threads.py` (not read; existence noted, ~150 lines based on size).
- Purpose: post-ship PR review resolver — fetch unresolved threads, parallel investigation agents, tier-based vereditos, granular AskUserQuestion confirmation, per-fix commits + terminal round-NN.md commit.
- Flags:
  - **B — progressive disclosure.** 297 lines with Agent A / Agent B prompt skeletons inlined (`:70-103`) and the verdict-tier table + decision rules (`:120-131`) — both are stable reference data, candidates for a companion `TIERS.md` + `AGENT-PROMPTS.md`.
  - **A — duplication.** "Sempre sincronize antes de commitar" hard rule (`:274`) + Step 2 sync (`:39-46`) + anti-pattern about pushing (`:296`) are three places stating the same "working tree + remote sync" contract.
  - **A — duplication.** "Replies em pt-BR" appears in description, Linguagem section, hard rule, anti-pattern (`:3, 15-17, 275, 292`).
  - **C — dead-weight.** Description string in frontmatter (`:3`) is 600+ chars listing trigger phrases ("corrigir comentários", "endereçar feedback", "tratar reviews", etc.) — heavy SEO-style trigger bait that lives in skill load context.
  - **D — cross-skill inconsistency.** Conventional-commit type whitelist for this stage is `{fix, refactor, chore, perf}` (`:172`) + `docs` for round-NN.md (`:243`); hspec-implement-plan whitelist is `{feat, fix, refactor, test, docs, chore, perf}` (`hspec-implement-plan/SKILL.md:345`). Different stages → different whitelists, no shared definition.

---

## 9. hspec-research

- Files read:
  - `hspec-research/SKILL.md` — 122 lines
  - `hspec-research/RESEARCH-PROMPT.md` — 79 lines
- Purpose: Codex-only research gate producing RESEARCH.md (4 fixed sections). No state transition. Idempotent reuse.
- Flags:
  - **D — cross-skill inconsistency.** Asserts task status `grilled` (`hspec-research/SKILL.md:24-28`), whereas the sibling `hspec-ui-research/SKILL.md` explicitly does NOT assert any status (`hspec-ui-research/SKILL.md:29-30`). The two "research gate" siblings have divergent gating contracts.
  - **D — cross-skill inconsistency.** `state.json.research` block (`:106-114`) defines 6 fields including `skipped_reason` enum — `hspec-ui-research` does not define a parallel `state.json.ui` schema in its SKILL.md (only references `ui.required` boolean). Schema drift between siblings.
  - **A — duplication.** The "decisions.json is read-only" rule appears 3 times in 122 lines (`:16, :92, :119`).
  - **C — dead-weight.** "**`web-research` permanece intocada**" (`:122`) — boundary disclaimer that exists purely to preempt confusion; appears in 4 SKILL.md files (here, hspec-create-plan, hspec-grill, hspec-audit).

---

## 10. hspec-ship

- Files read:
  - `hspec-ship/SKILL.md` — 167 lines
  - `hspec-ship/PR-BODY-FORMAT.md` — 162 lines
  - `hspec-ship/SENTINELS.md` — 39 lines
- Purpose: turn audited task into open PR — preflight, title/body builders, sentinel-bounded LLM fills, `gh pr create`, persist `pr_url + sha`, optional Jira follow-up suggestion.
- Flags:
  - **D — cross-skill inconsistency.** "Gap consciente: ship não comita (D2)" at `:105-107` declares that hspec-ship deliberately leaves working-tree dirt for the next skill (hspec-audit Step 5/B.3) to absorb. This is the only stage skill without a terminal commit — explicit one-off divergence from the "every skill ends with commit-task.sh + assert-clean-tree.sh" convention enforced everywhere else.
  - **A — duplication.** Reentrancy branches enumerated twice — once narratively at `:43-48` (Step 2) and again as the formal 4-branch matrix at `:116-122`.
  - **C — dead-weight.** Hard rule 8 (`:140`) is a 2-line note that the Jira suggestion is non-blocking — pure defensive doc, restates Step 10 sub-step 6 (`:99-103`).
  - **B — progressive disclosure.** 167 lines is moderate, but the sentinel-fill semantics + multi-template handling could move into `SENTINELS.md` (currently only 39 lines — under-used companion).

---

## 11. hspec-ui-research

- Files read:
  - `hspec-ui-research/SKILL.md` — 111 lines
  - `hspec-ui-research/UI-RESEARCH-PROMPT.md` — 65 lines
  - `hspec-ui-research/VISUAL-COMPANION.md` — 287 lines
- Purpose: UI research gate — Codex programmatic track (background) + visual companion (foreground, brainstorming steps 2-4), synthesized into UI-RESEARCH.md.
- Flags:
  - **D — cross-skill inconsistency.** Doesn't assert status (`:29-30`); hspec-research asserts `grilled` (see above). Different gating philosophy between the two `*-research` siblings.
  - **D — cross-skill inconsistency.** Persistence model for the gate is different: hspec-research writes a 6-field `research` block to state.json (`hspec-research/SKILL.md:106-114`); hspec-ui-research only mentions `ui.required` boolean and doesn't define a parallel persistence block in its SKILL.md.
  - **B — progressive disclosure.** Companion `VISUAL-COMPANION.md` is 287 lines — actually larger than its parent SKILL.md (111 lines). Asymmetry suggests the companion may itself need a TOC or split.
  - **C — dead-weight.** "Tolerância a invocação manual" section (`:101-103`) is a 3-line edge-case note about manual invocation when `required=false` — could live in a footnote, not as a top-level section.

---

## 12. hspec-update-ticket

- Files read:
  - `hspec-update-ticket/SKILL.md` — 283 lines
- Purpose: post-ship Jira sync — generate 4-section pt-BR comment from DEBRIEFING.md, post via API, transition ticket to "Ready to Test", append-only audit log, idempotent, terminal commit.
- Flags:
  - **B — progressive disclosure.** 283 lines. Step 4 (transition resolution with cache + LLM inference + ambiguity AskUserQuestion) spans `:117-179` — clearly a self-contained sub-protocol that could live in `TRANSITION-PROTOCOL.md`.
  - **A — duplication.** Step 6 terminal-commit recipe (`:200-252`) is the SIXTH copy of the same `commit-task.sh --stage X / .commit-bodies/<stage>.md / assert-clean-tree.sh` pattern (also in hspec-grill, hspec-create-plan, hspec-audit, hspec-implement-plan, hspec-new-task).
  - **A — duplication.** Hard rule 8 (`:263`) restates the "never run git commit directly" rule that appears as a hard rule in 8 of the 14 skills.
  - **D — cross-skill inconsistency.** Uses script path `plugins/engineering/scripts/lib/commit-task.sh` (`:236, :249`) — under `scripts/lib/` — whereas every other skill calls `plugins/engineering/scripts/commit-task.sh` (no `lib/`). Either the script lives in two places or one of the paths is wrong. Same wrong path for `assert-clean-tree.sh` at `:249`.
  - **C — dead-weight.** Step 3.3 "Falha de state-write após POST bem-sucedido" (`:104-110`) is a corner-case recovery section — important when triggered, dead-weight otherwise.

---

## 13. shared (only VERDICT-FORMAT.md)

- Files read:
  - `shared/VERDICT-FORMAT.md` — 88 lines
- Purpose: shared verdict JSON schema referenced by judge-loop skills (hspec-create-plan, hspec-audit). Not a skill per se — just a contract.
- Flags:
  - **A — duplication (negative case).** This file is the *anti-duplication* asset — it exists precisely to centralize the verdict schema. Its presence is a good model for how other shared shapes (commit-protocol, jira-schemas, anti-pattern lists) could be deduplicated.
  - **B — progressive disclosure.** N/A — already a referenced sub-file at 88 lines.
  - **C — dead-weight.** Did not skim contents in detail; no flag raised on this pass.
  - **D — cross-skill inconsistency.** N/A — this is the canonical shape; mismatches would surface in the consumers, not here.

---

## 14. web-research

- Files read:
  - `web-research/SKILL.md` — 151 lines
  - `web-research/CONTRACTS.md` — 82 lines
- Purpose: multi-backend (gemini > codex > claude-internal) ad-hoc Q&A protocol; invoked opportunistically by hspec-grill, hspec-audit, hspec-create-plan. Fixed briefing input + fixed output schema (CONTRACTS.md).
- Flags:
  - **D — cross-skill inconsistency.** Frontmatter `description` (`web-research/SKILL.md:3`) names `hspec-grill, hspec-create-plan, hspec-audit` as consumers — but `hspec-create-plan/SKILL.md:411-415` explicitly states the pre-plan gate (`hspec-research`) is NOT this skill, and downgrades the consumer relationship. The description and the consumer-side docs disagree about whether web-research is a planning-phase tool. (`hspec-research/SKILL.md:15-17` reinforces the orthogonality but contradicts the description here.)
  - **A — duplication.** "Scope: ad-hoc Q&A, NOT the pre-plan research gate" disclaimer at `:12-16` is the SAME disclaimer that appears (with different wording) in hspec-create-plan's `## External web research` (`hspec-create-plan/SKILL.md:407-415`), hspec-grill's tail note (`hspec-grill/SKILL.md:336-340`), hspec-audit's tail note (`hspec-audit/SKILL.md:275-279`), and hspec-research's overview (`hspec-research/SKILL.md:15`). Five descriptions of the same boundary.
  - **B — progressive disclosure.** 151 lines is moderate; already uses `CONTRACTS.md` companion well. Mild candidate for further split: the AskUserQuestion template + backend-detection bash (`:32-66`) could be a runtime helper rather than inline docs.
  - **C — dead-weight.** "sem cascata automatica entre CLIs externas" gloss at `:123` repeats a rule already enforced by the failure-handling pseudocode 5 lines above.

---

## Synthesis — axis coverage

- **A duplication.** Surfaces in: hspec-audit, hspec-create-plan, hspec-grill, hspec-implement-plan, hspec-new-task, hspec-pr-comments-review, hspec-research, hspec-ship, hspec-update-ticket, web-research. Dominant pattern: (i) the "scripts emit en-US / translate when surfacing" boilerplate (60+ occurrences across the 14 SKILL.md files); (ii) the commit-protocol terminal-commit recipe (≥6 copies); (iii) the forbidden-subject/body anti-pattern list (4 copies).
- **B progressive-disclosure.** Surfaces in: hspec-implement-plan (576), hspec-create-plan (415), hspec-grill (340), hspec-update-ticket (283), hspec-audit (279), hspec-new-task (274), hspec-pr-comments-review (297). Seven of fourteen SKILL.md files exceed 270 lines.
- **C dead-weight.** Surfaces in: hspec-audit (architectural-ambiguity TODO), hspec-implement-plan (bootstrap caveat + reversal historical note), hspec-create-plan (lazy-migration prose), hspec-new-task (State oracle defensive section), hspec-nuke (Recovery instructions never read until needed), hspec-open-ticket (Failure semantics), hspec-pr-comments-review (giant trigger-phrase description), hspec-ship (non-blocking-Jira hard rule restating itself), hspec-ui-research (manual-invocation tolerance note), hspec-update-ticket (corner-case state-write-failure recovery), web-research (redundant cascade-disclaimer gloss).
- **D cross-skill inconsistency.** Major findings:
  - Forbidden-subject/body lists drift across hspec-audit, hspec-create-plan, hspec-grill, hspec-implement-plan (4 near-copies).
  - hspec-nuke + hspec-open-ticket bypass `commit-task.sh` with raw `git commit` AND use the legacy `[hspec/<slug>] …` prefix that every other skill abolishes.
  - hspec-ship has NO terminal commit (explicit "gap consciente"); hspec-implement-plan, hspec-audit, hspec-grill, hspec-create-plan all DO commit. Three different post-transition behaviors.
  - hspec-research asserts `grilled`; hspec-ui-research asserts nothing. The two `*-research` siblings have divergent gating.
  - hspec-research defines a 6-field `state.json.research` block; hspec-ui-research never defines a parallel `state.json.ui` block in its SKILL.md.
  - hspec-update-ticket references `plugins/engineering/scripts/lib/commit-task.sh` and `…/lib/assert-clean-tree.sh`; every other skill references the same scripts without the `lib/` segment. Either bug or undocumented path drift.
  - Conventional-commit type whitelist differs between hspec-implement-plan (`feat|fix|refactor|test|docs|chore|perf`) and hspec-pr-comments-review (`fix|refactor|chore|perf` for fixes, `docs` for the round-NN.md commit). No shared registry.
  - Jira `origin` enum is declared closed in hspec-new-task and hspec-open-ticket but never re-stated in hspec-update-ticket; lives in two of three places.

All four axes are populated with citable file:line evidence.
