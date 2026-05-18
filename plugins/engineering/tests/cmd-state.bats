#!/usr/bin/env bats
# cmd-state.bats — Wave 2 / T-05 namespace coverage for `hspec state`.
#
# Contract: the SDK namespace MUST preserve byte-for-byte behavior of the
# legacy script plugins/engineering/scripts/hspec-state.sh. These tests pin:
#   - Happy path for each public subcommand.
#   - --help renders cmd_state_usage with all legacy subcommands listed.
#   - Unknown-subcommand returns exit 2 with an error message.
#   - Representative legal + one illegal state transition (from
#     legal_transitions() in the legacy script).

load test_helper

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
# Legal-transition table from hspec-state.sh:legal_transitions():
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
