# FINDINGS: 2026-05-18-deepseek-sdk-harness-with-planning-usecase

**Generated:** 2026-05-18 | **Grilled decisions:** 14

## 1. Narrative thread

The task starts from a concrete itch — drive planning with DeepSeek's reasoning models and have Codex review the result — but the grill pulled it apart into two independent commitments that have to be designed separately. First, the user pushed back on naming the artifact `deepseek_harness` because provider swap (OpenRouter, others) is a real future requirement, not hypothetical. That reframed the deliverable from "DeepSeek plumbing" to a provider-agnostic library (decision #2) named `llm_harness` (decision #12), where DeepSeek is just the first configured provider — its V4 model IDs and OpenAI-compatible endpoint are real and current per the codex research run (decision #1).

Second, the user pressed on what "harness" actually means before any shape was committed. The codex research synthesized a consensus across OpenHands, Aider, SWE-agent, Claude Code, OpenAI Agents SDK, and smolagents: harness = runtime substrate closing the loop agent↔model↔tools↔state↔environment, with persistence, observability, and replay. From that we cut a precise MVP scope (decision #3) — provider abstraction, reasoning-trace normalization, state threading, retry, tool dispatch loop with read-only filesystem tools, output contract, trajectory and telemetry JSONL — and pushed write tools, edit protocol, sandbox, subagent dispatch, and eval framework explicitly out of scope. The cut is justified by the use-case: the planner reads code to produce an informed Markdown plan; it does not edit files or execute arbitrary commands.

The deepest design move came from the user's intuition about token cost. The orchestrator runs in Claude (Anthropic); echoing DeepSeek's plan back into the orchestrator context defeats the offload. Decision #4 codified an artifact-first output contract: harness writes the final artifact to disk deterministically, prints only the path on stdout, and the orchestrator is forbidden from reading the full artifact — downstream pipeline steps (Codex review) read it directly from disk. This is structurally identical to the existing `hspec research dispatch` protocol, which provides social proof and a reusable mental model.

The planning pipeline integration falls out of those primitives. `hspec-create-plan` gets an opt-in AskUserQuestion at start (decision #7) — Claude+gsd-planner stays as the legacy path; the harness path runs DeepSeek-v4-pro to generate `PLAN.md`, then the existing dispatcher calls Codex (decision #8) — Codex stays in the dispatcher because it is a subprocess CLI, not an OpenAI-compatible endpoint, and forcing it into the harness as a provider would be an asymmetric adapter for no gain. Codex's verdict feeds a 3-iteration revision loop following the existing `VERDICT-FORMAT.md` PASS/REVISE/BLOCK pattern (decision #9), now affordable because re-plans run on DeepSeek instead of Claude. The existing web-research dispatcher is not touched (decision #11) — the boundary between harness (HTTP OpenAI-compatible) and dispatcher (external CLIs) is the same boundary that #8 already drew.

Observability landed on per-invocation runs at `.hspec/tasks/<slug>/runs/<utc-ts>-<purpose>/` holding `trajectory.jsonl`, `telemetry.jsonl`, the materialized artifact, and a `live.txt` stream (decisions #10, #14). Reasoning trace is captured as a first-class event in `trajectory.jsonl` and never inlined in `PLAN.md` or stdout (decision #13). Streaming (decision #14) is the user's response to a UX concern — when a subagent is conducting the planning, the human watching wants to see it happen — so chunks go to stderr live-tail (human-readable, prefixed by type) and are mirrored to `live.txt`; stdout stays clean (path only), preserving the token-cost discipline of decision #4. Provider config is hardcoded in `providers.py` for now (decision #6) with the API key always sourced from environment, deferring file-based override until a real second provider materializes.

## 2. Scope (resolved)

**In:**

- Python module `plugins/engineering/shared/lib/llm_harness/` with submodules `providers.py`, `loop.py`, `reasoning.py`, `tools/fs.py`, `trajectory.py`, `telemetry.py`, `schema.py`, and public `harness.run(briefing) -> output_path` API.
- Thin CLI wrapper `plugins/engineering/scripts/harness-dispatch-impl.sh` exposed as `hspec harness run <provider> <briefing.json>`, printing only the artifact path on stdout.
- Provider abstraction with DeepSeek as the first configured provider — base_url `https://api.deepseek.com`, env var `DEEPSEEK_API_KEY`, default model `deepseek-v4-pro`, capabilities flags.
- Reasoning trace normalization in `reasoning.py` covering DeepSeek's `reasoning_content` (non-stream and stream deltas) and the multi-turn re-send rule when tool calls are involved.
- Tool dispatch loop with read-only filesystem tools (`read_file`, `list_dir`, `grep`) gated by a path allowlist from provider/harness config.
- Output contract: caller declares `output_path` in briefing; harness materializes the final artifact deterministically and prints only the path on stdout; optional `output_schema` validation pre-write; orchestrator is contractually forbidden from reading the full artifact.
- Per-invocation runs at `.hspec/tasks/<slug>/runs/<utc-ts>-<purpose>/` containing `trajectory.jsonl`, `telemetry.jsonl`, the materialized artifact, and `live.txt`.
- Streaming with three-channel split — stdout (path only), stderr (live-tail human-readable prefixed by `[reasoning] / [content] / [tool_call] / [tool_result]`), and `live.txt` persisted mirror.
- Integration with `hspec-create-plan`: AskUserQuestion at skill start offers Claude+gsd-planner (legacy) or DeepSeek-v4-pro+Codex review (harness). Harness path runs the 3-iteration revision loop (PASS / REVISE / BLOCK per `VERDICT-FORMAT.md`) using the existing `hspec research dispatch codex` for review.
- Retry with exponential backoff capped at 3 attempts per LLM call; surface error and abort if exceeded.
- Hardcoded provider config in `providers.py`; API key sourced from `os.environ[provider.api_key_env]` at client instantiation.

**Out:**

- `write_file` as a tool exposed to the agent (write is the harness's responsibility, never the LLM's).
- Edit protocol (whole/diff/udiff applied to repo files) — the artifact is `PLAN.md` as a string, not a patch.
- Sandbox (Docker) and execution of arbitrary bash / shell commands.
- Subagent dispatch framework beyond the harness itself.
- Eval framework.
- Guardrails beyond the path allowlist.
- File-based override of provider config (`.hspec/providers.json` or similar).
- Migration of `engineering:web-research` or its dispatcher; the dispatcher (`research-dispatch-impl.sh` + `hspec research dispatch`) is untouched.
- Adding the harness as a fourth backend of the web-research dispatcher.
- Substituting the legacy plan-builder (Claude+gsd-planner) — it stays as an opt-in alternative chosen per execution.
- Hospec-audit integration: trajectory/telemetry persist on disk but auditing them automatically is a future task.
- Tools beyond `read_file`, `list_dir`, `grep` in this MVP (e.g., `git_log`, `git_diff` — additive in later iterations).
- Streaming for callers other than the planning use-case (code supports it; only the planning pipeline exercises it).
- Codex review as a provider of the harness (stays in the dispatcher; reconsider only if Codex ever ships an OpenAI-compatible API).

## 3. Out of scope (for this task)

- Hardcoded `deepseek_harness` name and provider coupling — rejected (decision #2) because OpenRouter and other providers are a stated near-future requirement.
- File-based provider config with merge semantics — rejected for the MVP (decision #6); type-safe hardcoded registry chosen to keep first delivery lean. May return as a hybrid pattern when the second real provider arrives.
- Write tools / edit protocol — rejected (decisions #3, #4) because the artifact is a Markdown file, not a patch, and write semantics belong to the harness, not the agent.
- Sandbox Docker / arbitrary bash execution — rejected (decision #3) because the tool surface is read-only.
- Advisory-only review or single-iteration revision — rejected (decision #9) in favor of N=3 because re-plans on DeepSeek are now cheap enough to justify the loop and discarding review feedback wastes Codex tokens.
- Codex as a harness provider via subprocess adapter — rejected (decision #8) as asymmetric architecture without gain.
- Substituting or augmenting `engineering:web-research` — rejected (decision #11) since the dispatcher works and the responsibility boundary is the same as #8.
- Reasoning trace inside `PLAN.md` — rejected (decision #13) because the artifact is consumed by humans and downstream judges that must not confuse reasoning for plan content.
- Streaming via stdout — rejected (decision #14) because it would route content through the orchestrator and violate decision #4.

## 4. Open for planner

- File layout under `plugins/engineering/shared/lib/llm_harness/`: split between `loop.py` / `reasoning.py` / `tools/fs.py` is locked at the module level (decision #5), but internal class boundaries, dataclass shapes, and error hierarchy belong to the planner reading the existing Python codebase patterns in `plugins/engineering/scripts/`.
- Briefing JSON schema for the harness CLI: the contract is "caller passes a briefing JSON; harness reads `provider`, `model`, `messages`, `output_path`, optional `output_schema`, optional tool config", but the precise keys, naming, and validation behavior need to be locked by the planner cross-referencing `plugins/engineering/shared/lib/research-schema.json` for stylistic consistency.
- Naming convention for the run directory `<utc-ts>-<purpose>/`: timestamp format is locked (UTC, sortable), but the `<purpose>` slug rules (allowed chars, max length, who provides it — caller or default) are an implementation choice constrained only by readability.
- CLI surface details: locked to `hspec harness run <provider> <briefing.json>` echoing path on stdout (decisions #5, #4), but exit codes, error JSON shape on stderr, and `--help` text are implementation choices.
- Live.txt format details: locked that it mirrors stderr with `[reasoning] / [content] / [tool_call] / [tool_result]` prefixes (decision #14), but newline / chunk-buffering / file-mode (append vs overwrite-once) decisions belong to the planner.
- Integration point inside `hspec-create-plan` for the engine AskUserQuestion: locked that it runs at skill start (decision #7), but where exactly it slots relative to the existing pre-conditions and how the harness path handles the existing plan iteration scaffolding is for the planner to design after reading the current `hspec-create-plan/SKILL.md`.
- Test surface: unit tests of pure components (schema, provider config, reasoning normalization) plus integration tests against DeepSeek with VCR/cassette-style fixtures — but the test framework, cassette library, and fixture organization need to match what the codebase already uses (or pick if absent).
- Failure semantics of the 3-iteration revision loop on `BLOCK`: locked that BLOCK aborts (decision #9), but the exact user-facing error message, how the accumulated reviews are surfaced, and whether the partial PLAN.md is kept or discarded are planner-level choices.

## 5. Suggested entry points

- `plugins/engineering/scripts/research-dispatch-impl.sh` — closest existing pattern for briefing.json → artifact path on stdout (D4 / D5 contract template).
- `plugins/engineering/shared/lib/research-schema.json` — canonical fixed-schema reference for briefing/output validation style.
- `plugins/engineering/scripts/grill_vault.py` — largest existing Python script in the plugin; reference for codebase conventions (argparse, error handling, file IO).
- `plugins/engineering/skills/hspec-create-plan/` — the integration target for decision #7; the planner must read the current skill to slot the AskUserQuestion correctly.
- `plugins/engineering/skills/web-research/SKILL.md` — protocol that the harness output contract mirrors; reference for stdout discipline and summary surfacing.
- `plugins/engineering/shared/COMMIT-PROTOCOL.md` and `LANGUAGE-POLICY.md` — durable-artifact authoring conventions the new module must respect.
- `.hspec/tasks/2026-05-18-deepseek-sdk-harness-with-planning-usecase/research/20260518T171655Z-quais-so-os-modelos-deepseek-atualmente-publicados-em-especi.json` — current DeepSeek API facts (model IDs, base_url, reasoning fields, pitfalls).
- `.hspec/tasks/2026-05-18-deepseek-sdk-harness-with-planning-usecase/research/20260518T172826Z-o-que-define-um-harness-eficiente-para-coding-agents-em-2026.json` — harness anatomy reference synthesized from OpenHands, Aider, SWE-agent, Claude Code, OpenAI Agents SDK, smolagents.
