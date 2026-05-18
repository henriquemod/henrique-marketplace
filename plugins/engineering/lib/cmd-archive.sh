# cmd-archive.sh — 'archive' namespace handler.
#
# Thin Bash dispatcher that forwards `hspec archive task ...` invocations to
# scripts/archive_impl.py. Mirrors cmd-vault.sh: only the documented
# subcommand (`task`) is implemented; anything else surfaces a usage block
# and exits non-zero. All branching beyond the subcommand name lives in
# Python.

if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_archive_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_archive_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_archive_self_dir}/dispatch.sh"
  fi
fi

_cmd_archive_impl_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/archive_impl.py' "${lib_dir}"
}

cmd_archive_usage() {
  cat <<'EOF'
hspec archive — archive an hspec task (vault-first) via the SDK

Usage:
  hspec archive task [<slug>] [--local] [--force | --suffix=ts] [--no-commit]
  hspec archive --help

Subcommands:
  task     Archive a single task: filtered copy into the Obsidian vault
           (unless --local) and into .hspec/tasks/archived/<slug>/, remove
           the SRC, clear active_task if the slug matches, and (unless
           --no-commit) chain `hspec commit run --stage archive`.

Forwarded to scripts/archive_impl.py — see its `--help` for the full flag
surface.
EOF
}

cmd_archive_main() {
  if [[ $# -eq 0 ]]; then
    cmd_archive_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_archive_usage
      return 0
      ;;
    task)
      shift
      ;;
    *)
      printf 'hspec archive: unknown subcommand %q\n\n' "$1" >&2
      cmd_archive_usage >&2
      return 2
      ;;
  esac

  hspec_require_cmd python3

  local impl
  impl="$(_cmd_archive_impl_path)"
  if [[ ! -f "${impl}" ]]; then
    printf 'hspec archive: backend not found: %s\n' "${impl}" >&2
    return 1
  fi

  exec python3 "${impl}" "$@"
}
