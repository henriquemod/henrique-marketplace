# cmd-tree.sh — 'tree' namespace handler (Wave 2 / T-11).
#
# Working-tree assertions. Single-subcommand namespace that shells out to the
# legacy script `plugins/engineering/scripts/assert-clean-tree-impl.sh`, preserving
# exit codes and stdout/stderr byte-for-byte. Wave 3 inverts this and turns
# the legacy file into a shim that re-enters `hspec tree assert-clean`.
#
# Namespace-owned responsibilities (NOT delegated to the legacy script):
#   - `--help` / `-h` rendering via cmd_tree_usage
#   - Unknown-subcommand error message + exit code 2

# Source-or-skip dispatch helpers (mirrors bin/hspec pattern).
if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_tree_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_tree_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_tree_self_dir}/dispatch.sh"
  fi
fi

cmd_tree_usage() {
  cat <<'EOF'
hspec tree — working-tree assertions

Usage:
  hspec tree <subcommand> [args...]
  hspec tree --help

Subcommands:
  assert-clean   Fail (exit 30) if the git working tree is dirty.

Exit codes:
  0   working tree clean
  2   invalid usage / unknown subcommand
  7   not inside a git work tree
  30  working tree dirty
EOF
}

# Resolve the absolute path to the legacy script. Uses HSPEC_LIB_DIR when set
# by bin/hspec, otherwise derives from BASH_SOURCE (so the function is usable
# when sourced directly from tests).
_cmd_tree_legacy_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/assert-clean-tree-impl.sh' "${lib_dir}"
}

cmd_tree_main() {
  if [[ $# -eq 0 ]]; then
    cmd_tree_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_tree_usage
      return 0
      ;;
  esac

  local sub="$1"
  shift
  case "${sub}" in
    assert-clean)
      if [[ $# -gt 0 ]]; then
        case "$1" in
          --help|-h)
            cmd_tree_usage
            return 0
            ;;
        esac
      fi
      ;;
    *)
      printf 'hspec tree: unknown subcommand %q\n' "${sub}" >&2
      printf '\n' >&2
      cmd_tree_usage >&2
      return 2
      ;;
  esac

  local legacy
  legacy="$(_cmd_tree_legacy_path)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec tree: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  bash "${legacy}" "$@"
}
