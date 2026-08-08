#!/bin/sh
# comment-guardrails — SessionStart: inject the short rule, record the baseline.
#
# The baseline is what makes the Stop gate fire on comments *this session* added
# rather than on whatever was already uncommitted when it began.

. "$(dirname "$0")/cg-lib.sh"

STATE=$(cg_state_file)
git rev-parse HEAD > "$STATE.base" 2>/dev/null || : > "$STATE.base"
cg_count > "$STATE.count" 2>/dev/null
rm -f "$STATE.blocked" 2>/dev/null

ROOT=$(cg_path "${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}")

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' \
"COMMENT GUARDRAILS — active this session.\n\nComments are opt-in and none is ever mandatory. Write one only when it carries what the code cannot: why, not what. If a reader of the adjacent code could have written the comment themselves, it is noise — 'obvious' is the single most common comment defect on record (30.8% of studied comments). Never narrate your own change in a comment; that is what the commit message is for.\n\nNever write a reference a future reader cannot resolve from the merged repository: no spec task IDs, phase or step numbers, plan filenames, 'as requested', or 'per the spec'. Those become dangling pointers the moment the spec is not merged. Jira IDs, issue and PR links, documentation URLs and commit SHAs are the only legitimate external references.\n\nBefore writing any comment, and before ending a turn that added one, read the standard: ${ROOT}/standards/comment-standard.md\nDocblock and docstring rules for PHP, TypeScript and Python: ${ROOT}/standards/languages.md"
