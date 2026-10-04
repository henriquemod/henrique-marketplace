#!/bin/sh
# engineer — SessionStart: pointers to the test-principles skill and the OpenViking books.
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

# The book list itself comes from OpenViking's own startup listing, so new books need no change here.
have openviking-memory &&
  CTX="${CTX}\n\nBooks: the OpenViking skills under viking://user/default/skills/ are book knowledge bases (refactoring, software design, architecture, UI and design systems, delivery, teams). When a task involves a refactor, a design or architecture decision, a UI or design-system choice, scoping work, or the user being stuck, read the matching SKILL.md first and suggest one or two concrete concepts from it, naming the book. Do not wait to be asked. Skip it for mechanical changes."

if [ -n "$CLAUDE_PROJECT_DIR" ]; then
  # Only on a fresh session: a resume/clear/compact would repeat it to no purpose.
  case "$IN" in
    *'"source"'*'"startup"'*)
      MISSING=''
      have ponytail ||
        MISSING="ponytail (laziest solution that works: YAGNI, stdlib first) — two separate prompts: /plugin marketplace add DietrichGebert/ponytail then /plugin install ponytail@ponytail"
      [ -n "$MISSING" ] && WARN=",\"systemMessage\":\"engineer pairs with: $MISSING\""
      ;;
  esac
else
  CTX="${CTX}\n\nOutput style (Plain) — applies to every reply in this session:\n\n$(json_body "${ROOT}/output-styles/plain.md")"
fi

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}%s}\n' "$CTX" "$WARN"
