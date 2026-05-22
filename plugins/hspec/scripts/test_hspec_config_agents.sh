#!/usr/bin/env bash
# Harness for hspec-config.sh `get implement_plan_executor|audit|executor_effort_ladder`
# — runs verification checks in throwaway tmpdirs.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SH="$SCRIPT_DIR/hspec-config.sh"
INIT_SH="$SCRIPT_DIR/init-hspec.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok: $*"; }

[[ -f "$CONFIG_SH" ]] || fail "hspec-config.sh não encontrado"
pass "hspec-config.sh presente"

TMPDIRS=()
cleanup() { for d in "${TMPDIRS[@]:-}"; do [[ -n "$d" ]] && rm -rf "$d"; done; }
trap cleanup EXIT

mktmp_with_config() {
  local cfg="$1"
  local tmp
  tmp="$(mktemp -d)"
  TMPDIRS+=("$tmp")
  mkdir -p "$tmp/.hspec"
  printf '%s\n' "$cfg" > "$tmp/.hspec/config.json"
  echo "$tmp"
}

run_get() {
  local tmp="$1"; local key="$2"
  (cd "$tmp" && bash "$CONFIG_SH" get "$key")
}

# ===== implement_plan_executor =====
T="$(mktmp_with_config '{}')"
OUT="$(run_get "$T" implement_plan_executor)"
[[ "$OUT" == "claude" ]] || fail "implement_plan_executor default (sem agents): esperado 'claude', obtido '$OUT'"
pass "implement_plan_executor default sem bloco agents"

T="$(mktmp_with_config '{"agents":{}}')"
OUT="$(run_get "$T" implement_plan_executor)"
[[ "$OUT" == "claude" ]] || fail "implement_plan_executor default (agents vazio): esperado 'claude', obtido '$OUT'"
pass "implement_plan_executor default com agents vazio"

T="$(mktmp_with_config '{"agents":{"implement_plan_executor":"codex"}}')"
OUT="$(run_get "$T" implement_plan_executor)"
[[ "$OUT" == "codex" ]] || fail "implement_plan_executor=codex: esperado 'codex', obtido '$OUT'"
pass "implement_plan_executor echo verbatim codex"

T="$(mktmp_with_config '{"agents":{"implement_plan_executor":"gemini"}}')"
OUT="$(run_get "$T" implement_plan_executor)"
[[ "$OUT" == "gemini" ]] || fail "implement_plan_executor=gemini: esperado 'gemini', obtido '$OUT'"
pass "implement_plan_executor echo verbatim gemini (forward-looking, sem wiring)"

T="$(mktmp_with_config '{"agents":{"implement_plan_executor":"foo"}}')"
OUT="$(run_get "$T" implement_plan_executor)"
[[ "$OUT" == "claude" ]] || fail "implement_plan_executor=foo: esperado fallback 'claude', obtido '$OUT'"
pass "implement_plan_executor fallback em valor inválido"

# ===== audit =====
T="$(mktmp_with_config '{}')"
OUT="$(run_get "$T" audit)"
[[ "$OUT" == "claude" ]] || fail "audit default (sem agents): esperado 'claude', obtido '$OUT'"
pass "audit default sem bloco agents"

T="$(mktmp_with_config '{"agents":{}}')"
OUT="$(run_get "$T" audit)"
[[ "$OUT" == "claude" ]] || fail "audit default (agents vazio): esperado 'claude', obtido '$OUT'"
pass "audit default com agents vazio"

T="$(mktmp_with_config '{"agents":{"audit":"codex"}}')"
OUT="$(run_get "$T" audit)"
[[ "$OUT" == "codex" ]] || fail "audit=codex: esperado 'codex', obtido '$OUT'"
pass "audit echo verbatim codex"

T="$(mktmp_with_config '{"agents":{"audit":"gemini"}}')"
OUT="$(run_get "$T" audit)"
[[ "$OUT" == "gemini" ]] || fail "audit=gemini: esperado 'gemini', obtido '$OUT'"
pass "audit echo verbatim gemini (forward-looking, sem wiring)"

T="$(mktmp_with_config '{"agents":{"audit":"bar"}}')"
OUT="$(run_get "$T" audit)"
[[ "$OUT" == "claude" ]] || fail "audit=bar: esperado fallback 'claude', obtido '$OUT'"
pass "audit fallback em valor inválido"

# ===== executor_effort_ladder =====
T="$(mktmp_with_config '{}')"
OUT="$(run_get "$T" executor_effort_ladder)"
[[ "$OUT" == "low,medium,high" ]] || fail "ladder default: esperado 'low,medium,high', obtido '$OUT'"
pass "executor_effort_ladder default quando ausente"

T="$(mktmp_with_config '{"agents":{"executor_effort_ladder":["medium","high"]}}')"
OUT="$(run_get "$T" executor_effort_ladder)"
[[ "$OUT" == "medium,high" ]] || fail "ladder customizado: esperado 'medium,high', obtido '$OUT'"
pass "executor_effort_ladder echo customizado válido"

T="$(mktmp_with_config '{"agents":{"executor_effort_ladder":[]}}')"
OUT="$(run_get "$T" executor_effort_ladder)"
[[ "$OUT" == "low,medium,high" ]] || fail "ladder vazio: esperado fallback 'low,medium,high', obtido '$OUT'"
pass "executor_effort_ladder fallback em array vazio"

T="$(mktmp_with_config '{"agents":{"executor_effort_ladder":["low","ultra"]}}')"
OUT="$(run_get "$T" executor_effort_ladder)"
[[ "$OUT" == "low,medium,high" ]] || fail "ladder tier inválido: esperado fallback 'low,medium,high', obtido '$OUT'"
pass "executor_effort_ladder fallback com tier inválido"

# ===== Compat smoke: init-hspec.sh em tmpdir limpo + getters retornam defaults =====
T="$(mktemp -d)"; TMPDIRS+=("$T")
(cd "$T" && bash "$INIT_SH") >/dev/null
OUT1="$(run_get "$T" implement_plan_executor)"
OUT2="$(run_get "$T" audit)"
OUT3="$(run_get "$T" executor_effort_ladder)"
[[ "$OUT1" == "claude" && "$OUT2" == "claude" && "$OUT3" == "low,medium,high" ]] \
  || fail "init-hspec smoke: esperado defaults (claude/claude/low,medium,high), obtido ($OUT1/$OUT2/$OUT3)"
pass "init-hspec.sh smoke: getters retornam defaults após init em tmpdir limpo"

echo "ALL TESTS PASSED"
