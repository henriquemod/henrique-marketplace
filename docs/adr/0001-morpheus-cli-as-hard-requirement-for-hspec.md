# Morpheus CLI as hard requirement for hspec

## Status

Accepted (2026-05-21).

## Context

hspec is a spec-driven engineering workflow whose skills (grill, create-plan, implement-plan, audit, ship) and agents (plan-builder, plan-decomposer, plan-vs-code-verifier, debriefing-code-judge) need to read and reason about the host codebase at multiple points: ancoring grill questions in real symbols, choosing realistic `files_to_touch` in plans, verifying that implemented commits honor task specs, fact-checking debriefings against the diff. Until now this reading was ad-hoc — Read/Grep/Glob driven by agent judgment, which scales poorly on medium-to-large repos and leaks context budget on every call.

Morpheus v2 is a small, local-first, JSON-first CLI exposing exactly eight commands (`init`, `bootstrap`, `sync`, `search`, `node`, `context`, `impact`, `status`) over a SQLite symbol graph kept under `~/.morpheus/projects/<hash>/`. It is designed for agent workflows: budgeted output, anchored snippets, stable symbol IDs, automatic incremental sync via Claude Code PostToolUse hooks installed at `morpheus init`.

Adopting Morpheus across hspec introduces a dependency on the Rust toolchain and a per-machine install step. The alternative was graceful degradation: detect Morpheus, use it when present, fall back to Read/Grep when absent. That alternative was rejected during the 2026-05-21 grill of `codebase-analyst` for two reasons: (i) it forces every modified prompt to carry conditional branches that duplicate the same heuristic, with predictable drift; (ii) it weakens the contract — agents written 'as if' Morpheus is there start to rot when run without it.

## Decision

Morpheus is a **hard requirement** of hspec. Skills and agents are written assuming Morpheus is available and the per-repo index is ready. A new `hspec doctor` subcommand enforces both invariants (binary installed; `morpheus init` run for this repo) and is invoked from `hspec-new-task` and every other stage skill's preconditions block. Index freshness across mutations that escape Claude Code's PostToolUse hooks (codex apply_patch, merge-back, hspec commit) is preserved by having `hspec commit run` invoke `morpheus sync` after each successful commit.

## Consequences

- Every hspec user must install Morpheus via `cargo install --path crates/morpheus` once before `hspec-new-task` will accept a new task. `hspec doctor` emits the install instruction on failure.
- The new `codebase-analyst` subagent (`plugins/engineering/agents/codebase-analyst.md`) becomes THE canonical entry point for exploratory codebase scanning inside hspec skills with broad scope (grill, create-plan, implement-plan, audit).
- Four existing narrow agents (plan-builder, plan-decomposer, plan-vs-code-verifier, debriefing-code-judge) receive direct Morpheus CLI instructions in their prompts — for targeted lookups, spawning `codebase-analyst` for a single `morpheus impact` call would be overhead.
- Per-repo `morpheus init` becomes a one-shot side effect of the first `hspec doctor` run in that repo; full `morpheus bootstrap` (rebuild) stays a user-driven escape hatch — doctor refuses to run it silently.
- README and onboarding docs of the engineering plugin must call out the dependency. Future dependencies (e.g. `gh`) plug into the same doctor mechanism without further architecture work.
