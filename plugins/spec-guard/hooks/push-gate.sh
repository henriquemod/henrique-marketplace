#!/bin/sh
# spec-guard — PreToolUse(Bash): block a git push whose new commits carry
# spec-driven-development scratch files.
#
# This is a Claude Code hook, not a git hook: nothing is installed into the
# repository, so no other developer on the project is affected by it.

input=$(cat)

if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""')
else
  cmd=$input
fi

case "$cmd" in
  *SPEC_GUARD=off*) exit 0 ;;
  *"git push"*) ;;
  *) exit 0 ;;
esac

git rev-parse --git-dir >/dev/null 2>&1 || exit 0

# What the push would add: this branch's commits since it left the upstream, or
# since the default branch when the branch has never been pushed. origin/HEAD is
# only set by clone, so fall back to the usual default branch names.
for ref in '@{upstream}' refs/remotes/origin/HEAD origin/main origin/master; do
  base=$(git rev-parse --verify -q "$ref" 2>/dev/null) && break
done
[ -n "$base" ] || exit 0
merge_base=$(git merge-base "$base" HEAD 2>/dev/null) || exit 0

PATTERNS=${SPEC_GUARD_PATTERNS:-'^(\.specs?|\.kiro|\.specify|\.agent-os|agent-os|\.taskmaster|\.bmad-core|\.claude/(specs|plans)|openspec|specs|plans|docs/(plans|specs))/'}

hits=$(git diff --name-only "$merge_base" HEAD 2>/dev/null | grep -E "$PATTERNS")
[ -n "$hits" ] || exit 0

dirs=$(printf '%s\n' "$hits" | grep -Eo "$PATTERNS" | sort -u | tr '\n' ' ')

{
  echo "SPEC GUARD — this push carries spec-driven scratch files:"
  echo
  printf '%s\n' "$hits" | head -20
  echo
  echo "They are committed so the work survives a bad turn, but they must not reach the PR."
  echo "Untrack them, keeping the files on disk and in this branch's history:"
  echo
  echo "  git rm -r --cached $dirs"
  echo "  git commit -m 'chore: untrack spec files'"
  echo
  echo "That leaves a net-zero diff against the base, so the PR shows none of them. Then push again."
  echo "If these files genuinely belong in the PR, re-run the push as: SPEC_GUARD=off git push ..."
} >&2

exit 2
