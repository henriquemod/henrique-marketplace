#!/usr/bin/env bash
# Test harness for commit-task.sh
set -euo pipefail

SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/commit-task.sh"

if [[ ! -x "$SCRIPT" ]]; then
  echo "FAIL: $SCRIPT not executable" >&2
  exit 1
fi

PASS=0
FAIL=0

# Git config used to avoid touching global git config.
GIT_CFG=(-c user.email=test@test.local -c user.name=test -c commit.gpgsign=false)

pass() { PASS=$((PASS+1)); echo "  ok: $1"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }

setup_repo() {
  local dir="$1"
  local active="${2:-demo}"
  (
    cd "$dir"
    git "${GIT_CFG[@]}" init -q
    mkdir -p .hspec/tasks
    if [[ "$active" == "null" ]]; then
      echo '{"active_task": null, "version": 1}' > .hspec/state.json
    else
      printf '{"active_task": "%s", "version": 1}\n' "$active" > .hspec/state.json
      mkdir -p ".hspec/tasks/$active"
    fi
    echo "hello" > foo.txt
    git "${GIT_CFG[@]}" add foo.txt
  )
}

# --- Case 1: -m "add foo" → "[hspec/demo] add foo"
echo "Case 1: prepend prefix with -m"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git "${GIT_CFG[@]}" -C "$TD" >/dev/null 2>&1 || true
  # Need to call git with the same config inside the script too. Set via env-less approach: use -c via aliasing? The script calls git directly.
  # Provide config via local repo config.
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  "$SCRIPT" -m "add foo" >/dev/null
  subj="$(git log -1 --pretty=%s)"
  if [[ "$subj" == "[hspec/demo] add foo" ]]; then pass "subject prefixed correctly"; else fail "expected '[hspec/demo] add foo', got '$subj'"; fi
)
rm -rf "$TD"

# --- Case 2: already prefixed (same slug) → no duplication
echo "Case 2: already prefixed (same slug)"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  "$SCRIPT" -m "[hspec/demo] add bar" >/dev/null
  subj="$(git log -1 --pretty=%s)"
  if [[ "$subj" == "[hspec/demo] add bar" ]]; then pass "no duplication"; else fail "expected '[hspec/demo] add bar', got '$subj'"; fi
)
rm -rf "$TD"

# --- Case 3: prefixed with different slug → exit 9, no commit
echo "Case 3: different slug prefix → exit 9"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  before="$(git rev-parse HEAD 2>/dev/null || echo NONE)"
  set +e
  "$SCRIPT" -m "[hspec/outro] add baz" 2>/dev/null
  rc=$?
  set -e
  after="$(git rev-parse HEAD 2>/dev/null || echo NONE)"
  if [[ $rc -eq 9 ]]; then pass "exit 9"; else fail "expected exit 9, got $rc"; fi
  if [[ "$before" == "$after" ]]; then pass "HEAD unchanged"; else fail "HEAD changed"; fi
)
rm -rf "$TD"

# --- Case 4: -F mode
echo "Case 4: -F mode"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "from file" > msg.txt
  "$SCRIPT" -F msg.txt >/dev/null
  subj="$(git log -1 --pretty=%s)"
  if [[ "$subj" == "[hspec/demo] from file" ]]; then pass "F-mode subject correct"; else fail "expected '[hspec/demo] from file', got '$subj'"; fi
)
rm -rf "$TD"

# --- Case 5: outside git repo → non-zero
echo "Case 5: outside git repo"
TD="$(mktemp -d)"
(
  cd "$TD"
  mkdir -p .hspec/tasks/demo
  echo '{"active_task": "demo", "version": 1}' > .hspec/state.json
  set +e
  out="$("$SCRIPT" -m "x" 2>&1)"
  rc=$?
  set -e
  if [[ $rc -ne 0 ]]; then pass "non-zero exit"; else fail "expected non-zero outside git repo"; fi
  if echo "$out" | grep -qiE "repositório|repositorio|git"; then pass "pt-BR message"; else fail "expected pt-BR message, got: $out"; fi
)
rm -rf "$TD"

# --- Case 6: active_task null → exit 6
echo "Case 6: active_task null → exit 6"
TD="$(mktemp -d)"
setup_repo "$TD" null
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  before="$(git rev-parse HEAD 2>/dev/null || echo NONE)"
  set +e
  "$SCRIPT" -m "x" 2>/dev/null
  rc=$?
  set -e
  after="$(git rev-parse HEAD 2>/dev/null || echo NONE)"
  if [[ $rc -eq 6 ]]; then pass "exit 6"; else fail "expected exit 6, got $rc"; fi
  if [[ "$before" == "$after" ]]; then pass "no commit created"; else fail "commit was created"; fi
)
rm -rf "$TD"

# --- Case 7: --amend forbidden
echo "Case 7: --amend forbidden"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  set +e
  out="$("$SCRIPT" -m "x" --amend 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 2 ]]; then pass "amend exit 2"; else fail "expected exit 2, got $rc"; fi
  if echo "$out" | grep -q "Flag não permitida"; then pass "pt-BR forbidden flag msg"; else fail "missing pt-BR msg: $out"; fi
)
rm -rf "$TD"

# --- Case 8: --no-verify forbidden (any position)
echo "Case 8: --no-verify forbidden"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  set +e
  out="$("$SCRIPT" --no-verify -m "x" 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 2 ]]; then pass "--no-verify exit 2"; else fail "expected exit 2, got $rc"; fi
  if echo "$out" | grep -q "Flag não permitida"; then pass "pt-BR msg"; else fail "missing pt-BR: $out"; fi
)
rm -rf "$TD"

echo
echo "Total: $((PASS+FAIL)) | PASS: $PASS | FAIL: $FAIL"
[[ $FAIL -eq 0 ]]
