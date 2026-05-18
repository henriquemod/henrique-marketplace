#!/usr/bin/env bats
# lint-skills.bats — wrapper around tests/lint-skills.sh.
#
# Pins two structural invariants:
#   1. Positive: a clean engineering/skills/ tree lints with exit 0.
#   2. Negative: introducing an orphan companion file flips the exit non-zero.

load test_helper

_lint() {
  printf '%s/tests/lint-skills.sh' "${HSPEC_ROOT}"
}

@test "lint-skills: clean tree exits 0" {
  run bash "$(_lint)"
  [ "$status" -eq 0 ]
}

@test "lint-skills: orphan companion file produces non-zero exit" {
  local orphan
  orphan="${HSPEC_ROOT}/skills/hspec-new-task/__LINT_TEST_ORPHAN__.md"
  # Guard: do not stomp existing fixture.
  [ ! -e "${orphan}" ]
  printf '# orphan test fixture\n' > "${orphan}"
  run bash "$(_lint)"
  local rc="$status"
  rm -f "${orphan}"
  [ "${rc}" -ne 0 ]
}
