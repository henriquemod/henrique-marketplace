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

# --- Case 9: structured --stage=grill with body file
echo "Case 9: --stage=grill structured commit"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "body text here" > BODY
  "$SCRIPT" --stage=grill --subject="add findings" --body-file=BODY >/dev/null 2>&1
  subj="$(git log -1 --pretty=%s)"
  body="$(git log -1 --pretty=%B)"
  if [[ "$subj" == "docs(demo): add findings" ]]; then pass "subject docs(demo): add findings"; else fail "expected 'docs(demo): add findings', got '$subj'"; fi
  if echo "$body" | grep -q "Spec-Task: demo"; then pass "Spec-Task trailer present"; else fail "missing Spec-Task trailer"; fi
  if echo "$body" | grep -q "Spec-Stage: grill"; then pass "Spec-Stage trailer present"; else fail "missing Spec-Stage trailer"; fi
)
rm -rf "$TD"

# --- Case 10: --stage=implement-plan with explicit --type and --plan-task
echo "Case 10: --stage=implement-plan with --type=feat --plan-task=T-03"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "implementation body" > BODY
  "$SCRIPT" --stage=implement-plan --type=feat --subject="x" --body-file=BODY --plan-task=T-03 >/dev/null 2>&1
  subj="$(git log -1 --pretty=%s)"
  body="$(git log -1 --pretty=%B)"
  if [[ "$subj" == "feat(demo): x" ]]; then pass "subject feat(demo): x"; else fail "expected 'feat(demo): x', got '$subj'"; fi
  if echo "$body" | grep -q "Spec-Plan-Task: T-03"; then pass "Spec-Plan-Task trailer present"; else fail "missing Spec-Plan-Task trailer"; fi
)
rm -rf "$TD"

# --- Case 11: --stage=implement-plan WITHOUT --type
echo "Case 11: --stage=implement-plan without --type"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "body" > BODY
  set +e
  out="$("$SCRIPT" --stage=implement-plan --subject="x" --body-file=BODY 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 2 || $rc -eq 23 ]]; then pass "exit $rc (2 or 23)"; else fail "expected exit 2 or 23, got $rc"; fi
  if echo "$out" | grep -q -- "--type"; then pass "stderr mentions --type"; else fail "stderr missing --type: $out"; fi
  if echo "$out" | grep -q "commit-task.sh"; then pass "stderr mentions commit-task.sh"; else fail "stderr missing commit-task.sh"; fi
)
rm -rf "$TD"

# --- Case 12: --stage=grill without --body-file → exit 22
echo "Case 12: --stage=grill without --body-file"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  set +e
  out="$("$SCRIPT" --stage=grill --subject="x" 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 22 ]]; then pass "exit 22"; else fail "expected exit 22, got $rc"; fi
  if echo "$out" | grep -q ".commit-bodies"; then pass "stderr mentions .commit-bodies"; else fail "stderr missing .commit-bodies: $out"; fi
)
rm -rf "$TD"

# --- Case 13: --subject ends with period → exit 21 (or 2)
echo "Case 13: --subject ends with period"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "body" > BODY
  set +e
  out="$("$SCRIPT" --stage=grill --subject="ends with period." --body-file=BODY 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 21 || $rc -eq 2 ]]; then pass "exit $rc (21 or 2)"; else fail "expected exit 21 or 2, got $rc"; fi
  if echo "$out" | grep -qi "ponto final"; then pass "stderr mentions ponto final"; else fail "stderr missing 'ponto final': $out"; fi
)
rm -rf "$TD"

# --- Case 14: --type=bogus → exit 20 (or 2)
echo "Case 14: --type=bogus"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "body" > BODY
  set +e
  out="$("$SCRIPT" --stage=grill --type=bogus --subject="x" --body-file=BODY 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 20 || $rc -eq 2 ]]; then pass "exit $rc (20 or 2)"; else fail "expected exit 20 or 2, got $rc"; fi
  if echo "$out" | grep -q "feat" && echo "$out" | grep -q "fix"; then pass "stderr lists valid types"; else fail "stderr missing valid types: $out"; fi
)
rm -rf "$TD"

# --- Case 15: --stage=unknown → exit 23 (or 2)
echo "Case 15: --stage=unknown"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "body" > BODY
  set +e
  out="$("$SCRIPT" --stage=unknown --subject="x" --body-file=BODY 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 23 || $rc -eq 2 ]]; then pass "exit $rc (23 or 2)"; else fail "expected exit 23 or 2, got $rc"; fi
  if echo "$out" | grep -q "grill" && echo "$out" | grep -q "implement-plan"; then pass "stderr lists valid stages"; else fail "stderr missing valid stages: $out"; fi
)
rm -rf "$TD"

# --- Case 16: --no-task -m "raw subject" works even without state.json
echo "Case 16: --no-task with missing state.json"
TD="$(mktemp -d)"
(
  cd "$TD"
  git "${GIT_CFG[@]}" init -q
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "hello" > foo.txt
  git "${GIT_CFG[@]}" add foo.txt
  # No .hspec/state.json at all
  set +e
  "$SCRIPT" --no-task -m "raw subject" >/dev/null 2>&1
  rc=$?
  set -e
  if [[ $rc -eq 0 ]]; then pass "exit 0 with no state.json"; else fail "expected exit 0, got $rc"; fi
  subj="$(git log -1 --pretty=%s)"
  if [[ "$subj" == "raw subject" ]]; then pass "literal subject (no hspec prefix)"; else fail "expected 'raw subject', got '$subj'"; fi
  body="$(git log -1 --pretty=%B)"
  if echo "$body" | grep -q "Spec-Task"; then fail "unexpected Spec-Task trailer"; else pass "no Spec-Task trailer"; fi
)
rm -rf "$TD"

# --- Case 17: structured commit with unstaged extra file → warning, still exit 0
echo "Case 17: structured commit with leftover unstaged file"
TD="$(mktemp -d)"
setup_repo "$TD" demo
(
  cd "$TD"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  # Add an unstaged extra file
  echo "extra" > leftover.txt
  echo "body" > BODY
  set +e
  out="$("$SCRIPT" --stage=grill --subject="x" --body-file=BODY 2>&1)"
  rc=$?
  set -e
  if [[ $rc -eq 0 ]]; then pass "exit 0 despite leftover"; else fail "expected exit 0, got $rc"; fi
  if echo "$out" | grep -qE "status --porcelain|pendentes"; then pass "stderr warns about leftover"; else fail "stderr missing warning: $out"; fi
)
rm -rf "$TD"

echo
echo "Total: $((PASS+FAIL)) | PASS: $PASS | FAIL: $FAIL"
[[ $FAIL -eq 0 ]]
