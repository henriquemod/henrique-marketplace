# cmd-research.sh — 'research' namespace handler (Wave 2 / T-09).
#
# SDK front for the legacy research scripts under plugins/engineering/scripts/:
#   - research-dispatch-impl.sh → `hspec research dispatch`
#   - check-gates-impl.sh       → `hspec research gates`
#   - validate-verdict-impl.sh  → `hspec research verdict`
#
# Business logic ports verbatim by shelling out — same args, same exit codes,
# same stdout/stderr. Namespace owns only:
#   - `--help` / `-h` rendering (top-level and per-subcommand)
#   - Unknown-subcommand error + exit 2
#   - Exposing the canonical research-dispatch output schema location via
#     HSPEC_RESEARCH_SCHEMA so downstream validators (research-dispatch-impl.sh)
#     and consumer skills (web-research/SKILL.md) read from a single source.
#     Canonical path: plugins/engineering/shared/lib/research-schema.json.
#
# Per-subcommand `--help` is honored only when `--help` is the sole arg, to
# avoid swallowing a literal `--help` the legacy script may want to see (same
# pattern as cmd-plan.sh).

# Export the canonical schema path. Downstream impls and bats fixtures may
# consume this env var to validate jq predicates against the shared file.
if [[ -z "${HSPEC_RESEARCH_SCHEMA:-}" ]]; then
  _cmd_research_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  export HSPEC_RESEARCH_SCHEMA="${_cmd_research_root}/shared/lib/research-schema.json"
  unset _cmd_research_root
fi

# Source the externalized research model-ID config (GEMINI_MODEL_ID,
# CODEX_MODEL_ID, CODEX_REASONING_EFFORT, CODEX_SERVICE_TIER). Single source of
# truth — also sourced by scripts/research-dispatch-impl.sh, which is the
# actual consumer. Sourcing here makes the values available to any future
# SDK-side caller without forking the constants.
_cmd_research_config="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/research-config.sh"
if [[ -f "${_cmd_research_config}" ]]; then
  # shellcheck source=research-config.sh
  source "${_cmd_research_config}"
fi
unset _cmd_research_config

if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_research_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_research_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_research_self_dir}/dispatch.sh"
  fi
fi

cmd_research_usage() {
  cat <<'EOF'
hspec research — research dispatch, gate checks, and verdict validation

Usage:
  hspec research <subcommand> [args...]
  hspec research --help

Subcommands:
  dispatch [--strict] <backend> <briefing.json>
                                 Delegate research to a CLI backend
                                 (gemini, codex, claude).
  gates [--skip <gate>] ...      Inspect declarative planning gates for the
                                 active task; emits JSON on stdout.
  verdict [--quiet] <verdict.json|->
                                 Validate a judge verdict JSON against the
                                 VERDICT-FORMAT schema.

Run `hspec research <subcommand> --help` for subcommand-specific help.
EOF
}

cmd_research_dispatch_usage() {
  cat <<'EOF'
hspec research dispatch — delegate research to a CLI backend

Usage:
  hspec research dispatch [--strict] <backend> <briefing.json>

Backends: gemini, codex, claude.
Briefing output_kind defaults to "research"; use "verdict" for VERDICT-FORMAT JSON.
EOF
}

cmd_research_gates_usage() {
  cat <<'EOF'
hspec research gates — inspect planning gates for the active task

Usage:
  hspec research gates [--skip <gate>] ...

Known gates: ui, research.
EOF
}

cmd_research_verdict_usage() {
  cat <<'EOF'
hspec research verdict — validate a judge verdict JSON

Usage:
  hspec research verdict [--quiet] <verdict.json>
  hspec research verdict [--quiet] -        (read from stdin)
EOF
}

# Resolve absolute path to a legacy script under scripts/.
_cmd_research_legacy_path() {
  local name="$1"
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/%s' "${lib_dir}" "${name}"
}

_cmd_research_shell_out() {
  local script="$1"
  shift
  local legacy
  legacy="$(_cmd_research_legacy_path "${script}")"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec research: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi
  "${legacy}" "$@"
}

_cmd_research_dispatch() {
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    cmd_research_dispatch_usage
    return 0
  fi
  _cmd_research_shell_out research-dispatch-impl.sh "$@"
}

_cmd_research_gates() {
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    cmd_research_gates_usage
    return 0
  fi
  _cmd_research_shell_out check-gates-impl.sh "$@"
}

_cmd_research_verdict() {
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    cmd_research_verdict_usage
    return 0
  fi
  _cmd_research_shell_out validate-verdict-impl.sh "$@"
}

cmd_research_main() {
  if [[ $# -eq 0 ]]; then
    cmd_research_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_research_usage
      return 0
      ;;
  esac

  local sub="$1"
  shift
  case "${sub}" in
    dispatch)
      _cmd_research_dispatch "$@"
      ;;
    gates)
      _cmd_research_gates "$@"
      ;;
    verdict)
      _cmd_research_verdict "$@"
      ;;
    *)
      printf 'hspec research: unknown subcommand %q\n' "${sub}" >&2
      printf '\n' >&2
      cmd_research_usage >&2
      return 2
      ;;
  esac
}
