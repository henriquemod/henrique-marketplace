#!/usr/bin/env bash
# Test harness para gen-slug.sh.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GEN_SLUG="$SCRIPT_DIR/../gen-slug.sh"
GEN_SLUG="$(cd "$(dirname "$GEN_SLUG")" && pwd)/$(basename "$GEN_SLUG")"

pass=0
fail=0

run_test() {
  local name="$1"; shift
  local tmpdir
  tmpdir="$(mktemp -d)"
  local rc=0
  set +e
  (
    cd "$tmpdir"
    "$@"
  )
  rc=$?
  set -e
  if [[ $rc -eq 0 ]]; then
    echo "ok - $name"
    pass=$((pass + 1))
  else
    echo "FAIL - $name (rc=$rc)"
    fail=$((fail + 1))
  fi
  rm -rf "$tmpdir"
}

t_executable() {
  test -x "$GEN_SLUG"
}

t_basic() {
  local out expected
  out="$("$GEN_SLUG" "Revisar Engineering Plugin" --no-disambiguate)"
  expected="$(date -u +%Y-%m-%d)-revisar-engineering-plugin"
  [[ "$out" == "$expected" ]]
}

t_translit() {
  local out
  out="$("$GEN_SLUG" "Café com leite!! 2026" --no-disambiguate)"
  [[ "$out" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-cafe-com-leite-2026$ ]]
}

t_empty_title() {
  local err rc
  set +e
  err="$("$GEN_SLUG" "" 2>&1 >/dev/null)"
  rc=$?
  set -e
  [[ $rc -eq 13 ]] && echo "$err" | grep -qiE "título|vazio"
}

t_normalises_empty() {
  local rc
  set +e
  "$GEN_SLUG" "!!!" 2>&1 >/dev/null
  rc=$?
  set -e
  [[ $rc -eq 13 ]]
}

t_disambiguate() {
  local today out expected
  today="$(date -u +%Y-%m-%d)"
  mkdir -p ".hspec/tasks/${today}-foo"
  out="$("$GEN_SLUG" "foo")"
  expected="${today}-foo-2"
  [[ "$out" == "$expected" ]]
}

t_sources_common() {
  grep -q 'source.*hspec_common.sh' "$GEN_SLUG"
}

run_test "executable" t_executable
run_test "basic slug" t_basic
run_test "transliteration" t_translit
run_test "empty title errors with code 13" t_empty_title
run_test "normalised-empty errors with code 13" t_normalises_empty
run_test "disambiguate appends -2" t_disambiguate
run_test "sources hspec_common.sh" t_sources_common

echo
echo "Passed: $pass | Failed: $fail"
[[ $fail -eq 0 ]]
