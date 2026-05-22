#!/usr/bin/env bats
# smoke-e2e.bats — wraps smoke-e2e.sh and pins archive immutability (T-16).

load test_helper

@test "smoke-e2e.sh is executable" {
  [ -x "${HSPEC_ROOT}/tests/smoke-e2e.sh" ]
}

@test "smoke-cases.yml exists and parses with >=13 cases" {
  [ -f "${HSPEC_ROOT}/tests/smoke-cases.yml" ]
  run python3 -c "
import re
n = 0
with open('${HSPEC_ROOT}/tests/smoke-cases.yml') as fh:
    for line in fh:
        if re.match(r'\s*-\s*skill:', line):
            n += 1
print(n)
"
  [ "$status" -eq 0 ]
  [ "$output" -ge 13 ]
}

@test "smoke-e2e.sh exits 0 on a clean tree" {
  run bash "${HSPEC_ROOT}/tests/smoke-e2e.sh"
  [ "$status" -eq 0 ]
}

@test "archive is not mutated by smoke run" {
  archive_rel=".hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv"
  repo_root="$(cd "${HSPEC_ROOT}/../.." && pwd)"
  [ -d "${repo_root}/${archive_rel}" ]
  run bash "${HSPEC_ROOT}/tests/smoke-e2e.sh"
  [ "$status" -eq 0 ]
  run bash -c "cd '${repo_root}' && git status --porcelain -- '${archive_rel}'"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}
