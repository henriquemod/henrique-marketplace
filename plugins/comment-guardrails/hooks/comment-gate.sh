#!/bin/sh
# comment-guardrails — Stop: force a comment review, but only when this turn
# actually added comment lines. Silent otherwise.
#
# Two independent loop guards, because a Stop hook that blocks forever burns a
# whole session: the stop_hook_active flag Claude Code sets on a forced
# continuation, and a marker file that makes any block self-clearing on the
# next Stop even if that flag is ever absent.

. "$(dirname "$0")/cg-lib.sh"

STATE=$(cg_state_file)
input=$(cat)

case "$input" in
  *'"stop_hook_active":true'*|*'"stop_hook_active": true'*)
    rm -f "$STATE.blocked" 2>/dev/null
    exit 0
    ;;
esac

if [ -f "$STATE.blocked" ]; then
  rm -f "$STATE.blocked" 2>/dev/null
  cg_count > "$STATE.count" 2>/dev/null
  exit 0
fi

cur=$(cg_count)
prev=$(cat "$STATE.count" 2>/dev/null)
echo "$cur" > "$STATE.count" 2>/dev/null

[ -n "$prev" ] || exit 0
[ "$cur" -gt "$prev" ] 2>/dev/null || exit 0

: > "$STATE.blocked" 2>/dev/null

STD=$(cg_path "${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}")/standards/comment-standard.md
BASE=$(cg_base)

printf '{"decision":"block","reason":"%s"}\n' \
"COMMENT GUARDRAILS — this turn added comment lines. Review them before finishing.\n\nRun git diff -U0 ${BASE}, and check any new files you created. For every comment line you added or changed this turn, give exactly one verdict: keep, rewrite, or delete.\n\nDELETE it if a reader of the adjacent code could have written it themselves. DELETE it if it narrates your change rather than describing the code — that belongs in the commit message. DELETE or convert to a Jira ID any reference that will not resolve once this branch merges: spec task IDs, phase or step numbers, plan filenames, 'as requested', 'per the spec'. REWRITE it if it carries a real fact but at the code's own level or in the code's own words. KEEP it only if it states why, a non-obvious contract, a deliberate-looking-wrong choice, a bug-fix constraint, an external reference, block-level intent, or a ticketed TODO.\n\nNever remove lint or type pragmas, license headers, generated-file markers, framework annotations a parser reads, or ponytail: markers — those are code, not prose.\n\nFull standard: ${STD}\n\nApply the edits, then report one line per comment removed or rewritten. If every comment already earns its line, say so in one line and finish."
