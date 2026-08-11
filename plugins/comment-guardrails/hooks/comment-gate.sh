#!/bin/sh
# comment-guardrails — Stop/SubagentStop: force a comment review only when this
# session's own edits added comment lines. Silent otherwise, and entirely
# silent in a session that edited nothing.
#
# Two loop guards: stop_hook_active (Claude Code forced-continuation flag), and
# a self-clearing marker that stores the count at block time so a continuation
# that adds still more comments cannot silently raise the baseline.

. "$(dirname "$0")/cg-lib.sh"

STATE=$(cg_state_file)
input=$(cat)

[ -s "$STATE.files" ] || exit 0

# Literal \n in the JSON reason (printf %s does not expand them). Keep short:
# rules live in the standard; assert the gate + require a proxy close.
cg_emit_block() {
  STD=$(cg_path "${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}")/standards/comment-standard.md
  BASE=$(cg_base)
  FILES=$(cg_files | head -20 | tr '\n' ' ')
  printf '{"decision":"block","reason":"%s"}\n' \
"COMMENT GUARDRAILS — this turn added comment lines. Do not finish yet.\n\n1. Review: git diff -U0 ${BASE} -- ${FILES}. One verdict per added/changed comment: keep | rewrite | delete. Rules: ${STD}. Protect pragmas, license headers, generated markers, framework annotations, ponytail:.\n2. Apply the edits now.\n3. PROXY CLOSE — your next message is the turn result the user reads (they will not scroll up). Structure:\n   - Outcome: 2–5 lines on the original task (what shipped / what changed).\n   - Comments: one line per remove/rewrite, or one line: comments already earned their lines.\n   - Pending: user actions still required, or: none.\nDo not end with only the comment report."
}

case "$input" in
  *'"stop_hook_active":true'*|*'"stop_hook_active": true'*)
    rm -f "$STATE.blocked" 2>/dev/null
    cg_rebase
    exit 0
    ;;
esac

cur=$(cg_count)

if [ -f "$STATE.blocked" ]; then
  at_block=$(cat "$STATE.blocked" 2>/dev/null)
  if [ -n "$at_block" ] && [ "$cur" -gt "$at_block" ] 2>/dev/null; then
    echo "$cur" > "$STATE.blocked" 2>/dev/null
    cg_emit_block
    exit 0
  fi
  rm -f "$STATE.blocked" 2>/dev/null
  cg_rebase
  exit 0
fi

prev=$(cg_baseline)
if [ "$cur" -gt "$prev" ] 2>/dev/null; then
  echo "$cur" > "$STATE.blocked" 2>/dev/null
  cg_emit_block
  exit 0
fi

cg_rebase
exit 0
