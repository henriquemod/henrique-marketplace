---
plan_id: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co/phase-01
task_slug: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co
mode: multi-phase
phase: 01-extract-research-gate-to-sibling-skill
generated: 2026-05-17
iteration: 1
---

# PLAN — Phase 01: Extract research gate to sibling skill `/engineering:hspec-research`

## Summary

This phase implements decision D9 retroactively: extract the inline Step 1.5 research gate currently embedded in `plugins/engineering/skills/hspec-create-plan/SKILL.md` into a standalone sibling skill `hspec-research`, preserving end-to-end behaviour. The new skill is invoked manually here; the gatekeeper wiring that makes `hspec-create-plan` block on it lives in phase 03. The existing `RESEARCH-PROMPT.md` moves to the new skill (copy + delete); the inline Step 1.5 section in `hspec-create-plan/SKILL.md` is replaced by a stub paragraph that points users to the new skill (phase 03 will rewrite the stub into the gatekeeper invocation).

Honored decisions: D3 (flat top-level `state.json.research` block; `required: bool`), D9 (extract this gate in this task), D10 (no shared base skill; `research-dispatch.sh` remains shared infra), D11 (skill does NOT transition task status — remains in `grilled`).

## Tasks

<task id="T-01">
  <name>Create skill directory and move RESEARCH-PROMPT.md</name>
  <description><![CDATA[
Create the new skill directory `plugins/engineering/skills/hspec-research/` and move (git mv) the existing `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` file into it at `plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md`. The prompt content is unchanged in this task — it is the canonical Codex briefing for the research gate per FINDINGS section 4 (entry points) and is reused by hspec-research from its new home. Use `git mv` so history is preserved. After this task, the file no longer exists at the old path.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md
    - plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - File `plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md` exists and is non-empty.
    - File `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` no longer exists.
    - `git log --follow plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md` shows pre-move history (history preserved).
    - Content of the moved file is byte-identical to the previous version at the old path (diff between HEAD~1 and HEAD on the moved blob is empty).
  </verification_criteria>
  <notes><![CDATA[
Entry point: FINDINGS section 4 explicitly names this file as the prompt to relocate. Honors D9 (full migration in this task) and D10 (each skill carries its own Codex prompt — no shared prompt across gates).
  ]]></notes>
</task>

<task id="T-02">
  <name>Author hspec-research SKILL.md (standalone skill)</name>
  <description><![CDATA[
Write `plugins/engineering/skills/hspec-research/SKILL.md` as a self-contained skill that performs exactly the research-gate behaviour currently inline in Step 1.5 of `hspec-create-plan/SKILL.md`. Required content, mirroring the existing Step 1.5 sections faithfully (NOT a rewrite — a relocation with surface adjusted for being its own skill):

1. YAML frontmatter at top with `name: hspec-research` and a one-line `description:` that mentions: Codex-only research gate, produces RESEARCH.md, manual invocation in this phase, future-gatekept by hspec-create-plan.

2. Overview paragraph stating: this skill is a satellite producer of `RESEARCH.md`; it does NOT transition task status (honors D11 — task stays in `grilled` throughout); the existing `web-research` skill remains intact and orthogonal (ad-hoc multi-backend Q&A, distinct purpose).

3. Pre-conditions: requires active task (read `.hspec/state.json` for `active_task`); requires status `grilled` (assert via `plugins/engineering/scripts/hspec-state.sh assert --expect grilled`). NO transition is performed by this skill — D11.

4. Skill parameters mirroring current Step 1.5: `--research` (force re-run, backup existing RESEARCH.md to `RESEARCH.md.bak.<UTC-ISO>`) and `--skip-research` (bypass). NOTE: the `--skip-research` *gatekeeper bypass flag* used by hspec-create-plan is added in phase 03; here the same flag name is documented as the skill's own bypass for symmetry.

5. Algorithm — reproduce verbatim (modulo skill-context rewording) the 5 steps from the current Step 1.5 of `hspec-create-plan/SKILL.md` (reuse-by-default; explicit bypass; auto-detect `### Needs external research` marker via the awk pseudocode; briefing JSON assembly with the deterministic file list including TASK.md, FINDINGS.md, decisions.json, optional CONTEXT.md, optional `docs/adr/*.md` glob; dispatcher invocation `plugins/engineering/scripts/research-dispatch.sh codex <briefing.json> --reasoning-effort medium`). Context path inside the briefing changes from `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` to `plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md` (new home from T-01).

6. RESEARCH.md output contract: the same 4 fixed sections (Contexto externo, Pegadinhas e armadilhas, Analise de codebase, Recomendacoes para o planner) and provenance tags `[VERIFIED]` / `[CITED]` / `[ASSUMED]`. RESEARCH.md is written to `.hspec/tasks/<slug>/RESEARCH.md`. Research NEVER mutates `decisions.json` — divergences go into the optional `Recomendacoes para revisitar no grill` sub-section.

7. Failure handling: AskUserQuestion in pt-BR with 3 options (Reexecutar / Seguir sem research / Abortar). Default-safe: Abortar. On abort, the skill exits without touching task status (D11).

8. Persistence in state.json: write the 6-field flat top-level `research` block per D3 schema documented in `hspec-state.sh` (status one of completed | skipped | failed | not-needed; ran_at; backend; model; reasoning_effort; skipped_reason). This is the SAME schema currently produced by the inline Step 1.5 (already partially modeled in `hspec-state.sh` lines 31-36) — do NOT add a `required` boolean here (that field is introduced by phase 03 grill heuristics; phase 01 only consumes/produces the 6 historical fields).

9. Hard rules section repeating: NO decisions.json mutation; NO task-status transitions; RESEARCH.md is the single output artifact; web-research skill is untouched.

The SKILL.md MUST be self-contained (a user can `/engineering:hspec-research` manually with no other input and the skill runs end-to-end). Do NOT add any block-on-missing-RESEARCH.md gatekeeper logic — that lives in phase 03 inside `hspec-create-plan`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-research/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - File `plugins/engineering/skills/hspec-research/SKILL.md` exists with YAML frontmatter containing `name: hspec-research`.
    - `grep -q 'research-dispatch.sh' plugins/engineering/skills/hspec-research/SKILL.md` (dispatcher referenced).
    - `grep -q 'plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md' plugins/engineering/skills/hspec-research/SKILL.md` (references the moved prompt at its NEW path).
    - `grep -q 'Needs external research' plugins/engineering/skills/hspec-research/SKILL.md` (marker detection preserved).
    - `grep -q 'Contexto externo' plugins/engineering/skills/hspec-research/SKILL.md` and the other three section names also appear (4-section output contract preserved).
    - `grep -qE 'VERIFIED|CITED|ASSUMED' plugins/engineering/skills/hspec-research/SKILL.md` (provenance tags preserved).
    - `grep -q 'hspec-state.sh assert --expect grilled' plugins/engineering/skills/hspec-research/SKILL.md` (pre-condition gate preserved).
    - SKILL.md does NOT contain any `hspec-state.sh transition` invocation (honors D11 — no status transitions).
    - SKILL.md does NOT mutate decisions.json — grep that any mention of decisions.json is qualified as read-only / no-mutation.
  </verification_criteria>
  <notes><![CDATA[
Honors D3 (6-field flat schema unchanged in this phase), D9 (extract here), D10 (skill carries its own prompt; dispatch script is the only shared infra), D11 (no status transitions). The `required` boolean from D3 is intentionally deferred to phase 03 because it depends on the grill heuristic landing — phase 01 preserves current behaviour exactly.
  ]]></notes>
</task>

<task id="T-03">
  <name>Replace Step 1.5 in hspec-create-plan with a deprecation stub pointing to the sibling skill</name>
  <description><![CDATA[
Edit `plugins/engineering/skills/hspec-create-plan/SKILL.md`: remove the entire `## Step 1.5 — Research gate (pre-planning)` section (lines ~94-186 of the current file, including sub-headings `### Parametros da skill`, `### Algoritmo`, `### Contrato de saida do Codex (RESEARCH.md)`, `### Tratamento de falha`, `### Persistencia em state.json`) and replace it with a short stub paragraph that:

- States that the research gate was extracted to the standalone `/engineering:hspec-research` sibling skill (link/reference its path: `plugins/engineering/skills/hspec-research/SKILL.md`).
- Documents that, in this phase (01), `hspec-create-plan` does NOT auto-invoke the sibling skill; users must run `/engineering:hspec-research` manually before `/engineering:hspec-create-plan` when external research is needed.
- Notes explicitly that phase 03 of this task introduces the gatekeeper that will block `hspec-create-plan` when `state.json.research.required` is true and `RESEARCH.md` is missing.
- Removes references to `RESEARCH-PROMPT.md` from inside `hspec-create-plan/` (the file no longer lives here per T-01).

ALSO update the existing `### External web research` section near the bottom of `hspec-create-plan/SKILL.md` (currently around lines 424-432) so that bullet 1 ("Research gate pre-plan (Step 1.5)") is rewritten to point at the sibling skill instead of describing an inline step. Bullet 2 about `web-research` skill stays unchanged (orthogonal, per FINDINGS).

Do NOT remove or alter Steps 1, 2, 3, 4, or any other section. Do NOT introduce `check-gates.sh`, `--skip-research` CLI flag handling, or any gatekeeper logic — those are phase 03. The flag list documented elsewhere in the file (currently none for research-skip at the create-plan level) is unchanged.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `grep -c '## Step 1.5' plugins/engineering/skills/hspec-create-plan/SKILL.md` returns 0 (heading removed).
    - `grep -q 'hspec-research' plugins/engineering/skills/hspec-create-plan/SKILL.md` (stub mentions the new skill).
    - `grep -q 'RESEARCH-PROMPT.md' plugins/engineering/skills/hspec-create-plan/SKILL.md` returns no match (or only inside the stub explicitly referencing the new path under `hspec-research/`).
    - `grep -q 'research-dispatch.sh' plugins/engineering/skills/hspec-create-plan/SKILL.md` returns no match (dispatcher no longer invoked from inside hspec-create-plan — it is called by hspec-research now).
    - `grep -q 'Step 1 — Decomposition' plugins/engineering/skills/hspec-create-plan/SKILL.md` (Step 1 still present — non-targets untouched).
    - `grep -q 'Step 2 — Per-plan revision loop' plugins/engineering/skills/hspec-create-plan/SKILL.md` (Step 2 still present).
    - `grep -q 'Step 3' plugins/engineering/skills/hspec-create-plan/SKILL.md` and Step 4 likewise present.
    - The phase-03-only tokens MUST NOT appear yet: `grep -q 'check-gates.sh' plugins/engineering/skills/hspec-create-plan/SKILL.md` returns no match; `grep -q 'state.json.research.required' plugins/engineering/skills/hspec-create-plan/SKILL.md` returns no match (the stub may *describe* phase 03 in prose but must not wire it).
  </verification_criteria>
  <notes><![CDATA[
The stub is intentionally minimal — phase 03 will fully rewrite this region into the gatekeeper invocation that consumes `check-gates.sh` and reads `state.json.research.required`. Keeping the stub small minimizes churn between phases.
  ]]></notes>
</task>

<task id="T-04">
  <name>Manual end-to-end smoke verification of the extracted skill</name>
  <description><![CDATA[
Document a smoke-test recipe and execute it manually to confirm that the extracted `/engineering:hspec-research` skill reproduces the prior inline behaviour end-to-end on a task that has a `### Needs external research` marker. This task is verification-only (no production code changes); it adds a brief checklist to the phase plan-review artifact and confirms the flow works.

Concretely:

1. Pick an existing test/fixture task under `.hspec/tasks/` that contains a `### Needs external research` sub-section under `## Open for planner` (or create a throwaway scratch task in a non-tracked dir). The current task (`2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co`) qualifies — its FINDINGS.md has `### Needs external research` content.

2. With that task as `active_task` and status `grilled`, run `/engineering:hspec-research` manually and verify:
   - It asserts `grilled` (pre-condition gate passes; D11 honored — status stays `grilled` after the skill returns).
   - It assembles the briefing using `RESEARCH-PROMPT.md` from the NEW path (`plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md`).
   - It invokes `plugins/engineering/scripts/research-dispatch.sh codex` (or, if Codex is unavailable in the dev sandbox, the failure handler offers the 3-option AskUserQuestion).
   - On success, `.hspec/tasks/<slug>/RESEARCH.md` exists with the 4 fixed sections.
   - `.hspec/tasks/<slug>/state.json` has a flat top-level `research` block with the 6 D3 fields populated.
   - Task status in `state.json` did NOT change (still `grilled`).

3. Record the smoke-test outcome (PASS / partial / fail with notes) inline in the phase plan-review iteration directory as `phases/01-extract-research-gate-to-sibling-skill/plan-reviews/iter-N/smoke.md` once this PLAN is implemented; until then, this task is a placeholder so the implementer knows it is required.

This is a non-blocking verification task — its purpose is to catch regressions between the inline gate and the extracted skill before phase 02/03 start consuming the new skill.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co/phases/01-extract-research-gate-to-sibling-skill/plan-reviews/iter-1/smoke.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - The smoke.md file exists and lists the 6 checks from this task's description, each marked PASS / SKIP-with-reason / FAIL.
    - At minimum the first three checks (pre-condition assertion, briefing path correctness, state.json schema match) are PASS — these do not require Codex network access and are deterministic.
    - If Codex is unavailable, checks 4-6 may be marked SKIP-with-reason `codex-unavailable-in-sandbox`; but the failure-handler AskUserQuestion path MUST have been exercised and noted.
    - Task status before and after the manual run is `grilled` in `.hspec/tasks/[slug]/state.json` (verify via `plugins/engineering/scripts/hspec-state.sh get`).
  </verification_criteria>
  <notes><![CDATA[
This task is the regression net for the extraction. Phase 02/03 build on top of `hspec-research`; if the smoke test reveals a behaviour delta, fix it here before those phases start consuming the new skill. Honors D11 explicitly (status unchanged) and D9 (full migration verified end-to-end in this same task).
  ]]></notes>
</task>
