# cmd-decision.sh — 'decision' namespace handler (Wave 2 / T-07).
#
# This namespace is the SDK front for the legacy script
# `plugins/engineering/scripts/add-decision-impl.sh`. Per Phase 03 / T-07,
# business logic ports verbatim by shelling out to the legacy script — same
# args, same exit codes, same stdout/stderr. Wave 3 / T-12 inverts this and
# turns the legacy file into a shim that re-enters `hspec decision`.
#
# Namespace-owned responsibilities (NOT delegated to the legacy script):
#   - `--help` / `-h` rendering via cmd_decision_usage
#   - Unknown-subcommand error message + exit code 2
#
# Subcommand surface: `decision add [flags...]` — maps to add-decision-impl.sh.
# The legacy script exposes a single action (append a decision), so `add`
# is the only subcommand. `grill_vault.py` belongs to the vault namespace
# (T-10) and is intentionally NOT routed here. No `list` subcommand exists
# in the legacy surface, so none is added here (Wave-2 contract: zero
# behavior change).

# Source-or-skip dispatch helpers (mirrors bin/hspec pattern).
if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_decision_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_decision_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_decision_self_dir}/dispatch.sh"
  fi
fi

cmd_decision_usage() {
  cat <<'EOF'
hspec decision — record decisions into the active task's decisions.json

Usage:
  hspec decision add --question "<text>" --decision "<text>" \
                     --rationale "<text>" \
                     [--alternatives "<csv>"] [--links "<csv>"]
  hspec decision --help

Subcommands:
  add    Append a decision entry to .hspec/tasks/<active>/decisions.json.
         Phase is inferred from the active task's status. Decisions are
         rejected once the task reaches implemented/auditing/audited.

Exit codes (forwarded from add-decision-impl.sh):
  0  ok
  2  invalid usage / unknown flag / unknown subcommand
  3  jq missing
  4  no .hspec/ found
  5  .hspec/state.json missing
  6  no active_task
  7  task state.json missing
  8  decisions locked (status past implementation)
  9  unknown status
EOF
}

# Resolve the absolute path to the legacy script. We use HSPEC_LIB_DIR when
# set by bin/hspec, otherwise derive from BASH_SOURCE (so the function is
# usable when sourced directly from tests).
_cmd_decision_legacy_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/add-decision-impl.sh' "${lib_dir}"
}

cmd_decision_main() {
  if [[ $# -eq 0 ]]; then
    cmd_decision_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_decision_usage
      return 0
      ;;
  esac

  local sub="$1"
  case "${sub}" in
    add)
      shift
      ;;
    *)
      printf 'hspec decision: unknown subcommand %q\n' "${sub}" >&2
      printf '\n' >&2
      cmd_decision_usage >&2
      return 2
      ;;
  esac

  # `add --help` is namespace-owned too (legacy script has no --help).
  for arg in "$@"; do
    case "${arg}" in
      --help|-h)
        cmd_decision_usage
        return 0
        ;;
    esac
  done

  local legacy
  legacy="$(_cmd_decision_legacy_path)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec decision: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  bash "${legacy}" "$@"
}
