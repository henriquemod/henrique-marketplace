#!/bin/sh
# engineer — SessionStart: minimal pointer to the test-principles skill.
#
# Codex and OpenCode run this same hook. Neither has output styles, so off
# Claude Code the Plain style rides along as context. CLAUDE_PROJECT_DIR is set
# by Claude Code hooks only, which is how the host is told apart.

ROOT="${CLAUDE_PLUGIN_ROOT:-$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)}"
CONFIG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
IN=$(cat)

have() { grep -q "\"$1@" "$CONFIG/plugins/installed_plugins.json" 2>/dev/null; }

# Markdown body without its frontmatter, as one JSON-escaped line.
json_body() {
  awk '/^---$/ && c < 2 { c++; next } c == 2 { print }' "$1" |
    sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | awk '{ printf "%s\\n", $0 }'
}

CTX="Tests: before writing, changing, or reviewing any test, apply skill test-principles — ${ROOT}/skills/test-principles/SKILL.md"
WARN=''

if [ -n "$CLAUDE_PROJECT_DIR" ]; then
  # Only on a fresh session: a resume/clear/compact would repeat it to no purpose.
  case "$IN" in
    *'"source"'*'"startup"'*)
      MISSING=''
      have ponytail ||
        MISSING="ponytail (laziest solution that works: YAGNI, stdlib first) — two separate prompts: /plugin marketplace add DietrichGebert/ponytail then /plugin install ponytail@ponytail"
      have caveman ||
        MISSING="${MISSING:+$MISSING · }caveman (ultra-compressed prose, ~65% fewer output tokens) — claude plugin marketplace add JuliusBrussee/caveman && claude plugin install caveman@caveman"
      [ -n "$MISSING" ] && WARN=",\"systemMessage\":\"engineer pairs with: $MISSING\""
      ;;
  esac
else
  CTX="${CTX}\n\nOutput style (Plain) — applies to every reply in this session:\n\n$(json_body "${ROOT}/output-styles/plain.md")"
fi

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}%s}\n' "$CTX" "$WARN"
