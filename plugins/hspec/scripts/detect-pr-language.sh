#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <base-branch>" >&2
  exit 2
fi

BASE_BRANCH="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 1. Config override
CONFIG_LANG="$(bash "$SCRIPT_DIR/hspec-config.sh" get_pr_language 2>/dev/null || true)"
if [[ -n "$CONFIG_LANG" ]]; then
  echo "$CONFIG_LANG"
  exit 0
fi

# 2. Stopword heuristic over commit log
export LC_ALL=C.UTF-8 2>/dev/null || true

LOG_TEXT="$(git log "${BASE_BRANCH}..HEAD" --pretty=%s%n%b 2>/dev/null || true)"

PT_WORDS='não|são|está|isso|esse|essa|com|para|fazer|então|porque'
EN_WORDS='the|and|with|this|that|from|into|should|because'

if [[ -z "$LOG_TEXT" ]]; then
  PT_COUNT=0
  EN_COUNT=0
else
  PT_COUNT="$(printf '%s' "$LOG_TEXT" | grep -ciwE "$PT_WORDS" || true)"
  EN_COUNT="$(printf '%s' "$LOG_TEXT" | grep -ciwE "$EN_WORDS" || true)"
fi

PT_COUNT="${PT_COUNT:-0}"
EN_COUNT="${EN_COUNT:-0}"

# 3. Decision
if (( PT_COUNT >= 2 )) && (( PT_COUNT > EN_COUNT )); then
  echo "pt"
else
  echo "en"
fi
