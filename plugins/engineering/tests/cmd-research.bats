#!/usr/bin/env bats
# cmd-research.bats — Wave 2 / T-09 namespace coverage for `hspec research`.
#
# Contract: SDK namespace MUST preserve byte-for-byte behavior of the legacy
# scripts (research-dispatch.sh, check-gates.sh, validate-verdict.sh). These
# tests pin:
#   - --help renders cmd_research_usage with dispatch + gates + verdict listed.
#   - No-args → exit 2, unknown-subcommand → exit 2.
#   - Per-subcommand --help (sole arg) returns 0.
#   - Parity: combined stdout+stderr of `hspec research <sub> --help` equals
#     the legacy script invoked with the same safe flag.

load test_helper

LEGACY_DISPATCH="${BATS_TEST_DIRNAME}/../scripts/research-dispatch-impl.sh"
LEGACY_GATES="${BATS_TEST_DIRNAME}/../scripts/check-gates-impl.sh"
LEGACY_VERDICT="${BATS_TEST_DIRNAME}/../scripts/validate-verdict-impl.sh"

# --- top-level --help / usage ----------------------------------------------

@test "research --help exits 0 and lists dispatch + gates + verdict" {
  run hspec research --help
  assert_success
  assert_output --partial "hspec research"
  assert_output --partial "dispatch"
  assert_output --partial "gates"
  assert_output --partial "verdict"
}

@test "research with no args prints usage and exits 2" {
  run hspec research
  [ "$status" -eq 2 ]
}

@test "research <bogus> prints unknown-subcommand error and exits 2" {
  run hspec research definitely-not-a-subcommand
  [ "$status" -eq 2 ]
  assert_output --partial "unknown subcommand"
}

# --- per-subcommand --help (namespace-owned) -------------------------------

@test "research dispatch --help exits 0" {
  run hspec research dispatch --help
  assert_success
  assert_output --partial "dispatch"
}

@test "research gates --help exits 0" {
  run hspec research gates --help
  assert_success
  assert_output --partial "gates"
}

@test "research verdict --help exits 0" {
  run hspec research verdict --help
  assert_success
  assert_output --partial "verdict"
}

# --- parity vs. legacy scripts ---------------------------------------------
#
# We invoke each legacy script with a flag that has no side-effects and
# produces a deterministic message on stderr. Because `--help` is namespace-
# owned (per-subcommand short-circuit), parity is asserted against another
# safe invocation that does shell out — using a flag the legacy script
# recognizes and exits on without touching state. For dispatch/verdict the
# safe arg is no-arg (usage to stderr, exit 2); for gates the safe arg is
# `--skip` with no value (usage, exit 2). The `bats` `run` helper captures
# combined stdout+stderr, which is what we compare.

@test "research dispatch (no args) parity with legacy research-dispatch.sh" {
  run hspec research dispatch
  local sdk_status="$status"
  local sdk_out="${output}"
  run "${LEGACY_DISPATCH}"
  [ "$status" -eq "$sdk_status" ]
  [ "${sdk_out}" = "${output}" ]
}

@test "research verdict (no args) parity with legacy validate-verdict.sh" {
  run hspec research verdict
  local sdk_status="$status"
  local sdk_out="${output}"
  run "${LEGACY_VERDICT}"
  [ "$status" -eq "$sdk_status" ]
  [ "${sdk_out}" = "${output}" ]
}

# --- externalized config (T-11) --------------------------------------------

@test "research-config.sh defines all four model-ID / tuning vars non-empty" {
  run bash -c "set -u; source '${BATS_TEST_DIRNAME}/../lib/research-config.sh' && printf '%s|%s|%s|%s' \"\$GEMINI_MODEL_ID\" \"\$CODEX_MODEL_ID\" \"\$CODEX_REASONING_EFFORT\" \"\$CODEX_SERVICE_TIER\""
  assert_success
  # No empty fields (no leading/trailing/double `|`).
  [[ "$output" != *"||"* ]]
  [[ "$output" != "|"* ]]
  [[ "$output" != *"|" ]]
}

@test "research dispatch (no args) parity with legacy research-dispatch.sh — config sourced" {
  # Re-assert parity after externalizing model IDs to ensure no behavior drift.
  run hspec research dispatch
  local sdk_status="$status"
  local sdk_out="${output}"
  run "${LEGACY_DISPATCH}"
  [ "$status" -eq "$sdk_status" ]
  [ "${sdk_out}" = "${output}" ]
}

@test "research gates parity with legacy check-gates.sh on bogus flag" {
  # check-gates.sh exits 2 on unknown flag; both SDK and legacy must agree.
  run hspec research gates --definitely-bogus-flag
  local sdk_status="$status"
  local sdk_out="${output}"
  run "${LEGACY_GATES}" --definitely-bogus-flag
  [ "$status" -eq "$sdk_status" ]
  [ "${sdk_out}" = "${output}" ]
}
