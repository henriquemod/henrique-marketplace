# cmd-vault.sh — 'vault' namespace handler (Wave 2 / T-10).
#
# This namespace is a thin Bash wrapper around the legacy Python entry point
# `plugins/engineering/scripts/grill_vault.py`. The Python script itself owns
# the entire subcommand surface (context, adr); this wrapper exists only to
# (a) plug grill_vault.py into the SDK dispatch chain, (b) assert the python3
# dependency up front, and (c) render an SDK preamble for `--help` followed
# by the Python script's own --help text.
#
# Wave 3 / T-13 updates the skills that call grill_vault.py to go through
# `hspec vault` instead — grill_vault.py itself stays on disk untouched.

# Source-or-skip dispatch helpers (mirrors bin/hspec pattern).
if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_vault_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_vault_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_vault_self_dir}/dispatch.sh"
  fi
fi

# Resolve absolute path to the legacy Python script.
_cmd_vault_legacy_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/grill_vault.py' "${lib_dir}"
}

cmd_vault_usage() {
  cat <<'EOF'
hspec vault — granular Obsidian-vault mutations (Python helper)

Usage:
  hspec vault <subcommand> [args...]
  hspec vault --help

This namespace is a passthrough to `scripts/grill_vault.py`. The Python
script's own --help is reproduced below.

EOF
  local legacy
  legacy="$(_cmd_vault_legacy_path)"
  if [[ -f "${legacy}" ]] && command -v python3 >/dev/null 2>&1; then
    python3 "${legacy}" --help 2>&1 | sed 's/^/  /'
  else
    printf '  (grill_vault.py --help unavailable: missing python3 or script)\n'
  fi
}

cmd_vault_main() {
  if [[ $# -gt 0 ]]; then
    case "$1" in
      --help|-h)
        cmd_vault_usage
        return 0
        ;;
    esac
  fi

  hspec_require_cmd python3

  local legacy
  legacy="$(_cmd_vault_legacy_path)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec vault: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  exec python3 "${legacy}" "$@"
}
