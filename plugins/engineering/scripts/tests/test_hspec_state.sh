#!/usr/bin/env bash
# Harness para hspec-state.sh. Copia fixtures para tmpdir antes de cada caso.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
SCRIPT="$REPO_ROOT/plugins/engineering/scripts/hspec-state.sh"
FIXTURES="$SCRIPT_DIR/fixtures"

fail() { echo "FAIL: $1" >&2; exit 1; }

setup_tmp() {
  local fixture="$1"
  local tmp
  tmp="$(mktemp -d)"
  cp -R "$FIXTURES/$fixture/." "$tmp/"
  echo "$tmp"
}

cleanup() { rm -rf "$1"; }

# Case 1: get prints initialized
tmp="$(setup_tmp state-initialized)"
out="$(cd "$tmp" && bash "$SCRIPT" get)"
[[ "$out" == "initialized" ]] || fail "get expected 'initialized', got '$out'"
cleanup "$tmp"
echo "OK: get returns initialized"

# Case 2: assert --expect with match → exit 0
tmp="$(setup_tmp state-initialized)"
(cd "$tmp" && bash "$SCRIPT" assert --expect initialized,grilling) || fail "assert match failed"
cleanup "$tmp"
echo "OK: assert match exit 0"

# Case 3: assert --expect mismatch → exit 10 + stderr pattern
tmp="$(setup_tmp state-initialized)"
set +e
err="$(cd "$tmp" && bash "$SCRIPT" assert --expect planned 2>&1 >/dev/null)"
rc=$?
set -e
[[ $rc -eq 10 ]] || fail "assert mismatch expected exit 10, got $rc"
echo "$err" | grep -qE "Estado atual: initialized.*Esperado: planned.*Próximo passo:" \
  || fail "assert mismatch stderr did not match: $err"
cleanup "$tmp"
echo "OK: assert mismatch exit 10 with pt-BR"

# Case 4: transition initialized → grilling succeeds and updates json
tmp="$(setup_tmp state-initialized)"
(cd "$tmp" && bash "$SCRIPT" transition --to grilling) || fail "transition failed"
new_status="$(jq -re '.status' "$tmp/.hspec/tasks/demo/state.json")"
[[ "$new_status" == "grilling" ]] || fail "status not updated: $new_status"
new_ts="$(jq -re '.updated_at' "$tmp/.hspec/tasks/demo/state.json")"
echo "$new_ts" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' \
  || fail "updated_at not ISO-8601: $new_ts"
cleanup "$tmp"
echo "OK: transition initialized→grilling updates state + ISO-8601 updated_at"

# Case 5: backward legal transition planning → grilled
tmp="$(setup_tmp state-planning)"
(cd "$tmp" && bash "$SCRIPT" transition --to grilled) || fail "backward transition failed"
[[ "$(jq -re '.status' "$tmp/.hspec/tasks/demo/state.json")" == "grilled" ]] \
  || fail "backward transition did not update"
cleanup "$tmp"
echo "OK: backward transition planning→grilled"

# Case 6: illegal transition → exit 11 + pt-BR
tmp="$(setup_tmp state-initialized)"
set +e
err="$(cd "$tmp" && bash "$SCRIPT" transition --to audited 2>&1 >/dev/null)"
rc=$?
set -e
[[ $rc -eq 11 ]] || fail "illegal transition expected exit 11, got $rc"
echo "$err" | grep -qiE "ilegal|não permitida" || fail "stderr missing pt-BR illegal word: $err"
echo "$err" | grep -q "grilling" || fail "stderr should list legal transition (grilling): $err"
cleanup "$tmp"
echo "OK: illegal transition exit 11 with pt-BR"

# Case 7: STATE MACHINE TABLES section exists
grep -q "STATE MACHINE TABLES" "$SCRIPT" || fail "STATE MACHINE TABLES section missing"
echo "OK: STATE MACHINE TABLES section present"

echo "All cases passed."
