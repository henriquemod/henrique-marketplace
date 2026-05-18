#!/usr/bin/env bats
# codex-executor-integration.bats — Phase 02 T-08 coverage.
#
# Cobre:
#   1. Reader → branch codex: WORKTREE-LANE.md referencia codex-executor-dispatch.sh
#      no caminho `agents.implement_plan_executor == codex` (estrutural sobre markdown).
#   2. Ladder: initial_effort=low, next_effort low→medium / medium→high / high→exit 2.
#   3. Telemetria JSONL: record-run apenda linha com schema correto.
#   4. State bump: bump-state incrementa executor_attempts e sobrescreve last_effort,
#      preservando campos pré-existentes.
#   5. Logs versionados: nenhum .gitignore bloqueia codex-runs.jsonl ou
#      logs/codex-executor-*.log.

load test_helper

bats_require_minimum_version 1.5.0

# Helpers locais ============================================================

# Configura um .hspec/ fake em HSPEC_TEST_TMPDIR com um state.json baseline.
_seed_fake_hspec() {
  local slug="${1:-demo-slug}"
  mkdir -p "${HSPEC_TEST_TMPDIR}/.hspec/tasks/${slug}"
  cp "${HSPEC_ROOT}/tests/fixtures/codex/state-baseline.json" \
     "${HSPEC_TEST_TMPDIR}/.hspec/tasks/${slug}/state.json"
}

# Cenário 1 — WORKTREE-LANE.md tem ramo codex ===============================

@test "WORKTREE-LANE.md referencia codex-executor-dispatch.sh no caminho codex" {
  run grep -q 'codex-executor-dispatch.sh' \
    "${HSPEC_ROOT}/skills/hspec-implement-plan/WORKTREE-LANE.md"
  assert_success
}

@test "WORKTREE-LANE.md menciona implement_plan_executor como decisor" {
  run grep -q 'implement_plan_executor' \
    "${HSPEC_ROOT}/skills/hspec-implement-plan/WORKTREE-LANE.md"
  assert_success
}

@test "WORKTREE-LANE.md preserva o caminho Claude default (Agent isolation worktree)" {
  run grep -q 'Agent(isolation="worktree")' \
    "${HSPEC_ROOT}/skills/hspec-implement-plan/WORKTREE-LANE.md"
  assert_success
}

# Cenário 2 — Ladder de effort =============================================

@test "ladder: initial_effort retorna 'low'" {
  run bash -c "source ${HSPEC_ROOT}/scripts/codex-effort-ladder.sh; initial_effort"
  assert_success
  assert_output 'low'
}

@test "ladder: next_effort low → medium" {
  run bash -c "source ${HSPEC_ROOT}/scripts/codex-effort-ladder.sh; next_effort low"
  assert_success
  assert_output 'medium'
}

@test "ladder: next_effort medium → high" {
  run bash -c "source ${HSPEC_ROOT}/scripts/codex-effort-ladder.sh; next_effort medium"
  assert_success
  assert_output 'high'
}

@test "ladder: next_effort high retorna exit-code 2 (teto)" {
  run bash -c "source ${HSPEC_ROOT}/scripts/codex-effort-ladder.sh; next_effort high"
  [ "$status" -eq 2 ]
}

# Cenário 3 — Telemetria JSONL =============================================

@test "telemetria: record-run apenda linha com schema completo" {
  _seed_fake_hspec demo-slug
  cd "${HSPEC_TEST_TMPDIR}"
  run bash "${HSPEC_ROOT}/scripts/codex-executor-telemetry.sh" \
    record-run --slug demo-slug --task-id T-01 --model gpt-5.3-codex \
    --effort low --exit-code 0 --duration-s 12 --attempt 1
  assert_success

  local jsonl="${HSPEC_TEST_TMPDIR}/.hspec/tasks/demo-slug/codex-runs.jsonl"
  [ -f "$jsonl" ]
  run jq -e '
    .task_id == "T-01" and
    .agent == "codex-executor" and
    .model == "gpt-5.3-codex" and
    .effort == "low" and
    .exit_code == 0 and
    .duration_s == 12 and
    .attempt == 1 and
    (.timestamp | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$"))
  ' "$jsonl"
  assert_success
}

# Cenário 4 — State bump ====================================================

@test "telemetria: bump-state incrementa attempts e sobrescreve last_effort" {
  _seed_fake_hspec demo-slug
  cd "${HSPEC_TEST_TMPDIR}"
  run bash "${HSPEC_ROOT}/scripts/codex-executor-telemetry.sh" \
    bump-state --slug demo-slug --task-id T-01 --effort low
  assert_success
  run bash "${HSPEC_ROOT}/scripts/codex-executor-telemetry.sh" \
    bump-state --slug demo-slug --task-id T-01 --effort medium
  assert_success

  local state="${HSPEC_TEST_TMPDIR}/.hspec/tasks/demo-slug/state.json"
  run jq -e '
    .executor_attempts["T-01"] == 2 and
    .last_effort["T-01"] == "medium" and
    .status == "implementing" and
    .baseline_other == "preserved"
  ' "$state"
  assert_success
}

# Cenário 5 — Logs versionados (gitignore não bloqueia) ====================

@test "gitignore: root não bloqueia codex-runs.jsonl nem codex-executor-*.log" {
  if [[ -f "${HSPEC_ROOT}/../../.gitignore" ]]; then
    run grep -E 'codex-runs\.jsonl|codex-executor-.*\.log' \
      "${HSPEC_ROOT}/../../.gitignore"
    [ "$status" -ne 0 ]
  fi
}

@test "gitignore: .hspec/.gitignore (se existir) não bloqueia telemetria" {
  if [[ -f "${HSPEC_ROOT}/../../.hspec/.gitignore" ]]; then
    run grep -E 'codex-runs\.jsonl|codex-executor-.*\.log' \
      "${HSPEC_ROOT}/../../.hspec/.gitignore"
    [ "$status" -ne 0 ]
  fi
}
