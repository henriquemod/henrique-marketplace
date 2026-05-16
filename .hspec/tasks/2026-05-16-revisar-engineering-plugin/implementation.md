# Implementation: 2026-05-16-revisar-engineering-plugin

**Mode:** multi-phase | **Phases:** 3 | **Tasks:** 25 | **Commits:** 25
**Range:** `0a3d07e..5e8e143`
**Implemented:** 2026-05-16

## Phase 01 — scripts-core (5 tasks, 4 waves)

- **Wave 1** — T-01 `scripts/lib/hspec_common.{py,sh}` + `tests/` skeleton.
- **Wave 2** (parallel) — T-02 `extract-plan.sh` (Python; YAML frontmatter + `<task>` XML parser) and T-04 `hspec-state.sh` (bash+jq state machine with pt-BR messages, transition matrix, assert/transition/get subcommands).
- **Wave 3** — T-03 `compute-waves.sh` (Python; Kahn's topo-sort with cycle + bad-ref detection; supports `--from-plan` shortcut).
- **Wave 4** — T-05 `scripts/README.md` (runtime deps, conventions, exit codes, harness index).

Commits: `0a3d07e`, `0632acc`, `4b5ca94`, `56bbb6b`, `774ae80`.

## Phase 02 — scripts-utils-and-format (7 tasks, 3 waves)

- **Wave 1** (parallel × 4) — T-01 `gen-slug.sh` (deterministic YYYY-MM-DD-kebab with iconv transliteration + dedup), T-02 `init-hspec.sh` (idempotent bootstrap), T-04 `validate-verdict.sh` (judge schema check), T-06 rewrite of `PLAN-FORMAT.md` (new YAML+XML canonical format; embedded example proven parseable by extract-plan.sh).
- **Wave 2** (parallel × 2) — T-03 `archive-task.sh` (collision flags `--suffix=ts`/`--force`, decision D-A), T-05 `commit-task.sh` (auto-prefix `[hspec/<slug>]`, forbidden-flag guard).
- **Wave 3** — T-07 incremental update to `scripts/README.md` (new exit codes 12-15, 5 new scripts, PLAN-FORMAT.md reference).

Commits: `278f1fc`, `fa731a5`, `0d4dbb0`, `732d7aa`, `6c6225a`, `ce3ee9c`, `d087dd3`.

## Phase 03 — integration-commands-skills-agents (13 tasks, 1 wave)

All 13 file-edits to distinct paths (`depends_on: []` for every task), executed in a single wave dispatched in 3 batches of 6+4+3 parallel executors for tractability.

- **Commands (6):** T-01..T-06 — `hspec-new-task`, `hspec-grill`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit`, `hspec-archive`. Each now invokes the appropriate script (`init-hspec.sh`, `gen-slug.sh`, `hspec-state.sh assert/transition`, `archive-task.sh`); hand-rolled status-validation prose removed.
- **Skills (4):** T-07..T-10 — `hspec-create-plan`, `hspec-implement-plan`, `hspec-new-task`, `hspec-audit`. State transitions and verdict validation wired in; manual parsing prose removed; commit prefixing delegated to `commit-task.sh`.
- **Agents (3):** T-11..T-13 — `plan-builder` (emits canonical YAML+XML), `plan-feasibility-judge` (audits canonical JSON), `plan-alignment-judge` (reads `files_to_touch`/`depends_on` via extract-plan).

Commits: `7f3ffd9`, `09ed50e`, `70d4546`, `1379b01`, `e321548`, `3b06715`, `9dd0ff0`, `2641b12`, `d7c5529`, `c474ee8`, `2a5e5b1`, `5aa85c6`, `5e8e143`.

## Deviations

None recorded as `decisions.json` entries during implementation. Two executor-flagged adaptations were within plan tolerance and did not require user adjudication:

- **gen-slug.sh** (P02 T-01): macOS `iconv` emits warnings on TRANSLIT (exit 1 with valid output); executor added a strip of diacritic-marker punctuation (`'`, `` ` ``, `^`, `"`, `~`) so `café` → `cafe` instead of `caf-e`. Deterministic; satisfies the regex-based verification criterion exactly.
- **extract-plan.sh** (P01 T-02): PyYAML decodes `generated: 2026-05-16` as `datetime.date`, which is not JSON-native. Executor passed `default=str` to `json.dump` to stringify dates while leaving ints/strs intact.

Both were transparent to the verification criteria and required no schema or contract changes.

## Verification

Each task was self-verified by its executor against the plan's `verification_criteria`, then re-run inline by the orchestrator before commit. All 25 commits landed only after their corresponding criteria block returned exit 0.

## Next step

`/engineering:hspec-audit`
