#!/usr/bin/env bash
# Cobertura negativa do hook PreToolUse archive_transpile.py.
#
# Cenário A: SPEC_OBSIDIAN_VAULT não setado → warn pt-BR e exit 0.
# Cenário B: SPEC_OBSIDIAN_VAULT aponta para path inexistente → warn
#            "vault inacessível" e exit 0, sem criar o path no disco.
#
# Ambos devem terminar com exit 0 (contrato non-blocking — decisão #4) e
# não devem criar diretórios fora do fixture-repo.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"
HOOK="${REPO_ROOT}/plugins/engineering/hooks/archive_transpile.py"

if [[ ! -f "${HOOK}" ]]; then
  echo "FAIL: hook não encontrado em ${HOOK}"
  exit 1
fi

TMP_ROOT="$(mktemp -d -t hspec-archive-transpile-neg.XXXXXX)"
cleanup() {
  rm -rf "${TMP_ROOT}"
}
trap cleanup EXIT

# Fixture repo helper -----------------------------------------------------
make_fixture_repo() {
  local repo="$1"
  mkdir -p "${repo}/.hspec/tasks/foo"
  mkdir -p "${repo}/.hspec/tasks/archived"
  printf '# foo\nfixture task\n' > "${repo}/.hspec/tasks/foo/TASK.md"
  (
    cd "${repo}"
    git init -q
    git -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
    git remote add origin git@github.com:acme/widget.git
  )
}

payload_for() {
  # $1 = cwd
  local cwd="$1"
  cat <<JSON
{"tool_name":"Bash","tool_input":{"command":"mv .hspec/tasks/foo .hspec/tasks/archived/foo"},"cwd":"${cwd}"}
JSON
}

# Snapshot of /tmp top-level entries (sorted) to detect side-effects.
tmp_snapshot() {
  ls -1 /tmp 2>/dev/null | sort
}

# Cenário A — SPEC_OBSIDIAN_VAULT unset -----------------------------------
run_scenario_a() {
  local repo="${TMP_ROOT}/repo-a"
  make_fixture_repo "${repo}"

  local before_tmp
  before_tmp="$(tmp_snapshot)"

  local stderr_file="${TMP_ROOT}/a.stderr"
  local rc=0
  (
    unset SPEC_OBSIDIAN_VAULT
    payload_for "${repo}" | python3 "${HOOK}" 2>"${stderr_file}"
  ) || rc=$?

  if [[ "${rc}" -ne 0 ]]; then
    echo "scenario A: exit code esperado 0, obtido ${rc}"
    return 1
  fi

  if ! grep -q 'SPEC_OBSIDIAN_VAULT' "${stderr_file}"; then
    echo "scenario A: stderr sem 'SPEC_OBSIDIAN_VAULT' — conteúdo: $(cat "${stderr_file}")"
    return 1
  fi
  if ! grep -q 'pulada' "${stderr_file}"; then
    echo "scenario A: stderr sem 'pulada' — conteúdo: $(cat "${stderr_file}")"
    return 1
  fi

  local after_tmp
  after_tmp="$(tmp_snapshot)"
  # Filtra TMP_ROOT (fixture) — qualquer nova entrada fora dele é regressão.
  local fixture_base
  fixture_base="$(basename "${TMP_ROOT}")"
  local diff
  diff="$(comm -13 <(printf '%s\n' "${before_tmp}") <(printf '%s\n' "${after_tmp}") | grep -vF "${fixture_base}" || true)"
  if [[ -n "${diff}" ]]; then
    echo "scenario A: side-effects fora do fixture em /tmp: ${diff}"
    return 1
  fi

  return 0
}

# Cenário B — vault path inexistente --------------------------------------
run_scenario_b() {
  local repo="${TMP_ROOT}/repo-b"
  make_fixture_repo "${repo}"

  local vault_path="/tmp/does-not-exist-$$-${RANDOM}"
  if [[ -e "${vault_path}" ]]; then
    echo "scenario B: vault_path ${vault_path} já existe — colisão de fixture"
    return 1
  fi

  local stderr_file="${TMP_ROOT}/b.stderr"
  local rc=0
  (
    export SPEC_OBSIDIAN_VAULT="${vault_path}"
    payload_for "${repo}" | python3 "${HOOK}" 2>"${stderr_file}"
  ) || rc=$?

  if [[ "${rc}" -ne 0 ]]; then
    echo "scenario B: exit code esperado 0, obtido ${rc}"
    return 1
  fi

  if ! grep -q 'vault inacessível' "${stderr_file}"; then
    echo "scenario B: stderr sem 'vault inacessível' — conteúdo: $(cat "${stderr_file}")"
    return 1
  fi

  if [[ -e "${vault_path}" ]]; then
    echo "scenario B: vault path ${vault_path} foi criado no disco (regressão)"
    return 1
  fi

  return 0
}

reason=""
if ! reason="$(run_scenario_a)"; then
  echo "FAIL: cenário A — ${reason}"
  exit 1
fi
if ! reason="$(run_scenario_b)"; then
  echo "FAIL: cenário B — ${reason}"
  exit 1
fi

echo "PASS"
