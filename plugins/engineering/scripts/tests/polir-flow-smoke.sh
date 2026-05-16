#!/usr/bin/env bash
# polir-flow-smoke.sh — Smoke test for hspec state-machine hint messages.
#
# Cobre:
#   1. hspec-state.sh transition emite hint canônico com /clear.
#   2. hspec-state.sh assert (estado errado) emite hint canônico com /clear.
#
# Idempotente. Usa fixture isolado em tmpdir; não muta o .hspec/state.json real.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
PLUGIN_ROOT="$REPO_ROOT/plugins/engineering"
STATE_SH="$PLUGIN_ROOT/scripts/hspec-state.sh"

TMPDIRS=""
FAILED=0

cleanup() {
  if [[ -n "$TMPDIRS" ]]; then
    for d in $TMPDIRS; do
      [[ -d "$d" ]] && rm -rf "$d"
    done
  fi
}
trap cleanup EXIT INT TERM

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1: $2" >&2; FAILED=1; }

mk_tmp() {
  local d
  d="$(mktemp -d)"
  TMPDIRS="$TMPDIRS $d"
  echo "$d"
}

# ============================================================
# Cenário 1: transition emite frase canônica com /clear
# Usa fixture isolado (NÃO toca o state.json real).
# ============================================================
NAME="transition emite hint canônico com /clear"
TMP1="$(mk_tmp)"
cp -R "$SCRIPT_DIR/fixtures/state-initialized/." "$TMP1/"
set +e
ERR1="$(cd "$TMP1" && bash "$STATE_SH" transition --to grilling 2>&1 >/dev/null)"
RC=$?
set -e
EXPECTED1="Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-grill."
if [[ $RC -ne 0 ]]; then
  fail "$NAME" "exit $RC. stderr: $ERR1"
elif ! echo "$ERR1" | grep -qF "$EXPECTED1"; then
  fail "$NAME" "stderr não contém frase canônica.\n  esperado: $EXPECTED1\n  obtido:   $ERR1"
else
  pass "$NAME"
fi

# ============================================================
# Cenário 2: assert (estado errado) emite frase canônica com /clear
# ============================================================
NAME="assert em estado errado emite hint canônico com /clear"
TMP2="$(mk_tmp)"
cp -R "$SCRIPT_DIR/fixtures/state-initialized/." "$TMP2/"
set +e
ERR2="$(cd "$TMP2" && bash "$STATE_SH" assert --expect planned 2>&1 >/dev/null)"
RC=$?
set -e
EXPECTED2="Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-grill."
if [[ $RC -ne 10 ]]; then
  fail "$NAME" "exit $RC (esperado 10). stderr: $ERR2"
elif ! echo "$ERR2" | grep -qF "$EXPECTED2"; then
  fail "$NAME" "stderr não contém frase canônica.\n  esperado: $EXPECTED2\n  obtido:   $ERR2"
else
  pass "$NAME"
fi

# ============================================================
echo
if [[ $FAILED -eq 0 ]]; then
  echo "All smoke scenarios passed."
  exit 0
else
  echo "Smoke test FAILED." >&2
  exit 1
fi
