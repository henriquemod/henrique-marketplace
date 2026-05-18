# AUDIT: 2026-05-18-deepseek-sdk-harness-with-planning-usecase

**Audited:** 2026-05-18
**Status:** audited
**Commits:** 19 (range: b868400..3e0439f)

## 1. Intent

> Quero começar a emprorar o uso de sdks como o da OpenAI em combinação com a API do deepseek para tirar proveito do modelos deepseek-v4-flash e deepseek-v4-pro (ambos com suporte a reasoning). Hoje ja temos scripts py entao acho que podemos usar python para criar o SDK + API DeepSeek + Harness proprio focado no objetivo desse framework, a ideia serai ter a funcação dessa estrutura e ja ter o primeiro usacase que seria na etapa de planejamento, podemos usar o deepseek-v4-pro com reasoning para criar um plano e depois para validar esse plano dai usamos o codex com o gpt.5-5 para revisar ele

Goal summary: build a provider-agnostic Python harness (`llm_harness`) sitting on the OpenAI-compatible SDK with DeepSeek as the first provider, and wire it into `hspec-create-plan` as an opt-in engine that drives DeepSeek-v4-pro planning + Codex review through a 3-iteration PASS/REVISE/BLOCK loop.

Scope (from TASK.md, resolved in FINDINGS §2):
- **In:** `plugins/engineering/shared/lib/llm_harness/` package, `hspec harness run` CLI, DeepSeek provider config, reasoning-trace normalization, read-only fs tools, artifact-first output contract, per-invocation run dirs, 3-channel streaming, `hspec-create-plan` AskUserQuestion + 3-iteration loop using `hspec research dispatch codex`.
- **Out:** write tools / edit protocol, sandbox / arbitrary bash, subagent dispatch framework, eval framework, file-based provider override, migration of `engineering:web-research`, automatic hspec-audit of trajectory/telemetry, Codex as harness provider.

## 2. Grill phase

**Decisions locked:** 14 (see `decisions.json`, phase=grill)

- #1: DeepSeek SDK + endpoint + model catalog — official `openai` SDK against `https://api.deepseek.com` with `DEEPSEEK_API_KEY`, primary models `deepseek-v4-pro`/`deepseek-v4-flash`; legacy aliases excluded.
- #2: Provider-agnostic harness — three-layer architecture (harness / provider config / model string); DeepSeek is just the first registered provider.
- #3: Operational definition of "harness" + MVP core (8 components) vs. out-of-scope (write tools, edit protocol, sandbox, subagent framework, eval framework).
- #4: Artifact-first output contract — caller declares `output_path`, harness writes deterministically, stdout prints only the path; orchestrator is forbidden from reading the artifact.
- #5: Two-layer delivery — Python module under `plugins/engineering/shared/lib/llm_harness/` plus thin `harness-dispatch-impl.sh` CLI; public `harness.run(briefing) -> output_path`.
- #6: Provider config hardcoded in `providers.py`; API key always sourced from `os.environ`; file-based override deferred.
- #7: Integration via per-execution AskUserQuestion at start of `hspec-create-plan` offering Claude+gsd-planner (legacy) vs. DeepSeek+Codex (harness).
- #8: Codex review invoked via existing `hspec research dispatch codex`, NOT as a harness provider — asymmetric adapter rejected.
- #9: N=3 PASS/REVISE/BLOCK revision loop following `VERDICT-FORMAT.md`; BLOCK aborts; cap-exhaust surfaces accumulated reviews.
- #10: Per-invocation runs at `.hspec/tasks/<slug>/runs/<utc-ts>-<purpose>/` with `trajectory.jsonl`, `telemetry.jsonl`, materialized artifact, `live.txt`; audit consumer deferred.
- #11: Coexist with `engineering:web-research` dispatcher — no migration, no fourth backend.
- #12: Module named `llm_harness`; CLI keeps short `hspec harness run`.
- #13: Reasoning trace persisted as first-class `trajectory.jsonl` event, never inlined in artifact or stdout; normalization lives in `reasoning.py`.
- #14: 3-channel streaming — stdout (path only), stderr (live-tail human-readable), `live.txt` mirror.

**Glossary deltas (CONTEXT.md):** no changes (no CONTEXT.md authored for this task).

**ADRs created:** no ADRs created.

**Open-for-planner items deferred:** 8 (see FINDINGS.md §4 — file layout internals, briefing JSON schema details, run-dir purpose slug rules, CLI exit codes / error JSON / help text, `live.txt` format details, integration slot inside `hspec-create-plan`, test framework conventions, BLOCK failure UX).

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, phase=planning) — *No planning-phase decisions; all open-for-planner items were resolved inside the per-phase PLAN.md without requiring a new locked decision.*

**Plan mode:** multi-phase (2 phases — `01-llm-harness-library-and-cli`, `02-create-plan-deepseek-codex-pipeline`).

**Iterations to PASS:** 1 of max 3 per phase.

- Phase 01 `plan-reviews/iter-1/`: both `feasibility.json` (PASS, 10 well-formed tasks T-01..T-10 with no cycles) and `alignment.json` (PASS with one *minor* issue — T-06 default `reasoning_effort='high'` vs. decision #1's `'max'`; left as caller responsibility, addressed by phase-02 briefing builder).
- Phase 02 `plan-reviews/iter-1/`: both `feasibility.json` and `alignment.json` PASS with zero issues; 7 tasks T-01..T-07; phase-01 contracts consumed verbatim.

**Open-for-planner items resolved vs. still open:** all 8 FINDINGS §4 items resolved inside the two PLAN.md files (briefing schema in phase-01 T-01, run-dir purpose slug regex in T-01, CLI exit codes in T-07, `live.txt` format in T-05, skill integration slot at "Step 1.6" in phase-02 T-03, test framework chosen as `pytest` + plain Bash, BLOCK UX delegated to existing After-BLOCK gate). None left open.

## 4. Implementation phase

**Decisions locked:** 2 (see `decisions.json`, phase=implementation)

- #15: Phase 01 T-06 consolidated 4 minor deviations — `tokens_in/tokens_out=0` placeholder (streaming without `include_usage`); `allowlist_root` default `os.getcwd()` when absent in briefing; `output_schema` validation reduced to JSON-parse + type check (no `jsonschema` dep); `shutil.copy2` to `run_dir.path` with silent failure (primary `output_path` is authoritative).
- #16: Phase 02 T-07 executed as verification-only no-op by design — `CHANGELOG.md` absent at repo root (conditional rule "do nothing"); trigger surface already aligned via T-03's SKILL.md description edit.

**Waves executed:** 10 total (5 in phase 01, 5 in phase 02), legacy sequential-on-main lane (`use_worktrees=false`), Claude subagents.

- Phase 01: W1 [T-01]; W2 [T-02, T-03, T-04, T-05]; W3 [T-06, T-09]; W4 [T-07, T-10]; W5 [T-08].
- Phase 02: W1 [T-01]; W2 [T-02]; W3 [T-03, T-06]; W4 [T-04, T-05, T-07].

**Verifier findings:** all minor — decisions #15 and #16 captured them inline. No major deviations, no inline BLOCK from the verifier, no user-paused steps.

**Commits:**

```
3e0439f chore(harness-plan): close implementation stage
ede60a8 chore(create-plan): verify trigger surface and conditional changelog
0dc7a41 test(create-plan): smoke + skill lint for harness pipeline
6f7cb32 docs(create-plan): cite VERDICT-FORMAT as canonical schema
0b6614a test(create-plan): stubbed branch coverage for harness pipeline
c38eea2 docs(create-plan): engine selector and harness loop in SKILL.md
adfa4a0 feat(create-plan): orchestration shim for harness+codex pipeline
88346d3 feat(create-plan): briefing builders for harness planner and codex re...
41ff883 feat(hspec): wire harness namespace into the dispatcher
a29b7a7 test(llm-harness): gated live integration against DeepSeek
2870bb3 feat(llm-harness): bash dispatch wrapper for the harness CLI
0309175 test(llm-harness): unit coverage for schema, providers, and reasoning
1a32b6d feat(llm-harness): agent loop with streaming, tool dispatch, and retry
62c2955 feat(llm-harness): trajectory, telemetry, and 3-channel streaming
fe7e25a feat(llm-harness): read-only fs tools with path allowlist
bfb6c3a feat(llm-harness): normalize DeepSeek reasoning traces
6c257e0 chore(hspec): sync state.json + disable worktrees toggle
3c63d14 feat(llm-harness): register DeepSeek provider with capabilities
93bba32 chore(llm-harness): scaffold package with briefing schema
```

## 5. Causal trace

Phase 01 — `llm_harness` library + CLI (intent: provider-agnostic harness with DeepSeek as first provider):

- `plugins/engineering/shared/lib/llm_harness/__init__.py` + `schema.py` → phase-01 T-01 → grill #5 (delivery shape), #12 (module name) → intent "Python library + CLI".
- `plugins/engineering/shared/lib/llm_harness/providers.py` → phase-01 T-02 → grill #1 (DeepSeek endpoint/model), #2 (provider-agnostic shape), #6 (hardcoded registry, env-only key) → intent "DeepSeek as first configured provider".
- `plugins/engineering/shared/lib/llm_harness/reasoning.py` → phase-01 T-03 → grill #13 (reasoning trace normalization + multi-turn resend rule), #1 (DeepSeek `reasoning_content` shape) → intent "leverage reasoning models".
- `plugins/engineering/shared/lib/llm_harness/tools/fs.py` + `tools/__init__.py` → phase-01 T-04 → grill #3 (MVP core: read-only fs tools, path allowlist) → intent "informed plan from code reads, no writes".
- `plugins/engineering/shared/lib/llm_harness/trajectory.py` + `telemetry.py` → phase-01 T-05 → grill #10 (per-invocation run dirs), #13 (reasoning event), #14 (3-channel streaming with `live.txt`) → intent "observability and replay".
- `plugins/engineering/shared/lib/llm_harness/loop.py` → phase-01 T-06 → grill #3 (tool dispatch loop), #4 (artifact-first output contract), #13 (reasoning event persistence), #14 (stdout discipline); implementation #15 (4 minor deviations) → intent "close the agent↔model↔tools loop with deterministic write".
- `plugins/engineering/scripts/harness-dispatch-impl.sh` → phase-01 T-07 → grill #4 (stdout = path only), #5 (thin CLI wrapper) → intent "CLI consumable from Bash skills".
- `plugins/engineering/bin/hspec` + `plugins/engineering/lib/cmd-harness.sh` → phase-01 T-08 → grill #5 (CLI surface `hspec harness run`) → intent "first-class hspec namespace".
- `plugins/engineering/shared/lib/llm_harness/tests/test_schema.py|test_providers.py|test_reasoning.py` + `tests/__init__.py` → phase-01 T-09 → grill #2, #6, #13 (pure-component coverage) → intent "regression safety for the library".
- `plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py` + `tests/fixtures/briefing_smoke.json` → phase-01 T-10 → grill #1, #14 (live streaming verified end-to-end) → intent "first use-case proven against DeepSeek".

Phase 02 — `hspec-create-plan` DeepSeek+Codex pipeline (intent: planning-phase use-case):

- `plugins/engineering/scripts/lib/create-plan-harness-briefings.sh` → phase-02 T-01 → grill #1 (model `deepseek-v4-pro`, `reasoning_effort=max`), #4 (artifact-first via `output_path`), #8 (Codex briefing matches `research-dispatch-impl.sh` schema) → intent "DeepSeek-pro reasoning to draft the plan".
- `plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh` → phase-02 T-02 → grill #7 (engine B implementation), #8 (Codex via dispatcher), #9 (N=3 PASS/REVISE/BLOCK loop with CAP_EXHAUSTED) → intent "Codex with gpt-5.5 reviews the plan".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` (Step 1.6, Step 2-B, References section) → phase-02 T-03 and T-04 → grill #7 (per-execution AskUserQuestion), #9 (loop wired), #4 (orchestrator must not cat the PLAN.md) → intent "opt-in engine selector inside hspec-create-plan".
- `plugins/engineering/scripts/tests/test_create_plan_harness_pipeline.sh` + `test_skill_body_lint.sh` → phase-02 T-05 → grill #7, #9 (smoke + skill-body lint, offline) → intent "regression safety for the pipeline".
- `plugins/engineering/scripts/tests/test_pipeline_branches.sh` → phase-02 T-06 → grill #9 (PASS / REVISE→PASS / 3×REVISE→CAP_EXHAUSTED / BLOCK branches via stubbed sub-commands) → intent "loop semantics provable offline".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` description front-matter + (no `CHANGELOG.md` change) → phase-02 T-07; implementation #16 (no-op CHANGELOG, trigger surface already covered) → intent "engine selector discoverable via skill trigger surface".

**Chain breaks identified:** 1

- *Decision unimplemented* — Decision #1 specifies `reasoning_effort='max'` for `deepseek-v4-pro` planning runs, but `loop.py` defaults to `'high'` when the briefing omits it (called out as minor in `plan-reviews/iter-1/alignment.json` for phase 01). The chain still closes for the planning use-case because phase-02 T-01 hardcodes `reasoning_effort='max'` in the briefing builder, but the library default itself is not aligned with #1 and a future non-planning caller could silently downgrade. Worth flagging in DEBRIEFING for follow-up (either default by model prefix or document the caller obligation).

No other chain breaks. All TASK.md goal items, locked decisions, plan tasks, and shipped files trace cleanly through phase → task → decision → intent.

## 6. Debrief summary

The task delivered exactly the two artifacts the intent named: a provider-agnostic `llm_harness` Python library with thin Bash dispatch wrapper (phase 01) and an opt-in DeepSeek-v4-pro + Codex review path inside `hspec-create-plan` (phase 02). The end-to-end live integration against DeepSeek (T-10) produced the expected `pong` output and materialized `trajectory.jsonl`, `telemetry.jsonl`, and `live.txt` under the canonical per-run directory, validating the artifact-first contract and 3-channel streaming design at the same time. The legacy Claude+gsd-planner path stayed byte-for-byte unchanged, so the harness pipeline is purely additive — a user picking option (A) at the engine selector gets today's behavior, which preserves rollback optionality.

Two surprises emerged. First, the grill reframed the deliverable significantly: the original intent named DeepSeek explicitly, but the user pushed back on `deepseek_harness` and made provider swap a real near-term requirement, which shifted the architecture to `llm_harness` with DeepSeek as just the first registered provider (decisions #2, #12). That extra abstraction layer cost nothing now and avoids rename pain later. Second, the planning + Codex pipeline did not need any new schema work — `VERDICT-FORMAT.md` already fit the Codex review case verbatim (phase-02 T-04 documented this as an explicit no-edit decision), and the existing `hspec research dispatch codex` already followed the same briefing.json → path-on-stdout protocol the harness was built around (decision #8). Reuse held end-to-end.

The main lesson for future tasks is the value of the artifact-first output contract paired with disciplined stdout/stderr separation (decisions #4 and #14). Routing DeepSeek's verbose reasoning chunks through stderr and `live.txt` while keeping stdout to the artifact path lets the Anthropic orchestrator delegate planning work to a cheaper reasoning model without paying the round-trip token cost — and the same pattern generalizes to any future offload (write, eval, subagent). The one residual gap is the `reasoning_effort='high'` default in `loop.py`: a future task should either model-prefix the default or document the caller contract so we don't quietly run sub-optimal planning runs if another consumer wires in.
