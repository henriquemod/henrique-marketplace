# Phase 03 Wave-3 Smoke Report — SDK routing verification

Fixture: archived task `2026-05-17-optimize-hspec-context-engineering-and-progressiv`
(at `.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/`).

Scope: ROUTING verification only — confirms each new SDK namespace dispatches
without error. Behavioral parity is covered by the .bats parity suites in
T-05..T-11. All invocations are read-only and run with
`HSPEC_SILENCE_DEPRECATION=1`.

## state namespace

- legacy: `plugins/engineering/scripts/hspec-state.sh legal-transitions implementing`
- new: `HSPEC_SILENCE_DEPRECATION=1 hspec state legal-transitions implementing`
- exit_code: 0
- note: prints `implemented` — the only legal successor from `implementing`.

## commit namespace

- legacy: `plugins/engineering/scripts/hspec-commit.sh --help`
- new: `HSPEC_SILENCE_DEPRECATION=1 hspec commit --help`
- exit_code: 0
- note: usage banner rendered; no mutation against archived fixture.

## decision namespace

- legacy: `plugins/engineering/scripts/hspec-decision.sh --help`
- new: `HSPEC_SILENCE_DEPRECATION=1 hspec decision --help`
- exit_code: 0
- note: decision namespace exposes only `add`; `--help` proves routing per spec.

## plan namespace

- legacy: `plugins/engineering/scripts/hspec-plan.sh extract --validate-only .hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/PLAN.md`
- new: `HSPEC_SILENCE_DEPRECATION=1 hspec plan extract --validate-only .hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/PLAN.md`
- exit_code: 0
- note: validates the archived PLAN.md schema without mutating anything.

## research namespace

- legacy: `plugins/engineering/scripts/hspec-research.sh --help`
- new: `HSPEC_SILENCE_DEPRECATION=1 hspec research --help`
- exit_code: 0
- note: usage banner lists `gates` and related subcommands; routing OK.

## vault namespace

- legacy: `plugins/engineering/scripts/hspec-vault.sh --help`
- new: `HSPEC_SILENCE_DEPRECATION=1 hspec vault --help`
- exit_code: 0
- note: Python `--help` passthrough renders cleanly — read-only.

## tree namespace

- legacy: `plugins/engineering/scripts/hspec-tree.sh --help`
- new: `HSPEC_SILENCE_DEPRECATION=1 hspec tree --help`
- exit_code: 0
- note: `--help` chosen because `tree assert-clean` would non-zero against the
  current dirty working tree (mutation guard, not a routing failure).

## Summary

- Distinct commands exercised: 7 (one per namespace: state, commit, decision,
  plan, research, vault, tree).
- Fixture: `2026-05-17-optimize-hspec-context-engineering-and-progressiv`.
- Result: all seven new SDK invocations returned exit_code 0 — routing PASS.
