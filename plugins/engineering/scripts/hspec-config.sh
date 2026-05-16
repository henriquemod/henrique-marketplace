#!/usr/bin/env bash
# hspec-config.sh — read configuration values from .hspec/config.json.
#
# Usage:
#   hspec-config.sh <getter_name>
#
# Getters:
#   get_pr_language             — reads .pr.language
#   get_ticket_prefix_template  — reads .pr.ticket_prefix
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
  *)
    echo "Error: unknown getter '$GETTER'" >&2
    exit 2
    ;;
esac
