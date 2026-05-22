#!/usr/bin/env bats
# trigger-diff.bats — wrapper around tests/run-trigger-diff.sh (static mode).
#
# Pins:
#   - Fixture YAML exists, parses, and references only real skills.
#   - skill-router-tester agent contract exists alongside the orchestrator.
# Live mode (HSPEC_ROUTER_TESTER_AGENT=1) is out of bats scope by design.

load test_helper

@test "trigger-diff: static mode exits 0 on clean fixture" {
  run bash "${HSPEC_ROOT}/tests/run-trigger-diff.sh"
  [ "$status" -eq 0 ]
}

@test "trigger-diff: orchestrator is executable" {
  [ -x "${HSPEC_ROOT}/tests/run-trigger-diff.sh" ]
}

@test "trigger-diff: skill-router-tester contract is present" {
  [ -f "${HSPEC_ROOT}/agents/skill-router-tester.md" ]
}
