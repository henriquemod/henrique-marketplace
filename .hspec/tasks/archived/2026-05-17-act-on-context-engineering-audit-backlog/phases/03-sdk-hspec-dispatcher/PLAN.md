---
plan_id: 2026-05-17-act-on-context-engineering-audit-backlog/phase-03
task_slug: 2026-05-17-act-on-context-engineering-audit-backlog
mode: multi-phase
phase: 03-sdk-hspec-dispatcher
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 03 — SDK hspec dispatcher

## Summary

Consolidate the engineering plugin's eight-script Bash/Python surface behind a single Bash-only dispatcher executable `plugins/engineering/bin/hspec` with seven namespaces (`state`, `commit`, `decision`, `plan`, `research`, `vault`, `tree`). Built TDD-first against `bats-core`. Organized in three waves per D4 and calibrated wave-level per D8 (~15 tasks):

- Wave 1 (T-01..T-04): bootstrap — provision bats-core, create dispatcher skeleton, ship shared dispatch helper, define the canonical deprecation-shim warning helper. Sequential.
- Wave 2 (T-05..T-11): one task per namespace, parallel TDD subagents. Each task writes its `.bats` suite BEFORE migrating logic from the legacy script(s).
- Wave 3 (T-12..T-15): cutover. Convert legacy scripts to deprecation shims that delegate to the SDK; migrate skill invocations to `hspec <ns> <cmd>`; end-to-end smoke walkthrough.

Legacy scripts remain on disk as warning shims through phases 4 and 5; deletion happens in phase 6 (B-05) per D7. This phase does NOT delete them.

## Pre-conditions (already locked)

- D3: `bin/hspec-sdk` is in-scope for this task as its own phase.
- D4: Bash-only, namespaces `state`/`commit`/`decision`/`plan`/`research`/`vault`/`tree`, legacy scripts become deprecation shims, three waves.
- D7: bats-core mandatory; TDD on Wave 2; shims deleted in B-05 (NOT here).
- D8: wave-level granularity, ~15 tasks total.

## Open-for-planner items addressed in this phase

- SDK W2 commit coordination — encoded in T-04 (helper) and noted in every Wave-2 namespace task.
- bats-core dependency — decided in T-01 notes (vendored as git submodule under `plugins/engineering/tests/.bats/bats-core` plus optional system fallback).
- Shim deprecation warning format — decided in T-04 and reused by all Wave-3 cutover tasks.

## Tasks

<task id="T-01">
  <name>Provision bats-core test framework under tests/.bats</name>
  <description><![CDATA[
Provision the bats-core test framework so every Wave-2 namespace task can drive its TDD loop. Decision (resolves the "bats-core dependency" open-for-planner item from FINDINGS): vendor bats-core as a pinned copy under plugins/engineering/tests/.bats/bats-core (single-tree copy of the upstream tag v1.11.0, no submodule, no network at test time) plus two helper sub-libraries bats-support and bats-assert under plugins/engineering/tests/.bats/bats-support and plugins/engineering/tests/.bats/bats-assert. Rationale: zero new runtime deps, deterministic CI, works offline, mirrors how the project already vendors small Bash helpers. Add a tiny runner script plugins/engineering/tests/run-bats.sh that invokes the vendored binary with --recursive on plugins/engineering/tests/ and forwards args. Document the provisioning + upgrade procedure in plugins/engineering/tests/.bats/README.md (include the upstream tag, the copy command, and the verification command). Do NOT wire bats into any pre-existing CI yet; this phase only needs it locally runnable so each Wave-2 subagent can iterate.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/tests/.bats/bats-core/
    - plugins/engineering/tests/.bats/bats-support/
    - plugins/engineering/tests/.bats/bats-assert/
    - plugins/engineering/tests/.bats/README.md
    - plugins/engineering/tests/run-bats.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -x plugins/engineering/tests/.bats/bats-core/bin/bats` succeeds.]]>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh --version` prints a version string starting with "Bats".]]>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/` exits 0 (with zero test files it should print "no tests found" and exit 0 — the runner MUST tolerate the empty-suite case for this task to pass).]]>
    - <![CDATA[`grep -q 'v1.11.0' plugins/engineering/tests/.bats/README.md` confirms the pinned upstream tag is documented.]]>
  </verification_criteria>
  <notes><![CDATA[Provisioning strategy: vendored copy (not submodule, not prereq). Single source of truth for the version is the README.md tag line. If bats-core later moves, bump the tag, recopy, rerun this verification. The "no tests found exits 0" behavior is part of the runner contract because Wave-2 tasks start with an empty suite and add bats files incrementally.]]></notes>
</task>

<task id="T-02">
  <name>Create bin/hspec dispatcher entry point with namespace routing</name>
  <description><![CDATA[
Create the executable plugins/engineering/bin/hspec — a thin Bash entry point that:
  1. Sets shellopts (set -euo pipefail).
  2. Resolves its own real path (readlink -f) so it can locate plugins/engineering/lib/ relative to itself.
  3. Sources plugins/engineering/lib/dispatch.sh (created in T-03).
  4. Parses argv[1] as the namespace (state | commit | decision | plan | research | vault | tree).
  5. Delegates to plugins/engineering/lib/cmd-<ns>.sh by sourcing it and calling cmd_<ns>_main "$@" with the namespace already shifted off.
  6. Implements `hspec --help` and `hspec --version` at the dispatcher level; per-namespace --help is delegated.
  7. Exits 2 with a usage-on-stderr message for unknown namespaces.
At this point only the entry-point and routing exist; the seven cmd-*.sh files do not yet need to exist beyond stub placeholders that print "namespace not yet implemented" and exit 1. Wave 2 fills them in.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/bin/hspec
    - plugins/engineering/lib/cmd-state.sh
    - plugins/engineering/lib/cmd-commit.sh
    - plugins/engineering/lib/cmd-decision.sh
    - plugins/engineering/lib/cmd-plan.sh
    - plugins/engineering/lib/cmd-research.sh
    - plugins/engineering/lib/cmd-vault.sh
    - plugins/engineering/lib/cmd-tree.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - <![CDATA[`test -x plugins/engineering/bin/hspec`.]]>
    - <![CDATA[`plugins/engineering/bin/hspec --version` prints a non-empty version string and exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec --help` lists every one of the seven namespaces (state, commit, decision, plan, research, vault, tree).]]>
    - <![CDATA[`plugins/engineering/bin/hspec bogus-ns 2>&1 >/dev/null` exits with status 2 and the stderr message contains "unknown namespace".]]>
    - <![CDATA[For each ns in state commit decision plan research vault tree: `plugins/engineering/bin/hspec $ns --help` exits 0 OR exits 1 with stderr "not yet implemented" — the stub contract is acceptable until Wave 2 fills the namespace.]]>
  </verification_criteria>
  <notes><![CDATA[Keep this file short — it is pure routing. Business logic belongs in lib/cmd-*.sh. The version string should be hard-coded as 0.1.0 in this task; later tasks may relocate it into lib/version.sh if needed.]]></notes>
</task>

<task id="T-03">
  <name>Author lib/dispatch.sh shared helper and tests/test_helper.bash</name>
  <description><![CDATA[
Create plugins/engineering/lib/dispatch.sh as the shared helper sourced by bin/hspec. It provides:
  - hspec_die(msg, exit_code) — prints to stderr and exits.
  - hspec_usage(ns) — prints the per-namespace usage block (each lib/cmd-<ns>.sh registers its usage by defining a function cmd_<ns>_usage that hspec_usage calls).
  - hspec_resolve_root() — returns the absolute path to plugins/engineering/ regardless of CWD.
  - hspec_require_cmd(name) — fails fast if a required external binary is missing (used later by cmd-vault.sh to require python3).
Also create plugins/engineering/tests/test_helper.bash — sourced by every .bats file. It:
  - Resolves HSPEC_ROOT to the absolute plugins/engineering/ path.
  - Exports PATH so that the test process sees the in-tree bin/hspec ahead of any system copy.
  - Loads bats-support and bats-assert from the vendored locations under tests/.bats/.
  - Provides a setup() helper that creates a per-test temp directory and a teardown() that cleans it up.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/dispatch.sh
    - plugins/engineering/tests/test_helper.bash
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -q '^hspec_die()' plugins/engineering/lib/dispatch.sh` and the same for hspec_usage, hspec_resolve_root, hspec_require_cmd.]]>
    - <![CDATA[`bash -n plugins/engineering/lib/dispatch.sh` (syntax check) exits 0.]]>
    - <![CDATA[`bash -n plugins/engineering/tests/test_helper.bash` exits 0.]]>
    - <![CDATA[`grep -q 'load .*bats-support' plugins/engineering/tests/test_helper.bash` and the same for bats-assert.]]>
    - <![CDATA[Source-loading test: a one-liner `bash -c 'set -e; source plugins/engineering/lib/dispatch.sh; type -t hspec_die'` prints "function".]]>
  </verification_criteria>
  <notes><![CDATA[Every Wave-2 namespace .bats file is required to start with `load ../test_helper`. This is the single source of truth for test bootstrap. If a Wave-2 task needs a helper not in test_helper.bash, the task may extend test_helper.bash — but no namespace test file may define its own private bootstrap.]]></notes>
</task>

<task id="T-04">
  <name>Author lib/legacy-shim.sh deprecation helper and document W2 commit-coordination protocol</name>
  <description><![CDATA[
Resolves the "shim deprecation warning format" open-for-planner item AND the "SDK W2 commit coordination" open-for-planner item in a single task because both are wave-dispatcher concerns and both live as documentation/helpers that every Wave-2 and Wave-3 task references.

Part A — shim deprecation helper (plugins/engineering/lib/legacy-shim.sh):
  Defines exactly one function `hspec_legacy_shim_warn(legacy_name, replacement_invocation)`. Contract:
    - Writes a single multi-line message to stderr (NEVER stdout, so script consumers reading stdout are unaffected).
    - Format (CDATA-protected example):
        [hspec deprecated] plugins/engineering/scripts/<legacy_name> is a deprecation shim.
        [hspec deprecated]   replace with: <replacement_invocation>
        [hspec deprecated]   shim will be deleted in phase 06 (B-05) per decision #7.
    - Returns 0; exit-code of the caller is preserved (the shim does its real work by exec-ing the new SDK command).
    - Honors HSPEC_SILENCE_DEPRECATION=1 to suppress the warning (needed for golden-output tests that don't want stderr noise).

Part B — Wave-2 commit-coordination protocol (plugins/engineering/lib/W2-COMMIT-PROTOCOL.md):
  Plain-prose .md sourced by every Wave-2 task. It locks the protocol:
    1. Each of the seven Wave-2 subagents owns its own namespace files: lib/cmd-<ns>.sh and tests/cmd-<ns>.bats. No subagent touches another namespace's files.
    2. A subagent commits ONLY when its full bats suite for that namespace is green AND `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-<ns>.bats` exits 0.
    3. Each subagent commits via commit-task.sh (still functional in this phase — it has not yet been shim'd; the shim conversion happens in Wave 3).
    4. The wave-dispatcher serializes commit invocations by holding a file-lock at plugins/engineering/tests/.W2-commit.lock (flock-based) — only one subagent commits at a time. Subagents that fail to acquire the lock retry with backoff.
    5. Wave 3 cannot start until git log shows seven commits with the conventional message prefix `feat(hspec-sdk): cmd-<ns>` (one per namespace).
This .md is documentation+contract; no executable code beyond an example flock invocation block.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/legacy-shim.sh
    - plugins/engineering/lib/W2-COMMIT-PROTOCOL.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -q '^hspec_legacy_shim_warn()' plugins/engineering/lib/legacy-shim.sh`.]]>
    - <![CDATA[Source-test: `bash -c 'source plugins/engineering/lib/legacy-shim.sh; hspec_legacy_shim_warn fake.sh "hspec fake cmd" 2>&1 1>/dev/null'` prints output that contains the literal substring "deprecation shim".]]>
    - <![CDATA[Silence-test: `bash -c 'HSPEC_SILENCE_DEPRECATION=1 source plugins/engineering/lib/legacy-shim.sh; hspec_legacy_shim_warn fake.sh "hspec fake cmd" 2>&1'` produces empty output.]]>
    - <![CDATA[`grep -q 'phase 06' plugins/engineering/lib/legacy-shim.sh` — the cutoff phase is referenced in the warning template.]]>
    - <![CDATA[`grep -q 'W2-commit.lock' plugins/engineering/lib/W2-COMMIT-PROTOCOL.md` — the flock path is documented.]]>
    - <![CDATA[`grep -q 'feat(hspec-sdk): cmd-' plugins/engineering/lib/W2-COMMIT-PROTOCOL.md` — the canonical commit-message prefix is documented.]]>
  </verification_criteria>
  <notes><![CDATA[Both Wave-2 and Wave-3 tasks reference this file. Wave-2 tasks reference it for the commit-coordination protocol (Part B). Wave-3 tasks source legacy-shim.sh (Part A) inside each rewritten legacy script. The HSPEC_SILENCE_DEPRECATION env var exists so the Wave-3 smoke walkthrough (T-15) can run without flooding stderr.]]></notes>
</task>

<task id="T-05">
  <name>Wave-2: migrate state namespace (cmd-state.sh + cmd-state.bats)</name>
  <description><![CDATA[
TDD-first migration of plugins/engineering/scripts/hspec-state.sh into the SDK namespace `state`.

Procedure (strict order):
  1. Open hspec-state.sh and enumerate every public subcommand the script exposes (e.g. assert, transition, snapshot, get, set — the exact list comes from the script header and case-statement).
  2. Write plugins/engineering/tests/cmd-state.bats BEFORE writing any namespace code. The .bats file MUST cover, at minimum: every subcommand's happy path; every subcommand's --help; the error path for unknown subcommand; one regression test per state-transition rule the legacy script enforces.
  3. Implement plugins/engineering/lib/cmd-state.sh. It must define `cmd_state_main` and `cmd_state_usage` and dispatch internal subcommands. Business logic ports verbatim from hspec-state.sh (no behavior change in this phase — that is B-01's job, already shipped in phase 02).
  4. Run `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-state.bats` and ensure all tests pass before committing.
  5. Commit using commit-task.sh with message prefix `feat(hspec-sdk): cmd-state` per the W2 commit protocol (T-04 Part B). Hold the flock at tests/.W2-commit.lock during commit.

Do NOT touch hspec-state.sh in this task — Wave 3 (T-12) converts it to a shim.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-state.sh
    - plugins/engineering/tests/cmd-state.bats
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-state.bats` exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec state --help` exits 0 and lists every subcommand the legacy hspec-state.sh exposed (use `grep -c '^[[:space:]]*[a-z][a-z_-]*)' plugins/engineering/scripts/hspec-state.sh` to count legacy subcommands and confirm parity).]]>
    - <![CDATA[`grep -q 'cmd_state_main' plugins/engineering/lib/cmd-state.sh` and the same for `cmd_state_usage`.]]>
    - <![CDATA[Test count check: `plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-state.bats --count` reports a non-zero count.]]>
    - <![CDATA[Bash syntax: `bash -n plugins/engineering/lib/cmd-state.sh` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Parallel-with: T-06, T-07, T-08, T-09, T-10, T-11. Per W2-COMMIT-PROTOCOL.md the wave-dispatcher serializes the actual `git commit` step via flock — implementation in this task only needs to invoke commit-task.sh once the bats suite is green.]]></notes>
</task>

<task id="T-06">
  <name>Wave-2: migrate commit namespace (cmd-commit.sh + cmd-commit.bats)</name>
  <description><![CDATA[
TDD-first migration of plugins/engineering/scripts/commit-task.sh into the SDK namespace `commit`. Same five-step procedure as T-05 (read legacy → write .bats first → port logic → bats green → flock-serialized commit).

The `commit` namespace MUST cover the stage-aware commit pipeline (the existing commit-task.sh entry points, including any pre-commit checks, message templating, stage detection, and the conventional-commits assertion). Subcommand surface (verify against the script header before finalizing): `commit run` for the main pipeline, `commit --help`, plus any helper subcommands the script already exposes via flags. Map flags to subcommands when natural (e.g. `--dry-run` stays as a flag on `commit run`).

Care: commit-task.sh is what every other Wave-2 task USES to commit. This task implements the namespace but the legacy script itself stays live throughout Wave 2 — the cutover to a shim is in Wave 3 (T-12). DO NOT convert commit-task.sh to a shim in this task.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-commit.sh
    - plugins/engineering/tests/cmd-commit.bats
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-commit.bats` exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec commit --help` exits 0.]]>
    - <![CDATA[`grep -q 'cmd_commit_main' plugins/engineering/lib/cmd-commit.sh`.]]>
    - <![CDATA[Legacy script untouched: `diff <(git show HEAD~0:plugins/engineering/scripts/commit-task.sh) plugins/engineering/scripts/commit-task.sh` is empty (no changes to the legacy file in this task).]]>
    - <![CDATA[Bash syntax: `bash -n plugins/engineering/lib/cmd-commit.sh` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Parallel-with: T-05, T-07, T-08, T-09, T-10, T-11. The `tree status` companion subcommand is NOT here — assert-clean-tree.sh maps to the `tree` namespace (T-11).]]></notes>
</task>

<task id="T-07">
  <name>Wave-2: migrate decision namespace (cmd-decision.sh + cmd-decision.bats)</name>
  <description><![CDATA[
TDD-first migration of plugins/engineering/scripts/add-decision.sh into the SDK namespace `decision`. Same five-step procedure as T-05.

Subcommand surface (verify against the script header): at minimum `decision add` (the existing add-decision.sh pipeline that writes into decisions.json) and `decision list` if the script already exposes it. Per-subcommand --help. The grill_vault.py decisions-related surface is NOT here — it lives in the `vault` namespace (T-10) because grill_vault.py is a distinct interactive tool, even though it touches decisions.json. The split is: `decision` is the non-interactive CRUD over decisions.json; `vault` is the interactive grill loop.

Behavior parity: porting only. No semantic changes.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-decision.sh
    - plugins/engineering/tests/cmd-decision.bats
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-decision.bats` exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec decision --help` exits 0 and lists `add` as a subcommand.]]>
    - <![CDATA[`grep -q 'cmd_decision_main' plugins/engineering/lib/cmd-decision.sh`.]]>
    - <![CDATA[Round-trip test in .bats: piping a known-good JSON decision through `hspec decision add` produces the same on-disk decisions.json shape that `add-decision.sh` produces for the same input.]]>
  </verification_criteria>
  <notes><![CDATA[Parallel-with: T-05, T-06, T-08, T-09, T-10, T-11. Vault interactive surface is intentionally separated into T-10.]]></notes>
</task>

<task id="T-08">
  <name>Wave-2: migrate plan namespace (cmd-plan.sh + cmd-plan.bats)</name>
  <description><![CDATA[
TDD-first migration of plugins/engineering/scripts/extract-plan.sh AND plugins/engineering/scripts/compute-waves.sh into the SDK namespace `plan`. Same five-step procedure as T-05.

Subcommand surface (verify against the script headers):
  - `plan extract <PLAN.md>` — ports extract-plan.sh behavior (validate XML, emit JSON to stdout).
  - `plan extract --validate-only <PLAN.md>` — preserves the --validate-only flag that the planner agent (this very prompt!) depends on.
  - `plan waves <PLAN.json>` — ports compute-waves.sh behavior.
  - Per-subcommand --help.

CRITICAL: --validate-only is on the parse-and-validate hot path used by every planner agent invocation. Its CLI must remain bit-identical (same exit codes, same stderr on error). Add an explicit .bats test that feeds a malformed PLAN.md and asserts non-zero exit with a stderr fragment matching the legacy script's error format.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-plan.sh
    - plugins/engineering/tests/cmd-plan.bats
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-plan.bats` exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec plan --help` exits 0 and lists `extract` and `waves`.]]>
    - <![CDATA[Parity test: for a known-good fixture PLAN.md, `plugins/engineering/bin/hspec plan extract <fixture>` and `plugins/engineering/scripts/extract-plan.sh <fixture>` produce byte-identical stdout. (The .bats file MUST include this assertion.)]]>
    - <![CDATA[`plugins/engineering/bin/hspec plan extract --validate-only <known-malformed-fixture>` exits non-zero and prints a parse error to stderr.]]>
    - <![CDATA[Bash syntax: `bash -n plugins/engineering/lib/cmd-plan.sh` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Parallel-with: T-05, T-06, T-07, T-09, T-10, T-11. validate-verdict.sh and check-gates.sh do NOT belong here — they map to `research` (T-09) because they are gate/research-loop helpers, not plan parsers.]]></notes>
</task>

<task id="T-09">
  <name>Wave-2: migrate research namespace (cmd-research.sh + cmd-research.bats)</name>
  <description><![CDATA[
TDD-first migration of plugins/engineering/scripts/research-dispatch.sh AND plugins/engineering/scripts/check-gates.sh AND plugins/engineering/scripts/validate-verdict.sh into the SDK namespace `research`. Same five-step procedure as T-05.

Subcommand surface (verify against the script headers):
  - `research dispatch <args>` — ports research-dispatch.sh (the main fan-out to research subagents).
  - `research gates <args>` — ports check-gates.sh (the gate-state inspector).
  - `research verdict <args>` — ports validate-verdict.sh (the PASS/REVISE/BLOCK validator).
  - Per-subcommand --help.

Rationale for the grouping: all three scripts implement parts of the research/judge loop and the gating that decides whether the loop continues. Keeping them under one namespace lets the consuming skill agents discover the surface via `hspec research --help`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-research.sh
    - plugins/engineering/tests/cmd-research.bats
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-research.bats` exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec research --help` exits 0 and lists `dispatch`, `gates`, `verdict`.]]>
    - <![CDATA[Parity test for each subcommand: identical stdout to the corresponding legacy script on a fixture invocation (asserted in cmd-research.bats).]]>
    - <![CDATA[Bash syntax: `bash -n plugins/engineering/lib/cmd-research.sh` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Parallel-with: T-05, T-06, T-07, T-08, T-10, T-11. research-dispatch.sh hard-codes model IDs — the externalization into lib/research-config.sh is B-05 work (phase 6), NOT this phase. Port the hard-codes as-is.]]></notes>
</task>

<task id="T-10">
  <name>Wave-2: migrate vault namespace (cmd-vault.sh + cmd-vault.bats)</name>
  <description><![CDATA[
TDD-first migration of plugins/engineering/scripts/grill_vault.py into the SDK namespace `vault`. Same five-step procedure as T-05.

Python-wrapping strategy (judgement call resolved here): keep grill_vault.py on disk as a callable Python script; cmd-vault.sh is a Bash wrapper that locates python3 (via hspec_require_cmd from T-03), then `exec python3 plugins/engineering/scripts/grill_vault.py "$@"` with the namespace-stripped argv. Rationale: the file is 23KB of Python; rewriting in Bash is out of scope; calling out-of-process keeps the SDK Bash-only at the dispatcher layer while preserving the existing Python implementation untouched. This is consistent with D4 ("Bash-puro com dispatcher único") — the dispatcher is Bash; downstream impls may exec other interpreters.

Subcommand surface: at minimum a single passthrough `vault` that forwards all args to grill_vault.py, plus a `vault --help` that prints both the SDK preamble and the Python script's own --help (capture via `python3 grill_vault.py --help` and indent it). Verify in .bats that `hspec vault --help` exits 0 and the Python --help text appears verbatim.

The legacy grill_vault.py file itself is NOT renamed or moved here — Wave 3 will not even shim it because it is invoked via `python3` directly today, not via a shell wrapper. Instead, Wave 3's cutover (T-13) updates the skill files that currently say `python3 plugins/engineering/scripts/grill_vault.py` to say `hspec vault` (or keep both with a deprecation note — decision deferred to T-13).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-vault.sh
    - plugins/engineering/tests/cmd-vault.bats
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-vault.bats` exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec vault --help` exits 0 and stdout contains a fragment of the Python script's own --help text.]]>
    - <![CDATA[`grep -q 'hspec_require_cmd python3' plugins/engineering/lib/cmd-vault.sh` — python3 dependency is asserted up front.]]>
    - <![CDATA[Round-trip parity: for one fixture invocation, `plugins/engineering/bin/hspec vault <args>` and `python3 plugins/engineering/scripts/grill_vault.py <args>` produce identical stdout (.bats assertion).]]>
    - <![CDATA[Bash syntax: `bash -n plugins/engineering/lib/cmd-vault.sh` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Parallel-with: T-05, T-06, T-07, T-08, T-09, T-11. Python-wrapping strategy: exec out-of-process (NOT rewrite in Bash, NOT embed via python3 - <<'PY' heredoc — both add maintenance burden for no gain).]]></notes>
</task>

<task id="T-11">
  <name>Wave-2: migrate tree namespace (cmd-tree.sh + cmd-tree.bats)</name>
  <description><![CDATA[
TDD-first migration of plugins/engineering/scripts/assert-clean-tree.sh into the SDK namespace `tree`. Same five-step procedure as T-05.

Subcommand surface (verify against the script header):
  - `tree assert-clean` — ports assert-clean-tree.sh (fails non-zero if the working tree has uncommitted changes).
  - `tree --help` and `tree assert-clean --help`.

This is the smallest namespace. Keep cmd-tree.sh minimal — no speculative future subcommands. If a future phase wants `tree status`, that's a future change.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-tree.sh
    - plugins/engineering/tests/cmd-tree.bats
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-tree.bats` exits 0.]]>
    - <![CDATA[`plugins/engineering/bin/hspec tree --help` exits 0 and lists `assert-clean`.]]>
    - <![CDATA[Parity test: in a known-dirty git fixture, `hspec tree assert-clean` and `assert-clean-tree.sh` both exit non-zero with matching exit codes (.bats assertion).]]>
    - <![CDATA[Bash syntax: `bash -n plugins/engineering/lib/cmd-tree.sh` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Parallel-with: T-05, T-06, T-07, T-08, T-09, T-10. End of Wave 2.]]></notes>
</task>

<task id="T-12">
  <name>Wave-3: convert seven legacy shell scripts to deprecation shims</name>
  <description><![CDATA[
For each of the seven legacy shell scripts (hspec-state.sh, commit-task.sh, add-decision.sh, extract-plan.sh, compute-waves.sh, research-dispatch.sh, check-gates.sh, validate-verdict.sh, assert-clean-tree.sh), replace its body with a thin shim that:
  1. Sources plugins/engineering/lib/legacy-shim.sh (from T-04).
  2. Calls hspec_legacy_shim_warn with the legacy script's basename and the canonical replacement invocation (e.g. for hspec-state.sh the replacement is "hspec state").
  3. Exec's the SDK equivalent: `exec "$(dirname "$0")/../bin/hspec" <namespace> <subcommand> "$@"` where the namespace-subcommand mapping is derived from how the script was invoked. For scripts that previously took the subcommand as argv[1] (e.g. hspec-state.sh assert), this is a clean passthrough. For scripts that ARE the subcommand (e.g. assert-clean-tree.sh), the shim hard-codes the subcommand: `exec ".../bin/hspec" tree assert-clean "$@"`.

Note the count: nine scripts (the eight listed in FINDINGS plus validate-verdict.sh and check-gates.sh which were absorbed into the `research` namespace in T-09). Verify against the script directory listing — if the count diverges, the discrepancy is logged in the task's commit message rather than the planner silently choosing.

Critical: grill_vault.py is NOT shim'd here. It stays as-is and is invoked via `hspec vault` from now on; the Python file remains because cmd-vault.sh execs it. Per T-10.

Per D7, the shims will be deleted in phase 06 (B-05). They live for phases 03, 04, 05. This task only converts; deletion is out of scope.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
    - plugins/engineering/scripts/commit-task.sh
    - plugins/engineering/scripts/add-decision.sh
    - plugins/engineering/scripts/extract-plan.sh
    - plugins/engineering/scripts/compute-waves.sh
    - plugins/engineering/scripts/research-dispatch.sh
    - plugins/engineering/scripts/check-gates.sh
    - plugins/engineering/scripts/validate-verdict.sh
    - plugins/engineering/scripts/assert-clean-tree.sh
  </files_to_touch>
  <depends_on>T-05, T-06, T-07, T-08, T-09, T-10, T-11</depends_on>
  <verification_criteria>
    - <![CDATA[Every shim sources legacy-shim.sh: `for f in plugins/engineering/scripts/{hspec-state,commit-task,add-decision,extract-plan,compute-waves,research-dispatch,check-gates,validate-verdict,assert-clean-tree}.sh; do grep -q 'source.*legacy-shim.sh' "$f" || { echo "MISSING SHIM: $f"; exit 1; }; done` exits 0.]]>
    - <![CDATA[Every shim execs bin/hspec: same loop with `grep -q 'exec .*bin/hspec' "$f"` exits 0.]]>
    - <![CDATA[Stderr warning emitted: `plugins/engineering/scripts/assert-clean-tree.sh 2>&1 >/dev/null` contains the literal substring "deprecation shim".]]>
    - <![CDATA[Behavior preserved: running each shim with `--help` produces the same exit code as `hspec <ns> <subcommand> --help` (assert via a small shell loop in the .bats world or a one-off test script).]]>
    - <![CDATA[Bash syntax across all shims: `for f in plugins/engineering/scripts/*.sh; do bash -n "$f" || exit 1; done` exits 0.]]>
  </verification_criteria>
  <notes><![CDATA[Single task — NOT split by namespace — because all shims share the same template and converting them together is cheaper than nine micro-commits. Per D8 the SDK phase uses wave-level granularity, and this is one coherent unit of work (the cutover). The W2 commit-coordination protocol does NOT apply to Wave 3 — these tasks are sequential after the seven Wave-2 tasks all land. legacy-shim.sh already documents that shims die in B-05.]]></notes>
</task>

<task id="T-13">
  <name>Wave-3: migrate hspec-create-plan and hspec-grill skill invocations to bin/hspec</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-create-plan/SKILL.md (and any companions under that folder) AND plugins/engineering/skills/hspec-grill/SKILL.md (and any companions) so every invocation of a legacy script becomes the new SDK invocation:

  plugins/engineering/scripts/extract-plan.sh           -> hspec plan extract
  plugins/engineering/scripts/extract-plan.sh --validate-only -> hspec plan extract --validate-only
  plugins/engineering/scripts/validate-verdict.sh       -> hspec research verdict
  plugins/engineering/scripts/check-gates.sh            -> hspec research gates
  plugins/engineering/scripts/commit-task.sh            -> hspec commit run
  plugins/engineering/scripts/assert-clean-tree.sh      -> hspec tree assert-clean
  plugins/engineering/scripts/hspec-state.sh            -> hspec state
  plugins/engineering/scripts/add-decision.sh           -> hspec decision add
  plugins/engineering/scripts/compute-waves.sh          -> hspec plan waves
  plugins/engineering/scripts/research-dispatch.sh      -> hspec research dispatch
  python3 plugins/engineering/scripts/grill_vault.py    -> hspec vault

Scope is limited to these two skills in this task. Do NOT touch SKILL.md bodies for any other purpose (no frontmatter rewrites — that is B-04; no body splits — that is B-05). Only the literal script-invocation strings change.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-12</depends_on>
  <verification_criteria>
    - <![CDATA[Zero remaining legacy invocations in the touched files: `grep -RE 'plugins/engineering/scripts/(extract-plan|validate-verdict|check-gates|commit-task|assert-clean-tree|hspec-state|add-decision|compute-waves|research-dispatch)\.sh' plugins/engineering/skills/hspec-create-plan plugins/engineering/skills/hspec-grill` is empty.]]>
    - <![CDATA[At least one `hspec ` invocation appears in each touched file: `grep -c 'hspec [a-z]' plugins/engineering/skills/hspec-create-plan/SKILL.md` is >= 1 and same for hspec-grill/SKILL.md.]]>
    - <![CDATA[The shims still work end-to-end: `plugins/engineering/bin/hspec plan extract --validate-only <fixture>` produces the same result as the legacy invocation did (covered already by T-08 verification — re-asserted here informally).]]>
  </verification_criteria>
  <notes><![CDATA[W3 grouping granularity decision: group by CONSUMER skill, not by legacy script. Rationale: a single skill's PLAN.md typically references multiple legacy scripts, so editing the file once and changing every reference is one atomic commit. Three Wave-3 cutover tasks total (T-13, T-14) cover the seven currently-existing skill folders that invoke legacy scripts; the remaining skill folders that don't invoke any of these scripts need no change.]]></notes>
</task>

<task id="T-14">
  <name>Wave-3: migrate hspec-implement-plan, hspec-new-task, hspec-ship, hspec-audit, hspec-research, hspec-nuke, hspec-open-ticket, hspec-update-ticket skill invocations</name>
  <description><![CDATA[
Same mechanical rewrite as T-13, but applied across the remaining skill folders under plugins/engineering/skills/ that invoke any of the nine legacy scripts. Concretely:

  plugins/engineering/skills/hspec-implement-plan/
  plugins/engineering/skills/hspec-new-task/
  plugins/engineering/skills/hspec-ship/
  plugins/engineering/skills/hspec-audit/
  plugins/engineering/skills/hspec-research/
  plugins/engineering/skills/hspec-nuke/
  plugins/engineering/skills/hspec-open-ticket/
  plugins/engineering/skills/hspec-update-ticket/

For each folder, search SKILL.md and every companion .md for the legacy invocation patterns (the nine `plugins/engineering/scripts/*.sh` references plus the `python3 grill_vault.py` reference) and replace them with the SDK form per the mapping in T-13.

Same scope discipline: ONLY swap invocation strings. No frontmatter changes (B-04), no body splits (B-05).

Some of these skill folders may contain ZERO legacy invocations — in that case the folder is touched in <files_to_touch> only nominally (or omitted; the task's verification accepts either). The verification asserts the negative globally rather than per-file.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-new-task/SKILL.md
    - plugins/engineering/skills/hspec-ship/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
    - plugins/engineering/skills/hspec-research/SKILL.md
    - plugins/engineering/skills/hspec-nuke/SKILL.md
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-12</depends_on>
  <verification_criteria>
    - <![CDATA[Zero remaining legacy invocations across the listed skill folders: `grep -RE 'plugins/engineering/scripts/(extract-plan|validate-verdict|check-gates|commit-task|assert-clean-tree|hspec-state|add-decision|compute-waves|research-dispatch)\.sh' plugins/engineering/skills/hspec-implement-plan plugins/engineering/skills/hspec-new-task plugins/engineering/skills/hspec-ship plugins/engineering/skills/hspec-audit plugins/engineering/skills/hspec-research plugins/engineering/skills/hspec-nuke plugins/engineering/skills/hspec-open-ticket plugins/engineering/skills/hspec-update-ticket` is empty.]]>
    - <![CDATA[Zero remaining `python3 plugins/engineering/scripts/grill_vault.py` invocations in those folders: `grep -R 'python3 .*grill_vault\.py' plugins/engineering/skills/hspec-implement-plan plugins/engineering/skills/hspec-new-task plugins/engineering/skills/hspec-ship plugins/engineering/skills/hspec-audit plugins/engineering/skills/hspec-research plugins/engineering/skills/hspec-nuke plugins/engineering/skills/hspec-open-ticket plugins/engineering/skills/hspec-update-ticket` is empty.]]>
    - <![CDATA[Global cross-check: across plugins/engineering/skills/ as a whole (including T-13 targets), the same grep over all skill folders is empty — proving Wave 3 has completed the cutover.]]>
  </verification_criteria>
  <notes><![CDATA[Can be done in parallel with T-13 (both depend only on T-12), or sequentially — wave dispatcher's choice. Splitting from T-13 keeps each task's diff scannable.]]></notes>
</task>

<task id="T-15">
  <name>Wave-3: end-to-end smoke walkthrough of one archived hspec task path</name>
  <description><![CDATA[
Read-only smoke walkthrough to confirm the SDK cutover did not break any skill happy path. Procedure:

  1. Pick one archived task under .hspec/tasks/archived/ (suggested: the most recent one before this task — `2026-05-17-optimize-hspec-context-engineering-and-progressiv` since that's the audit source already used by this whole task).
  2. Walk through its FINDINGS.md, decisions.json, PLAN.md, and PR notes to identify every SDK-related command the task would have invoked (extract-plan, validate-verdict, check-gates, hspec-state transitions, add-decision, commit-task, assert-clean-tree, grill_vault).
  3. For each, run the NEW SDK invocation against the archived artifacts in read-only mode where possible (e.g. `hspec plan extract --validate-only <archived PLAN.md>`, `hspec state get <archived task>`, `hspec decision list <archived task>` if such a verb exists, etc.). Do NOT commit or mutate anything in this task.
  4. Record the results in a smoke-report at plugins/engineering/tests/SMOKE-REPORT-phase-03.md. For each command: which legacy invocation it replaced, the new invocation, exit code, and a one-line note. Include the cumulative count of distinct commands exercised.
  5. Set HSPEC_SILENCE_DEPRECATION=1 throughout so the report stays readable.

This task does NOT need to assert behavioral parity (that's already covered by the per-namespace parity .bats tests in T-05..T-11). The smoke walkthrough's purpose is to assert ROUTING — every new invocation resolves to a working command, no `unknown namespace` errors, no `not yet implemented` exits, no broken --help.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/tests/SMOKE-REPORT-phase-03.md
  </files_to_touch>
  <depends_on>T-13, T-14</depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/tests/SMOKE-REPORT-phase-03.md` (file exists and is non-empty).]]>
    - <![CDATA[Report covers at least the seven namespaces: `for ns in state commit decision plan research vault tree; do grep -q "hspec $ns" plugins/engineering/tests/SMOKE-REPORT-phase-03.md || { echo "missing ns: $ns"; exit 1; }; done` exits 0.]]>
    - <![CDATA[Every command line in the report shows exit code 0 (no failed routing): `grep -E '^- exit_code:' plugins/engineering/tests/SMOKE-REPORT-phase-03.md | grep -v ': 0' | wc -l` reports 0.]]>
    - <![CDATA[`grep -q '2026-05-17-optimize-hspec-context-engineering-and-progressiv' plugins/engineering/tests/SMOKE-REPORT-phase-03.md` — the archived task used as the smoke fixture is named in the report.]]>
  </verification_criteria>
  <notes><![CDATA[End of phase 3. After this commits, RoadMap should be updated to mark phase 03 done and phase 04 (B-03 shared/) ready. Roadmap update is the orchestrator's job, not part of this PLAN.]]></notes>
</task>
