#!/usr/bin/env bats
# cmd-tree.bats — Wave 2 / T-11 namespace coverage for `hspec tree`.
#
# Contract: the SDK namespace MUST preserve byte-for-byte behavior of the
# legacy script plugins/engineering/scripts/assert-clean-tree-impl.sh. These tests
# pin:
#   - --help / no-args / unknown-subcommand framing (namespace-owned).
#   - Parity: hspec tree assert-clean and the legacy script return the same
#     exit code in both a clean and a dirty git fixture.

load test_helper

# Resolve legacy script path once.
_legacy_script() {
  printf '%s/scripts/assert-clean-tree-impl.sh' "${HSPEC_ROOT}"
}

# --- --help / framing -------------------------------------------------------

@test "tree --help exits 0 and lists assert-clean" {
  run hspec tree --help
  assert_success
  assert_output --partial "hspec tree"
  assert_output --partial "assert-clean"
}

@test "tree with no args prints usage and exits 2" {
  run hspec tree
  [ "$status" -eq 2 ]
}

@test "tree <bogus> prints unknown-subcommand error and exits 2" {
  run hspec tree definitely-not-a-subcommand
  [ "$status" -eq 2 ]
  assert_output --partial "unknown subcommand"
}

@test "tree assert-clean --help exits 0" {
  run hspec tree assert-clean --help
  assert_success
  assert_output --partial "assert-clean"
}

# --- parity: clean tree -----------------------------------------------------

@test "tree assert-clean: clean fixture exits 0 (parity with legacy)" {
  cd "${HSPEC_TEST_TMPDIR}"
  git init -q
  git config user.email "test@example.com"
  git config user.name "Test"
  # Empty repo with no untracked files is clean.
  run hspec tree assert-clean
  local ns_status="$status"
  run bash "$(_legacy_script)"
  local legacy_status="$status"
  [ "${ns_status}" -eq 0 ]
  [ "${legacy_status}" -eq 0 ]
  [ "${ns_status}" -eq "${legacy_status}" ]
}

# --- parity: dirty tree -----------------------------------------------------

@test "tree assert-clean: dirty fixture exits 30 (parity with legacy)" {
  cd "${HSPEC_TEST_TMPDIR}"
  git init -q
  git config user.email "test@example.com"
  git config user.name "Test"
  touch foo
  git add foo
  run hspec tree assert-clean
  local ns_status="$status"
  run bash "$(_legacy_script)"
  local legacy_status="$status"
  [ "${ns_status}" -eq 30 ]
  [ "${legacy_status}" -eq 30 ]
  [ "${ns_status}" -eq "${legacy_status}" ]
}

# --- parity: not a git tree -------------------------------------------------

@test "tree assert-clean: outside git work tree exits 7 (parity with legacy)" {
  cd "${HSPEC_TEST_TMPDIR}"
  # No `git init` — not a work tree.
  run hspec tree assert-clean
  local ns_status="$status"
  run bash "$(_legacy_script)"
  local legacy_status="$status"
  [ "${ns_status}" -eq 7 ]
  [ "${legacy_status}" -eq 7 ]
  [ "${ns_status}" -eq "${legacy_status}" ]
}
