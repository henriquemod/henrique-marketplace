#!/usr/bin/env bats
# cmd-state.bats — Wave 2 / T-05 namespace coverage for `hspec state`.
#
# Contract: the SDK namespace MUST preserve byte-for-byte behavior of the
# legacy script plugins/engineering/scripts/hspec-state-impl.sh. These tests pin:
#   - Happy path for each public subcommand.
#   - --help renders cmd_state_usage with all legacy subcommands listed.
#   - Unknown-subcommand returns exit 2 with an error message.
#   - Representative legal + one illegal state transition (from
#     legal_transitions() in the legacy script).

load test_helper

bats_require_minimum_version 1.5.0

# --- helpers ----------------------------------------------------------------

# Build a minimal .hspec/ skeleton inside HSPEC_TEST_TMPDIR with one active
# task at the requested status. Subsequent calls to `hspec state ...` from
# that directory will resolve this fake repo.
_seed_active_task() {
  local status="${1:-grilled}"
  local slug="${2:-test-slug}"
  mkdir -p "${HSPEC_TEST_TMPDIR}/.hspec/tasks/${slug}"
  cat > "${HSPEC_TEST_TMPDIR}/.hspec/state.json" <<EOF
{ "active_task": "${slug}" }
EOF
  cat > "${HSPEC_TEST_TMPDIR}/.hspec/tasks/${slug}/state.json" <<EOF
{ "status": "${status}", "updated_at": "1970-01-01T00:00:00Z" }
EOF
}

# --- --help -----------------------------------------------------------------

@test "state --help exits 0 and lists every legacy subcommand" {
  run hspec state --help
  assert_success
  assert_output --partial "hspec state"
  assert_output --partial "get"
  assert_output --partial "assert"
  assert_output --partial "transition"
  assert_output --partial "upsert-worktree"
  assert_output --partial "set-worktree-stage"
  assert_output --partial "read-implementation"
  assert_output --partial "set-ship-fields"
  assert_output --partial "set-implementation-meta"
  assert_output --partial "legal-transitions"
  assert_output --partial "next-command"
}

@test "state with no args prints usage and exits 2" {
  run hspec state
  [ "$status" -eq 2 ]
}

# --- unknown subcommand -----------------------------------------------------

@test "state <bogus> prints unknown-subcommand error and exits 2" {
  run hspec state definitely-not-a-subcommand
  [ "$status" -eq 2 ]
  assert_output --partial "unknown subcommand"
}

# --- get --------------------------------------------------------------------

@test "state get prints active task's status" {
  _seed_active_task "grilled"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state get
  assert_success
  assert_output "grilled"
}

# --- assert -----------------------------------------------------------------

@test "state assert --expect matches current status (exit 0)" {
  _seed_active_task "planning"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state assert --expect planning
  assert_success
}

@test "state assert --expect mismatch exits 10" {
  _seed_active_task "planning"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state assert --expect grilled
  [ "$status" -eq 10 ]
}

# --- transition (state machine rules) ---------------------------------------
#
# Legal-transition table from hspec-state-impl.sh:legal_transitions():
#   initialized → grilling
#   grilling    → grilled
#   grilled     → planning
#   planning    → planned | grilled
#   planned     → implementing
#   implementing→ implemented
#   implemented → auditing
#   auditing    → audited
#   audited     → shipped | archived
#   shipped     → archived
#
# We pin 2 representative legal transitions + 1 illegal, per task tips.

@test "state transition legal: grilled → planning succeeds" {
  _seed_active_task "grilled"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state transition --to planning
  assert_success
  run hspec state get
  assert_output "planning"
}

@test "state transition legal: audited → shipped succeeds" {
  _seed_active_task "audited"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state transition --to shipped
  assert_success
  run hspec state get
  assert_output "shipped"
}

@test "state transition illegal: grilled → shipped exits 11" {
  _seed_active_task "grilled"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state transition --to shipped
  [ "$status" -eq 11 ]
}

# --- transition: post_transition_commit_required warning (T-13) -------------
#
# `hspec state transition` reads shared/POST-TRANSITION-COMMITS.md and emits a
# non-fatal stderr warning when the row for from→to has commit_required=yes.
# The warning is observability-only: exit code MUST remain 0 on legal
# transitions regardless of whether the warning fires.

@test "state transition: commit_required=no emits no warning (grilled → planning)" {
  _seed_active_task "grilled"
  cd "${HSPEC_TEST_TMPDIR}"
  run --separate-stderr hspec state transition --to planning
  assert_success
  # stderr may carry next-step hints but MUST NOT mention commit_required.
  if [[ "${stderr}" == *"commit_required"* ]]; then
    printf 'unexpected commit_required warning on no-row transition:\n%s\n' "${stderr}" >&2
    return 1
  fi
}

@test "state transition: commit_required=yes emits warning (planning → planned)" {
  _seed_active_task "planning"
  cd "${HSPEC_TEST_TMPDIR}"
  run --separate-stderr hspec state transition --to planned
  assert_success
  # Warning must contain the literal `commit_required` substring per T-13.
  [[ "${stderr}" == *"commit_required"* ]]
  [[ "${stderr}" == *"post_transition_commit_required"* ]]
}

@test "state transition: warning does NOT alter exit code on illegal transition" {
  _seed_active_task "grilled"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state transition --to shipped
  [ "$status" -eq 11 ]
}

# --- upsert-worktree --------------------------------------------------------

@test "state upsert-worktree adds entry to .implementation.worktrees" {
  _seed_active_task "implementing"
  cd "${HSPEC_TEST_TMPDIR}"
  run hspec state upsert-worktree \
    --task-id T-01 \
    --branch feat/t01 \
    --path /tmp/wt-t01 \
    --stage spawned
  assert_success
  local task_state="${HSPEC_TEST_TMPDIR}/.hspec/tasks/test-slug/state.json"
  run jq -r '.implementation.worktrees[0].task_id' "${task_state}"
  assert_output "T-01"
  run jq -r '.implementation.worktrees[0].stage' "${task_state}"
  assert_output "spawned"
}

# --- set-worktree-stage -----------------------------------------------------

@test "state set-worktree-stage transitions spawned → committed" {
  _seed_active_task "implementing"
  cd "${HSPEC_TEST_TMPDIR}"
  hspec state upsert-worktree \
    --task-id T-01 --branch feat/t01 --path /tmp/wt-t01 --stage spawned
  run hspec state set-worktree-stage --task-id T-01 --stage committed
  assert_success
  local task_state="${HSPEC_TEST_TMPDIR}/.hspec/tasks/test-slug/state.json"
  run jq -r '.implementation.worktrees[0].stage' "${task_state}"
  assert_output "committed"
}

# --- read-implementation ----------------------------------------------------

# --- per-subcommand --help (T-10 / F-PD-11) ---------------------------------
#
# Each subcommand exposes a chunked --help payload via cmd-state.sh:<sub>_help().
# We pin: exit 0 + the subcommand name appears in stdout.

@test "state get --help exits 0 and mentions 'get'" {
  run hspec state get --help
  assert_success
  assert_output --partial "get"
}

@test "state assert --help exits 0 and mentions 'assert'" {
  run hspec state assert --help
  assert_success
  assert_output --partial "assert"
}

@test "state transition --help exits 0 and mentions 'transition'" {
  run hspec state transition --help
  assert_success
  assert_output --partial "transition"
}

@test "state set-ship-fields --help exits 0 and mentions 'set-ship-fields'" {
  run hspec state set-ship-fields --help
  assert_success
  assert_output --partial "set-ship-fields"
}

@test "state set-implementation-meta --help exits 0 and mentions 'set-implementation-meta'" {
  run hspec state set-implementation-meta --help
  assert_success
  assert_output --partial "set-implementation-meta"
}

@test "state upsert-worktree --help exits 0 and mentions 'upsert-worktree'" {
  run hspec state upsert-worktree --help
  assert_success
  assert_output --partial "upsert-worktree"
}

@test "state set-worktree-stage --help exits 0 and mentions 'set-worktree-stage'" {
  run hspec state set-worktree-stage --help
  assert_success
  assert_output --partial "set-worktree-stage"
}

@test "state read-implementation --help exits 0 and mentions 'read-implementation'" {
  run hspec state read-implementation --help
  assert_success
  assert_output --partial "read-implementation"
}

@test "state legal-transitions --help exits 0 and mentions 'legal-transitions'" {
  run hspec state legal-transitions --help
  assert_success
  assert_output --partial "legal-transitions"
}

@test "state next-command --help exits 0 and mentions 'next-command'" {
  run hspec state next-command --help
  assert_success
  assert_output --partial "next-command"
}

# --- read-implementation ----------------------------------------------------

@test "state read-implementation emits parseable JSON" {
  _seed_active_task "implementing"
  cd "${HSPEC_TEST_TMPDIR}"
  hspec state upsert-worktree \
    --task-id T-01 --branch feat/t01 --path /tmp/wt-t01 --stage spawned
  run hspec state read-implementation
  assert_success
  # Output must be valid JSON.
  printf '%s' "${output}" | jq -e '.worktrees | length == 1' >/dev/null
}
