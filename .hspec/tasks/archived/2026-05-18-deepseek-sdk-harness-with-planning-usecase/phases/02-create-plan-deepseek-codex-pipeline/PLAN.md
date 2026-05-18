---
plan_id: phase-02-create-plan-deepseek-codex-pipeline
task_slug: 2026-05-18-deepseek-sdk-harness-with-planning-usecase
mode: multi-phase
phase: "02-create-plan-deepseek-codex-pipeline"
generated: 2026-05-18
iteration: 1
---

# PLAN: Phase 02 — hspec-create-plan harness pipeline (DeepSeek-v4-pro + Codex review)

## Summary

Integrates the phase-01 `llm_harness` library + `hspec harness run` CLI plus the existing `hspec research dispatch codex` into `hspec-create-plan` via an opt-in engine selector. Adds briefing builders, an orchestration shim, the AskUserQuestion at skill start, the 3-iteration PASS/REVISE/BLOCK loop, and tests. Does NOT touch phase-01 Python sources, `research-dispatch-impl.sh`, or the `web-research` skill (decisions #8, #11).

## Tasks

<task id="T-01">
  <name>Briefing builders for harness planning and Codex review</name>
  <description><![CDATA[
Add two Bash helper functions that produce the JSON briefings consumed by `hspec harness run deepseek` and `hspec research dispatch codex` from the inputs the skill already has on disk. Path:

- `plugins/engineering/scripts/lib/create-plan-harness-briefings.sh`

Sourceable library exposing two functions (do NOT execute on source):

1. `build_harness_plan_briefing TASK_SLUG PHASE_SLUG_OR_EMPTY ITERATION OUTPUT_PLAN_PATH PREV_PLAN_OR_EMPTY PREV_REVIEW_OR_EMPTY` — prints JSON to stdout.
   - Emits JSON conforming to the phase-01 briefing schema (`schema.py`): `provider="deepseek"`, `model="deepseek-v4-pro"`, `reasoning_effort="max"` (decision #1), `streaming=true`, `purpose="plan-iter-${ITERATION}"` (slug matching `[a-z0-9-]` up to 40 chars), `output_path=OUTPUT_PLAN_PATH` (absolute), `tools.allowlist_root=<repo_root>`, `tools.enabled=["read_file","list_dir","grep"]`, `tools.max_calls=64`.
   - `messages` array MUST contain:
     - one `system` message inlining the create-plan persona plus the verbatim contents of `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (loaded via `cat`) so the model emits a conformant plan;
     - one `user` message inlining `TASK.md`, `FINDINGS.md`, `decisions.json`, `ROADMAP.md` (if present), and — when `PHASE_SLUG_OR_EMPTY` is non-empty — a phase-context block plus prior phase plans;
     - when both `PREV_PLAN_OR_EMPTY` and `PREV_REVIEW_OR_EMPTY` are non-empty (iteration greater than 1), append a final `user` message containing the prior `PLAN.md` and the prior `review.json` verbatim with explicit "Address every major issue" framing.
   - Uses `jq -n --arg ... --rawfile ...` to construct the JSON safely (no string concatenation of user content).

2. `build_codex_review_briefing PLAN_PATH TASK_SLUG ITERATION` — prints JSON to stdout.
   - Emits JSON conforming to the EXISTING `research-dispatch-impl.sh` briefing schema (keys: `question`, `sub_questions`, `context`, `success_criteria`, `output_schema`).
   - `question`: a pt-BR sentence asking Codex to review the PLAN.md at PLAN_PATH following VERDICT-FORMAT.md (PASS/REVISE/BLOCK).
   - `context`: `--rawfile` inlining of `TASK.md`, `FINDINGS.md`, `decisions.json`, the target `PLAN.md`, and `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md`.
   - `success_criteria`: hard rules (frontmatter present, ids match `T-\d{2,}`, depends_on resolves, alignment with decisions/ADRs, scope discipline) lifted from `PLAN-FORMAT.md` §Hard rules and §Alignment rules.
   - `output_schema`: literal string with the JSON shape from `plugins/engineering/skills/shared/VERDICT-FORMAT.md` (verdict, issues with severity/location/problem/evidence/optional suggested_fix, summary) — Codex must answer in this shape so `hspec research verdict` validates it.

Both functions print the briefing JSON to stdout; the caller is responsible for redirecting to a file. All informational output goes to stderr. No `openai` import; pure Bash + `jq`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/create-plan-harness-briefings.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `test -f plugins/engineering/scripts/lib/create-plan-harness-briefings.sh`.
    - `bash -n plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` exits 0 (syntax-valid).
    - `grep -q 'build_harness_plan_briefing' plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` and `grep -q 'build_codex_review_briefing' plugins/engineering/scripts/lib/create-plan-harness-briefings.sh`.
    - `grep -q 'deepseek-v4-pro' plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` (D1 model id wired).
    - `grep -q 'reasoning_effort' plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` and `grep -q '"max"' plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` (D1 reasoning_effort=max).
    - `grep -q 'PLAN-FORMAT.md' plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` (format inlined into prompts).
    - `grep -q 'VERDICT-FORMAT.md\|output_schema' plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` (review briefing references verdict shape).
  ]]></verification_criteria>
</task>

<task id="T-02">
  <name>Orchestration shim: harness plan + Codex review pipeline</name>
  <description><![CDATA[
Add the orchestration shim that the skill invokes when the user picks engine B (DeepSeek+Codex). Justification for placement: inline-in-SKILL.md would couple ~150 lines of Bash to a prose document and prevent unit testing; a dedicated impl script mirrors the `research-dispatch-impl.sh` pattern already validated in this codebase. Path:

- `plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`

CLI surface (mirrors `research-dispatch-impl.sh` discipline):

```
create-plan-harness-pipeline-impl.sh OUTPUT_PLAN_PATH REVIEWS_DIR [--phase PHASE_SLUG]
```

Behavior:

1. `set -euo pipefail`; source `lib/hspec_common.sh`; source the briefings library from T-01.
2. Resolve `TASK_SLUG` from `.hspec/state.json` `.active_task` (same lookup as `research-dispatch-impl.sh`).
3. Validate that `DEEPSEEK_API_KEY` is set in env; otherwise exit 4 with a pt-BR message pointing at the env var.
4. For `iteration` in 1..3:
   - `briefing=$(mktemp)`; call `build_harness_plan_briefing` with the resolved args and redirect stdout to `$briefing`.
   - Run `hspec harness run deepseek "$briefing"` capturing stdout (the artifact path). Exit codes from the harness CLI propagate verbatim with a contextual stderr line.
   - Archive the just-written `PLAN.md` to `REVIEWS_DIR/iter-${iteration}/plan.md` for audit.
   - Build the Codex review briefing: `review_briefing=$(mktemp)`; call `build_codex_review_briefing` with stdout redirected.
   - Run `hspec research dispatch codex "$review_briefing"` capturing its stdout (the persisted review artifact path under `.hspec/tasks/SLUG/research/...`).
   - Copy the review artifact to `REVIEWS_DIR/iter-${iteration}/review.json`.
   - Validate the verdict with `hspec research verdict REVIEWS_DIR/iter-${iteration}/review.json`; on non-zero exit treat as REVISE (same rule as the existing loop in `SKILL.md` §Step 2).
   - Parse `.verdict` with `jq -r`:
     - `PASS` → echo `PASS` on stdout (sentinel) and exit 0.
     - `BLOCK` → echo `BLOCK` on stdout and exit 7 (distinct from harness/dispatcher codes); stderr surfaces the issues list.
     - `REVISE` → set `prev_plan=OUTPUT_PLAN_PATH` and `prev_review=REVIEWS_DIR/iter-${iteration}/review.json`; continue.
5. If the loop exhausts 3 iterations without PASS, echo `CAP_EXHAUSTED` on stdout and exit 8; stderr lists the accumulated review summaries so the caller (skill) can drive the existing approve/abort/one-more-round gate.

Hard rule: this script NEVER prints PLAN content to stdout — only sentinels (`PASS` / `BLOCK` / `CAP_EXHAUSTED`) and the final plan path. All chatter goes to stderr (decision #4).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - `test -x plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`.
    - `bash -n plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh` exits 0.
    - `grep -q 'set -euo pipefail' plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`.
    - `grep -q 'hspec harness run deepseek' plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`.
    - `grep -q 'hspec research dispatch codex' plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`.
    - `grep -q 'hspec research verdict' plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`.
    - `grep -nE 'iter|iteration' plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh | grep -q '3'` (cap N=3 visible).
    - `grep -q 'DEEPSEEK_API_KEY' plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`.
    - `grep -q 'PASS\|BLOCK\|CAP_EXHAUSTED' plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh`.
    - Run with zero args: `bash plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh 2>/dev/null; test $? -ne 0`.
  ]]></verification_criteria>
  <notes><![CDATA[
Placement justification: a dedicated impl script mirrors `research-dispatch-impl.sh` and lets unit tests exercise the loop in isolation. Inlining the same ~150 lines into SKILL.md prose would block testing and couple shell to documentation.
  ]]></notes>
</task>

<task id="T-03">
  <name>SKILL.md: AskUserQuestion engine selector and harness path documentation</name>
  <description><![CDATA[
Modify `plugins/engineering/skills/hspec-create-plan/SKILL.md` to add the engine-selector AskUserQuestion and document the harness path. Surgical edits only — the existing Claude+gsd-planner path stays byte-for-byte unchanged.

Insert a new section titled "Step 1.6 — Engine selector (per-execution)" AFTER the Step 1.5 Gatekeeper section and BEFORE Step 2 (the per-plan revision loop). Content:

- AskUserQuestion exactly: "Qual engine usar para gerar este plano?" with two options:
  - (A) Claude + gsd-planner (caminho legado — comportamento atual de Step 2 inalterado)
  - (B) DeepSeek-v4-pro + Codex review (harness)
- State explicitly: choice is per-execution, NOT persisted to `state.json` or any config (decision #7).
- If user picks (A): proceed to Step 2 as today (no behavioral change).
- If user picks (B): proceed to a new "Step 2-B" (added below) INSTEAD of Step 2; Step 2 remains the documented path for (A).

Insert "Step 2-B — Harness revision loop (engine B)" after Step 2. Content:

- For single-plan mode: `output_plan_path=.hspec/tasks/SLUG/PLAN.md`, `reviews_dir=.hspec/tasks/SLUG/plan-reviews`. For multi-phase: `output_plan_path=.hspec/tasks/SLUG/phases/NN-PHASE/PLAN.md`, `reviews_dir=.hspec/tasks/SLUG/phases/NN-PHASE/plan-reviews` (per-phase, identical to today).
- Invoke `plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh "$output_plan_path" "$reviews_dir" [--phase PHASE_SLUG]`. The shim drives the 3-iteration PASS/REVISE/BLOCK loop internally (decision #9).
- Inspect the shim's stdout sentinel:
  - `PASS` → proceed to Step 3 (commit) unchanged.
  - `BLOCK` → reuse the existing After-BLOCK AskUserQuestion block from Step 2 verbatim (re-grill / accept / cancel — cite `plugins/engineering/shared/GATES.md` for the user-gate pattern).
  - `CAP_EXHAUSTED` → reuse the existing "After iteration 3 without PASS" AskUserQuestion block verbatim (continuar / abortar / mais 1 round).
- Hard rule (added): the orchestrator MUST NOT cat/read the generated `PLAN.md` for synthesis — Codex review reads it directly from disk (decision #4). Add this as a new bullet under the existing Hard rules section.
- Reference: `PLAN-FORMAT.md` and `plugins/engineering/skills/shared/VERDICT-FORMAT.md` (no edits to either — verdict shape already fits, see T-04).

Also update the file's front-matter `description` to mention the engine selector (Claude+gsd-planner vs DeepSeek+Codex) so the trigger surface reflects the new capability. Do NOT add new `required_reading` entries that don't exist; cite existing files only.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria><![CDATA[
    - `grep -q 'Step 1.6' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'Step 2-B' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'DeepSeek-v4-pro' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'Codex review' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'create-plan-harness-pipeline-impl.sh' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'per-execution\|por execução\|por execucao' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'CAP_EXHAUSTED\|3 iterações\|3 iteracoes' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - The existing Step 2 revision-loop block (search anchor `For iteration N in 1..3`) remains present and unchanged in semantic shape: `grep -q 'For iteration N in 1..3' plugins/engineering/skills/hspec-create-plan/SKILL.md` AND `grep -q 'plan-feasibility-judge' plugins/engineering/skills/hspec-create-plan/SKILL.md` AND `grep -q 'plan-alignment-judge' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
  ]]></verification_criteria>
</task>

<task id="T-04">
  <name>Confirm VERDICT-FORMAT.md fits Codex review case (no-edit decision)</name>
  <description><![CDATA[
Decision: `plugins/engineering/skills/shared/VERDICT-FORMAT.md` already covers the Codex review case verbatim — its PASS/REVISE/BLOCK semantics, severity ladder (blocker/major/minor), and field rules (location/problem/evidence/suggested_fix/summary) are exactly what the review briefing's `output_schema` will demand. NO EDIT.

This task is a documentation-only artifact: add a short note (5 lines or fewer) to `plugins/engineering/skills/hspec-create-plan/SKILL.md` under a new heading `## References` (or append to the existing references block if one already exists) pointing to `plugins/engineering/skills/shared/VERDICT-FORMAT.md` as the canonical schema BOTH for the existing plan judges AND for the new Codex review path. This documents the no-edit decision in-tree so future readers find it.

Do NOT modify `VERDICT-FORMAT.md`. Do NOT add new schema variants.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria><![CDATA[
    - `git diff --stat plugins/engineering/skills/shared/VERDICT-FORMAT.md` shows zero changes (file untouched).
    - `grep -q 'VERDICT-FORMAT' plugins/engineering/skills/hspec-create-plan/SKILL.md` (reference cited).
    - `grep -q 'Codex' plugins/engineering/skills/hspec-create-plan/SKILL.md` (review path mentioned).
  ]]></verification_criteria>
  <notes><![CDATA[
Captures the explicit no-edit decision called for in the phase-02 scope. If during implementation a real shape mismatch is discovered, escalate via a new decision rather than silently editing VERDICT-FORMAT.md (which is shared with debriefing judges and plan judges).
  ]]></notes>
</task>

<task id="T-05">
  <name>Smoke and lint tests for the harness pipeline shim</name>
  <description><![CDATA[
Add pure-Bash smoke tests under `plugins/engineering/scripts/tests/`. The codebase pattern is plain Bash test scripts invoked under `set -euo pipefail` returning non-zero on failure. Create:

- `plugins/engineering/scripts/tests/test_create_plan_harness_pipeline.sh` (executable):
  1. Lint: `bash -n` on T-01's library and T-02's shim — expect exit 0.
  2. Arg-count: invoke the shim with no args; expect non-zero exit.
  3. Missing env: with `DEEPSEEK_API_KEY` unset, invoke the shim with valid arg shapes and expect exit 4 plus a pt-BR stderr message mentioning `DEEPSEEK_API_KEY`.
  4. Briefing builder happy path: source T-01's library; call `build_harness_plan_briefing test-slug "" 1 /tmp/plan.md "" ""` against a synthetic `.hspec/tasks/test-slug/` fixture (mkdir + dummy TASK.md/FINDINGS.md/decisions.json) and pipe through a jq predicate asserting `.provider=="deepseek"`, `.model=="deepseek-v4-pro"`, `.reasoning_effort=="max"`, and the messages array has at least 2 entries. Cleanup fixture afterwards.
  5. Codex review briefing builder: call `build_codex_review_briefing /tmp/plan.md test-slug 1` (with `/tmp/plan.md` a non-empty dummy file) and assert via jq that `.question`, `.success_criteria`, `.output_schema` keys exist with the expected types matching the `research-dispatch-impl.sh` schema.

- `plugins/engineering/scripts/tests/test_skill_body_lint.sh` (executable):
  1. Assert `Step 1.6` appears exactly once in `SKILL.md`.
  2. Assert `Step 2-B` appears exactly once.
  3. Assert the old Step 2 block is still present (anchor `For iteration N in 1..3`).
  4. Assert the file's YAML front-matter `description:` mentions an engine-selector keyword.

Both scripts must run offline (no network, no DeepSeek call, no `codex` invocation). The live integration test against DeepSeek is OUT of scope here (covered by phase-01 T-10).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_create_plan_harness_pipeline.sh
    - plugins/engineering/scripts/tests/test_skill_body_lint.sh
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria><![CDATA[
    - `test -x plugins/engineering/scripts/tests/test_create_plan_harness_pipeline.sh`.
    - `test -x plugins/engineering/scripts/tests/test_skill_body_lint.sh`.
    - `bash -n plugins/engineering/scripts/tests/test_create_plan_harness_pipeline.sh` exits 0.
    - `bash -n plugins/engineering/scripts/tests/test_skill_body_lint.sh` exits 0.
    - With `DEEPSEEK_API_KEY` unset: `env -u DEEPSEEK_API_KEY bash plugins/engineering/scripts/tests/test_create_plan_harness_pipeline.sh` exits 0 (test passes by EXPECTING the shim's exit 4).
    - `bash plugins/engineering/scripts/tests/test_skill_body_lint.sh` exits 0.
    - `grep -q 'deepseek-v4-pro' plugins/engineering/scripts/tests/test_create_plan_harness_pipeline.sh` (model assertion present).
  ]]></verification_criteria>
</task>

<task id="T-06">
  <name>BLOCK and cap-exhaust branch tests via stubbed sub-commands</name>
  <description><![CDATA[
Add `plugins/engineering/scripts/tests/test_pipeline_branches.sh` (executable) that exercises the loop branches (PASS, REVISE then PASS, REVISE three times leading to CAP_EXHAUSTED, BLOCK) without contacting any real LLM. Strategy: prepend a temp directory to `PATH` containing a stub `hspec` script that intercepts `harness run deepseek`, `research dispatch codex`, and `research verdict`.

Stub behavior matrix (each scenario is its own test case in the script, using a counter file under a `mktemp -d` working dir):

- `harness run deepseek BRIEFING` stub: read the briefing path, `touch` the `output_path` extracted via `jq -r '.output_path'`, write a minimal valid `PLAN.md` (frontmatter plus one `<task id="T-01">` block with all required children — use a heredoc with CDATA so the parser will accept it) to it, echo the path on stdout, exit 0.
- `research dispatch codex BRIEFING` stub: write a `review.json` to a temp path containing the verdict dictated by an env var `STUB_VERDICT_SEQ` (CSV like `REVISE,REVISE,PASS` — index advances per call via a counter file); echo the path on stdout; exit 0.
- `research verdict PATH` stub: always exit 0 (the JSON shape is verbatim from `VERDICT-FORMAT.md` so it's by construction valid).

Test cases:
1. `STUB_VERDICT_SEQ=PASS` → shim prints `PASS`, exit 0.
2. `STUB_VERDICT_SEQ=REVISE,PASS` → shim prints `PASS`, exit 0, and `REVIEWS_DIR/iter-2/review.json` exists.
3. `STUB_VERDICT_SEQ=REVISE,REVISE,REVISE` → shim prints `CAP_EXHAUSTED`, exit 8, and iter-1/iter-2/iter-3 directories all exist.
4. `STUB_VERDICT_SEQ=BLOCK` → shim prints `BLOCK`, exit 7.

Set `DEEPSEEK_API_KEY=stub` so the env-gate check passes. All sub-commands are intercepted via PATH; no network.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_pipeline_branches.sh
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria><![CDATA[
    - `test -x plugins/engineering/scripts/tests/test_pipeline_branches.sh`.
    - `bash -n plugins/engineering/scripts/tests/test_pipeline_branches.sh` exits 0.
    - `bash plugins/engineering/scripts/tests/test_pipeline_branches.sh` exits 0 (all four scenarios pass).
    - `grep -q 'STUB_VERDICT_SEQ' plugins/engineering/scripts/tests/test_pipeline_branches.sh`.
    - `grep -q 'CAP_EXHAUSTED' plugins/engineering/scripts/tests/test_pipeline_branches.sh` and `grep -q 'BLOCK' plugins/engineering/scripts/tests/test_pipeline_branches.sh`.
    - `grep -nE 'curl|wget|api\.deepseek\.com' plugins/engineering/scripts/tests/test_pipeline_branches.sh` returns no matches (offline).
  ]]></verification_criteria>
</task>

<task id="T-07">
  <name>Conditional CHANGELOG and trigger-surface alignment</name>
  <description><![CDATA[
Two-step doc alignment, both conditional:

1. CHANGELOG: check if `CHANGELOG.md` exists at the repo root via `test -f CHANGELOG.md`. If it EXISTS, prepend a brief entry under a new or current "Unreleased" section noting "hspec-create-plan: opt-in engine selector adding DeepSeek-v4-pro plus Codex review pipeline (no behavior change to the legacy path)". If it does NOT exist, do nothing — explicitly do not create one (phase-02 scope: "if no CHANGELOG.md exists, do nothing").

2. SKILL trigger surface: verify the SKILL.md `description:` front-matter field (already touched in T-03) lists at least one bilingual trigger phrase mentioning the harness path, e.g., "usar deepseek+codex no plano" / "use deepseek harness for the plan". If T-03 already added it, this task is a verification-only pass.

No new docs files created. No edits to ADRs (none exist).
  ]]></description>
  <files_to_touch>
    - CHANGELOG.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria><![CDATA[
    - Conditional check passes: when `CHANGELOG.md` exists at repo root, `grep -q 'engine selector\|DeepSeek' CHANGELOG.md` returns 0; when it does not exist, no file is created (the test command `test -f CHANGELOG.md || true` is the gate).
    - `grep -q 'deepseek\|DeepSeek' plugins/engineering/skills/hspec-create-plan/SKILL.md` (trigger surface mentions engine).
    - `git status --porcelain CHANGELOG.md 2>/dev/null | wc -l` returns 0 (untouched, file absent) OR 1 (modified, file present and edited) — both outcomes are acceptable per the conditional rule.
  ]]></verification_criteria>
  <notes><![CDATA[
The verification_criteria intentionally permits both outcomes for CHANGELOG.md because phase-02 scope is explicit about the conditional. Implementer reads the disk truth and acts accordingly.
  ]]></notes>
</task>
