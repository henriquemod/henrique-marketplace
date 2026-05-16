#!/usr/bin/env bash
# hspec-config.sh — read configuration values from .hspec/config.json.
#
# Usage:
#   hspec-config.sh <getter_name>
#
# Getters:
#   get_pr_language             — reads .pr.language
#   get_ticket_prefix_template  — reads .pr.ticket_prefix
#   get use_worktrees           — reads .use_worktrees (boolean), default `true` when absent
#
# Behavior:
#   - Locates .hspec/ by walking up from CWD.
#   - Creates .hspec/config.json with `{}` if missing.
#   - Prints the value to stdout, empty string if absent. Exit 0.
#   - Requires `jq`.

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <getter_name>" >&2
  exit 2
fi

GETTER="$1"
SUBKEY="${2:-}"

if ! command -v jq >/dev/null 2>&1; then
  echo "Error: jq is required" >&2
  exit 3
fi

# Locate .hspec/ by walking up from CWD until found or root reached.
find_hspec_root() {
  local dir
  dir="$(pwd)"
  while [[ "$dir" != "/" ]]; do
    if [[ -d "$dir/.hspec" ]]; then echo "$dir"; return 0; fi
    dir="$(dirname "$dir")"
  done
  return 1
}

HSPEC_ROOT="$(find_hspec_root)" || { echo "Error: no .hspec/ directory found from $(pwd) upward" >&2; exit 4; }
CONFIG_FILE="$HSPEC_ROOT/.hspec/config.json"

if [[ ! -f "$CONFIG_FILE" ]]; then
  echo '{}' > "$CONFIG_FILE"
fi

case "$GETTER" in
  get_pr_language)
    jq -r '.pr.language // ""' "$CONFIG_FILE"
    ;;
  get_ticket_prefix_template)
    jq -r '.pr.ticket_prefix // ""' "$CONFIG_FILE"
    ;;
  get)
    case "$SUBKEY" in
      use_worktrees)
        # Boolean toggle; default `true` when key absent.
        # Stored value of true/false is echoed verbatim; any other value falls back to default.
        VAL="$(jq -r 'if has("use_worktrees") then (.use_worktrees | tostring) else "true" end' "$CONFIG_FILE")"
        case "$VAL" in
          true|false) echo "$VAL" ;;
          *) echo "true" ;;
        esac
        ;;
      "")
        echo "Error: 'get' requires a subkey (e.g., 'get use_worktrees')" >&2
        exit 2
        ;;
      *)
        echo "Error: unknown get subkey '$SUBKEY'" >&2
        exit 2
        ;;
    esac
    ;;
  *)
    echo "Error: unknown getter '$GETTER'" >&2
    exit 2
    ;;
esac
