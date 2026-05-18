#!/usr/bin/env bash
# Smoke tests for `hspec worktree setup|doctor|disable`.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
HSPEC="$REPO_ROOT/plugins/engineering/bin/hspec"

fail() { echo "FAIL: $1" >&2; exit 1; }
pass() { echo "OK: $1"; }

TMP="$(mktemp -d 2>/dev/null || mktemp -d -t hspec-worktree-setup)"
trap 'rm -rf "$TMP"' EXIT

make_repo() {
  local repo="$1"
  mkdir -p "$repo/.hspec"
  (
    cd "$repo"
    git init -q
    git config user.email t@t
    git config user.name t
  )
  printf '{"active_task": null, "version": 1}\n' > "$repo/.hspec/state.json"
  printf '{}\n' > "$repo/.hspec/config.json"
}

REPO="$TMP/repo"
make_repo "$REPO"

set +e
(unset CLAUDE_CODE_AGENT_RUNTIME; cd "$REPO" && "$HSPEC" worktree doctor) >/tmp/hspec-worktree-doctor.out 2>/tmp/hspec-worktree-doctor.err
RC=$?
set -e
[[ "$RC" -ne 0 ]] || fail "doctor should fail before setup when marker/env are absent"
grep -q 'runtime marker missing' /tmp/hspec-worktree-doctor.err || fail "doctor failure should mention missing runtime marker"
pass "doctor fails before setup without marker"

(unset CLAUDE_CODE_AGENT_RUNTIME; cd "$REPO" && "$HSPEC" worktree setup) >/tmp/hspec-worktree-setup.out
[[ -f "$REPO/.claude/agent-runtime" ]] || fail "setup did not create .claude/agent-runtime"
jq -e '.use_worktrees == true' "$REPO/.hspec/config.json" >/dev/null || fail "setup did not set use_worktrees=true"
grep -q '^OK:' /tmp/hspec-worktree-setup.out || fail "setup should run doctor and print OK"
pass "setup creates marker and enables worktrees"

(unset CLAUDE_CODE_AGENT_RUNTIME; cd "$REPO" && "$HSPEC" worktree doctor) >/tmp/hspec-worktree-doctor2.out
grep -q '^OK:' /tmp/hspec-worktree-doctor2.out || fail "doctor should pass after setup"
pass "doctor passes after setup"

(cd "$REPO" && "$HSPEC" worktree disable) >/tmp/hspec-worktree-disable.out
jq -e '.use_worktrees == false' "$REPO/.hspec/config.json" >/dev/null || fail "disable did not set use_worktrees=false"
pass "disable sets use_worktrees=false"

set +e
(unset CLAUDE_CODE_AGENT_RUNTIME; cd "$REPO" && "$HSPEC" worktree doctor) >/tmp/hspec-worktree-doctor3.out 2>/tmp/hspec-worktree-doctor3.err
RC=$?
set -e
[[ "$RC" -ne 0 ]] || fail "doctor should fail when use_worktrees=false"
grep -q 'use_worktrees is false' /tmp/hspec-worktree-doctor3.err || fail "doctor should name disabled config"
pass "doctor fails after disable"

echo "PASS"
