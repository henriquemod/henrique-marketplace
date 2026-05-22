#!/usr/bin/env bash
# Harness for init-hspec.sh — runs all verification checks in throwaway tmpdirs.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT="$SCRIPT_DIR/../init-hspec.sh"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok: $*"; }

# 1. executável
[[ -x "$INIT" ]] || fail "init-hspec.sh não é executável"
pass "init-hspec.sh é executável"

# 2. source de hspec_common.sh
grep -q 'source.*hspec_common.sh' "$INIT" || fail "não faz source de hspec_common.sh"
pass "source de hspec_common.sh presente"

# 3. usa padrão .tmp + mv
grep -qE '\.tmp.*mv|mv.*\.tmp' "$INIT" || fail "não usa pattern .tmp + mv"
pass "pattern atômico .tmp+mv presente"

# 4. tmpdir vazio: inicializa
TMP1="$(mktemp -d)"
trap 'rm -rf "$TMP1" "${TMP2:-}" "${TMP3:-}" "${TMP4:-}"' EXIT
(cd "$TMP1" && bash "$INIT")
[[ -d "$TMP1/.hspec/tasks/archived" ]] || fail "archived/ não criado"
jq -e '.active_task == null and .version == 1' "$TMP1/.hspec/state.json" >/dev/null \
  || fail "state.json inicial incorreto"
pass "init em tmpdir vazio funciona"

# 5. já inicializado: exit 15 com mensagem pt-BR
TMP2="$TMP1" # reaproveita
set +e
STDERR="$(cd "$TMP2" && bash "$INIT" 2>&1 >/dev/null)"
RC=$?
set -e
[[ "$RC" -eq 15 ]] || fail "rerun: esperado exit 15, obtido $RC"
echo "$STDERR" | grep -q "já inicializado" || fail "stderr não casa com 'já inicializado'"
pass "rerun retorna 15 com mensagem pt-BR"

# 6. --idempotent: exit 0 silencioso
set +e
OUT="$(cd "$TMP2" && bash "$INIT" --idempotent 2>&1)"
RC=$?
set -e
[[ "$RC" -eq 0 ]] || fail "--idempotent: esperado exit 0, obtido $RC"
[[ -z "$OUT" ]] || fail "--idempotent deve ser silencioso, obtido: $OUT"
pass "--idempotent silencioso"

# 7. JSON quebrado: exit != 0 e arquivo intacto
TMP3="$(mktemp -d)"
mkdir -p "$TMP3/.hspec"
printf '%s' '{"broken": true' > "$TMP3/.hspec/state.json"
BEFORE="$(md5sum "$TMP3/.hspec/state.json" | awk '{print $1}')"
set +e
(cd "$TMP3" && bash "$INIT" 2>/dev/null)
RC=$?
set -e
[[ "$RC" -ne 0 ]] || fail "JSON quebrado: esperava exit != 0"
AFTER="$(md5sum "$TMP3/.hspec/state.json" | awk '{print $1}')"
[[ "$BEFORE" == "$AFTER" ]] || fail "arquivo inválido foi modificado"
pass "JSON inválido preservado, exit code != 0"

# 8. JSON válido mas sem active_task: exit != 0 e arquivo intacto
TMP4="$(mktemp -d)"
mkdir -p "$TMP4/.hspec"
printf '%s' '{"version": 1}' > "$TMP4/.hspec/state.json"
BEFORE="$(md5sum "$TMP4/.hspec/state.json" | awk '{print $1}')"
set +e
(cd "$TMP4" && bash "$INIT" 2>/dev/null)
RC=$?
set -e
[[ "$RC" -ne 0 ]] || fail "sem active_task: esperava exit != 0"
AFTER="$(md5sum "$TMP4/.hspec/state.json" | awk '{print $1}')"
[[ "$BEFORE" == "$AFTER" ]] || fail "arquivo sem active_task foi modificado"
pass "JSON sem active_task preservado, exit code != 0"

echo "ALL TESTS PASSED"
