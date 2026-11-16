#!/bin/sh
# comment-guardrails — SessionStart: clear session state so the standard is
# injected again on this session's first Write/Edit. Injects nothing itself.

. "$(dirname "$0")/cg-lib.sh"

rm -f "$(cg_state_file).rule" 2>/dev/null
exit 0
