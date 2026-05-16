#!/usr/bin/env bash
# build-pr-title.sh — derive a PR title from a task's TASK.md Goal paragraph.
#
# Usage:
#   build-pr-title.sh <slug>
#
# Behavior:
#   (a) Extracts the "## Goal (agent interpretation)" paragraph from
#       .hspec/tasks/<slug>/TASK.md.
#   (b) Collapses whitespace and truncates to ~70 chars on a word boundary.
#   (c) Prepends optional ticket prefix from
#       `hspec-config.sh get_ticket_prefix_template` if state.json.ticket is
#       non-empty (e.g. "[%s] " + "DEVX-123" → "[DEVX-123] ").
#   (d) Rejects any output containing "hspec", "[hspec]", or "framework"
#       (case-insensitive). Exit non-zero with explanation on stderr.

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <slug>" >&2
  exit 2
fi

SLUG="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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
TASK_FILE="$HSPEC_ROOT/.hspec/tasks/$SLUG/TASK.md"
STATE_FILE="$HSPEC_ROOT/.hspec/state.json"

if [[ ! -f "$TASK_FILE" ]]; then
  echo "Error: TASK.md not found at $TASK_FILE" >&2
  exit 5
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "Error: jq is required" >&2
  exit 3
fi

# (a) Extract the prose between "## Goal (agent interpretation)" and the next "##".
GOAL_PARA="$(awk '
  /^## Goal \(agent interpretation\)/ { capture=1; next }
  capture && /^## / { capture=0 }
  capture { print }
' "$TASK_FILE")"

if [[ -z "${GOAL_PARA// }" ]]; then
  echo "Error: empty Goal (agent interpretation) paragraph in $TASK_FILE" >&2
  exit 6
fi

# (b) Collapse whitespace into single spaces and trim.
COLLAPSED="$(printf '%s' "$GOAL_PARA" | tr '\n' ' ' | tr -s '[:space:]' ' ' | sed -e 's/^ //' -e 's/ $//')"

# Truncate to ~70 chars on a word boundary (never mid-word).
MAX_LEN=70
if [[ ${#COLLAPSED} -le $MAX_LEN ]]; then
  TITLE_CORE="$COLLAPSED"
else
  HEAD="${COLLAPSED:0:$MAX_LEN}"
  # Trim back to last whitespace to avoid splitting a word.
  if [[ "$HEAD" == *" "* ]]; then
    TITLE_CORE="${HEAD% *}"
  else
    TITLE_CORE="$HEAD"
  fi
  # Strip trailing punctuation/space.
  TITLE_CORE="$(printf '%s' "$TITLE_CORE" | sed -e 's/[[:space:][:punct:]]*$//')"
fi

# (c) Optional ticket prefix.
TICKET="$(jq -r '.ticket // ""' "$STATE_FILE" 2>/dev/null || echo "")"
PREFIX=""
if [[ -n "$TICKET" ]]; then
  TEMPLATE="$("$SCRIPT_DIR/hspec-config.sh" get_ticket_prefix_template || true)"
  if [[ -n "$TEMPLATE" ]]; then
    # shellcheck disable=SC2059
    PREFIX="$(printf "$TEMPLATE" "$TICKET")"
  fi
fi

TITLE="${PREFIX}${TITLE_CORE}"

# (d) Reject forbidden substrings (case-insensitive).
LOWER="$(printf '%s' "$TITLE" | tr '[:upper:]' '[:lower:]')"
for bad in 'hspec' '[hspec]' 'framework'; do
  if [[ "$LOWER" == *"$bad"* ]]; then
    echo "Error: derived PR title contains forbidden substring '$bad': $TITLE" >&2
    exit 7
  fi
done

printf '%s\n' "$TITLE"
