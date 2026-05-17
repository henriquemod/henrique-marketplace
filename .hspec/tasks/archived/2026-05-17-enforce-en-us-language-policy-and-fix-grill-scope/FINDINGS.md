# FINDINGS: 2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope

**Generated:** 2026-05-17 | **Grilled decisions:** 8

## 1. Narrative thread

The task bundles two changes to the `engineering` plugin: codify a strict language policy for hspec artifacts, and fix a long-standing grill bug where `TASK.md` Scope In/Out remains as the `*A definir durante o grill.*` placeholder after the grill concludes.

The policy is consolidated into a single canonical document, `plugins/engineering/LANGUAGE-POLICY.md`, that mirrors the established `*-FORMAT.md` pattern (see decision #1). Every consuming `SKILL.md` carries only a short pointer to it; the rule is never duplicated inline. The artifact→language matrix is locked in decision #8: durable internal artifacts (skill bodies, format docs, scripts including their stderr, all hspec artifacts except DEBRIEFING.md, commit subjects and `.commit-bodies/*.md`, ADRs, judge verdict JSON prose) are authored in en-US; the human-facing surfaces remain pt-BR — DEBRIEFING.md, PR titles/bodies opened by `hspec-ship`, Jira ticket interactions, the agent↔user chat, `AskUserQuestion` prompt text (decision #2), and `state.json` free-text fields whose upstream source-of-truth is pt-BR (e.g. `jira.summary` mirrors the Jira ticket).

Two interesting frictions emerged. First, `AskUserQuestion` prompt text is authored inside `SKILL.md` files but is read by the human as UX — it is treated as the chat surface and stays pt-BR (decision #2). Second, the user overrode the agent's recommendation on shell-script stderr: I argued for pt-BR on the "stderr is human pedagogical UX" framing, but the user chose strict en-US for stderr too (decision #3). The consequence is concrete: hspec skill prose like `propagate the script's stderr to the user as-is` is now wrong — the agent must translate/relay script stderr into pt-BR when surfacing it to the user. That refactor of the consuming skills is open for the planner (see §3).

Retroactivity is bounded (decision #4): the policy gates new authoring only. Existing pt-BR commits, archived task artifacts, current ADRs, and `CONTEXT.md` entries are immutable archaeological evidence. Enforcement is prose-only for this task (decision #5): no regex, no language-detection, no validator added to `commit-task.sh` or `assert-clean-tree.sh`. Mechanical enforcement is deferred to a future task once the policy has settled in lived use — false-positive regex is expensive to remove later.

For the second half — the grill scope-population bug — the resolved scope finds a new home in `FINDINGS.md` via a new `## Scope (resolved)` section (decision #6) that the planner will codify in `FINDINGS-FORMAT.md`. `TASK.md` remains the immutable intake snapshot consumed by `AUDIT.md`'s 6-section causal trace; the grill's closing checklist rewrites the two `*A definir durante o grill.*` placeholder lines into a literal pointer line `_Resolved in FINDINGS.md §Scope._` (decision #7). The rewrite is two literal Edits driven by skill prose — no new script and no `grill_vault.py` subcommand.

## 2. Scope (resolved)

**In:**

- Author `plugins/engineering/LANGUAGE-POLICY.md` as the single canonical policy doc, containing the full artifact→language matrix (decision #8) and the explicit exception list (AskUserQuestion text, DEBRIEFING.md, PR text, Jira, chat, source-mirroring free-text fields).
- Add a short pointer reference to `LANGUAGE-POLICY.md` in every `SKILL.md` under `plugins/engineering/skills/` and in every `*-FORMAT.md` under those skills.
- Rewrite existing pt-BR inline guidance inside `plugins/engineering/skills/hspec-*/SKILL.md` so it stops contradicting the new policy — concretely, the three pt-BR-stderr references in `hspec-grill/SKILL.md` (lines 20, 101, 307 at the time of this grill) and equivalent occurrences in sister skills must be updated to reflect en-US stderr with agent-side translation (decision #3).
- Update `hspec-grill/SKILL.md` and `hspec-grill/FINDINGS-FORMAT.md` to specify the new `## Scope (resolved)` section in `FINDINGS.md` and the two literal `TASK.md` Edits the grill performs at conclusion (decisions #6 and #7).
- Update `hspec-new-task/SKILL.md` if needed so its `TASK.md` template's `*A definir durante o grill.*` placeholder is consistent with the new rewrite step.
- This FINDINGS.md (already in en-US with a §Scope section) is the first artifact authored under the new policy; it serves as the dogfood reference for the planner.

**Out:**

- Retroactive translation of any existing artifact (archived tasks, historical commit messages, existing ADRs, current `CONTEXT.md`, prior `DEBRIEFING.md` files that are already pt-BR per spec) — decision #4 locks this.
- Mechanical/automated enforcement of the language policy (regex in `commit-task.sh`, `langdetect` in `assert-clean-tree.sh`, hook-based validators) — decision #5 locks this.
- Changes to non-`engineering` plugins (`px-qa`, `gsd-*`, `superpowers`, etc.) — out of scope for this task; their language conventions are owned by those plugins.
- Modifying PR opener (`hspec-ship`) or Jira flows — the pt-BR ruling for those surfaces is already current behavior, not a new convention to introduce.

## 3. Out of scope (for this task)

- A `LANGUAGE-POLICY.md` linter / pre-commit hook — discussed and rejected for now (decision #5). Surface in a future task once we have a few weeks of lived experience.
- Migrating archived hspec tasks' artifacts to en-US — rejected on archaeological-evidence grounds (decision #4).
- Adding a `lang:` field to `state.json` to disambiguate per-task language overrides — not raised as a real need; the matrix is plugin-wide, not per-task.
- Splitting stderr into "debug-en-US" vs "pedagogical-pt-BR" tiers — rejected (decision #3); single en-US tier with agent-side translation.

## 4. Open for planner

- Discover the exact set of `SKILL.md` and `*-FORMAT.md` files under `plugins/engineering/skills/` that need the pointer line. The grill did not enumerate them; the planner should `grep` and produce the canonical list as part of the implementation task.
- Decide the literal phrasing of the pointer line embedded in each `SKILL.md` (e.g. `> **Language:** All durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.` vs a tighter form). Constrained: must be a single short reference, not a copy of the matrix.
- Decide where exactly inside each `SKILL.md` the pointer lands — top-of-file frontmatter region vs a dedicated `## Language` section near the bottom. The grill is agnostic; the planner should pick one shape and apply it uniformly.
- Sweep `plugins/engineering/skills/hspec-*/SKILL.md` for any prose that contradicts the new policy (e.g. `propagate the script's stderr to the user as-is`, references to "canonical pt-BR error messages" in scripts) and rewrite to reflect en-US scripts with agent-side translation. Constrained by decisions #3 and #8.
- Update `FINDINGS-FORMAT.md` to add the new `## Scope (resolved)` section (with In / Out sub-headings) as a mandatory section, immediately after `## 1. Narrative thread`. Constrained by decision #6.
- Update `hspec-grill/SKILL.md`'s closing checklist (the "When to conclude" subsection and the Step 4 enumeration) to: (a) include the two `TASK.md` Edits per decision #7, (b) place them between FINDINGS.md authoring and the `transition --to grilled` call, (c) cite decisions #6 and #7 explicitly. Constrained: no new script, no `grill_vault.py` subcommand.
- Determine whether `LANGUAGE-POLICY.md` itself needs a self-referential `Language` declaration at the top (it is meta — a doc about language, authored in en-US). Constrained: en-US per the matrix.
- Decide ordering of the en-US rewrite of contradicting prose vs the addition of the policy doc — single commit or split? Planner's call; the grill is neutral.

## 5. Suggested entry points

- `plugins/engineering/skills/hspec-new-task/SKILL.md:236` — TASK.md template that emits the `*A definir durante o grill.*` placeholder.
- `plugins/engineering/skills/hspec-grill/SKILL.md:20,101,307` — three sites currently asserting pt-BR stderr from scripts that must be updated post-policy.
- `plugins/engineering/skills/hspec-grill/SKILL.md` — the "When to conclude" subsection and Step 4 enumeration where the new `TASK.md` Edit instructions land.
- `plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md` — the format doc that needs the new `## Scope (resolved)` section.
- `plugins/engineering/skills/hspec-grill/DECISIONS-FORMAT.md`, `CONTEXT-FORMAT.md`, `ADR-FORMAT.md` — sibling format docs; their layout is the precedent for `LANGUAGE-POLICY.md`'s shape.
- `plugins/engineering/scripts/detect-pr-language.sh` — existing artifact confirming pt-BR is the canonical PR language; reference, not a modification target.
- `plugins/engineering/skills/hspec-grill/SKILL.md` "Forbidden in the commit subject and body" block — the precedent for explicit, enumerated mechanical rules; useful style reference when authoring `LANGUAGE-POLICY.md`.
