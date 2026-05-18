# cmd-state.sh — 'state' namespace handler (Wave 2 / T-05).
#
# This namespace is the SDK front for the legacy script
# `plugins/engineering/scripts/hspec-state.sh`. Per Phase 03 / T-05, business
# logic ports verbatim by shelling out to the legacy script — same args, same
# exit codes, same stdout/stderr. Wave 3 / T-12 inverts this and turns the
# legacy file into a shim that re-enters `hspec state`.
#
# Namespace-owned responsibilities (NOT delegated to the legacy script):
#   - `--help` / `-h` rendering via cmd_state_usage
#   - Unknown-subcommand error message + exit code 2
#
# Everything else is forwarded transparently.

# Source-or-skip dispatch helpers (mirrors bin/hspec pattern).
if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_state_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_state_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_state_self_dir}/dispatch.sh"
  fi
fi

cmd_state_usage() {
  cat <<'EOF'
hspec state — task state machine (read / transition / worktree bookkeeping)

Usage:
  hspec state <subcommand> [args...]
  hspec state --help

Subcommands:
  get                            Print the active task's current status.
  assert --expect <s1[,s2,...]>  Exit 0 if status ∈ list; else exit 10.
  transition --to <status>       Validate + atomically update state.json.
  set-ship-fields <pr_url> <sha> Record pr_url, shipped_at, shipped_commit_sha.
  set-implementation-meta --current-wave <n> --total-waves <n>
                                 Write .implementation.{current,total}_wave(s).
  upsert-worktree --task-id <id> --branch <b> --path <p> --stage <s>
                                 [--verifier-severity <sev>]
                                 [--rebase-conflict-report-path <path>]
                                 Create/update .implementation.worktrees[].
  set-worktree-stage --task-id <id> --stage <s> [--verifier-severity <sev>]
                                 [--rebase-conflict-report-path <path>]
                                 Validated stage transition for an existing worktree.
  read-implementation            Print .implementation as JSON to stdout.
  legal-transitions <status>     Print legal transitions out of <status>.
  next-command <status>          Print the canonical next hspec command for <status>.

Exit codes:
  0  ok
  2  invalid usage / unknown subcommand
  3  missing dependency (jq)
  4  .hspec/ not found
  5  task state.json missing
  6  no active_task in .hspec/state.json
  10 assert failed
  11 illegal status transition
  12 set-ship-fields called in invalid state
  13 invalid worktree stage
  14 worktree entry not found
  15 illegal worktree stage transition
EOF
}

# Resolve the absolute path to the legacy script. We use HSPEC_LIB_DIR when set
# by bin/hspec, otherwise derive from BASH_SOURCE (so the function is usable
# when sourced directly from tests).
_cmd_state_legacy_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/hspec-state-impl.sh' "${lib_dir}"
}

cmd_state_main() {
  if [[ $# -eq 0 ]]; then
    cmd_state_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_state_usage
      return 0
      ;;
  esac

  local sub="$1"
  case "${sub}" in
    get|assert|transition|set-ship-fields|set-implementation-meta|upsert-worktree|set-worktree-stage|read-implementation|legal-transitions|next-command)
      :
      ;;
    *)
      printf 'hspec state: unknown subcommand %q\n' "${sub}" >&2
      printf '\n' >&2
      cmd_state_usage >&2
      return 2
      ;;
  esac

  local legacy
  legacy="$(_cmd_state_legacy_path)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec state: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  bash "${legacy}" "$@"
}
