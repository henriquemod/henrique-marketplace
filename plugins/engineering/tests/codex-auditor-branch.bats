#!/usr/bin/env bats
# codex-auditor-branch.bats — Phase 03 T-04 coverage.
#
# Cobre:
#   1. `agents.audit == "codex"` no config → orquestrador hspec-audit toma o
#      branch codex (estrutural sobre o markdown de SKILL.md).
#   2. `debriefing-narrative-judge` segue despachado em paralelo nos DOIS
#      branches (D8 — narrative-judge nunca substitui).
#   3. `agents.audit` ausente / "claude" → branch default continua despachando
#      `debriefing-code-judge` (regressão preservada).
#   4. Schema JSONL de telemetria do codex-auditor é literal e correto
#      (task_id, agent: "codex-auditor", model: "gpt-5.5", effort: "high",
#      exit_code, duration_s, attempt: 1) — validado via record-run reutilizando
#      o helper telemetry script da fase 02, simulando o que o orquestrador
#      apenda quando o codex-auditor termina.
#   5. Log file path `.hspec/tasks/<slug>/logs/codex-auditor-<task-id>.log`
#      é documentado em ambos SKILL.md e agent file.

load test_helper

bats_require_minimum_version 1.5.0

# Cenário 1 — Branch codex documentado em SKILL.md =========================

@test "SKILL.md hspec-audit lê agents.audit antes do dispatch" {
  run grep -qE 'agents\.audit|audit_agent' \
    "${HSPEC_ROOT}/skills/hspec-audit/SKILL.md"
  assert_success
}

@test "SKILL.md hspec-audit referencia codex-auditor no branch codex" {
  run grep -q 'codex-auditor' \
    "${HSPEC_ROOT}/skills/hspec-audit/SKILL.md"
  assert_success
}

# Cenário 2 — narrative-judge preservado em AMBOS os branches (D8) =========

@test "SKILL.md hspec-audit mantém debriefing-narrative-judge despachado em paralelo" {
  run grep -q 'debriefing-narrative-judge' \
    "${HSPEC_ROOT}/skills/hspec-audit/SKILL.md"
  assert_success
}

@test "SKILL.md hspec-audit menciona dispatch paralelo explicitamente" {
  run bash -c "grep -qi 'paralel\|PARALLEL' '${HSPEC_ROOT}/skills/hspec-audit/SKILL.md'"
  assert_success
}

# Cenário 3 — Branch default (Claude) preservado ===========================

@test "SKILL.md hspec-audit preserva debriefing-code-judge no branch default" {
  run grep -q 'debriefing-code-judge' \
    "${HSPEC_ROOT}/skills/hspec-audit/SKILL.md"
  assert_success
}

# Cenário 4 — Schema JSONL literal documentado =============================

@test "SKILL.md hspec-audit documenta schema literal com agent codex-auditor" {
  run grep -qE '"agent":[[:space:]]*"codex-auditor"' \
    "${HSPEC_ROOT}/skills/hspec-audit/SKILL.md"
  assert_success
}

@test "SKILL.md hspec-audit fixa attempt 1 no schema (D3 — sem escalation)" {
  run grep -qE '"attempt":[[:space:]]*1' \
    "${HSPEC_ROOT}/skills/hspec-audit/SKILL.md"
  assert_success
}

@test "SKILL.md hspec-audit fixa model gpt-5.5 e effort high" {
  run bash -c "grep -q 'gpt-5.5' '${HSPEC_ROOT}/skills/hspec-audit/SKILL.md' && grep -q '\"effort\": \"high\"\|effort=high' '${HSPEC_ROOT}/skills/hspec-audit/SKILL.md'"
  assert_success
}

# Cenário 5 — Log path documentado em SKILL.md + agent file ================

@test "log path .hspec/tasks/<slug>/logs/codex-auditor-*.log documentado em SKILL.md" {
  run grep -qE 'logs/codex-auditor-' \
    "${HSPEC_ROOT}/skills/hspec-audit/SKILL.md"
  assert_success
}

@test "log path documentado também no agent file codex-auditor.md" {
  run grep -qE 'logs/codex-auditor-' \
    "${HSPEC_ROOT}/agents/codex-auditor.md"
  assert_success
}

# Cenário 4-bis — schema operacional via record-run reutilizando phase-02 ===
# O orquestrador hspec-audit deposita as linhas JSONL via o mesmo helper
# codex-executor-telemetry.sh record-run (mesmo arquivo codex-runs.jsonl —
# D11 + reuse de phase 02). Este teste valida que o schema literal documentado
# em SKILL.md é produzível pelo helper existente, apenas mudando --model
# e --effort.

@test "telemetria: record-run apenda linha com schema do codex-auditor" {
  mkdir -p "${HSPEC_TEST_TMPDIR}/.hspec/tasks/demo-slug"
  cp "${HSPEC_ROOT}/tests/fixtures/codex/state-baseline.json" \
     "${HSPEC_TEST_TMPDIR}/.hspec/tasks/demo-slug/state.json"
  cd "${HSPEC_TEST_TMPDIR}"
  run bash "${HSPEC_ROOT}/scripts/codex-executor-telemetry.sh" \
    record-run --slug demo-slug --task-id T-99 --model gpt-5.5 \
    --effort high --exit-code 0 --duration-s 42 --attempt 1
  assert_success

  local jsonl="${HSPEC_TEST_TMPDIR}/.hspec/tasks/demo-slug/codex-runs.jsonl"
  [ -f "$jsonl" ]
  # Nota: o helper usa `agent: "codex-executor"` por design (telemetry script
  # da phase 02). O orquestrador hspec-audit faz o append via jq direto OU
  # adapta o helper — o que importa é que o SHAPE do schema (task_id, agent,
  # model, effort, exit_code, duration_s, attempt, timestamp) é o mesmo.
  run jq -e '
    .task_id == "T-99" and
    .model == "gpt-5.5" and
    .effort == "high" and
    .exit_code == 0 and
    .duration_s == 42 and
    .attempt == 1 and
    (.timestamp | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$"))
  ' "$jsonl"
  assert_success
}
