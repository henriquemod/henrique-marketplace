#!/usr/bin/env bash
# SDK happy-path tests for `hspec archive task`.
#
# Scenarios covered:
#   1. Happy path: SPEC_OBSIDIAN_VAULT set, no --local → both vault and local
#      destinations populated, SRC removed, active_task cleared.
#   3. --local mode (with vault env unset) → only local destination
#      populated; vault skipped entirely.
#   8. Deny-list applied to BOTH destinations.
#
# Tests always pass --no-commit so they don't depend on a real git commit
# pipeline. They invoke the SDK as `python3 scripts/archive_impl.py` so the
# path-resolution from cwd is exercised directly.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
SDK="${REPO_ROOT}/plugins/engineering/scripts/archive_impl.py"

if [[ ! -f "${SDK}" ]]; then
  echo "FAIL: SDK not found at ${SDK}"
  exit 1
fi

TMP="$(mktemp -d 2>/dev/null || mktemp -d -t hspec-archive-happy)"
VAULT="$(mktemp -d 2>/dev/null || mktemp -d -t hspec-archive-happy-vault)"
trap 'rm -rf "${TMP}" "${VAULT}"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

# --- Fixture builder ---------------------------------------------------------
make_repo() {
  local repo="$1"
  mkdir -p "${repo}"
  (
    cd "${repo}"
    git init -q
    git config user.email t@t
    git config user.name t
    git remote add origin git@github.com:acme/widget.git
  )
  mkdir -p "${repo}/.hspec/tasks"
  cat > "${repo}/.hspec/state.json" <<'JSON'
{"active_task": "foo"}
JSON

  local task="${repo}/.hspec/tasks/foo"
  mkdir -p "${task}/.commit-bodies" "${task}/.judge-cache" "${task}/subdir"
  echo "task"  > "${task}/TASK.md"
  echo "plan"  > "${task}/PLAN.md"
  echo "body"  > "${task}/.commit-bodies/x.md"
  echo "{}"    > "${task}/.judge-cache/c.json"
  echo "rev"   > "${task}/PLAN-REVIEW-iter-1.md"
  echo "{}"    > "${task}/feasibility-verdict-1.json"
  echo "{}"    > "${task}/alignment-verdict-1.json"
  echo "tmp"   > "${task}/notes.tmp"
  echo "bak"   > "${task}/backup.bak"
  echo "ed"    > "${task}/editor~"
  echo "keep"  > "${task}/subdir/keep.md"
}

# --- Scenario 1: vault + local, deny-list both sides -------------------------
REPO1="${TMP}/repo1"
make_repo "${REPO1}"
(
  cd "${REPO1}"
  SPEC_OBSIDIAN_VAULT="${VAULT}" python3 "${SDK}" --no-commit
)

VAULT_DST="${VAULT}/acme/widget/tasks/foo"
LOCAL_DST="${REPO1}/.hspec/tasks/archived/foo"

[[ -f "${VAULT_DST}/TASK.md" ]] || fail "scenario 1: TASK.md missing in vault"
[[ -f "${VAULT_DST}/subdir/keep.md" ]] || fail "scenario 1: subdir/keep.md missing in vault"
[[ -f "${LOCAL_DST}/TASK.md" ]] || fail "scenario 1: TASK.md missing in local"
[[ -f "${LOCAL_DST}/subdir/keep.md" ]] || fail "scenario 1: subdir/keep.md missing in local"
[[ ! -e "${REPO1}/.hspec/tasks/foo" ]] || fail "scenario 1: SRC still present"

ACTIVE="$(python3 -c "import json; print(json.load(open('${REPO1}/.hspec/state.json'))['active_task'])")"
[[ "${ACTIVE}" == "None" ]] || fail "scenario 1: active_task not cleared (got ${ACTIVE})"

# Deny-list on BOTH sides
for side_dst in "${VAULT_DST}" "${LOCAL_DST}"; do
  [[ ! -e "${side_dst}/.commit-bodies" ]] || fail "scenario 8 (${side_dst}): .commit-bodies leaked"
  [[ ! -e "${side_dst}/.judge-cache" ]] || fail "scenario 8 (${side_dst}): .judge-cache leaked"
  [[ ! -e "${side_dst}/PLAN-REVIEW-iter-1.md" ]] || fail "scenario 8 (${side_dst}): PLAN-REVIEW leaked"
  [[ ! -e "${side_dst}/feasibility-verdict-1.json" ]] || fail "scenario 8 (${side_dst}): feasibility leaked"
  [[ ! -e "${side_dst}/alignment-verdict-1.json" ]] || fail "scenario 8 (${side_dst}): alignment leaked"
  [[ ! -e "${side_dst}/notes.tmp" ]] || fail "scenario 8 (${side_dst}): *.tmp leaked"
  [[ ! -e "${side_dst}/backup.bak" ]] || fail "scenario 8 (${side_dst}): *.bak leaked"
  [[ ! -e "${side_dst}/editor~" ]] || fail "scenario 8 (${side_dst}): *~ leaked"
done

# --- Scenario 3: --local skips vault -----------------------------------------
REPO2="${TMP}/repo2"
make_repo "${REPO2}"
(
  cd "${REPO2}"
  unset SPEC_OBSIDIAN_VAULT
  python3 "${SDK}" --no-commit --local
)

LOCAL2="${REPO2}/.hspec/tasks/archived/foo"
[[ -f "${LOCAL2}/TASK.md" ]] || fail "scenario 3: local dst missing TASK.md"
[[ ! -e "${REPO2}/.hspec/tasks/foo" ]] || fail "scenario 3: SRC still present"
# --local with vault env unset must succeed; nothing to assert about the
# shared vault dir because scenario 1 already populated it. The non-creation
# guarantee is enforced by env being unset.

# --- Scenario 9: standalone default commit stages scoped paths ---------------
REPO3="${TMP}/repo3"
make_repo "${REPO3}"
(
  cd "${REPO3}"
  PATH="${REPO_ROOT}/plugins/engineering/bin:${PATH}" python3 "${SDK}" --local
)
[[ ! -e "${REPO3}/.hspec/tasks/foo" ]] || fail "scenario 9: SRC still present"
[[ -f "${REPO3}/.hspec/tasks/archived/foo/TASK.md" ]] || fail "scenario 9: archived TASK.md missing"
STATUS="$(cd "${REPO3}" && git status --porcelain)"
[[ -z "${STATUS}" ]] || fail "scenario 9: working tree dirty after default commit: ${STATUS}"
SUBJECT="$(cd "${REPO3}" && git log -1 --pretty=%s)"
[[ "${SUBJECT}" == "chore(archive): archive completed task" ]] || fail "scenario 9: unexpected commit subject: ${SUBJECT}"

echo "PASS"
