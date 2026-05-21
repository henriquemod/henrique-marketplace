---
plan_id: 2026-05-21-morpheus-cli-codebase-analyst-subagent/phase-01
task_slug: 2026-05-21-morpheus-cli-codebase-analyst-subagent
mode: multi-phase
phase: 01-doctor-gate-and-sync-invariant
generated: 2026-05-21
iteration: 1
---

# PLAN: Phase 01 — doctor gate and sync invariant

## Summary

Land the dependency-invariant infrastructure mandated by ADR-0001: a new `hspec doctor` subcommand (install check, idempotent per-repo `morpheus init`, refusal to silently `morpheus bootstrap`), a best-effort `morpheus sync` hook in the success path of `hspec commit run`, and the documentation surface (`PRECONDITIONS.md` "Dependency preconditions" section, engineering README callout) that turns the invariant into a contract callers in Phase 03 can rely on. No agent body, no skill or narrow-agent edits, no caller integration — those are Phases 02 and 03.

## Tasks

<task id="T-01">
  <name>Create lib/cmd-doctor.sh implementing the doctor namespace</name>
  <description><![CDATA[
Create plugins/engineering/lib/cmd-doctor.sh following the sibling convention established by cmd-state.sh and cmd-commit.sh (header comment block, source-or-skip of dispatch.sh, cmd_doctor_usage helper, cmd_doctor_main entry point, _cmd_doctor_* helpers for internal logic).

Responsibilities of cmd_doctor_main (per decisions #9, #10, ADR-0001 Decision/Consequences):
  1. Install check — run `command -v morpheus`. If absent, print an actionable en-US error to stderr that names the install command (`cargo install --path crates/morpheus`) and return a distinct non-zero exit code (use 30 to avoid collisions with cmd-state/cmd-commit which use 4-24).
  2. Per-repo readiness — invoke `morpheus status` (JSON output) and inspect it. If status is not-ready / not-initialized, invoke `morpheus init` once. init is idempotent and cheap per decision #4 (init portion only — bootstrap portion superseded by #10/#11). On init failure return 31.
  3. Rebuild refusal — if `morpheus status` reports the index requires a full rebuild (anything that would require `morpheus bootstrap`), DO NOT call bootstrap. Print an en-US message instructing the user to run `morpheus bootstrap` manually and return 32. This is the explicit refusal mandated by decision #10.
  4. Standalone runnability — `hspec doctor` MUST be useful outside any hspec task. Do not read .hspec/state.json, do not require an active_task. The subcommand is a pure dependency gate.

Subcommand surface for v1: `hspec doctor` (no subcommands beneath it) plus `hspec doctor --help` and `hspec doctor -h`. Forward-compatible: future dependencies (gh, etc., per ADR-0001 Consequences) can plug in as additional checks here without breaking the surface.

Output discipline: success path emits a single one-line stdout confirmation ("hspec doctor: ok") so callers can grep; all diagnostic chatter goes to stderr. This matches the existing namespace pattern.

Notes on parsing morpheus status: rely on `morpheus status --json` or equivalent; if the precise field names are unknown at implementation time, the implementer SHOULD inspect the Morpheus docs mirror (`http://localhost:3000/`) and pick the canonical readiness flag rather than guessing. Decision points beyond what is locked here are escalation territory — surface in a follow-up note, do not silently invent contracts.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-doctor.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/lib/cmd-doctor.sh`.
    - `bash -n plugins/engineering/lib/cmd-doctor.sh` exits 0 (syntactically valid).
    - `grep -q '^cmd_doctor_main' plugins/engineering/lib/cmd-doctor.sh`.
    - `grep -q '^cmd_doctor_usage' plugins/engineering/lib/cmd-doctor.sh`.
    - `grep -q 'command -v morpheus' plugins/engineering/lib/cmd-doctor.sh`.
    - `grep -q 'morpheus init' plugins/engineering/lib/cmd-doctor.sh`.
    - `grep -q 'cargo install' plugins/engineering/lib/cmd-doctor.sh` (install hint is embedded).
    - `! grep -q 'morpheus bootstrap"' plugins/engineering/lib/cmd-doctor.sh || grep -q 'refuse\|manualmente\|manually' plugins/engineering/lib/cmd-doctor.sh` — bootstrap appears only in the refusal/instruction text, never as an invocation.
    - `grep -q 'dispatch.sh' plugins/engineering/lib/cmd-doctor.sh` (source-or-skip pattern preserved).
  </verification_criteria>
  <notes><![CDATA[Decisions #9, #10, #11 (supersedes #4's "agent auto-runs init"); ADR-0001. Sibling convention: plugins/engineering/lib/cmd-state.sh, lib/cmd-commit.sh.]]></notes>
</task>

<task id="T-02">
  <name>Register doctor namespace in bin/hspec dispatcher</name>
  <description><![CDATA[
Add `doctor` to the namespace surface of plugins/engineering/bin/hspec so `hspec doctor` resolves to lib/cmd-doctor.sh via the existing dispatch chain (bin/hspec lines ~28-34 / 33 / 96-104).

Changes required:
  1. Append `doctor` to the HSPEC_NAMESPACES bash array (line 33).
  2. Add a `doctor     dependency gate (Morpheus installed + repo initialized; see docs/adr/0001)` row to the Namespaces block printed by hspec_print_usage.
  3. Update the file's top-level header comment listing the namespaces (line 8) to include `doctor`.

No other changes to bin/hspec — the existing `cmd_file="${HSPEC_LIB_DIR}/cmd-${ns}.sh"` resolution and `cmd_${ns}_main` entry-point invocation handle the new namespace automatically.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/bin/hspec
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `bash -n plugins/engineering/bin/hspec` exits 0.
    - `grep -qE 'HSPEC_NAMESPACES=\([^)]*\bdoctor\b' plugins/engineering/bin/hspec`.
    - `grep -q '  doctor ' plugins/engineering/bin/hspec` (usage block contains the doctor row).
    - <![CDATA[`bash plugins/engineering/bin/hspec --help 2>&1 | grep -q '^\s*doctor\b'`.]]>
    - <![CDATA[`bash plugins/engineering/bin/hspec doctor --help 2>&1 | grep -qi 'doctor'` (dispatch resolves and per-namespace help renders).]]>
  </verification_criteria>
  <notes><![CDATA[Decision #9. The dispatcher is pure routing per the file header — keep business logic in cmd-doctor.sh.]]></notes>
</task>

<task id="T-03">
  <name>Hook best-effort morpheus sync into hspec commit run success path</name>
  <description><![CDATA[
Modify plugins/engineering/scripts/commit-task-impl.sh so that after a successful `git commit` and after the existing post-commit dirty-tree warning block, the script invokes `morpheus sync` as a best-effort, non-fatal step. Insertion point: between line 274 (closing brace of the LEFTOVER block) and line 275 (`exit 0`).

Required behavior (decision #14, FINDINGS §4 open-for-planner #4):
  1. Only run when `command -v morpheus` succeeds. If Morpheus is absent at this moment (unusual — `hspec doctor` should have gated upstream, but commit-task-impl is also reachable directly), skip silently. Rationale: the commit itself has ALREADY succeeded; sync is a freshness optimization, not a correctness gate.
  2. Run `morpheus sync` with stdout redirected to /dev/null and stderr captured. The script MUST NOT propagate sync's exit code — wrap with `|| true` (or equivalent) so the overall script still exits 0 on a sync failure.
  3. On sync failure (non-zero exit OR captured stderr non-empty), emit a single en-US warning line to stderr of the form `warning: morpheus sync failed (best-effort); index may be stale — run 'morpheus sync' manually or 'hspec doctor' to diagnose`. Do not flood stderr with sync's raw stderr; the line above is the contract for callers.
  4. Honor an opt-out: if the env var `HSPEC_COMMIT_SKIP_MORPHEUS_SYNC` is set to a non-empty value, skip the sync step entirely (silently). This is the escape hatch used by the test in T-06 and by future test fixtures that should not touch a real morpheus binary.

No changes to behavior of the existing dirty-tree warning. No changes to exit codes. No changes to the commit message construction.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/commit-task-impl.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `bash -n plugins/engineering/scripts/commit-task-impl.sh` exits 0.
    - `grep -q 'morpheus sync' plugins/engineering/scripts/commit-task-impl.sh`.
    - `grep -q 'HSPEC_COMMIT_SKIP_MORPHEUS_SYNC' plugins/engineering/scripts/commit-task-impl.sh`.
    - `grep -qi 'best-effort\|best effort' plugins/engineering/scripts/commit-task-impl.sh`.
    - `awk '/morpheus sync/{found=1} END{exit !found}' plugins/engineering/scripts/commit-task-impl.sh` AND the matched line appears after the `git commit -F` line — `grep -n 'git commit -F\|morpheus sync' plugins/engineering/scripts/commit-task-impl.sh` shows the `git commit -F` line number strictly smaller than the `morpheus sync` line number.
    - Existing dirty-tree warning text `Aviso: working tree ainda contém arquivos pendentes` still present (no regression).
    - Existing `exit 0` at end of file still present (`tail -n 5 plugins/engineering/scripts/commit-task-impl.sh | grep -q '^exit 0'`).
  </verification_criteria>
  <notes><![CDATA[Decision #14. The choke-point invariant: every hspec mutation already flows through `hspec commit run`, so wiring sync here covers codex apply_patch, manual git merges, and any path that escapes Claude Code's PostToolUse hooks. The commit must remain successful even if sync fails — sync is a freshness optimization, not a correctness gate.]]></notes>
</task>

<task id="T-04">
  <name>Add "Dependency preconditions" section to shared/PRECONDITIONS.md</name>
  <description><![CDATA[
Append a new H2 section titled `## Dependency preconditions` to plugins/engineering/shared/PRECONDITIONS.md, placed BEFORE the existing `## Per-stage preconditions` section so it sits next to "Universal preconditions" (since dependency gating is universal in scope per decision #9).

Section contents (en-US, per LANGUAGE-POLICY):
  - Open with a one-paragraph statement that Morpheus CLI is a hard requirement of hspec (cite docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md by relative path).
  - State the contract that EVERY stage skill's preamble MUST invoke `hspec doctor` alongside `hspec state assert` before any orchestration work. Use the same bullet/voice style as the existing Universal preconditions bullets.
  - State the contract for index freshness: index sync is enforced inside `hspec commit run` (best-effort post-commit), so skills do NOT need their own pre-call sync step.
  - Explicitly note that this section describes a contract Phase 03 will wire into individual skill files; the document edit itself does NOT touch any SKILL.md (cross-phase scope discipline).

DO NOT modify any other section of PRECONDITIONS.md. DO NOT touch SKILL.md files in this phase (caller integration is Phase 03 — see ROADMAP.md row 03).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/PRECONDITIONS.md
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
    - `grep -q '^## Dependency preconditions' plugins/engineering/shared/PRECONDITIONS.md`.
    - `grep -q 'hspec doctor' plugins/engineering/shared/PRECONDITIONS.md`.
    - `grep -q 'docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md' plugins/engineering/shared/PRECONDITIONS.md`.
    - `grep -q 'hard requirement' plugins/engineering/shared/PRECONDITIONS.md`.
    - <![CDATA[The "Dependency preconditions" heading appears BEFORE the "Per-stage preconditions" heading: `awk '/^## Dependency preconditions/{dep=NR} /^## Per-stage preconditions/{per=NR} END{exit !(dep>0 && per>0 && dep<per)}' plugins/engineering/shared/PRECONDITIONS.md`.]]>
    - Existing "## Universal preconditions" section still present and untouched (header line still matches).
    - <![CDATA[No SKILL.md was modified: `git diff --name-only HEAD 2>/dev/null | grep -q 'SKILL.md' && exit 1 || true` (caller skill edits belong to Phase 03).]]>
  </verification_criteria>
  <notes><![CDATA[Decision #9, ADR-0001. This is the contract advertisement. The actual SKILL.md edits that satisfy the contract are Phase 03 work per ROADMAP.md.]]></notes>
</task>

<task id="T-05">
  <name>Add Morpheus dependency callout to engineering README</name>
  <description><![CDATA[
Modify plugins/engineering/README.md to add a brief Morpheus dependency callout. The current file is a stub (6 lines, one skill row); append a short "## Dependencies" section after the existing skill list.

Required content:
  - One short sentence stating Morpheus CLI is a hard requirement of hspec, citing docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md.
  - The exact install command: `cargo install --path crates/morpheus`.
  - A pointer to `hspec doctor` as the validation/diagnosis tool.

Keep it brief — onboarding callout, not user manual. The README is allowed to grow later; this phase only seeds the dependency mention.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/README.md
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
    - `grep -q '^## Dependencies' plugins/engineering/README.md`.
    - `grep -q 'Morpheus' plugins/engineering/README.md`.
    - `grep -q 'cargo install --path crates/morpheus' plugins/engineering/README.md`.
    - `grep -q 'hspec doctor' plugins/engineering/README.md`.
    - `grep -q '0001-morpheus-cli-as-hard-requirement-for-hspec.md' plugins/engineering/README.md`.
    - Existing grill-with-docs row still present: `grep -q 'grill-with-docs' plugins/engineering/README.md`.
  </verification_criteria>
  <notes><![CDATA[ADR-0001 Consequences explicitly requires this README callout.]]></notes>
</task>

<task id="T-06">
  <name>Add test_cmd_doctor.sh covering install / init / rebuild-refusal paths</name>
  <description><![CDATA[
Create plugins/engineering/scripts/test_cmd_doctor.sh following the existing test convention (see test_commit_task_in_worktree.sh, test_hspec_config_agents.sh, test_worktree_helpers.sh): plain bash test_*.sh with inline pass/fail counters, no bats framework.

Test cases (use stub `morpheus` binaries on a temp PATH override so the tests never depend on a real Morpheus install):

  Case 1 — install missing. With PATH stripped of any morpheus binary, run `bash plugins/engineering/bin/hspec doctor`. Expect non-zero exit (specifically 30 per T-01) and stderr containing both `cargo install` and `morpheus`.

  Case 2 — init happy path. Provide a stub `morpheus` that on `status` reports not-initialized (first call) then ready (second call), and on `init` exits 0. Run `hspec doctor`. Expect exit 0, single-line stdout confirmation, and a stub-side log entry confirming `morpheus init` was invoked exactly once.

  Case 3 — rebuild refusal. Provide a stub `morpheus` that on `status` reports the index needs a full rebuild. Run `hspec doctor`. Expect non-zero exit (32 per T-01), stderr containing `morpheus bootstrap` and the manual-instruction language, and a stub-side log confirming `morpheus init` was NOT invoked AND `morpheus bootstrap` was NOT invoked.

  Case 4 — idempotence. Provide a stub `morpheus` where status reports ready on the very first call. Run `hspec doctor`. Expect exit 0 and a stub log confirming `morpheus init` was NOT invoked.

  Case 5 — standalone (no .hspec/). From a temp directory with no .hspec/ and a ready stub morpheus, run `hspec doctor`. Expect exit 0. Doctor must not require an active task.

Stub strategy: create a tempdir, write an executable `morpheus` shell script there, prepend that tempdir to PATH for the test invocation, and have the stub append its argv to a log file the test then asserts against.

Each case logs `ok:`/`FAIL:` lines using the pass/fail helpers from the existing test scripts; final summary prints `Total: N | PASS: P | FAIL: F` and the script exits 0 iff FAIL==0.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/test_cmd_doctor.sh
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/scripts/test_cmd_doctor.sh`.
    - `test -x plugins/engineering/scripts/test_cmd_doctor.sh` (executable bit set).
    - `bash -n plugins/engineering/scripts/test_cmd_doctor.sh` exits 0.
    - `grep -q 'hspec doctor' plugins/engineering/scripts/test_cmd_doctor.sh`.
    - `grep -q 'morpheus init' plugins/engineering/scripts/test_cmd_doctor.sh`.
    - `grep -q 'morpheus bootstrap' plugins/engineering/scripts/test_cmd_doctor.sh` (rebuild-refusal case present).
    - `grep -q 'PATH=' plugins/engineering/scripts/test_cmd_doctor.sh` (stub PATH override present).
    - Running the script via `bash plugins/engineering/scripts/test_cmd_doctor.sh` exits 0.
  </verification_criteria>
  <notes><![CDATA[Convention reference: plugins/engineering/scripts/test_commit_task_in_worktree.sh. The stub-morpheus approach mirrors how test_hspec_config_* fakes out external state without touching real installs.]]></notes>
</task>

<task id="T-07">
  <name>Add test_commit_morpheus_sync.sh covering the best-effort sync hook</name>
  <description><![CDATA[
Create plugins/engineering/scripts/test_commit_morpheus_sync.sh exercising the T-03 hook inside `hspec commit run`. Same test convention as T-06 (plain test_*.sh, stub PATH override, pass/fail counters).

Setup mirrors test_commit_task_in_worktree.sh:
  - mktemp repo with .hspec/state.json (active_task=demo) and .hspec/tasks/demo/ scaffolded.
  - `git init -q -b main`, seed commit, branch ready for a real `hspec commit run` invocation.

Test cases:

  Case 1 — sync succeeds. Provide a stub `morpheus` whose `sync` exits 0. Stage a file, run `hspec commit run --stage implement --subject "test(demo): exercise sync"`. Expect exit 0, the commit landed (`git log -1 --pretty=%s` matches), and the stub-side log confirms `morpheus sync` was invoked exactly once after the commit.

  Case 2 — sync fails, commit still succeeds. Provide a stub `morpheus` whose `sync` exits 17 and writes "boom" to its stderr. Stage a file, run `hspec commit run` with the same flags. Expect exit 0 (commit MUST succeed), the commit landed, stderr from the wrapper contains the canonical warning line (`warning: morpheus sync failed` substring), and the stub log still shows the sync attempt.

  Case 3 — opt-out env var skips sync. Set `HSPEC_COMMIT_SKIP_MORPHEUS_SYNC=1`. Stage a file, run `hspec commit run`. Expect exit 0, commit landed, and the stub log shows NO `morpheus sync` invocation.

  Case 4 — morpheus binary absent on PATH. Strip morpheus from PATH entirely. Stage a file, run `hspec commit run`. Expect exit 0, commit landed, no warning about sync emitted (silent skip when binary missing — per T-03 spec, doctor handles that gate upstream).

The stub `morpheus` SHOULD distinguish argv[1]=="sync" from other invocations (logging behavior should not match if doctor were somehow exercising it during these tests — but commit-task-impl never calls doctor, so any sync log is from the T-03 hook).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/test_commit_morpheus_sync.sh
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/scripts/test_commit_morpheus_sync.sh`.
    - `test -x plugins/engineering/scripts/test_commit_morpheus_sync.sh`.
    - `bash -n plugins/engineering/scripts/test_commit_morpheus_sync.sh` exits 0.
    - `grep -q 'hspec commit run' plugins/engineering/scripts/test_commit_morpheus_sync.sh`.
    - `grep -q 'morpheus sync' plugins/engineering/scripts/test_commit_morpheus_sync.sh`.
    - `grep -q 'HSPEC_COMMIT_SKIP_MORPHEUS_SYNC' plugins/engineering/scripts/test_commit_morpheus_sync.sh`.
    - `grep -qi 'best.effort\|warning: morpheus sync failed' plugins/engineering/scripts/test_commit_morpheus_sync.sh`.
    - Running the script via `bash plugins/engineering/scripts/test_commit_morpheus_sync.sh` exits 0.
  </verification_criteria>
  <notes><![CDATA[Decision #14 — sync is best-effort post-commit. The "commit MUST succeed even if sync fails" property is the load-bearing invariant tested by Case 2.]]></notes>
</task>
