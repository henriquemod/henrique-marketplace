# Morpheus direct-CLI rubric for narrow hspec agents

Single source of truth for the direct-CLI block inlined or paraphrased by the four narrow hspec agents — `plan-builder`, `plan-decomposer`, `plan-vs-code-verifier`, `debriefing-code-judge`. If you are editing one of those agents, lift the wording from here so the four stay in lock-step. Future narrow agents that need direct CLI access SHOULD link to this file rather than re-deriving the rubric.

## Precondition

`hspec doctor` has already run upstream: Morpheus CLI is installed, the current repository is registered, and `morpheus init` has completed. The agent assumes `status:ready` and never runs `morpheus init` itself (see ADR-0001, [`docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md`](../../../../docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md), and decision #11, which supersedes decision #4 of the 2026-05-21 grill).

## Direct-CLI command surface

Narrow agents call these eight Morpheus commands directly from Bash:

- **`morpheus search <query>`** — use when you need to anchor a vague intent in real symbols or find call sites of a term-anchored concept.
- **`morpheus node <symbol_id>`** — use when you have a `symbol_id` and want the canonical definition (signature, file:line).
- **`morpheus context <symbol_id>`** — use to read the source snippet around a symbol you already located.
- **`morpheus impact <symbol_id> [--depth N]`** — use to estimate blast radius across modules before proposing an edit.
- **`morpheus callers <symbol_id>`** — use when you need the inbound edges of a symbol (who calls it).
- **`morpheus callees <symbol_id>`** — use when you need the outbound edges of a symbol (what it calls).
- **`morpheus status`** — use defensively (read-only JSON) if another invocation fails unexpectedly, to surface a clear diagnostic.
- **`morpheus sync`** — use sparingly; index freshness is enforced inside `hspec commit run` (best-effort) and by the PostToolUse hooks Morpheus installs at init. Most narrow agents should not invoke sync directly.

## Decision rubric: direct CLI vs. delegate

Use direct Morpheus CLI here when the lookup is **targeted and scoped** — a single symbol, a single impact query, a single search to confirm one fact. **Do NOT spawn the `codebase-analyst` subagent** for these targeted lookups (decision #7 of the 2026-05-21 grill). Subagent dispatch is overhead that only pays off for multi-step exploratory work, and that work belongs to the broad-scope orchestrator skills (`hspec-grill`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit`), not to narrow agents that already operate inside a single inline checkpoint.

If the narrow agent ever needs broader exploration than a targeted lookup, that is a signal the calling skill — not the agent — should have dispatched `codebase-analyst` in the first place.

## Fallback budget

When `morpheus` exits non-zero, returns no result, or the query targets a language outside Morpheus v2 coverage (Rust, TypeScript, JavaScript, PHP), or targets a non-code file (config, markdown, lockfile, fixture, shell script), fall back to `Read`/`Grep`/`Glob` for that single lookup. The fallback is additive — keep what Morpheus produced and extend it. Tag each finding with the path that produced it ("via `morpheus impact`" vs "via `grep -rn`") so the agent's verdict carries provenance.

## Consumption pattern

This file is consumed two ways:

1. The four narrow-agent files inline-quote or paraphrase the rubric inside their existing `## What you receive` / `## Rules of operation` / `## How you check` sections, keeping their per-agent flow intact and adding a short link back here.
2. Future narrow agents that need direct-CLI access link to this file rather than re-deriving the rubric, so the four agents (and any successors) stay in lock-step over future revisions.
