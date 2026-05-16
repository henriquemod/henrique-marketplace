#!/usr/bin/env bash
# Test harness for lib/hspec_commit.sh — verifies pure-function behavior.
# Sourcing the library must succeed without any .hspec/ directory present.
set -uo pipefail

LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/hspec_commit.sh"

if [[ ! -f "$LIB" ]]; then
  echo "FAIL: $LIB not found" >&2
  exit 1
fi

# Verify purity: source from a tmpdir that has no .hspec/.
TMP_PURE="$(mktemp -d)"
(
  cd "$TMP_PURE"
  # shellcheck disable=SC1090
  source "$LIB"
) || { echo "FAIL: sourcing lib failed in clean dir" >&2; rm -rf "$TMP_PURE"; exit 1; }
rm -rf "$TMP_PURE"

# shellcheck disable=SC1090
source "$LIB"

PASS=0
FAIL=0

pass() { PASS=$((PASS+1)); echo "  ok: $1"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }

# --- hspec_valid_types contains each canonical type ---
echo "Case: hspec_valid_types tokens"
TYPES_OUT="$(hspec_valid_types)"
for t in feat fix chore docs refactor test perf build ci style revert; do
  if echo " $TYPES_OUT " | grep -qE "(^| )$t( |$)"; then
    pass "valid_types contains '$t'"
  else
    fail "valid_types missing '$t' (got: $TYPES_OUT)"
  fi
done

# --- hspec_stage_default_type ---
echo "Case: hspec_stage_default_type"
got="$(hspec_stage_default_type grill)"
[[ "$got" == "docs" ]] && pass "grill -> docs" || fail "grill expected docs, got '$got'"

got="$(hspec_stage_default_type new-task)"
[[ "$got" == "chore" ]] && pass "new-task -> chore" || fail "new-task expected chore, got '$got'"

got="$(hspec_stage_default_type implement-plan)"
[[ -z "$got" ]] && pass "implement-plan -> empty" || fail "implement-plan expected empty, got '$got'"

# --- hspec_stage_requires_body ---
echo "Case: hspec_stage_requires_body"
if hspec_stage_requires_body grill; then pass "grill requires body (exit 0)"; else fail "grill should exit 0"; fi

if hspec_stage_requires_body new-task; then fail "new-task should be non-zero"; else pass "new-task non-zero"; fi

if hspec_stage_requires_body archive; then fail "archive should be non-zero"; else pass "archive non-zero"; fi

if hspec_stage_requires_body implement-plan; then pass "implement-plan requires body (exit 0)"; else fail "implement-plan should exit 0"; fi

# --- hspec_build_subject ---
echo "Case: hspec_build_subject"
got="$(hspec_build_subject feat my-slug "add x")"
expected="feat(my-slug): add x"
[[ "$got" == "$expected" ]] && pass "build_subject formats correctly" || fail "expected '$expected', got '$got'"

# --- hspec_build_trailers (grill, no plan-task) ---
echo "Case: hspec_build_trailers grill"
TRAILERS="$(hspec_build_trailers my-slug grill)"
echo "$TRAILERS" | grep -qx "Spec-Task: my-slug" && pass "trailers has Spec-Task" || fail "missing Spec-Task: $TRAILERS"
echo "$TRAILERS" | grep -qx "Spec-Stage: grill" && pass "trailers has Spec-Stage" || fail "missing Spec-Stage: $TRAILERS"
if echo "$TRAILERS" | grep -q "Spec-Plan-Task"; then
  fail "grill trailers should NOT contain Spec-Plan-Task"
else
  pass "grill trailers omit Spec-Plan-Task"
fi

# --- hspec_build_trailers (implement-plan with plan-task) ---
echo "Case: hspec_build_trailers implement-plan T-03"
TRAILERS="$(hspec_build_trailers my-slug implement-plan T-03)"
echo "$TRAILERS" | grep -qx "Spec-Task: my-slug" && pass "trailers has Spec-Task" || fail "missing Spec-Task: $TRAILERS"
echo "$TRAILERS" | grep -qx "Spec-Stage: implement-plan" && pass "trailers has Spec-Stage" || fail "missing Spec-Stage: $TRAILERS"
echo "$TRAILERS" | grep -qx "Spec-Plan-Task: T-03" && pass "trailers has Spec-Plan-Task" || fail "missing Spec-Plan-Task: $TRAILERS"

# --- hspec_validate_subject ---
echo "Case: hspec_validate_subject"
S50="$(printf 'a%.0s' {1..50})"
set +e
hspec_validate_subject "$S50"; rc=$?
set -e
[[ $rc -eq 0 ]] && pass "50-char subject -> 0" || fail "50-char expected 0, got $rc"

S250="$(printf 'a%.0s' {1..250})"
set +e
hspec_validate_subject "$S250"; rc=$?
set -e
[[ $rc -eq 11 ]] && pass "250-char subject -> 11" || fail "250-char expected 11, got $rc"

set +e
hspec_validate_subject "ends with period."; rc=$?
set -e
[[ $rc -eq 12 ]] && pass "trailing period -> 12" || fail "trailing period expected 12, got $rc"

echo
echo "Total: $((PASS+FAIL)) | PASS: $PASS | FAIL: $FAIL"
[[ $FAIL -eq 0 ]]
