# FINDINGS: 2026-05-21-morpheus-cli-codebase-analyst-subagent

**Generated:** 2026-05-21 | **Grilled decisions:** 14

## 1. Narrative thread

The task seed asked for a "codebase analyst" subagent that wraps Morpheus CLI. The grill first widened the framing (decision #1) and then narrowed it: the subagent is the canonical entry point for *exploratory* codebase scanning inside the hspec framework — its caller is the set of hspec stage skills, not arbitrary orchestrators, and the orchestrator is expected to send rich, instructive prompts rather than vague one-liners (decision #5). It returns synthesized prose with `file:line` references in the style of the built-in `Explore` agent (decision #2), not structured JSON like the judge-class agents, because the consumer is another LLM reasoning over the findings, not a deterministic pipeline.

The tool surface was set to `Bash, Read, Grep, Glob` (decision #3) so that Morpheus drives the happy path but the agent can still answer for languages Morpheus v2 does not index (anything outside Rust/TS/JS/PHP), non-code files, or queries that exceed the small built-in context budget. That decision rules out a Morpheus-only purist design and keeps the agent's promise — "ask me anything about the code and I will answer" — intact across heterogeneous repos.

The single biggest design move was the user's call to make Morpheus a **hard requirement** of hspec (decision #8). This collapses the conditional branching that a graceful-degradation design would have forced into every modified prompt and is captured architecturally in ADR-0001. To enforce the invariant cheaply, a new `hspec doctor` subcommand owns dependency validation and per-repo `morpheus init` (decisions #9, #10) and is wired into `hspec-new-task` plus the universal preconditions block of every other stage skill. The original "agent auto-runs init" stance from decision #4 was explicitly superseded by decision #11 so the agent contract stays clean: by the time `codebase-analyst` runs, the repo is bootstrapped, full stop.

Scope of the change is one new agent plus eight modifications (decision #8). The integration mechanism is split by caller archetype (decision #7): broad-scope orchestrator skills (`hspec-grill`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit`) get instructions to delegate to `codebase-analyst` at their exploratory waypoints; narrow agents with structured tasks (`plan-builder`, `plan-decomposer`, `plan-vs-code-verifier`, `debriefing-code-judge`) get direct Morpheus CLI instructions embedded in their prompts, because spawning a subagent for a single `morpheus impact` call would be overhead. To prevent index staleness across the mutation paths that escape Claude Code's PostToolUse hooks (codex's `apply_patch`, `git merge`, `hspec commit` itself), `hspec commit run` runs `morpheus sync` after every successful commit (decision #14) — a single choke-point invariant that all hspec writes already flow through.

The agent itself is `sonnet`-class (decision #12) — heuristic-heavy but reasoning-light per step — and its body is authored in en-US (decision #13) following the role-based agent convention and the LANGUAGE-POLICY's durable-artifact rule.

## 2. Scope (resolved)

**In:**

- New subagent file `plugins/engineering/agents/codebase-analyst.md` (`sonnet`, en-US, tools `Bash, Read, Grep, Glob`), authoring the heuristic playbook for combining the eight Morpheus commands plus the Read/Grep/Glob fallback, and returning prose with `file:line` references.
- New `hspec doctor` subcommand: `bin/hspec` namespace registration + `lib/cmd-doctor.sh` implementing (i) `command -v morpheus` install check with actionable error, (ii) per-repo `morpheus init` when not yet initialized, (iii) refusal to silently run full `morpheus bootstrap`.
- Hook `morpheus sync` into the success path of `hspec commit run` so every hspec commit refreshes the index.
- Update `plugins/engineering/shared/PRECONDITIONS.md` with a "Dependency preconditions" section that mandates `hspec doctor` invocation alongside `hspec state assert` in every stage skill's preamble.
- Modify `hspec-new-task/SKILL.md` to invoke `hspec doctor` before creating TASK.md, so the front-door check fails fast.
- Modify the four broad-scope orchestrator skill files (`hspec-grill/SKILL.md`, `hspec-create-plan/SKILL.md`, `hspec-implement-plan/SKILL.md`, `hspec-audit/SKILL.md`) to add (a) the `hspec doctor` preamble call and (b) delegate-to-`codebase-analyst` instructions at their exploratory waypoints.
- Modify the four narrow agents (`plan-builder.md`, `plan-decomposer.md`, `plan-vs-code-verifier.md`, `debriefing-code-judge.md`) to embed direct Morpheus CLI usage in their prompts (which commands to call, when, and how to integrate the JSON output into the agent's existing flow).
- ADR-0001 already authored (`docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md`); referenced from PRECONDITIONS.md and from the README touch below.
- Engineering plugin README (`plugins/engineering/README.md`) gets a brief callout of the new Morpheus dependency with the install command.

**Out:**

- _Resolved in FINDINGS.md §Scope._

## 3. Out of scope (for this task)

- Graceful-degradation mode for missing Morpheus (decision #8 alternative b). Considered and rejected for the duplication-and-drift reasons captured in ADR-0001.
- Refuse-and-instruct mode that leaves `morpheus init` to the user (decision #4 alternative). Rejected because init is idempotent and cheap; centralizing it in `hspec doctor` removes a fricción class.
- A second-tier ADR for "`hspec doctor` as universal gate" and a third for "`hspec commit run` sync invariant". Considered and rejected — both fold into ADR-0001's Consequences section without losing auditability.
- Bringing Morpheus into the marketplace repo itself. The user mentioned plans to "mover o morpheus para esse projeto" but that is a separate, larger move (Rust crate ingestion, build pipeline, versioning); it is acknowledged as a future direction, not a deliverable here.
- Modifying the auditor/judge agents that do not read code (`plan-alignment-judge`, `plan-feasibility-judge`, `debriefing-narrative-judge`) or the Codex agents (`codex-executor`, `codex-auditor`). The cost/benefit (decision #8 mapping) does not justify it.
- Skills/commands user-facing for Morpheus (e.g., a `/morpheus:status` slash command). Decision #5 keeps the subagent framework-internal; user-facing surface is not in this task.

## 4. Open for planner

- The exact body content of `codebase-analyst.md` — the playbook that tells the agent when to use `search` vs `node` vs `context` vs `impact`, how to combine them, when to fall back to Read/Grep/Glob, and what output budget to respect — is implementation. Constraints already locked: prose output with `file:line` refs (decision #2); Bash+Read+Grep+Glob only (decision #3); en-US body (decision #13); assume Morpheus available and repo bootstrapped, never auto-init (decisions #10, #11).
- The exact delegate waypoints inside each of the four broad-scope orchestrator skills (where in `hspec-grill/SKILL.md` does the agent invoke `codebase-analyst`; same for create-plan, implement-plan, audit). Constraint: skill ampla → delegate; agent narrow → direct CLI (decision #7).
- The shape of the direct-CLI instruction block injected into each of the four narrow agents (single shared snippet vs per-agent custom block). Constraint: the four agents already have distinct "What you receive / How you decide" sections; the snippet must respect each agent's existing flow.
- Failure-mode policy for `morpheus sync` inside `hspec commit run`. Constraint: the commit itself MUST be considered successful even if sync fails post-commit (sync is a freshness optimization, not a correctness gate); the right pattern is best-effort with a stderr warning. The planner decides whether to log to a structured location.
- Layout of `lib/cmd-doctor.sh` — pure script vs sourcing existing helpers. Constraint: must follow the dispatch convention already established for other `cmd-<ns>.sh` files (see `bin/hspec` lines 28-34 referencing `dispatch.sh`).
- Test coverage strategy. Constraint: existing `plugins/engineering/scripts/test_*.sh` are the convention; the planner picks what doctor-level / commit-sync-level coverage is added.

## 5. Suggested entry points

- `plugins/engineering/bin/hspec` — namespace dispatcher; add `doctor` to the namespace list and to the dispatch chain.
- `plugins/engineering/lib/` — destination for the new `cmd-doctor.sh`; existing siblings (e.g., `cmd-state.sh`, `cmd-commit.sh`) are the convention reference.
- `plugins/engineering/shared/PRECONDITIONS.md` — universal preconditions block; gets a "Dependency preconditions" section.
- `plugins/engineering/shared/LANGUAGE-POLICY.md` — confirms en-US for durable artifacts; no change, just citation context.
- `plugins/engineering/agents/codebase-analyst.md` — new file, role-based naming aligned with `plan-builder.md` and judges.
- `plugins/engineering/agents/plan-builder.md`, `plan-decomposer.md`, `plan-vs-code-verifier.md`, `debriefing-code-judge.md` — direct-CLI injection targets.
- `plugins/engineering/skills/hspec-grill/SKILL.md`, `hspec-create-plan/SKILL.md`, `hspec-implement-plan/SKILL.md`, `hspec-audit/SKILL.md`, `hspec-new-task/SKILL.md` — delegate-and-gate injection targets.
- `plugins/engineering/README.md` — surface the new Morpheus dependency.
- `docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md` — already authored during the grill; referenced from PRECONDITIONS and README.
- Morpheus docs mirror at `http://localhost:3000/` — operational reference for command signatures the planner will need to embed in the agent body; the print page `/print.html` is the cleanest dump.
