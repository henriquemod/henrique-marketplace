#!/usr/bin/env bash
# Smoke test for lib/jira_common.py and the jira-*.py preflight error paths.
#
# Exercises:
#   - jira-get-issue.py
#   - jira-list-transitions.py
#   - jira-add-comment.py
#   - jira-create-issue.py
#   - jira-transition.py
# Asserts AUTH_MISSING / INVALID_TICKET emission and update_state_jira behavior.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
SCRIPTS_DIR="$REPO_ROOT/plugins/engineering/scripts"
LIB_DIR="$SCRIPTS_DIR/lib"

# Force AUTH_MISSING preflight paths to be clean.
unset JIRA_API_TOKEN JIRA_USERNAME JIRA_URL

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/.hspec/tasks/t"
printf '%s\n' '{"active_task":"t"}' > "$TMP/.hspec/state.json"
printf '%s\n' '{"status":"initialized"}' > "$TMP/.hspec/tasks/t/state.json"

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 1. jira_common Python-level assertions.
# ---------------------------------------------------------------------------
LIB_DIR="$LIB_DIR" TMP="$TMP" python3 - <<'PY' || fail "python jira_common assertions"
import json, os, sys, traceback

lib = os.environ["LIB_DIR"]
tmp = os.environ["TMP"]
sys.path.insert(0, lib)

import jira_common as jc

def check(cond, label):
    if not cond:
        print(f"FAIL: {label}", file=sys.stderr)
        sys.exit(1)
    print(f"PASS: {label}")

# normalize_url
check(jc.normalize_url("foo.atlassian.net/") == "https://foo.atlassian.net",
      "normalize_url strips trailing slash and prepends https")

# format_error AUTH_MISSING
raw = jc.format_error("AUTH_MISSING")
parsed = json.loads(raw)
check(isinstance(parsed, dict) and parsed.get("code") == "AUTH_MISSING"
      and "JIRA_API_TOKEN" in parsed.get("msg", ""),
      "format_error AUTH_MISSING returns dict-like JSON with JIRA_API_TOKEN in msg")

# map_http_status
check(jc.map_http_status(404) == "NOT_FOUND", "map_http_status(404)==NOT_FOUND")
check(jc.map_http_status(401) == "FORBIDDEN", "map_http_status(401)==FORBIDDEN")
check(jc.map_http_status(400) == "INVALID_TICKET", "map_http_status(400)==INVALID_TICKET")
check(jc.map_http_status(500) == "UNKNOWN", "map_http_status(500)==UNKNOWN")

# update_state_jira happy path
new = jc.update_state_jira("t", {"ticket": "AIP-1", "origin": "provided-at-new-task"}, root=tmp)
with open(os.path.join(tmp, ".hspec", "tasks", "t", "state.json")) as fh:
    state = json.load(fh)
check(state.get("jira", {}).get("ticket") == "AIP-1",
      "update_state_jira persists jira.ticket=AIP-1")

# update_state_jira rejects bogus origin
raised = False
try:
    jc.update_state_jira("t", {"origin": "bogus"}, root=tmp)
except ValueError:
    raised = True
check(raised, "update_state_jira raises ValueError on invalid origin")
PY
pass "jira_common python assertions block"

# ---------------------------------------------------------------------------
# 2. jira-*.py preflight assertions.
# ---------------------------------------------------------------------------

# Helper: run a script, capture stderr, expect non-zero exit AND code substring.
assert_preflight() {
  local label="$1"; shift
  local expect_codes="$1"; shift   # pipe-separated alternatives, e.g. INVALID_TICKET or AUTH_MISSING|INVALID_TICKET
  local err rc
  set +e
  err="$("$@" 2>&1 1>/dev/null)"
  rc=$?
  set -e
  if [[ $rc -eq 0 ]]; then
    fail "$label: expected non-zero exit, got 0 (stderr: $err)"
  fi
  if ! echo "$err" | grep -qE "\"code\": ?\"(${expect_codes})\""; then
    fail "$label: stderr missing code matching ${expect_codes}: $err"
  fi
  pass "$label"
}

assert_preflight "jira-get-issue.py rejects bogus ticket with INVALID_TICKET" \
  "INVALID_TICKET" \
  python3 "$SCRIPTS_DIR/jira-get-issue.py" --ticket bogus

assert_preflight "jira-list-transitions.py rejects bogus ticket with INVALID_TICKET" \
  "INVALID_TICKET" \
  python3 "$SCRIPTS_DIR/jira-list-transitions.py" --ticket bogus

assert_preflight "jira-add-comment.py rejects bogus ticket with INVALID_TICKET" \
  "INVALID_TICKET" \
  python3 "$SCRIPTS_DIR/jira-add-comment.py" --ticket bogus --body-file /dev/null

assert_preflight "jira-create-issue.py preflight emits INVALID_TICKET or AUTH_MISSING" \
  "INVALID_TICKET|AUTH_MISSING" \
  python3 "$SCRIPTS_DIR/jira-create-issue.py" --project X --summary y --body-file /dev/null

assert_preflight "jira-transition.py rejects bogus ticket with INVALID_TICKET" \
  "INVALID_TICKET" \
  python3 "$SCRIPTS_DIR/jira-transition.py" --ticket bogus --transition-id 11

echo "All cases passed."
