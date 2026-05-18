#!/usr/bin/env bash
# SDK negative-path tests for `hspec archive task`.
#
# Scenarios covered:
#   2. Hard error: SPEC_OBSIDIAN_VAULT unset AND --local not passed → non-zero
#      exit, SRC untouched, active_task preserved, neither dst populated.
#   7. Rollback on mid-failure: vault copy succeeds, local copy fails (because
#      a non-writable parent or pre-populated colliding local dst), SRC must
#      remain intact and the vault dst rolled back.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
SDK="${REPO_ROOT}/plugins/engineering/scripts/archive_impl.py"

TMP="$(mktemp -d 2>/dev/null || mktemp -d -t hspec-archive-neg)"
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
  echo "task" > "${repo}/.hspec/tasks/foo/TASK.md"
  cat > "${repo}/.hspec/state.json" <<'JSON'
{"active_task": "foo"}
JSON
}

# --- Scenario 2: env unset and --local missing -------------------------------
REPO_A="${TMP}/repo-a"
make_repo "${REPO_A}"

rc=0
stderr_a="${TMP}/a.stderr"
(
  cd "${REPO_A}"
  unset SPEC_OBSIDIAN_VAULT
  python3 "${SDK}" --no-commit 2>"${stderr_a}"
) || rc=$?

[[ "${rc}" -ne 0 ]] || fail "scenario 2: expected non-zero exit"
grep -q 'SPEC_OBSIDIAN_VAULT' "${stderr_a}" || fail "scenario 2: stderr missing SPEC_OBSIDIAN_VAULT mention — got: $(cat "${stderr_a}")"
[[ -d "${REPO_A}/.hspec/tasks/foo" ]] || fail "scenario 2: SRC removed despite error"
[[ ! -e "${REPO_A}/.hspec/tasks/archived/foo" ]] || fail "scenario 2: local dst created despite error"
ACTIVE="$(python3 -c "import json; print(json.load(open('${REPO_A}/.hspec/state.json'))['active_task'])")"
[[ "${ACTIVE}" == "foo" ]] || fail "scenario 2: active_task mutated (got ${ACTIVE})"

# --- Scenario 7: rollback on mid-failure -------------------------------------
# Trigger a failure on the LOCAL copytree by pre-populating archived/foo as a
# directory that already exists (without --force / --suffix). The SDK aborts
# during local collision resolution (mode=abort → exit 12) BEFORE the local
# copytree starts. To exercise the rollback path proper, we instead force a
# failure AFTER the vault copy has populated but BEFORE local finishes: we
# make archived/foo collide WITHOUT a flag, so resolve_collision triggers
# exit 12 — but our rollback only runs from the try/except around the
# copytree calls. To genuinely exercise the rollback we need a failure that
# raises inside the try block. We do that by pre-populating archived/foo
# with a FILE (not a dir): copytree to that name will fail because the
# parent collision check sees an existing path; we bypass that by using
# --force which removes it before copytree — that won't fail.
#
# Cleanest mid-failure trigger: make .hspec/tasks/archived NOT writable so
# the dst parent mkdir+copytree fails. The SDK will have already populated
# vault, then raise on local copytree. We assert vault dst is rolled back
# and SRC remains.

REPO_B="${TMP}/repo-b"
VAULT_B="${TMP}/vault-b"
mkdir -p "${VAULT_B}"
make_repo "${REPO_B}"

# Make archived dir read-only AFTER it exists, so mkdir(exist_ok) succeeds
# but the copytree into archived/foo fails on permission.
mkdir -p "${REPO_B}/.hspec/tasks/archived"
chmod 0500 "${REPO_B}/.hspec/tasks/archived"
restore_perms() { chmod -R u+rwx "${REPO_B}/.hspec/tasks/archived" 2>/dev/null || true; }
trap 'restore_perms; rm -rf "${TMP}"' EXIT

rc=0
stderr_b="${TMP}/b.stderr"
(
  cd "${REPO_B}"
  SPEC_OBSIDIAN_VAULT="${VAULT_B}" python3 "${SDK}" --no-commit 2>"${stderr_b}"
) || rc=$?

[[ "${rc}" -ne 0 ]] || fail "scenario 7: expected non-zero exit after mid-failure"
[[ -d "${REPO_B}/.hspec/tasks/foo" ]] || fail "scenario 7: SRC removed despite mid-failure"
[[ ! -e "${VAULT_B}/acme/widget/tasks/foo" ]] || fail "scenario 7: vault dst not rolled back"

restore_perms

echo "PASS"
