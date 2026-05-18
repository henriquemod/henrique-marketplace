#!/usr/bin/env bash
# SDK collision tests for `hspec archive task`.
#
# Scenarios covered:
#   4. Collision default (no --force/--suffix) → non-zero exit, SRC intact,
#      stderr names which side collided.
#   5. Collision with --force → overwrites colliding side(s); content is the
#      fresh one from SRC, SRC removed.
#   6. Collision with --suffix=ts → appends a UTC timestamp to colliding
#      side(s); original colliding dst preserved.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
SDK="${REPO_ROOT}/plugins/engineering/scripts/archive_impl.py"

TMP="$(mktemp -d 2>/dev/null || mktemp -d -t hspec-archive-coll)"
trap 'rm -rf "${TMP}"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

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
  mkdir -p "${repo}/.hspec/tasks/foo"
  echo "NEW" > "${repo}/.hspec/tasks/foo/marker.txt"
  cat > "${repo}/.hspec/state.json" <<'JSON'
{"active_task": "foo"}
JSON
}

# --- Scenario 4: default abort on collision (local side) ---------------------
REPO_A="${TMP}/a"
VAULT_A="${TMP}/vault-a"
mkdir -p "${VAULT_A}"
make_repo "${REPO_A}"
mkdir -p "${REPO_A}/.hspec/tasks/archived/foo"
echo "OLD" > "${REPO_A}/.hspec/tasks/archived/foo/marker.txt"

rc=0
stderr_a="${TMP}/a.stderr"
(
  cd "${REPO_A}"
  SPEC_OBSIDIAN_VAULT="${VAULT_A}" python3 "${SDK}" --no-commit 2>"${stderr_a}"
) || rc=$?
[[ "${rc}" -ne 0 ]] || fail "scenario 4: expected non-zero exit on collision"
grep -qi 'collision' "${stderr_a}" || fail "scenario 4: stderr should mention collision — got: $(cat "${stderr_a}")"
grep -qi 'local\|vault' "${stderr_a}" || fail "scenario 4: stderr should name the colliding side"
[[ -d "${REPO_A}/.hspec/tasks/foo" ]] || fail "scenario 4: SRC removed on abort"
[[ "$(cat "${REPO_A}/.hspec/tasks/archived/foo/marker.txt")" == "OLD" ]] || fail "scenario 4: colliding dst content mutated"

# --- Scenario 5: --force overwrites ------------------------------------------
REPO_B="${TMP}/b"
VAULT_B="${TMP}/vault-b"
mkdir -p "${VAULT_B}"
make_repo "${REPO_B}"
mkdir -p "${REPO_B}/.hspec/tasks/archived/foo"
echo "OLD" > "${REPO_B}/.hspec/tasks/archived/foo/marker.txt"

(
  cd "${REPO_B}"
  SPEC_OBSIDIAN_VAULT="${VAULT_B}" python3 "${SDK}" --no-commit --force
)
[[ "$(cat "${REPO_B}/.hspec/tasks/archived/foo/marker.txt")" == "NEW" ]] || fail "scenario 5: --force did not overwrite local dst"
[[ ! -e "${REPO_B}/.hspec/tasks/foo" ]] || fail "scenario 5: SRC still present after --force success"

# --- Scenario 6: --suffix=ts appends timestamp -------------------------------
REPO_C="${TMP}/c"
VAULT_C="${TMP}/vault-c"
mkdir -p "${VAULT_C}"
make_repo "${REPO_C}"
mkdir -p "${REPO_C}/.hspec/tasks/archived/foo"
echo "OLD" > "${REPO_C}/.hspec/tasks/archived/foo/marker.txt"

(
  cd "${REPO_C}"
  SPEC_OBSIDIAN_VAULT="${VAULT_C}" python3 "${SDK}" --no-commit --suffix=ts
)
# Original colliding dst preserved
[[ "$(cat "${REPO_C}/.hspec/tasks/archived/foo/marker.txt")" == "OLD" ]] || fail "scenario 6: original dst overwritten despite --suffix=ts"
# Suffixed dst exists somewhere under archived/
found=0
for entry in "${REPO_C}/.hspec/tasks/archived/"foo-*; do
  base="$(basename "${entry}")"
  if [[ "${base}" =~ ^foo-[0-9]{8}T[0-9]{6}Z(-[0-9]+)?$ ]] && [[ -f "${entry}/marker.txt" ]] && [[ "$(cat "${entry}/marker.txt")" == "NEW" ]]; then
    found=1
    break
  fi
done
[[ "${found}" -eq 1 ]] || fail "scenario 6: no timestamped local dst with fresh content found"
[[ ! -e "${REPO_C}/.hspec/tasks/foo" ]] || fail "scenario 6: SRC still present after --suffix=ts success"

echo "PASS"
