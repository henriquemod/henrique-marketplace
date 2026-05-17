#!/usr/bin/env bash
# Smoke test e2e do hook archive_transpile.py — caminho feliz + deny-list.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
HOOK="${REPO_ROOT}/plugins/engineering/hooks/archive_transpile.py"

REPO_TMP="$(mktemp -d 2>/dev/null || mktemp -d -t archtest)"
VAULT_TMP="$(mktemp -d 2>/dev/null || mktemp -d -t archtestvault)"

cleanup() {
  rm -rf "${REPO_TMP}" "${VAULT_TMP}" 2>/dev/null || true
}
trap cleanup EXIT

fail() {
  echo "FAIL: $1"
  exit 1
}

# 1. Source repo synthetic
(
  cd "${REPO_TMP}"
  git init -q
  git remote add origin git@github.com:acme/widget.git
)

# 2. .hspec/tasks/foo/ with assorted files
TASK_DIR="${REPO_TMP}/.hspec/tasks/foo"
mkdir -p "${TASK_DIR}/.commit-bodies" \
         "${TASK_DIR}/.judge-cache" \
         "${TASK_DIR}/subdir"
echo "task" > "${TASK_DIR}/TASK.md"
echo "plan" > "${TASK_DIR}/PLAN.md"
echo "body" > "${TASK_DIR}/.commit-bodies/x.md"
echo "{}"   > "${TASK_DIR}/.judge-cache/c.json"
echo "rev"  > "${TASK_DIR}/PLAN-REVIEW-iter-1.md"
echo "{}"   > "${TASK_DIR}/feasibility-verdict-1.json"
echo "{}"   > "${TASK_DIR}/alignment-verdict-1.json"
echo "tmp"  > "${TASK_DIR}/notes.tmp"
echo "bak"  > "${TASK_DIR}/backup.bak"
echo "ed"   > "${TASK_DIR}/editor~"
echo "keep" > "${TASK_DIR}/subdir/keep.md"

# 4. Invoke hook
PAYLOAD=$(cat <<JSON
{"tool_name":"Bash","tool_input":{"command":"mv .hspec/tasks/foo .hspec/tasks/archived/foo"},"cwd":"${REPO_TMP}"}
JSON
)

set +e
echo "${PAYLOAD}" | SPEC_OBSIDIAN_VAULT="${VAULT_TMP}" python3 "${HOOK}"
HOOK_RC=$?
set -e

[[ "${HOOK_RC}" -eq 0 ]] || fail "hook exited with ${HOOK_RC}"

DEST="${VAULT_TMP}/acme/widget/tasks/foo"

# 5. Verify expected files
[[ -f "${DEST}/TASK.md" ]]            || fail "missing TASK.md at dest"
[[ -f "${DEST}/PLAN.md" ]]            || fail "missing PLAN.md at dest"
[[ -f "${DEST}/subdir/keep.md" ]]     || fail "missing subdir/keep.md at dest"

# Deny-list assertions
[[ ! -e "${DEST}/.commit-bodies" ]]                || fail ".commit-bodies leaked to dest"
[[ ! -e "${DEST}/.judge-cache" ]]                  || fail ".judge-cache leaked to dest"
[[ ! -e "${DEST}/PLAN-REVIEW-iter-1.md" ]]         || fail "PLAN-REVIEW-iter-1.md leaked to dest"
[[ ! -e "${DEST}/feasibility-verdict-1.json" ]]    || fail "feasibility-verdict-1.json leaked"
[[ ! -e "${DEST}/alignment-verdict-1.json" ]]      || fail "alignment-verdict-1.json leaked"
[[ ! -e "${DEST}/notes.tmp" ]]                     || fail "notes.tmp leaked to dest"
[[ ! -e "${DEST}/backup.bak" ]]                    || fail "backup.bak leaked to dest"
[[ ! -e "${DEST}/editor~" ]]                       || fail "editor~ leaked to dest"

echo "PASS"
