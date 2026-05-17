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
