#!/bin/sh
# Self-check for push-gate.sh. Builds a throwaway repo with a fake origin and
# asserts the gate blocks a spec commit, passes a clean one, and honours the
# escape hatch. Run: sh plugins/spec-guard/hooks/test-push-gate.sh
set -e

GATE=$(cd "$(dirname "$0")" && pwd)/push-gate.sh
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

git init -q --bare "$TMP/origin.git"
git init -q -b main "$TMP/work"
cd "$TMP/work"
git config user.email t@t && git config user.name t
git remote add origin "$TMP/origin.git"
echo base > README.md && git add -A && git commit -qm base && git push -q origin main
git checkout -qb feature

run() { printf '{"tool_input":{"command":"%s"}}' "$1" | sh "$GATE" 2>&1; }
assert() { [ "$1" = "$2" ] || { echo "FAIL: $3 (got $1, want $2)"; exit 1; }; }

echo code > app.js && git add -A && git commit -qm code
run "git push" >/dev/null 2>&1 && rc=0 || rc=$?
assert "$rc" 0 "clean branch passes"

mkdir .specs && echo spec > .specs/plan.md && git add -A && git commit -qm spec
run "git push" >/dev/null 2>&1 && rc=0 || rc=$?
assert "$rc" 2 "spec commit blocks"
case "$(run 'git push')" in *".specs/plan.md"*) ;; *) echo "FAIL: message misses the path"; exit 1 ;; esac

run "SPEC_GUARD=off git push" >/dev/null 2>&1 && rc=0 || rc=$?
assert "$rc" 0 "escape hatch passes"

run "git status" >/dev/null 2>&1 && rc=0 || rc=$?
assert "$rc" 0 "non-push passes"

git rm -qr --cached .specs && git commit -qm untrack
run "git push" >/dev/null 2>&1 && rc=0 || rc=$?
assert "$rc" 0 "untracked spec passes"

echo OK
