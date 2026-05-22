# cmd-worktree.sh — setup/doctor/disable for hspec worktree execution.
#
# This namespace owns project-level runtime preparation only. It does not
# create per-task git worktrees; hspec-implement-plan owns that orchestration.

if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_worktree_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_worktree_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_worktree_self_dir}/dispatch.sh"
  fi
fi

_cmd_worktree_scripts_dir() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts' "${lib_dir}"
}

_cmd_worktree_load_common() {
  local scripts_dir
  scripts_dir="$(_cmd_worktree_scripts_dir)"
  # shellcheck source=/dev/null
  source "${scripts_dir}/lib/hspec_common.sh"
}

_cmd_worktree_root() {
  _cmd_worktree_load_common
  find_hspec_root || {
    printf 'hspec worktree: .hspec/ not found from %s\n' "$(pwd)" >&2
    return 4
  }
}

_cmd_worktree_config_file() {
  local root="$1"
  mkdir -p "${root}/.hspec"
  if [[ ! -f "${root}/.hspec/config.json" ]]; then
    printf '{}\n' > "${root}/.hspec/config.json"
  fi
  printf '%s/.hspec/config.json' "${root}"
}

_cmd_worktree_set_toggle() {
  local root="$1" value="$2"
  hspec_require_cmd jq
  local config tmp
  config="$(_cmd_worktree_config_file "${root}")"
  tmp="$(mktemp "${config}.XXXXXX")"
  jq --argjson value "${value}" '.use_worktrees = $value' "${config}" > "${tmp}"
  mv "${tmp}" "${config}"
}

_cmd_worktree_read_toggle() {
  local root="$1"
  local config
  config="$(_cmd_worktree_config_file "${root}")"
  jq -r 'if has("use_worktrees") then (.use_worktrees | tostring) else "true" end' "${config}"
}

cmd_worktree_usage() {
  cat <<'EOF'
hspec worktree — prepare and validate worktree execution support

Usage:
  hspec worktree setup
  hspec worktree doctor
  hspec worktree disable
  hspec worktree --help

Subcommands:
  setup    Ensure .claude/agent-runtime exists, set use_worktrees=true,
           then run doctor.
  doctor   Validate git repo, .hspec/config.json, and runtime marker/env.
  disable  Set .hspec/config.json use_worktrees=false.
EOF
}

cmd_worktree_doctor() {
  hspec_require_cmd jq
  local root scripts_dir use_worktrees
  root="$(_cmd_worktree_root)" || return $?

  if ! git -C "${root}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    printf 'hspec worktree doctor: not inside a git repository: %s\n' "${root}" >&2
    return 7
  fi

  use_worktrees="$(_cmd_worktree_read_toggle "${root}")"
  if [[ "${use_worktrees}" != "true" ]]; then
    printf 'hspec worktree doctor: use_worktrees is %s in .hspec/config.json\n' "${use_worktrees}" >&2
    return 8
  fi

  scripts_dir="$(_cmd_worktree_scripts_dir)"
  # shellcheck source=/dev/null
  source "${scripts_dir}/worktree-helpers.sh"
  if ! (cd "${root}" && detect_worktree_runtime_capability); then
    printf 'hspec worktree doctor: runtime marker missing; run `hspec worktree setup`\n' >&2
    return 9
  fi

  printf 'OK: worktree runtime ready at %s\n' "${root}"
}

cmd_worktree_setup() {
  local root
  root="$(_cmd_worktree_root)" || return $?
  mkdir -p "${root}/.claude"
  : > "${root}/.claude/agent-runtime"
  _cmd_worktree_set_toggle "${root}" true
  cmd_worktree_doctor
}

cmd_worktree_disable() {
  local root
  root="$(_cmd_worktree_root)" || return $?
  _cmd_worktree_set_toggle "${root}" false
  printf 'OK: use_worktrees=false in %s/.hspec/config.json\n' "${root}"
}

cmd_worktree_main() {
  if [[ $# -eq 0 ]]; then
    cmd_worktree_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_worktree_usage
      return 0
      ;;
    setup)
      shift
      [[ $# -eq 0 ]] || { printf 'hspec worktree setup: unexpected args\n' >&2; return 2; }
      cmd_worktree_setup
      ;;
    doctor)
      shift
      [[ $# -eq 0 ]] || { printf 'hspec worktree doctor: unexpected args\n' >&2; return 2; }
      cmd_worktree_doctor
      ;;
    disable)
      shift
      [[ $# -eq 0 ]] || { printf 'hspec worktree disable: unexpected args\n' >&2; return 2; }
      cmd_worktree_disable
      ;;
    *)
      printf 'hspec worktree: unknown subcommand %q\n\n' "$1" >&2
      cmd_worktree_usage >&2
      return 2
      ;;
  esac
}
