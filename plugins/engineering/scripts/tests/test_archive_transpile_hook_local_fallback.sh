#!/usr/bin/env bash
# Smoke test: fallback `local/<basename>` quando o repo não tem remote origin.
# Cobre a parte do fallback de detect_owner_repo (decisão #5).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"
HOOK="${REPO_ROOT}/plugins/engineering/hooks/archive_transpile.py"

if [[ ! -f "${HOOK}" ]]; then
  echo "FAIL: hook não encontrado em ${HOOK}"
  exit 1
fi

TMP_ROOT="$(mktemp -d -t hspec-archive-local-fallback.XXXXXX)"
cleanup() {
  rm -rf "${TMP_ROOT}" 2>/dev/null || true
}
trap cleanup EXIT

REPO_DIR="${TMP_ROOT}/repo-fixture"
VAULT_DIR="${TMP_ROOT}/vault"
mkdir -p "${REPO_DIR}" "${VAULT_DIR}"

# Repo git SEM remote origin
(
  cd "${REPO_DIR}"
  git init -q
  git config user.email "test@example.com"
  git config user.name "test"
)

# Fixture mínima: .hspec/tasks/foo/TASK.md
mkdir -p "${REPO_DIR}/.hspec/tasks/foo"
cat > "${REPO_DIR}/.hspec/tasks/foo/TASK.md" <<'EOF'
# foo
fixture local-fallback
EOF

# Sanity: garante que origin de fato não existe
if (cd "${REPO_DIR}" && git remote get-url origin >/dev/null 2>&1); then
  echo "FAIL: repo fixture inesperadamente tem remote origin"
  exit 1
fi

REPO_BASENAME="$(basename "${REPO_DIR}")"
EXPECTED_DST="${VAULT_DIR}/local/${REPO_BASENAME}/tasks/foo/TASK.md"

PAYLOAD=$(cat <<EOF
{
  "tool_name": "Bash",
  "tool_input": {"command": "mv .hspec/tasks/foo .hspec/tasks/archived/foo"},
  "cwd": "${REPO_DIR}"
}
EOF
)

set +e
HOOK_OUT="$(printf '%s' "${PAYLOAD}" | SPEC_OBSIDIAN_VAULT="${VAULT_DIR}" python3 "${HOOK}" 2>&1)"
HOOK_EXIT=$?
set -e

if [[ ${HOOK_EXIT} -ne 0 ]]; then
  echo "FAIL: hook exitou com ${HOOK_EXIT} (esperado 0). Saída: ${HOOK_OUT}"
  exit 1
fi

if [[ ! -f "${EXPECTED_DST}" ]]; then
  echo "FAIL: destino esperado não existe: ${EXPECTED_DST}"
  echo "Hook output: ${HOOK_OUT}"
  echo "Vault tree:"
  find "${VAULT_DIR}" -maxdepth 6 -print 2>/dev/null || true
  exit 1
fi

echo "PASS"
