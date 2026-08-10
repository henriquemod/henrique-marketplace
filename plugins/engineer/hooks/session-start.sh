#!/bin/sh
# engineer — SessionStart: minimal pointer to the test-principles skill.

ROOT="${CLAUDE_PLUGIN_ROOT:-$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)}"
CONFIG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

have() { grep -q "\"$1@" "$CONFIG/plugins/installed_plugins.json" 2>/dev/null; }

WARN=''
# Only on a fresh session: a resume/clear/compact would repeat it to no purpose.
case "$(cat)" in
  *'"source"'*'"startup"'*)
    MISSING=''
    have ponytail ||
      MISSING="ponytail (laziest solution that works: YAGNI, stdlib first) — two separate prompts: /plugin marketplace add DietrichGebert/ponytail then /plugin install ponytail@ponytail"
    have caveman ||
      MISSING="${MISSING:+$MISSING · }caveman (ultra-compressed prose, ~65% fewer output tokens) — claude plugin marketplace add JuliusBrussee/caveman && claude plugin install caveman@caveman"
    [ -n "$MISSING" ] && WARN=",\"systemMessage\":\"engineer pairs with: $MISSING\""
    ;;
esac

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}%s}\n' \
"Tests: before writing, changing, or reviewing any test, apply skill test-principles — ${ROOT}/skills/test-principles/SKILL.md" \
"$WARN"
