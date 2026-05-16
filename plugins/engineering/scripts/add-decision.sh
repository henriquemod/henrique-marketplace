#!/usr/bin/env bash
# add-decision.sh — atomically append a decision to the active hspec task's decisions.json.
#
# Usage:
#   add-decision.sh \
#     --question "<text>" \
#     --decision "<text>" \
#     --rationale "<text>" \
#     [--alternatives "<comma-separated>"] \
#     [--links "<comma-separated decision ids or section refs>"]
#
# Behavior:
#   - Resolves active task from .hspec/state.json (in repo root or CWD upward).
#   - Infers phase from task state.json `status` field.
#   - Atomically appends a decision entry with auto-incremented id and ISO-8601 timestamp.
#   - Creates decisions.json if absent.
#   - Requires `jq`.

set -euo pipefail

QUESTION=""
DECISION=""
RATIONALE=""
ALTERNATIVES=""
LINKS=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --question)      QUESTION="$2"; shift 2 ;;
    --decision)      DECISION="$2"; shift 2 ;;
    --rationale)     RATIONALE="$2"; shift 2 ;;
    --alternatives)  ALTERNATIVES="$2"; shift 2 ;;
    --links)         LINKS="$2"; shift 2 ;;
    *) echo "Unknown flag: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$QUESTION" || -z "$DECISION" || -z "$RATIONALE" ]]; then
  echo "Error: --question, --decision, --rationale are required" >&2
  exit 2
fi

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
STATE_FILE="$HSPEC_ROOT/.hspec/state.json"

if [[ ! -f "$STATE_FILE" ]]; then
  echo "Error: $STATE_FILE not found" >&2
  exit 5
fi

ACTIVE_TASK="$(jq -r '.active_task // empty' "$STATE_FILE")"
if [[ -z "$ACTIVE_TASK" || "$ACTIVE_TASK" == "null" ]]; then
  echo "Error: no active task in $STATE_FILE" >&2
  exit 6
fi

TASK_DIR="$HSPEC_ROOT/.hspec/tasks/$ACTIVE_TASK"
TASK_STATE="$TASK_DIR/state.json"
DECISIONS_FILE="$TASK_DIR/decisions.json"

if [[ ! -f "$TASK_STATE" ]]; then
  echo "Error: $TASK_STATE not found" >&2
  exit 7
fi

STATUS="$(jq -r '.status' "$TASK_STATE")"

# Infer phase from status.
case "$STATUS" in
  initialized|grilling)        PHASE="grill" ;;
  grilled|planning)            PHASE="planning" ;;
  planned|implementing)        PHASE="implementation" ;;
  implemented|auditing|audited)
    echo "Error: cannot add decisions after implementation (status: $STATUS)" >&2
    exit 8
    ;;
  *) echo "Error: unknown status '$STATUS'" >&2; exit 9 ;;
esac

# Create decisions.json if absent.
if [[ ! -f "$DECISIONS_FILE" ]]; then
  jq -n --arg slug "$ACTIVE_TASK" '{task_slug: $slug, decisions: []}' > "$DECISIONS_FILE"
fi

# Build alternatives + links arrays.
ALT_JSON='[]'
if [[ -n "$ALTERNATIVES" ]]; then
  ALT_JSON="$(echo "$ALTERNATIVES" | jq -R 'split(",") | map(gsub("^\\s+|\\s+$";""))')"
fi

LINKS_JSON='[]'
if [[ -n "$LINKS" ]]; then
  LINKS_JSON="$(echo "$LINKS" | jq -R 'split(",") | map(gsub("^\\s+|\\s+$";""))')"
fi

TIMESTAMP="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
NEXT_ID="$(jq '(.decisions | length) + 1' "$DECISIONS_FILE")"

# Append atomically (write to .tmp then mv).
TMP_FILE="$DECISIONS_FILE.tmp"
jq \
  --argjson id "$NEXT_ID" \
  --arg question "$QUESTION" \
  --arg decision "$DECISION" \
  --arg rationale "$RATIONALE" \
  --argjson alternatives "$ALT_JSON" \
  --arg phase "$PHASE" \
  --arg decided_at "$TIMESTAMP" \
  --argjson links_to "$LINKS_JSON" \
  '.decisions += [{
    id: $id,
    question: $question,
    decision: $decision,
    rationale: $rationale,
    alternatives_considered: $alternatives,
    phase: $phase,
    decided_at: $decided_at,
    links_to: $links_to
  }]' "$DECISIONS_FILE" > "$TMP_FILE"

mv "$TMP_FILE" "$DECISIONS_FILE"
echo "Decision #$NEXT_ID added (phase: $PHASE)"
