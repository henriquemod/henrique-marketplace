# comment-guardrails — shared helpers, sourced by both hooks.
#
# cg_count is a gate signal, not a linter: a false positive costs one extra
# review pass, a false negative costs a missed one. It is tuned to be cheap.

CG_MARKER="^[[:space:]]*(//|/\\*|\\*|--|<!--|\"\"\"|'''|#)"
CG_EXCLUDE="^[[:space:]]*#(!|\\[|include|define|pragma|ifdef|ifndef|endif|if |else|region)"

# Prose / config commentary is not a code-comment debt signal. Markdown headings
# (#), lists (*), HTML comments (<!--), YAML # notes, and plain-text notes all
# match CG_MARKER and would trip the gate on every spec or config edit.
CG_DIFF_PATHSPECS=". :(exclude)*.md :(exclude)*.mdx :(exclude)*.markdown :(exclude)*.txt :(exclude)*.yaml :(exclude)*.yml :(exclude)*.rst :(exclude)*.adoc :(exclude)*.env :(exclude)*.env.*"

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

# Specs, READMEs, skill docs, env files, YAML notes — prose, not source comments.
cg_is_prose() {
  case "$1" in
    *.md|*.mdx|*.markdown|*.MD|*.MDX|*.Markdown) return 0 ;;
    *.txt|*.TXT|*.rst|*.adoc|*.ADOC) return 0 ;;
    *.yaml|*.yml|*.YAML|*.YML) return 0 ;;
    *.env|*.env.*|.env|.env.*) return 0 ;;
    *) return 1 ;;
  esac
}

# The commit the session started from. Counting against a fixed base rather
# than HEAD is what keeps a mid-session commit from resetting the tally and
# hiding every comment added after it.
cg_base() {
  b=$(cat "$(cg_state_file).base" 2>/dev/null)
  if [ -n "$b" ] && git cat-file -e "$b^{commit}" 2>/dev/null; then
    printf '%s' "$b"
  else
    printf 'HEAD'
  fi
}

# Comment lines present now but not at the session's base commit: tracked
# modifications, work already committed this session, and whole new files.
# The untracked scan is capped at 200 files so an unusual working tree cannot
# stall the hook. Prose/config paths are skipped — see cg_is_prose.
cg_count() {
  git rev-parse --git-dir >/dev/null 2>&1 || { echo 0; return; }

  # grep -c exits 1 on zero matches; keep the count and a zero status so
  # callers under set -e (and this function itself) do not abort on a clean tree.
  # shellcheck disable=SC2086 -- pathspecs must word-split
  tracked=$(git diff "$(cg_base)" -U0 -- $CG_DIFF_PATHSPECS 2>/dev/null \
    | grep '^+' | grep -v '^+++' | cut -c2- \
    | grep -E "$CG_MARKER" | grep -cvE "$CG_EXCLUDE" || true)

  untracked=$(git ls-files -o --exclude-standard 2>/dev/null | head -200 \
    | while IFS= read -r f; do
        cg_is_prose "$f" && continue
        [ -f "$f" ] || continue
        grep -IhE "$CG_MARKER" "$f" 2>/dev/null | grep -cvE "$CG_EXCLUDE" || true
      done | awk '{s+=$1} END {print s+0}')

  echo $(( ${tracked:-0} + ${untracked:-0} ))
}
