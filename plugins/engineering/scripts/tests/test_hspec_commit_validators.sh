#!/usr/bin/env bash
# Unit tests for hspec_validate_subject and hspec_validate_body in isolation.
# No git, no worktree, no .hspec/ required — sources the library directly.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB="$SCRIPT_DIR/../lib/hspec_commit.sh"

# shellcheck source=../lib/hspec_commit.sh
source "$LIB"

PASS=0
FAIL=0
TMPFILES=()

cleanup() {
  for f in "${TMPFILES[@]}"; do
    [[ -f "$f" ]] && rm -f "$f"
  done
}
trap cleanup EXIT

_pass() {
  PASS=$((PASS + 1))
  echo "PASS: $1"
}

_fail() {
  FAIL=$((FAIL + 1))
  echo "FAIL: $1"
  if [[ -n "${2:-}" ]]; then
    echo "      -> $2"
  fi
}

# Run a command capturing its exit code and stderr.
# Sets globals: LAST_RC, LAST_ERR
_run_capture() {
  local stderr_file
  stderr_file="$(mktemp)"
  TMPFILES+=("$stderr_file")
  set +e
  "$@" 2> "$stderr_file"
  LAST_RC=$?
  set -e
  LAST_ERR="$(cat "$stderr_file")"
}

test_assert_exit() {
  local name="$1"
  local expected="$2"
  local actual="$3"
  if [[ "$expected" == "$actual" ]]; then
    _pass "$name (exit=$actual)"
  else
    _fail "$name" "expected exit $expected, got $actual"
  fi
}

test_assert_stderr_contains() {
  local name="$1"
  local needle="$2"
  local haystack="$3"
  if [[ "$haystack" == *"$needle"* ]]; then
    _pass "$name (stderr contains '$needle')"
  else
    _fail "$name" "stderr missing '$needle'; got: $haystack"
  fi
}

test_assert_stderr_nonempty() {
  local name="$1"
  local haystack="$2"
  if [[ -n "$haystack" ]]; then
    _pass "$name (stderr non-empty)"
  else
    _fail "$name" "expected non-empty stderr"
  fi
}

test_assert_stderr_empty() {
  local name="$1"
  local haystack="$2"
  if [[ -z "$haystack" ]]; then
    _pass "$name (stderr empty)"
  else
    _fail "$name" "expected empty stderr, got: $haystack"
  fi
}

mk_body_file() {
  local f
  f="$(mktemp)"
  TMPFILES+=("$f")
  printf '%s' "$1" > "$f"
  echo "$f"
}

export HSPEC_TASK_SLUG="2026-05-17-revisar-enforcement-de-commits-hspec"

echo "=================================================="
echo "Subject validator cases"
echo "=================================================="

# CASE S1: accepts canonical Conventional Commits subject
_run_capture hspec_validate_subject "feat(commits): replace H2 templates with bullet bodies"
test_assert_exit "S1 accepts canonical conventional subject" 0 "$LAST_RC"
test_assert_stderr_empty "S1 no stderr on accept" "$LAST_ERR"

# CASE S2: accepts a normal subject ending in non-period char
_run_capture hspec_validate_subject "chore(scope): tidy helpers"
test_assert_exit "S2 accepts normal non-period subject" 0 "$LAST_RC"
test_assert_stderr_empty "S2 no stderr on accept" "$LAST_ERR"

# CASE S3: warns (exit 0, stderr non-empty) for 75-char subject
S75="$(printf 'feat(scope): %s' "$(printf 'a%.0s' {1..63})")"
# length: "feat(scope): " = 13 chars + 63 a's = 76? Let's compute precisely below.
# Build exactly 75 chars: 12 chars prefix "feat(x): xxx" + pad
S75="feat(scope): "
PAD_LEN=$((75 - ${#S75}))
S75="${S75}$(printf 'a%.0s' $(seq 1 $PAD_LEN))"
if (( ${#S75} != 75 )); then
  _fail "S3 fixture builder" "expected length 75, got ${#S75}"
else
  _run_capture hspec_validate_subject "$S75"
  test_assert_exit "S3 warns on 75-char subject (exit 0)" 0 "$LAST_RC"
  test_assert_stderr_nonempty "S3 warns on 75-char subject (stderr non-empty)" "$LAST_ERR"
  test_assert_stderr_contains "S3 stderr mentions validator name" "hspec_validate_subject:" "$LAST_ERR"
fi

# CASE S4: hard-rejects 210-char subject
S210="feat(scope): "
PAD_LEN=$((210 - ${#S210}))
S210="${S210}$(printf 'a%.0s' $(seq 1 $PAD_LEN))"
if (( ${#S210} != 210 )); then
  _fail "S4 fixture builder" "expected length 210, got ${#S210}"
else
  _run_capture hspec_validate_subject "$S210"
  test_assert_exit "S4 rejects 210-char subject" 1 "$LAST_RC"
  test_assert_stderr_contains "S4 stderr mentions validator" "hspec_validate_subject:" "$LAST_ERR"
fi

# CASE S5: hard-rejects subject ending with '.'
_run_capture hspec_validate_subject "feat(scope): ends with period."
test_assert_exit "S5 rejects subject ending in period" 1 "$LAST_RC"
test_assert_stderr_contains "S5 stderr mentions 'ends with period'" "ends with period" "$LAST_ERR"

# CASE S6: hard-rejects empty subject
_run_capture hspec_validate_subject ""
test_assert_exit "S6 rejects empty subject" 1 "$LAST_RC"
test_assert_stderr_contains "S6 stderr mentions 'empty'" "empty" "$LAST_ERR"

# CASE S7: hard-rejects subject containing the active task slug
_run_capture hspec_validate_subject "docs(2026-05-17-revisar-enforcement-de-commits-hspec): notes"
test_assert_exit "S7 rejects subject containing slug" 1 "$LAST_RC"
test_assert_stderr_contains "S7 stderr mentions 'slug'" "slug" "$LAST_ERR"

# CASE S8a: hard-rejects forbidden token 'grill' standalone
_run_capture hspec_validate_subject "docs(hspec): grill findings recorded"
test_assert_exit "S8a rejects 'grill' standalone token" 1 "$LAST_RC"
test_assert_stderr_contains "S8a stderr mentions forbidden token" "forbidden stage token" "$LAST_ERR"

# CASE S8b: hard-rejects forbidden token 'plan' standalone
_run_capture hspec_validate_subject "docs(hspec): plan ready for review"
test_assert_exit "S8b rejects 'plan' standalone token" 1 "$LAST_RC"
test_assert_stderr_contains "S8b stderr mentions forbidden token" "forbidden stage token" "$LAST_ERR"

# CASE S8c: hard-rejects forbidden token 'audit' standalone
_run_capture hspec_validate_subject "docs(hspec): audit complete"
test_assert_exit "S8c rejects 'audit' standalone token" 1 "$LAST_RC"
test_assert_stderr_contains "S8c stderr mentions forbidden token" "forbidden stage token" "$LAST_ERR"

# CASE S8d: hard-rejects forbidden token 'implement-plan' standalone
_run_capture hspec_validate_subject "docs(hspec): implement-plan kicked off"
test_assert_exit "S8d rejects 'implement-plan' standalone token" 1 "$LAST_RC"
test_assert_stderr_contains "S8d stderr mentions forbidden token" "forbidden stage token" "$LAST_ERR"

echo ""
echo "=================================================="
echo "Body validator cases"
echo "=================================================="

# CASE B1: accepts empty file
EMPTY_FILE="$(mk_body_file "")"
_run_capture hspec_validate_body "$EMPTY_FILE"
test_assert_exit "B1 accepts empty body file" 0 "$LAST_RC"
test_assert_stderr_empty "B1 no stderr on empty file" "$LAST_ERR"

# CASE B2: accepts 1 bullet
ONE_BULLET="$(mk_body_file $'- explains the change rationale in prose\n')"
_run_capture hspec_validate_body "$ONE_BULLET"
test_assert_exit "B2 accepts 1-bullet body" 0 "$LAST_RC"
test_assert_stderr_empty "B2 no stderr on 1 bullet" "$LAST_ERR"

# CASE B3: accepts 2 bullets
TWO_BULLETS="$(mk_body_file $'- first reason in prose form\n- second reason in prose form\n')"
_run_capture hspec_validate_body "$TWO_BULLETS"
test_assert_exit "B3 accepts 2-bullet body" 0 "$LAST_RC"
test_assert_stderr_empty "B3 no stderr on 2 bullets" "$LAST_ERR"

# CASE B4: accepts 3 bullets
THREE_BULLETS="$(mk_body_file $'- one reason in prose\n- two reasons in prose\n- three reasons in prose\n')"
_run_capture hspec_validate_body "$THREE_BULLETS"
test_assert_exit "B4 accepts 3-bullet body" 0 "$LAST_RC"
test_assert_stderr_empty "B4 no stderr on 3 bullets" "$LAST_ERR"

# CASE B5: warns (exit 0, stderr non-empty) on 4 bullets
FOUR_BULLETS="$(mk_body_file $'- one bullet\n- two bullet\n- three bullet\n- four bullet\n')"
_run_capture hspec_validate_body "$FOUR_BULLETS"
test_assert_exit "B5 warns on 4-bullet body (exit 0)" 0 "$LAST_RC"
test_assert_stderr_nonempty "B5 warns on 4-bullet body (stderr non-empty)" "$LAST_ERR"
test_assert_stderr_contains "B5 stderr mentions validator" "hspec_validate_body:" "$LAST_ERR"

# CASE B6: hard-rejects 6 bullets
SIX_BULLETS="$(mk_body_file $'- one\n- two\n- three\n- four\n- five\n- six\n')"
_run_capture hspec_validate_body "$SIX_BULLETS"
test_assert_exit "B6 rejects 6-bullet body" 1 "$LAST_RC"
test_assert_stderr_contains "B6 stderr mentions too many bullets" "too many bullets" "$LAST_ERR"

# CASE B7: hard-rejects any "^## " line
H2_FILE="$(mk_body_file $'- ok prose bullet\n## Forbidden heading\n')"
_run_capture hspec_validate_body "$H2_FILE"
test_assert_exit "B7 rejects H2 heading" 1 "$LAST_RC"
test_assert_stderr_contains "B7 stderr mentions H2 heading" "H2 heading forbidden" "$LAST_ERR"

# CASE B8: hard-rejects '- src/foo.ts'
PATH_FILE1="$(mk_body_file $'- src/foo.ts\n')"
_run_capture hspec_validate_body "$PATH_FILE1"
test_assert_exit "B8 rejects '- src/foo.ts'" 1 "$LAST_RC"
test_assert_stderr_contains "B8 stderr mentions filename" "looks like a filename" "$LAST_ERR"

# CASE B9: hard-rejects '- path/with/slashes'
PATH_FILE2="$(mk_body_file $'- path/with/slashes\n')"
_run_capture hspec_validate_body "$PATH_FILE2"
test_assert_exit "B9 rejects '- path/with/slashes'" 1 "$LAST_RC"
test_assert_stderr_contains "B9 stderr mentions filename" "looks like a filename" "$LAST_ERR"

# CASE B10: hard-rejects '- script.sh'
PATH_FILE3="$(mk_body_file $'- script.sh\n')"
_run_capture hspec_validate_body "$PATH_FILE3"
test_assert_exit "B10 rejects '- script.sh'" 1 "$LAST_RC"
test_assert_stderr_contains "B10 stderr mentions filename" "looks like a filename" "$LAST_ERR"

# CASE B11: accepts prose bullet
PROSE_FILE="$(mk_body_file $'- explains why the change matters in prose without filenames\n')"
_run_capture hspec_validate_body "$PROSE_FILE"
test_assert_exit "B11 accepts prose bullet" 0 "$LAST_RC"
test_assert_stderr_empty "B11 no stderr on prose bullet" "$LAST_ERR"

echo ""
echo "=================================================="
echo "Summary: $PASS passed, $FAIL failed"
echo "=================================================="

if (( FAIL > 0 )); then
  exit 1
fi
exit 0
