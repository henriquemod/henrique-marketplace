# cmd-state.sh — 'state' namespace handler (Wave 2 / T-05).
#
# This namespace is the SDK front for the legacy script
# `plugins/engineering/scripts/hspec-state-impl.sh`. Per Phase 03 / T-05, business
# logic ports verbatim by shelling out to the legacy script — same args, same
# exit codes, same stdout/stderr. Wave 3 / T-12 inverts this and turns the
# legacy file into a shim that re-enters `hspec state`.
#
# Namespace-owned responsibilities (NOT delegated to the legacy script):
#   - Top-level `--help` / `-h` rendering via cmd_state_usage
#   - Per-subcommand `--help` rendering via <sub>_help() chunked payloads
#     (T-10 / F-PD-11). Schema/hint details live in
#     plugins/engineering/scripts/lib/hspec-state-schemas.md and
#     plugins/engineering/scripts/lib/next-step-hints.md.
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
  hspec state <subcommand> --help

Subcommands:
  get
  assert
  transition
  set-ship-fields
  set-implementation-meta
  upsert-worktree
  set-worktree-stage
  read-implementation
  legal-transitions
  next-command

Schema reference: plugins/engineering/scripts/lib/hspec-state-schemas.md
Next-step hints:  plugins/engineering/scripts/lib/next-step-hints.md

Run `hspec state <subcommand> --help` for per-subcommand usage.
EOF
}

get_help() {
  cat <<'EOF'
hspec state get — print the active task's current status.

Usage:
  hspec state get

Exit codes: 0 ok; 4 .hspec/ missing; 5 task state.json missing; 6 no active_task.
EOF
}

assert_help() {
  cat <<'EOF'
hspec state assert — exit 0 if current status ∈ list; else exit 10.

Usage:
  hspec state assert --expect <status1[,status2,...]>

Exit codes: 0 match; 10 mismatch; 2 usage.
EOF
}

transition_help() {
  cat <<'EOF'
hspec state transition — validate + atomically update state.json.

Usage:
  hspec state transition --to <status>

Exit codes: 0 ok; 11 illegal transition; 2 usage.
Hints emitted to stderr on success — see next-step-hints.md.
EOF
}

set-ship-fields_help() {
  cat <<'EOF'
hspec state set-ship-fields — record pr_url, shipped_at, shipped_commit_sha (idempotent).

Usage:
  hspec state set-ship-fields <pr_url> <commit_sha>

Requires status `audited` or `shipped`; otherwise exit 12.
Schema fields written: pr_url, shipped_commit_sha, shipped_at, updated_at.
See lib/hspec-state-schemas.md for the per-task state.json shape.
EOF
}

set-implementation-meta_help() {
  cat <<'EOF'
hspec state set-implementation-meta — write .implementation.current_wave / .total_waves.

Usage:
  hspec state set-implementation-meta --current-wave <n> --total-waves <n>

Both flags required; both must be non-negative integers (exit 2 otherwise).
EOF
}

upsert-worktree_help() {
  cat <<'EOF'
hspec state upsert-worktree — create or update an entry in .implementation.worktrees[].

Usage:
  hspec state upsert-worktree \
    --task-id <id> --branch <b> --path <p> --stage <s> \
    [--verifier-severity <sev>] \
    [--rebase-conflict-report-path <path>]

Idempotent by task_id. Validates stage against the enum
(spawned|committed|rebased|merged|removed|failed|blocked_on_rebase_conflict).
Stage `blocked_on_rebase_conflict` requires --rebase-conflict-report-path
(decision #7, T-08). See lib/hspec-state-schemas.md for the full record shape.

Exit codes: 0 ok; 13 invalid stage; 2 usage.
EOF
}

set-worktree-stage_help() {
  cat <<'EOF'
hspec state set-worktree-stage — validated stage transition for an existing worktree.

Usage:
  hspec state set-worktree-stage \
    --task-id <id> --stage <s> \
    [--verifier-severity <sev>] \
    [--rebase-conflict-report-path <path>]

Canonical sequence: spawned → committed → rebased → merged → removed.
`failed` reachable from any non-terminal stage. `blocked_on_rebase_conflict`
requires --rebase-conflict-report-path (decision #7, T-08).

Exit codes: 0 ok; 13 invalid stage; 14 worktree not found; 15 illegal stage transition.
EOF
}

read-implementation_help() {
  cat <<'EOF'
hspec state read-implementation — print .implementation as JSON (parseable by jq).

Usage:
  hspec state read-implementation

Always emits a JSON object (defaults to {current_wave:null, total_waves:null, worktrees:[]}).
See lib/hspec-state-schemas.md for the full schema.
EOF
}

legal-transitions_help() {
  cat <<'EOF'
hspec state legal-transitions — print legal status transitions out of <status>.

Usage:
  hspec state legal-transitions <status>

Whitespace-separated list on stdout; empty if status has no legal exits or is unknown.
This subcommand operates on its argument alone; no active-task lookup.
EOF
}

next-command_help() {
  cat <<'EOF'
hspec state next-command — print the canonical next hspec command for <status>.

Usage:
  hspec state next-command <status>

Strips the `engineering:` plugin prefix; prints short form (e.g. `hspec-grill`).
Empty stdout if status has no mapping. See lib/next-step-hints.md for the full table.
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

# Print the chunked --help payload for <sub>. Returns 1 if no help func is registered.
_cmd_state_print_sub_help() {
  local sub="$1"
  local fn="${sub}_help"
  if declare -F "${fn}" >/dev/null 2>&1; then
    "${fn}"
    return 0
  fi
  return 1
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

  # Intercept per-subcommand --help BEFORE forwarding to the legacy backend.
  if [[ "${2:-}" == "--help" || "${2:-}" == "-h" ]]; then
    if _cmd_state_print_sub_help "${sub}"; then
      return 0
    fi
  fi

  local legacy
  legacy="$(_cmd_state_legacy_path)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec state: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  # T-13: emit non-fatal `commit_required` warning for transitions that the
  # POST-TRANSITION-COMMITS.md register marks as commit-producing.
  # Observability only — does NOT affect exit code or forwarding.
  if [[ "${sub}" == "transition" ]]; then
    _cmd_state_emit_commit_required_warning "$@" || true
  fi

  bash "${legacy}" "$@"
}

# Resolve the absolute path to shared/POST-TRANSITION-COMMITS.md.
_cmd_state_register_path() {
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../shared/POST-TRANSITION-COMMITS.md' "${lib_dir}"
}

# Look up `commit_required` in the POST-TRANSITION-COMMITS.md register for
# the transition <from> → <to>. Echoes "yes" / "no" / "" (unknown). Pure;
# never fails (returns 0 with empty stdout on any lookup miss).
_cmd_state_lookup_commit_required() {
  local from="$1" to="$2"
  local register
  register="$(_cmd_state_register_path)"
  [[ -f "${register}" ]] || { echo ""; return 0; }
  # Parse pipe-delimited table rows; tolerate leading/trailing spaces.
  local line f t cr
  while IFS= read -r line; do
    [[ "${line}" =~ ^\| ]] || continue
    [[ "${line}" =~ ^\|[-:[:space:]|]+\|$ ]] && continue
    [[ "${line}" =~ from_stage ]] && continue
    # shellcheck disable=SC2034
    IFS='|' read -r _ f t cr _ <<<"${line}"
    f="${f// /}"; t="${t// /}"; cr="${cr// /}"
    if [[ "${f}" == "${from}" && "${t}" == "${to}" ]]; then
      echo "${cr}"
      return 0
    fi
  done <"${register}"
  echo ""
}

# Read the current status from the active task's state.json, if any.
# Echoes the status or empty on any miss. Never fails.
_cmd_state_read_current_status() {
  local hspec_root="${HSPEC_ROOT_OVERRIDE:-${PWD}/.hspec}"
  local meta="${hspec_root}/state.json"
  [[ -f "${meta}" ]] || return 0
  local slug
  slug="$(jq -r '.active_task // ""' "${meta}" 2>/dev/null || true)"
  [[ -n "${slug}" && "${slug}" != "null" ]] || return 0
  local ts="${hspec_root}/tasks/${slug}/state.json"
  [[ -f "${ts}" ]] || return 0
  jq -r '.status // ""' "${ts}" 2>/dev/null || true
}

# Emit the non-fatal `post_transition_commit_required` warning for the
# given `transition --to <status>` invocation. Best-effort: any lookup miss
# silently no-ops. The warning string contains both `post_transition_commit_required`
# and `commit_required` so consumers can grep for either.
_cmd_state_emit_commit_required_warning() {
  # Skip the work if --help is in play; the help path returns early upstream.
  local arg to=""
  shift  # drop "transition"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --to)
        to="${2:-}"
        shift 2 || break
        ;;
      --help|-h)
        return 0
        ;;
      *)
        shift
        ;;
    esac
  done
  [[ -n "${to}" ]] || return 0
  local from
  from="$(_cmd_state_read_current_status)"
  [[ -n "${from}" ]] || return 0
  local cr
  cr="$(_cmd_state_lookup_commit_required "${from}" "${to}")"
  if [[ "${cr}" == "yes" ]]; then
    printf 'hspec state: post_transition_commit_required for %s → %s (commit_required=yes); see shared/POST-TRANSITION-COMMITS.md\n' \
      "${from}" "${to}" >&2
  fi
  return 0
}
