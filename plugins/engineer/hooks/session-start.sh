#!/bin/sh
# engineer — SessionStart: pointers to the test-principles skill and the OpenViking books.

ROOT="${CLAUDE_PLUGIN_ROOT:-$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)}"
CONFIG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
IN=$(cat)

have() { grep -q "\"$1@" "$CONFIG/plugins/installed_plugins.json" 2>/dev/null; }

CTX="Tests: apply skill test-principles before deciding whether a change needs tests and before writing, changing, debugging, or reviewing tests — ${ROOT}/skills/test-principles/SKILL.md"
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
fi

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}%s}\n' "$CTX" "$WARN"
