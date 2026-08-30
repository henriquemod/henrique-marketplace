#!/bin/sh
# Self-check: only files edited this session count, prose never counts, and
# comments that predate the edit do not read as new.
# Run: sh hooks/cg-count-check.sh
set -e
HOOKS=$(cd "$(dirname "$0")" && pwd)
. "$HOOKS/cg-lib.sh"

# State is keyed off the project dir; the temp repo must be that dir, so the
# helpers and this script agree on which state file they mean.
unset CLAUDE_PROJECT_DIR
ROOT=$(mktemp -d)
cd "$ROOT"
STATE=$(cg_state_file)
trap 'rm -rf "$ROOT" "$STATE.files" "$STATE.base" "$STATE.rule" "$STATE.blocked"' EXIT
git init -q
git config user.email "check@example.com"
git config user.name "check"
printf '%s\n' 'const x = 1;' > app.ts
printf '%s\n' '// pre-existing why' 'const y = 2;' > old.ts
printf '%s\n' '# Spec title' '* bullet' > plan.md
printf '%s\n' '# comment' 'key: 1' > cfg.yaml
git add -A && git commit -qm base
git rev-parse HEAD > "$STATE.base"
rm -f "$STATE.files"

printf '%s\n' '// sneaky' >> app.ts
printf '%s\n' '// from another session' > stray.ts
[ "$(cg_count)" -eq 0 ] || { echo "FAIL: counted files this session never edited"; exit 1; }

cg_touch "$ROOT/plan.md"
cg_touch "$ROOT/cfg.yaml"
[ ! -s "$STATE.files" ] || { echo "FAIL: prose/config recorded"; exit 1; }

cg_touch "$ROOT/old.ts"
[ "$(cg_count)" -eq "$(cg_baseline)" ] || { echo "FAIL: pre-existing comment read as new"; exit 1; }

printf '%s\n' '// why: gateway 502s under load' >> old.ts
[ "$(cg_count)" -gt "$(cg_baseline)" ] || { echo "FAIL: new comment not counted"; exit 1; }

cg_rebase
[ "$(cg_count)" -eq "$(cg_baseline)" ] || { echo "FAIL: rebase did not clear the delta"; exit 1; }

# Codex edits arrive as apply_patch, with the files named inside the patch text.
printf '%s' '{"tool_name":"apply_patch","tool_input":{"command":"*** Begin Patch\n*** Add File: new.ts\n+const z = 3;\n*** Update File: plan.md\n@@\n+more\n*** End Patch"}}' \
  | sh "$HOOKS/pre-edit.sh" >/dev/null
grep -q ' new.ts$' "$STATE.files" || { echo "FAIL: apply_patch file not recorded"; exit 1; }
! grep -q 'plan.md' "$STATE.files" || { echo "FAIL: apply_patch prose file recorded"; exit 1; }

echo "ok: count=$(cg_count) baseline=$(cg_baseline)"
