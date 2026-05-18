# cmd-commit.sh — 'commit' namespace handler (Wave 2 / T-06).
#
# This namespace is the SDK front for the legacy script
# `plugins/engineering/scripts/commit-task-impl.sh`. Per Phase 03 / T-06, business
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
  - Stage the exact files first with `git add ...`. The namespace does NOT
    auto-stage; it exits 24 when the index is empty.
  - --subject must already be a full Conventional Commits header. The
    namespace does NOT inject type/slug automatically.
  - No Spec-* trailers are emitted.
  - If neither --body nor --body-file is supplied and
    .hspec/tasks/<slug>/.commit-bodies/<stage>.md exists, it is used as body.
  - --slug is optional; when omitted, the slug comes from .hspec/state.json
    (active_task). Use --slug at the 'archive' stage, where active_task has
    already been cleared.

Exit codes (forwarded from commit-task-impl.sh):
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
  24  no staged files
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

# Resolve the absolute path to shared/COMMIT-TYPES.md (the per-stage
# Conventional-Commit type whitelist). See that file for the table format
# this parser depends on.
_cmd_commit_types_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../shared/COMMIT-TYPES.md' "${lib_dir}"
}

# Look up the allowed type list for a given stage in shared/COMMIT-TYPES.md.
# Echoes a space-separated list on stdout; returns non-zero when the stage
# row is missing (caller decides whether to fail open or closed).
_cmd_commit_allowed_types_for_stage() {
  local stage="$1"
  local types_file
  types_file="$(_cmd_commit_types_path)"
  [[ -f "${types_file}" ]] || return 1
  # Match a table row beginning with "| <stage> " (with surrounding spaces
  # tolerated). Columns are pipe-separated; column 2 is the allowed list.
  local row
  row="$(grep -E "^\| *${stage} +\|" "${types_file}" | head -n1)"
  [[ -n "${row}" ]] || return 1
  # Extract the second column, strip whitespace, split commas to spaces.
  local allowed
  allowed="$(printf '%s\n' "${row}" \
    | awk -F'\\|' '{print $3}' \
    | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' \
    | tr ',' ' ')"
  printf '%s' "${allowed}"
}

# Pre-flight validation: enforce shared/COMMIT-TYPES.md per-stage type
# whitelist. Scans the forwarded argv for --stage / --type (both `--flag
# value` and `--flag=value` forms). Returns 20 (matching legacy
# "invalid --type" exit code) when the pair is disallowed; returns 0
# when no enforcement applies (missing flag, missing table row, etc.).
_cmd_commit_enforce_type_whitelist() {
  local stage="" type=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --stage)   stage="${2:-}"; shift 2 ;;
      --stage=*) stage="${1#*=}"; shift ;;
      --type)    type="${2:-}"; shift 2 ;;
      --type=*)  type="${1#*=}"; shift ;;
      *)         shift ;;
    esac
  done
  # Nothing to enforce if either flag is absent — leave it to the legacy
  # backend's own validation.
  [[ -n "${stage}" && -n "${type}" ]] || return 0
  local allowed
  allowed="$(_cmd_commit_allowed_types_for_stage "${stage}")" || return 0
  [[ -n "${allowed}" ]] || return 0
  local t
  for t in ${allowed}; do
    if [[ "${t}" == "${type}" ]]; then
      return 0
    fi
  done
  printf "hspec commit: disallowed type '%s' for stage '%s' (allowed: %s); see plugins/engineering/shared/COMMIT-TYPES.md\n" \
    "${type}" "${stage}" "${allowed}" >&2
  return 20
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

  # Pre-flight: enforce shared/COMMIT-TYPES.md per-stage type whitelist
  # before forwarding to the legacy backend. Exits 20 on disallowed pair.
  _cmd_commit_enforce_type_whitelist "$@" || return $?

  local legacy
  legacy="$(_cmd_commit_legacy_path)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec commit: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  bash "${legacy}" "$@"
}
