#!/usr/bin/env bats
# cmd-plan.bats — Wave 2 / T-08 namespace coverage for `hspec plan`.
#
# Contract: SDK namespace MUST preserve byte-for-byte behavior of the legacy
# scripts (extract-plan.sh, compute-waves.sh). These tests pin:
#   - --help renders cmd_plan_usage with extract + waves listed.
#   - Unknown-subcommand returns exit 2.
#   - Parity: hspec plan extract <PLAN> ≡ extract-plan.sh <PLAN> on stdout.
#   - --validate-only flag preserved (planner agents depend on it).
#   - Malformed PLAN.md → non-zero exit + parse error on stderr.
#   - waves: --from-plan shortcut and <PLAN.json> positional both work.

load test_helper

FIXTURE_PLAN="${BATS_TEST_DIRNAME}/../../../.hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/03-sdk-hspec-dispatcher/PLAN.md"
LEGACY_EXTRACT="${BATS_TEST_DIRNAME}/../scripts/extract-plan-impl.sh"
LEGACY_WAVES="${BATS_TEST_DIRNAME}/../scripts/compute-waves-impl.sh"

_write_malformed_plan() {
  local path="${HSPEC_TEST_TMPDIR}/malformed.md"
  cat > "${path}" <<'EOF'
---
phase: bogus
---

<task id="T-01">
  <name>never closes
EOF
  printf '%s' "${path}"
}

# --- --help -----------------------------------------------------------------

@test "plan --help exits 0 and lists extract + waves" {
  run hspec plan --help
  assert_success
  assert_output --partial "hspec plan"
  assert_output --partial "extract"
  assert_output --partial "waves"
}

@test "plan with no args prints usage and exits 2" {
  run hspec plan
  [ "$status" -eq 2 ]
}

@test "plan <bogus> prints unknown-subcommand error and exits 2" {
  run hspec plan definitely-not-a-subcommand
  [ "$status" -eq 2 ]
  assert_output --partial "unknown subcommand"
}

# --- per-subcommand --help --------------------------------------------------

@test "plan extract --help exits 0" {
  run hspec plan extract --help
  assert_success
  assert_output --partial "extract"
}

@test "plan waves --help exits 0" {
  run hspec plan waves --help
  assert_success
  assert_output --partial "waves"
}

# --- extract parity ---------------------------------------------------------

@test "plan extract <fixture> stdout matches legacy extract-plan.sh byte-for-byte" {
  [ -f "${FIXTURE_PLAN}" ] || skip "fixture PLAN.md not present"
  run hspec plan extract "${FIXTURE_PLAN}"
  assert_success
  local sdk_out="${output}"
  run "${LEGACY_EXTRACT}" "${FIXTURE_PLAN}"
  assert_success
  [ "${sdk_out}" = "${output}" ]
}

# --- --validate-only flag ---------------------------------------------------

@test "plan extract --validate-only <good> exits 0 with no stdout" {
  [ -f "${FIXTURE_PLAN}" ] || skip "fixture PLAN.md not present"
  run hspec plan extract --validate-only "${FIXTURE_PLAN}"
  assert_success
  [ -z "${output}" ]
}

@test "plan extract --validate-only <malformed> exits non-zero with parse error on stderr" {
  local bad
  bad="$(_write_malformed_plan)"
  run hspec plan extract --validate-only "${bad}"
  [ "$status" -ne 0 ]
  # Combined stdout+stderr captured by `run`; legacy emits pt-BR "Erro:".
  assert_output --partial "Erro"
}

# --- waves ------------------------------------------------------------------

@test "plan waves --from-plan <fixture> emits JSON with waves + total_waves" {
  [ -f "${FIXTURE_PLAN}" ] || skip "fixture PLAN.md not present"
  run hspec plan waves --from-plan "${FIXTURE_PLAN}"
  assert_success
  printf '%s' "${output}" | jq -e '.waves | type == "array"' >/dev/null
  printf '%s' "${output}" | jq -e '.total_waves | type == "number"' >/dev/null
}

@test "plan waves <PLAN.json> positional reads file and computes waves" {
  [ -f "${FIXTURE_PLAN}" ] || skip "fixture PLAN.md not present"
  local json_path="${HSPEC_TEST_TMPDIR}/plan.json"
  "${LEGACY_EXTRACT}" "${FIXTURE_PLAN}" > "${json_path}"
  run hspec plan waves "${json_path}"
  assert_success
  printf '%s' "${output}" | jq -e '.waves | length > 0' >/dev/null
}
