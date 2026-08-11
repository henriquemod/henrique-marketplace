# comment-guardrails — shared helpers, sourced by all hooks.
#
# The gate only ever looks at files Claude edited through Write/Edit this
# session. Anything else in the tree — test artifacts, a dirty checkout, a
# parallel session, a branch switch — is invisible to it by construction.
#
# State layout, keyed per project dir:
#   <state>.base    commit the session started from
#   <state>.files   one "<baseline-count> <path>" line per edited file
#   <state>.rule    marker: standard already injected this session
#   <state>.blocked total comment count at the moment the gate blocked

CG_MARKER="^[[:space:]]*(//|/\\*|\\*|--|<!--|\"\"\"|'''|#)"
CG_EXCLUDE="^[[:space:]]*#(!|\\[|include|define|pragma|ifdef|ifndef|endif|if |else|region)"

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
# Their #, * and <!-- markers match CG_MARKER and would trip the gate on every
# spec or config edit.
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

# The commit the session started from. Counting against a fixed base rather
# than HEAD is what keeps a mid-session commit from resetting the tally and
# hiding every comment added after it.
cg_base() {
  # `|| true`: a missing base file must fall back to HEAD, not abort a caller
  # running under set -e.
  b=$(cat "$(cg_state_file).base" 2>/dev/null || true)
  if [ -n "$b" ] && git cat-file -e "$b^{commit}" 2>/dev/null; then
    printf '%s' "$b"
  else
    printf 'HEAD'
  fi
}

# Comment lines in one file that are not in the session base commit. grep -c
# exits 1 on zero matches; `|| true` keeps the count and a zero status so
# callers under set -e do not abort on a clean file.
cg_file_count() {
  f=$1
  cg_is_prose "$f" && { echo 0; return; }
  if git ls-files --error-unmatch -- "$f" >/dev/null 2>&1; then
    git diff "$(cg_base)" -U0 -- "$f" 2>/dev/null \
      | grep '^+' | grep -v '^+++' | cut -c2- \
      | grep -E "$CG_MARKER" | grep -cvE "$CG_EXCLUDE" || true
  elif [ -f "$f" ]; then
    grep -IhE "$CG_MARKER" "$f" 2>/dev/null | grep -cvE "$CG_EXCLUDE" || true
  else
    echo 0
  fi
}

# Record a file as edited, with the comment count it had *before* the edit —
# hence the PreToolUse timing. Without that per-file baseline, the first edit
# of a file that already carried comments would read as a fresh addition.
cg_touch() {
  f=$1
  [ -n "$f" ] || return 0
  cg_is_prose "$f" && return 0
  git rev-parse --git-dir >/dev/null 2>&1 || return 0
  s="$(cg_state_file).files"
  [ -f "$s" ] && cut -d' ' -f2- "$s" | grep -Fxq "$f" && return 0
  printf '%s %s\n' "$(cg_file_count "$f")" "$f" >> "$s"
}

cg_files() {
  s="$(cg_state_file).files"
  [ -f "$s" ] || return 0
  cut -d' ' -f2- "$s"
}

# Comment lines across the edited files, now vs the session base commit.
cg_count() {
  s="$(cg_state_file).files"
  [ -f "$s" ] || { echo 0; return; }
  git rev-parse --git-dir >/dev/null 2>&1 || { echo 0; return; }
  cg_files | while IFS= read -r f; do cg_file_count "$f"; done \
    | awk '{s+=$1} END {print s+0}'
}

# What those same files carried before this session touched them.
cg_baseline() {
  s="$(cg_state_file).files"
  [ -f "$s" ] || { echo 0; return; }
  cut -d' ' -f1 "$s" | awk '{s+=$1} END {print s+0}'
}

# Accept the current counts as the new baseline, so comments already judged in
# an earlier turn cannot block a later one.
cg_rebase() {
  s="$(cg_state_file).files"
  [ -f "$s" ] || return 0
  : > "$s.tmp"
  cg_files | while IFS= read -r f; do
    printf '%s %s\n' "$(cg_file_count "$f")" "$f" >> "$s.tmp"
  done
  mv "$s.tmp" "$s" 2>/dev/null
}
