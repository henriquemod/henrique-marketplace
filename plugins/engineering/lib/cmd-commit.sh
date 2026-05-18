# cmd-commit.sh — 'commit' namespace handler (Wave 2 / T-06).
#
# This namespace is the SDK front for the legacy script
# `plugins/engineering/scripts/commit-task.sh`. Per Phase 03 / T-06, business
# logic ports verbatim by shelling out to the legacy script — same args, same
# exit codes, same stdout/stderr. Wave 3 / T-12 inverts this and turns the
# legacy file into a shim that re-enters `hspec commit`.
#
# Namespace-owned responsibilities (NOT delegated to the legacy script):
#   - `--help` / `-h` rendering via cmd_commit_usage
#   - Unknown-subcommand error message + exit code 2
#
# Subcommand surface: `commit run [flags...]` is the explicit form. For 1:1
# parity with the legacy invocation style, raw `commit --stage ... --subject
# ...` (flags-first) is also accepted and forwarded verbatim.

# Source-or-skip dispatch helpers (mirrors bin/hspec pattern).
if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_commit_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_commit_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_commit_self_dir}/dispatch.sh"
  fi
fi

cmd_commit_usage() {
  cat <<'EOF'
hspec commit — atomic per-task commits via commit-task protocol

Usage:
  hspec commit run --stage <stage> [--type <type>] --subject "<header>" \
                   [--body "<inline>" | --body-file <path>] \
                   [--plan-task T-NN+] [--slug <slug>]
  hspec commit --stage <stage> ...   (flags-first form; equivalent to `run`)
  hspec commit --help

Stages:
  new-task, grill, create-plan, plan, implement-plan, implement, audit,
  debrief, archive, update-ticket, pr-review, nuke, open-ticket.

Forbidden flags (anywhere):
  --amend, --no-verify, --no-gpg-sign, -c

Notes:
  - --subject must already be a full Conventional Commits header. The
    namespace does NOT inject type/slug automatically.
  - No Spec-* trailers are emitted.
  - If neither --body nor --body-file is supplied and
    .hspec/tasks/<slug>/.commit-bodies/<stage>.md exists, it is used as body.
  - --slug is optional; when omitted, the slug comes from .hspec/state.json
    (active_task). Use --slug at the 'archive' stage, where active_task has
    already been cleared.

Exit codes (forwarded from commit-task.sh):
  0   ok
  2   usage / forbidden flag / unknown subcommand
  3   jq missing
  4   no .hspec/
  5   state.json missing/invalid
  6   no active task
  7   not inside a git work tree
  20  invalid --type
  21  invalid --subject
  22  invalid body
  23  unknown --stage
EOF
}

# Resolve the absolute path to the legacy script. We use HSPEC_LIB_DIR when
# set by bin/hspec, otherwise derive from BASH_SOURCE (so the function is
# usable when sourced directly from tests).
_cmd_commit_legacy_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/commit-task-impl.sh' "${lib_dir}"
}

cmd_commit_main() {
  if [[ $# -eq 0 ]]; then
    cmd_commit_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_commit_usage
      return 0
      ;;
    run)
      shift
      ;;
    --*)
      # Flags-first form: forward verbatim to legacy.
      :
      ;;
    *)
      printf 'hspec commit: unknown subcommand %q\n' "$1" >&2
      printf '\n' >&2
      cmd_commit_usage >&2
      return 2
      ;;
  esac

  local legacy
  legacy="$(_cmd_commit_legacy_path)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec commit: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  bash "${legacy}" "$@"
}
