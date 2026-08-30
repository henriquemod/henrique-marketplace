#!/bin/sh
# comment-guardrails — PreToolUse(Write|Edit): record the file about to change
# with its pre-edit comment count, and inject the standard once per session,
# just before the first file is written. A session that never edits a file
# never sees the rule and never meets the gate.

. "$(dirname "$0")/cg-lib.sh"

STATE=$(cg_state_file)
input=$(cat)

# Greedy .* takes the last file_path in the payload, which is the tool's own.
# Codex edits arrive as apply_patch instead, naming the files inside the patch
# text, one per line here. Prose files are skipped either way.
f=$(printf '%s' "$input" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
[ -n "$f" ] || f=$(printf '%s' "$input" | grep -oE '\*\*\* (Add|Update) File: [^"\\]+' | sed 's/^.*File: //')
[ -n "$f" ] || exit 0

touched=$(printf '%s\n' "$f" | while IFS= read -r path; do cg_is_prose "$path" || { cg_touch "$path"; echo x; }; done)
[ -n "$touched" ] || exit 0

[ -f "$STATE.rule" ] && exit 0
: > "$STATE.rule"

ROOT=$(cg_path "${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}")
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"%s"}}\n' \
"COMMENT GUARDRAILS — active. Comments are opt-in; write one only for why, a non-obvious contract, a deliberate-looking-wrong choice, an external ref, or a ticketed TODO. Never narrate the change in a comment. Never leave dangling refs (spec task IDs, phase/step numbers, plan filenames, as-requested phrasing). Standard: ${ROOT}/standards/comment-standard.md · languages: ${ROOT}/standards/languages.md"
