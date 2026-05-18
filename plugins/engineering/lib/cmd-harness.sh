# cmd-harness.sh — 'harness' namespace handler.
#
# SDK front para o LLM harness sob plugins/engineering/scripts/:
#   - harness-dispatch-impl.sh → `hspec harness run`
#
# Lógica de negócio é portada verbatim via shell-out — mesmos args, mesmos
# exit codes, mesmo stdout/stderr. O namespace cuida apenas de:
#   - Renderização de `--help` / `-h` (topo e por subcomando)
#   - Erro de subcomando desconhecido + exit 2
#
# Per-subcommand `--help` só é honrado quando `--help` é o único argumento,
# para não engolir um `--help` literal que o script legado queira receber
# (mesmo padrão de cmd-research.sh / cmd-plan.sh).

if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_harness_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_harness_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_harness_self_dir}/dispatch.sh"
  fi
  unset _cmd_harness_self_dir
fi

cmd_harness_usage() {
  cat <<'EOF'
hspec harness — executa o LLM harness contra um briefing JSON

Uso:
  hspec harness <subcomando> [args...]
  hspec harness --help

Subcomandos:
  run <provider> <briefing.json>
        Dispara o harness para o provider informado (ex.: deepseek)
        usando o briefing JSON. Encaminha stdout/stderr/exit-code do
        script legado verbatim.

Rode `hspec harness <subcomando> --help` para ajuda específica.
EOF
}

cmd_harness_run_usage() {
  cat <<'EOF'
hspec harness run — dispara o LLM harness para um briefing

Uso:
  hspec harness run <provider> <briefing.json>

Providers suportados: ver harness-dispatch-impl.sh.
EOF
}

# Resolve caminho absoluto para um script legado em scripts/.
_cmd_harness_legacy_path() {
  local name="$1"
  local lib_dir
  if [[ -n "${HSPEC_LIB_DIR:-}" ]]; then
    lib_dir="${HSPEC_LIB_DIR}"
  else
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  printf '%s/../scripts/%s' "${lib_dir}" "${name}"
}

_cmd_harness_shell_out() {
  local script="$1"
  shift
  local legacy
  legacy="$(_cmd_harness_legacy_path "${script}")"
  if [[ ! -f "${legacy}" ]]; then
    printf 'hspec harness: legacy backend not found: %s\n' "${legacy}" >&2
    return 1
  fi
  "${legacy}" "$@"
}

_cmd_harness_run() {
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    cmd_harness_run_usage
    return 0
  fi
  _cmd_harness_shell_out harness-dispatch-impl.sh "$@"
}

cmd_harness_main() {
  if [[ $# -eq 0 ]]; then
    cmd_harness_usage >&2
    return 2
  fi

  case "$1" in
    --help|-h)
      cmd_harness_usage
      return 0
      ;;
  esac

  local sub="$1"
  shift
  case "${sub}" in
    run)
      _cmd_harness_run "$@"
      ;;
    *)
      printf 'hspec harness: unknown subcommand %q\n' "${sub}" >&2
      printf '\n' >&2
      cmd_harness_usage >&2
      return 2
      ;;
  esac
}
