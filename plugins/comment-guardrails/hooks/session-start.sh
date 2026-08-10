#!/bin/sh
# comment-guardrails — SessionStart: short rule + baseline for the Stop gate.

. "$(dirname "$0")/cg-lib.sh"

STATE=$(cg_state_file)
git rev-parse HEAD > "$STATE.base" 2>/dev/null || : > "$STATE.base"
cg_count > "$STATE.count" 2>/dev/null
rm -f "$STATE.blocked" 2>/dev/null

ROOT=$(cg_path "${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}")

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' \
"COMMENT GUARDRAILS — active. Comments are opt-in; write one only for why, a non-obvious contract, a deliberate-looking-wrong choice, an external ref, or a ticketed TODO. Never narrate the change in a comment. Never leave dangling refs (spec task IDs, phase/step numbers, plan filenames, as-requested phrasing). Standard: ${ROOT}/standards/comment-standard.md · languages: ${ROOT}/standards/languages.md"
