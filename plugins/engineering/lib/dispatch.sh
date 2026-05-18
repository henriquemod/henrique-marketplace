# dispatch.sh — shared helpers for the hspec SDK dispatcher.
#
# Sourced by bin/hspec at startup (when present) and by individual cmd-*.sh
# files when they need any of the helpers below. Defines only functions and
# read-only constants — no side effects on source.
#
# Helpers:
#   hspec_die <msg> [exit_code]   — print to stderr and exit (default code 1)
#   hspec_usage <ns>              — print per-namespace usage via cmd_<ns>_usage
#   hspec_resolve_root            — echo absolute path to plugins/engineering/
#   hspec_require_cmd <name>      — fail fast if an external binary is missing

# Guard against double-source.
if [[ -n "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  return 0 2>/dev/null || true
fi
HSPEC_DISPATCH_LOADED=1

hspec_die() {
  local msg="${1:-hspec_die: no message provided}"
  local code="${2:-1}"
  printf 'hspec: %s\n' "${msg}" >&2
  exit "${code}"
}

hspec_usage() {
  local ns="${1:-}"
  if [[ -z "${ns}" ]]; then
    hspec_die "hspec_usage requires a namespace argument" 2
  fi
  local fn="cmd_${ns}_usage"
  if declare -F "${fn}" >/dev/null 2>&1; then
    "${fn}"
  else
    printf 'hspec %s: no usage block registered (define %s in cmd-%s.sh)\n' \
      "${ns}" "${fn}" "${ns}" >&2
    return 1
  fi
}

hspec_resolve_root() {
  # HSPEC_BIN_DIR is exported by bin/hspec; lib/ sits next to it under
  # plugins/engineering/. When sourced outside the dispatcher (e.g. from a
  # .bats test), derive it from BASH_SOURCE.
  if [[ -n "${HSPEC_BIN_DIR:-}" ]]; then
    cd "${HSPEC_BIN_DIR}/.." && pwd
    return 0
  fi
  local self_dir
  self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  # lib/ -> plugins/engineering/
  cd "${self_dir}/.." && pwd
}

hspec_require_cmd() {
  local name="${1:-}"
  if [[ -z "${name}" ]]; then
    hspec_die "hspec_require_cmd requires a command name" 2
  fi
  if ! command -v "${name}" >/dev/null 2>&1; then
    hspec_die "required command not found on PATH: ${name}" 127
  fi
}
