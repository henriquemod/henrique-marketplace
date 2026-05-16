#!/usr/bin/env bash
# Test harness for archive-task.sh
set -uo pipefail

HARNESS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$(cd "$HARNESS_DIR/.." && pwd)"
SCRIPT="$SCRIPTS_DIR/archive-task.sh"
INIT="$SCRIPTS_DIR/init-hspec.sh"

PASS=0
FAIL=0

ok()   { PASS=$((PASS+1)); echo "  ok: $1"; }
nok()  { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }

new_fixture() {
  local d
  d="$(mktemp -d 2>/dev/null || mktemp -d -t hspec)"
  ( cd "$d" && bash "$INIT" >/dev/null )
  echo "$d"
}

set_active() {
  local d="$1" slug="$2"
  local f="$d/.hspec/state.json"
  jq --arg s "$slug" '.active_task = $s' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}

run_test() {
  local name="$1"
  echo "--- $name"
}

# --- Test 1: executable + sources hspec_common.sh
run_test "executable + sources hspec_common.sh"
[[ -x "$SCRIPT" ]] && ok "executable" || nok "not executable"
grep -q 'source.*hspec_common.sh' "$SCRIPT" && ok "sources hspec_common.sh" || nok "missing source"

# --- Test 2: basic archive
run_test "basic archive moves dir"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/foo"
echo "x" > "$D/.hspec/tasks/foo/file.txt"
( cd "$D" && bash "$SCRIPT" foo ) >/dev/null 2>&1
rc=$?
[[ $rc -eq 0 ]] && ok "exit 0" || nok "expected 0 got $rc"
[[ ! -d "$D/.hspec/tasks/foo" ]] && ok "src gone" || nok "src remains"
[[ -d "$D/.hspec/tasks/archived/foo" ]] && ok "dst present" || nok "dst missing"
[[ -f "$D/.hspec/tasks/archived/foo/file.txt" ]] && ok "content preserved" || nok "content lost"
rm -rf "$D"

# --- Test 3: active_task=foo, archive foo -> null
run_test "archive active task zeroes active_task"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/foo"
set_active "$D" "foo"
( cd "$D" && bash "$SCRIPT" foo ) >/dev/null 2>&1
val="$(jq -r '.active_task' "$D/.hspec/state.json")"
[[ "$val" == "null" ]] && ok "active_task = null" || nok "active_task = $val"
rm -rf "$D"

# --- Test 4: active_task=foo, archive bar -> still foo
run_test "archive non-active leaves active_task"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/foo" "$D/.hspec/tasks/bar"
set_active "$D" "foo"
( cd "$D" && bash "$SCRIPT" bar ) >/dev/null 2>&1
val="$(jq -r '.active_task' "$D/.hspec/state.json")"
[[ "$val" == "foo" ]] && ok "active_task still foo" || nok "active_task = $val"
rm -rf "$D"

# --- Test 5: collision no flag -> exit 12, src preserved
run_test "collision no flag -> exit 12"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/foo" "$D/.hspec/tasks/archived/foo"
err="$( ( cd "$D" && bash "$SCRIPT" foo ) 2>&1 >/dev/null )"
rc=$?
[[ $rc -eq 12 ]] && ok "exit 12" || nok "expected 12 got $rc"
echo "$err" | grep -q -- "--suffix=ts" && ok "stderr mentions --suffix=ts" || nok "missing --suffix=ts in stderr: $err"
echo "$err" | grep -q -- "--force" && ok "stderr mentions --force" || nok "missing --force"
[[ -d "$D/.hspec/tasks/foo" ]] && ok "src preserved" || nok "src destroyed on abort"
rm -rf "$D"

# --- Test 6: collision --suffix=ts -> regex match
run_test "collision --suffix=ts creates timestamped dir"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/foo" "$D/.hspec/tasks/archived/foo"
( cd "$D" && bash "$SCRIPT" foo --suffix=ts ) >/dev/null 2>&1
rc=$?
[[ $rc -eq 0 ]] && ok "exit 0" || nok "expected 0 got $rc"
[[ ! -d "$D/.hspec/tasks/foo" ]] && ok "src moved" || nok "src remains"
found=0
for entry in "$D/.hspec/tasks/archived/"foo-*; do
  base="$(basename "$entry")"
  if [[ "$base" =~ ^foo-[0-9]{8}T[0-9]{6}Z(-[0-9]+)?$ ]]; then
    found=1
    break
  fi
done
[[ $found -eq 1 ]] && ok "timestamped dir matches regex" || nok "no matching timestamped dir"
rm -rf "$D"

# --- Test 6b: double collision with --suffix=ts -> -2 fallback
run_test "double collision --suffix=ts falls back to -N"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/foo" "$D/.hspec/tasks/archived/foo"
TS="$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$D/.hspec/tasks/archived/foo-$TS"
( cd "$D" && bash "$SCRIPT" foo --suffix=ts ) >/dev/null 2>&1
rc=$?
[[ $rc -eq 0 ]] && ok "exit 0" || nok "expected 0 got $rc"
# at least one matching with -N suffix
found=0
for entry in "$D/.hspec/tasks/archived/"foo-*; do
  base="$(basename "$entry")"
  [[ "$base" =~ ^foo-[0-9]{8}T[0-9]{6}Z(-[0-9]+)?$ ]] && found=1
done
[[ $found -eq 1 ]] && ok "fallback dir present" || nok "no fallback dir"
rm -rf "$D"

# --- Test 7: collision --force -> overwrites, warning in stderr
run_test "collision --force overwrites"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/foo" "$D/.hspec/tasks/archived/foo"
echo "OLD" > "$D/.hspec/tasks/archived/foo/marker.txt"
echo "NEW" > "$D/.hspec/tasks/foo/marker.txt"
err="$( ( cd "$D" && bash "$SCRIPT" foo --force ) 2>&1 >/dev/null )"
rc=$?
[[ $rc -eq 0 ]] && ok "exit 0" || nok "expected 0 got $rc"
content="$(cat "$D/.hspec/tasks/archived/foo/marker.txt")"
[[ "$content" == "NEW" ]] && ok "destination overwritten" || nok "got '$content'"
echo "$err" | grep -qi "sobrescrev\|aviso\|warn" && ok "stderr warning" || nok "no warning: $err"
rm -rf "$D"

# --- Test 8: nonexistent slug
run_test "nonexistent slug -> exit != 0 pt-BR"
D="$(new_fixture)"
err="$( ( cd "$D" && bash "$SCRIPT" nonexistent ) 2>&1 >/dev/null )"
rc=$?
[[ $rc -ne 0 ]] && ok "exit non-zero ($rc)" || nok "expected non-zero"
echo "$err" | grep -qiE "não encontrad|nao encontrad" && ok "pt-BR message" || nok "missing pt-BR msg: $err"
rm -rf "$D"

# --- Test 9: no args + no active_task -> exit 6
run_test "no args + no active_task -> exit 6"
D="$(new_fixture)"
( cd "$D" && bash "$SCRIPT" ) >/dev/null 2>&1
rc=$?
[[ $rc -eq 6 ]] && ok "exit 6" || nok "expected 6 got $rc"
rm -rf "$D"

# --- Test 10: no args + active_task -> archives active
run_test "no args uses active_task"
D="$(new_fixture)"
mkdir -p "$D/.hspec/tasks/myactive"
set_active "$D" "myactive"
( cd "$D" && bash "$SCRIPT" ) >/dev/null 2>&1
rc=$?
[[ $rc -eq 0 ]] && ok "exit 0" || nok "expected 0 got $rc"
[[ -d "$D/.hspec/tasks/archived/myactive" ]] && ok "active archived" || nok "active not archived"
val="$(jq -r '.active_task' "$D/.hspec/state.json")"
[[ "$val" == "null" ]] && ok "active_task cleared" || nok "active_task = $val"
rm -rf "$D"

echo
echo "Passed: $PASS  Failed: $FAIL"
[[ $FAIL -eq 0 ]] && exit 0 || exit 1
