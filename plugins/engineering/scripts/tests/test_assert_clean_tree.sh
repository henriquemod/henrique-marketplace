#!/usr/bin/env bash
# Test harness for assert-clean-tree.sh
set -euo pipefail

SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/assert-clean-tree.sh"

if [[ ! -x "$SCRIPT" ]]; then
  echo "FAIL: $SCRIPT not executable" >&2
  exit 1
fi

PASS=0
FAIL=0

GIT_CFG=(-c user.email=test@test.local -c user.name=test -c commit.gpgsign=false)

pass() { PASS=$((PASS+1)); echo "  ok: $1"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }

# --- Case 1: clean repo → exit 0, no stderr
echo "Case 1: clean repo → exit 0"
TD="$(mktemp -d)"
(
  cd "$TD"
  git "${GIT_CFG[@]}" init -q
  echo "hello" > foo.txt
  git "${GIT_CFG[@]}" add foo.txt
  git "${GIT_CFG[@]}" commit -q -m "init"
  set +e
  err="$("$SCRIPT" 2>&1 1>/dev/null)"
  rc=$?
  set -e
  if [[ $rc -eq 0 ]]; then pass "exit 0"; else fail "expected exit 0, got $rc"; fi
  if [[ -z "$err" ]]; then pass "no stderr"; else fail "expected empty stderr, got: $err"; fi
)
rm -rf "$TD"

# --- Case 2: untracked file → exit 30, mentions commit-task.sh --stage= and the file name
echo "Case 2: untracked file → exit 30"
TD="$(mktemp -d)"
(
  cd "$TD"
  git "${GIT_CFG[@]}" init -q
  echo "seed" > seed.txt
  git "${GIT_CFG[@]}" add seed.txt
  git "${GIT_CFG[@]}" commit -q -m "init"
  echo "stray" > stray.txt
  set +e
  err="$("$SCRIPT" 2>&1 1>/dev/null)"
  rc=$?
  set -e
  if [[ $rc -eq 30 ]]; then pass "exit 30"; else fail "expected exit 30, got $rc"; fi
  if echo "$err" | grep -q "commit-task.sh --stage="; then pass "mentions commit-task.sh --stage="; else fail "missing commit-task.sh --stage= hint: $err"; fi
  if echo "$err" | grep -q "stray.txt"; then pass "lists stray.txt"; else fail "missing stray.txt: $err"; fi
)
rm -rf "$TD"

# --- Case 3: modified-but-staged file → exit 30, lists the file
echo "Case 3: modified-but-staged file → exit 30"
TD="$(mktemp -d)"
(
  cd "$TD"
  git "${GIT_CFG[@]}" init -q
  echo "v1" > tracked.txt
  git "${GIT_CFG[@]}" add tracked.txt
  git "${GIT_CFG[@]}" commit -q -m "init"
  echo "v2" > tracked.txt
  git "${GIT_CFG[@]}" add tracked.txt
  set +e
  err="$("$SCRIPT" 2>&1 1>/dev/null)"
  rc=$?
  set -e
  if [[ $rc -eq 30 ]]; then pass "exit 30"; else fail "expected exit 30, got $rc"; fi
  if echo "$err" | grep -q "tracked.txt"; then pass "lists tracked.txt"; else fail "missing tracked.txt: $err"; fi
)
rm -rf "$TD"

# --- Case 4: not inside a git repo → exit 7, pt-BR mentions repositorio/repositório
echo "Case 4: not inside a git repo → exit 7"
TD="$(mktemp -d)"
(
  cd "$TD"
  set +e
  err="$("$SCRIPT" 2>&1 1>/dev/null)"
  rc=$?
  set -e
  if [[ $rc -eq 7 ]]; then pass "exit 7"; else fail "expected exit 7, got $rc"; fi
  if echo "$err" | grep -qiE "repositório|repositorio"; then pass "pt-BR repositorio message"; else fail "missing pt-BR repositorio: $err"; fi
)
rm -rf "$TD"

echo
echo "Total: $((PASS+FAIL)) | PASS: $PASS | FAIL: $FAIL"
[[ $FAIL -eq 0 ]]
