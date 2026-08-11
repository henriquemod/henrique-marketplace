#!/bin/sh
# comment-guardrails — SessionStart: fix the base commit and clear session
# state. Injects nothing; the standard rides the first Write/Edit instead.

. "$(dirname "$0")/cg-lib.sh"

STATE=$(cg_state_file)
git rev-parse HEAD > "$STATE.base" 2>/dev/null || : > "$STATE.base"
rm -f "$STATE.files" "$STATE.rule" "$STATE.blocked" "$STATE.count" 2>/dev/null
exit 0
