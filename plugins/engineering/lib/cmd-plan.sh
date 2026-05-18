# cmd-plan.sh — 'plan' namespace handler (Wave 2 / T-08).
#
# SDK front for the legacy planning scripts under plugins/engineering/scripts/:
#   - extract-plan-impl.sh   → `hspec plan extract`
#   - compute-waves-impl.sh  → `hspec plan waves`
#   - create-plan-harness-pipeline-impl.sh → `hspec plan harness-pipeline`
#
# Business logic ports verbatim by shelling out — same args, same exit codes,
# same stdout/stderr. Namespace owns only:
#   - `--help` / `-h` rendering (top-level and per-subcommand)
#   - Unknown-subcommand error + exit 2
#
# CRITICAL: `plan extract --validate-only <path>` MUST be preserved — every
# planner agent invocation depends on that flag.

if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_plan_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_plan_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_plan_self_dir}/dispatch.sh"
  fi
fi

cmd_plan_usage() {
  cat <<'EOF'
hspec plan — plan extraction and wave computation

Usage:
  hspec plan <subcommand> [args...]
  hspec plan --help

Subcommands:
  extract <PLAN.md>              Parse PLAN.md (YAML frontmatter + <task>
                                 blocks) into canonical JSON on stdout.
  extract --validate-only <path> Validate without emitting JSON; exit 0 on ok.
  waves <PLAN.json>              Compute Kahn waves from canonical JSON
                                 (reads file or '-' for stdin).
  waves --from-plan <PLAN.md>    Shortcut: extract then compute waves.
  harness-pipeline OUTPUT_PLAN_PATH REVIEWS_DIR [--phase PHASE_SLUG]
                                 Run DeepSeek planning harness pipeline.

Run `hspec plan <subcommand> --help` for subcommand-specific help.
EOF
}

cmd_plan_extract_usage() {
  cat <<'EOF'
hspec plan extract — parse PLAN.md into canonical JSON

Usage:
  hspec plan extract <PLAN.md>
  hspec plan extract --validate-only <PLAN.md>
EOF
}

cmd_plan_waves_usage() {
  cat <<'EOF'
hspec plan waves — compute Kahn waves from extract-plan JSON

Usage:
  hspec plan waves <PLAN.json>       (use '-' to read JSON from stdin)
  hspec plan waves --from-plan <PLAN.md>
  hspec plan waves [--format json|text] ...
EOF
}

cmd_plan_harness_pipeline_usage() {
  cat <<'EOF'
hspec plan harness-pipeline — run DeepSeek planning harness pipeline

Usage:
  hspec plan harness-pipeline OUTPUT_PLAN_PATH REVIEWS_DIR [--phase PHASE_SLUG]

Sentinels on stdout: PASS | BLOCK | CAP_EXHAUSTED.
EOF
}

# Resolve absolute path to a legacy script under scripts/.
_cmd_plan_legacy_path() {
  local name="$1"
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/%s' "${lib_dir}" "${name}"
}

_cmd_plan_extract() {
  # Per-subcommand --help (only when it is the sole arg, to avoid swallowing
  # a literal `--help` that the legacy script might want to see).
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    cmd_plan_extract_usage
    return 0
  fi
  local legacy
  legacy="$(_cmd_plan_legacy_path extract-plan-impl.sh)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec plan: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi
  "${legacy}" "$@"
}

_cmd_plan_waves() {
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    cmd_plan_waves_usage
    return 0
  fi
  local legacy
  legacy="$(_cmd_plan_legacy_path compute-waves-impl.sh)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec plan: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi

  # The legacy compute-waves-impl.sh reads canonical JSON from stdin (or
  # --from-plan). To match the documented `plan waves <PLAN.json>` form, if
  # the first positional arg is an existing file path (not a flag), pipe it
  # in. Flags (--from-plan / --format / -) pass through untouched.
  if [[ $# -ge 1 && "$1" != -* && "$1" != "-" ]]; then
    local json_path="$1"
    shift
    "${legacy}" "$@" < "${json_path}"
    return $?
  fi

  if [[ $# -ge 1 && "$1" == "-" ]]; then
    shift
    "${legacy}" "$@"
    return $?
  fi

  "${legacy}" "$@"
}

_cmd_plan_harness_pipeline() {
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    cmd_plan_harness_pipeline_usage
    return 0
  fi
  local legacy
  legacy="$(_cmd_plan_legacy_path create-plan-harness-pipeline-impl.sh)"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec plan: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi
  "${legacy}" "$@"
}

cmd_plan_main() {
  if [[ $# -eq 0 ]]; then
    cmd_plan_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_plan_usage
      return 0
      ;;
  esac

  local sub="$1"
  shift
  case "${sub}" in
    extract)
      _cmd_plan_extract "$@"
      ;;
    waves)
      _cmd_plan_waves "$@"
      ;;
    harness-pipeline)
      _cmd_plan_harness_pipeline "$@"
      ;;
    *)
      printf 'hspec plan: unknown subcommand %q\n' "${sub}" >&2
      printf '\n' >&2
      cmd_plan_usage >&2
      return 2
      ;;
  esac
}
