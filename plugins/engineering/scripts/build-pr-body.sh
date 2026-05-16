#!/usr/bin/env bash
# build-pr-body.sh — deterministic PR body assembler for an hspec task.
#
# Usage:
#   build-pr-body.sh <slug>
#
# Emits the PR body to stdout. See plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md
# for the canonical fallback layout. Does NOT call any LLM; leaves
# <!-- HSPEC:FILL <slot> --> sentinels untouched.

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <slug>" >&2
  exit 2
fi

SLUG="$1"

find_hspec_root() {
  local dir
  dir="$(pwd)"
  while [[ "$dir" != "/" ]]; do
    if [[ -d "$dir/.hspec" ]]; then echo "$dir"; return 0; fi
    dir="$(dirname "$dir")"
  done
  return 1
}

ROOT="$(find_hspec_root)" || { echo "Error: no .hspec/ directory found from $(pwd) upward" >&2; exit 4; }
TASK_DIR="$ROOT/.hspec/tasks/$SLUG"
STATE_FILE="$ROOT/.hspec/state.json"

if [[ ! -d "$TASK_DIR" ]]; then
  echo "Error: task directory not found: $TASK_DIR" >&2
  exit 5
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "Error: jq is required" >&2
  exit 3
fi

# --- (a) Template detection (first match wins) ---
TEMPLATE=""
T1="$ROOT/.github/PULL_REQUEST_TEMPLATE.md"
T2="$ROOT/.github/pull_request_template.md"
T_DIR="$ROOT/.github/PULL_REQUEST_TEMPLATE"
T4="$ROOT/docs/PULL_REQUEST_TEMPLATE.md"

if [[ -f "$T1" ]]; then
  TEMPLATE="$T1"
elif [[ -f "$T2" ]]; then
  TEMPLATE="$T2"
elif [[ -d "$T_DIR" ]]; then
  # Collect *.md entries
  shopt -s nullglob
  MD_FILES=( "$T_DIR"/*.md )
  shopt -u nullglob
  if [[ ${#MD_FILES[@]} -gt 1 ]]; then
    paths_joined=""
    for p in "${MD_FILES[@]}"; do
      rel="${p#$ROOT/}"
      if [[ -z "$paths_joined" ]]; then paths_joined="$rel"; else paths_joined="$paths_joined,$rel"; fi
    done
    echo "HSPEC_MULTI_TEMPLATE:$paths_joined" >&2
    exit 8
  elif [[ ${#MD_FILES[@]} -eq 1 ]]; then
    TEMPLATE="${MD_FILES[0]}"
  fi
fi
if [[ -z "$TEMPLATE" && -f "$T4" ]]; then
  TEMPLATE="$T4"
fi

# --- Common values ---
TICKET="$(jq -r '.ticket // ""' "$STATE_FILE" 2>/dev/null || echo "")"
BRANCH="$(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")"
BASE="$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || echo main)"

# Resolve a usable base ref for diff (prefer origin/<base>, fallback to <base>, fallback to empty)
DIFF_BASE_REF=""
if git -C "$ROOT" rev-parse --verify "origin/$BASE" >/dev/null 2>&1; then
  DIFF_BASE_REF="origin/$BASE"
elif git -C "$ROOT" rev-parse --verify "$BASE" >/dev/null 2>&1; then
  DIFF_BASE_REF="$BASE"
fi

# --- (a/b) Template path: emit literal template body and exit ---
if [[ -n "$TEMPLATE" ]]; then
  # Emit Ticket header for consistency, then a blank line, then template text verbatim.
  printf 'Ticket: %s\n\n' "$TICKET"
  cat "$TEMPLATE"
  exit 0
fi

# --- (b) Fallback: render 5-section default ---

# Section 2 diff stat
if [[ -n "$DIFF_BASE_REF" ]]; then
  DIFF_STAT="$(git -C "$ROOT" diff --stat "$DIFF_BASE_REF"..HEAD 2>/dev/null || echo "")"
else
  DIFF_STAT="$(git -C "$ROOT" diff --stat 2>/dev/null || echo "")"
fi
[[ -z "${DIFF_STAT// }" ]] && DIFF_STAT="(no diff available)"

# Section 3 decisions (phase != "grill")
DECISIONS_JSON="$TASK_DIR/decisions.json"
DECISIONS_BULLETS=""
if [[ -f "$DECISIONS_JSON" ]]; then
  DECISIONS_BULLETS="$(
    jq -r --arg slug "$SLUG" '
      .decisions
      | map(select(.phase != "grill"))
      | .[]
      | "- **Decision #\(.id)** — \(.decision | gsub("\n";" ") | .[0:200]) ([AUDIT](./.hspec/tasks/\($slug)/AUDIT.md))"
    ' "$DECISIONS_JSON" 2>/dev/null || true
  )"
fi
if [[ -z "${DECISIONS_BULLETS// }" ]]; then
  DECISIONS_BULLETS="_No non-grill decisions recorded._"
fi

# Section 4 audit status + checklist
AUDIT_FILE="$TASK_DIR/AUDIT.md"
AUDIT_STATUS="$(jq -r '.audit_result // "PENDING"' "$STATE_FILE" 2>/dev/null || echo "PENDING")"
[[ -z "$AUDIT_STATUS" || "$AUDIT_STATUS" == "null" ]] && AUDIT_STATUS="PENDING"

CHECKLIST=""
if [[ -f "$AUDIT_FILE" ]]; then
  # Extract H2 headings; mark [x] if section body is non-empty, else [ ].
  CHECKLIST="$(awk '
    /^## / {
      if (current != "") {
        printf "- [%s] %s\n", (has_content ? "x" : " "), current
      }
      current = substr($0, 4)
      has_content = 0
      next
    }
    {
      if (current != "" && $0 ~ /[^[:space:]]/) has_content = 1
    }
    END {
      if (current != "") {
        printf "- [%s] %s\n", (has_content ? "x" : " "), current
      }
    }
  ' "$AUDIT_FILE")"
fi
if [[ -z "${CHECKLIST// }" ]]; then
  CHECKLIST="_Audit pending._"
fi

# Section 5 trace (only existing files)
trace_line() {
  local label="$1" file="$2"
  if [[ -f "$TASK_DIR/$file" ]]; then
    printf -- '- [%s](./.hspec/tasks/%s/%s)\n' "$label" "$SLUG" "$file"
  fi
}
TRACE="$(
  trace_line "TASK" "TASK.md"
  trace_line "FINDINGS" "FINDINGS.md"
  trace_line "PLAN" "plan.md"
  trace_line "AUDIT" "AUDIT.md"
  trace_line "DEBRIEFING" "DEBRIEFING.md"
)"
[[ -z "${TRACE// }" ]] && TRACE="_No trace artifacts available._"

# --- Emit body ---
cat <<EOF
Ticket: $TICKET

## Summary

<!-- HSPEC:FILL summary -->

## Changes

Branch: \`$BRANCH\` → \`$BASE\`

\`\`\`
$DIFF_STAT
\`\`\`

## Key Decisions

$DECISIONS_BULLETS

## Verification

Audit: $AUDIT_STATUS

$CHECKLIST

## Trace

$TRACE
EOF
