#!/bin/sh
# engineer — SessionStart: minimal pointer to the test-principles skill.

ROOT="${CLAUDE_PLUGIN_ROOT:-$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)}"

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' \
"Tests: before writing, changing, or reviewing any test, apply skill test-principles — ${ROOT}/skills/test-principles/SKILL.md"
