# comment-guardrails — shared helpers, sourced by all hooks.
#
# State, keyed per project dir:
#   <state>.rule    marker: standard already injected this session

# Forward slashes survive JSON escaping; backslashes do not.
cg_path() {
  printf '%s' "$1" | sed 's|\\|/|g'
}

cg_state_file() {
  dir="${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}/comment-guardrails}"
  mkdir -p "$dir" 2>/dev/null
  key=$(printf '%s' "${CLAUDE_PROJECT_DIR:-$PWD}" | cksum | cut -d' ' -f1)
  printf '%s/%s' "$dir" "$key"
}

# Specs, READMEs, skill docs, env files, YAML notes — prose, not source code.
# Editing one does not need the comment standard.
cg_is_prose() {
  case "$1" in
    *.md|*.mdx|*.markdown|*.MD|*.MDX|*.Markdown) return 0 ;;
    *.txt|*.TXT|*.rst|*.adoc|*.ADOC) return 0 ;;
    *.yaml|*.yml|*.YAML|*.YML) return 0 ;;
    *.env|*.env.*|.env|.env.*) return 0 ;;
    *.json|*.JSON|*.lock) return 0 ;;
    *) return 1 ;;
  esac
}
