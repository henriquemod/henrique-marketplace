#!/bin/sh
# Self-check: markdown/spec prose must not inflate cg_count; source comments must.
# Run: sh hooks/cg-count-check.sh
set -e
. "$(dirname "$0")/cg-lib.sh"

ROOT=$(mktemp -d)
trap 'rm -rf "$ROOT"' EXIT
cd "$ROOT"
git init -q
git config user.email "check@example.com"
git config user.name "check"
printf '%s\n' 'const x = 1;' > app.ts
printf '%s\n' '# Spec title' '* bullet' '<!-- note -->' '---' > plan.md
git add -A && git commit -qm base
git rev-parse HEAD > "$(cg_state_file).base"

printf '%s\n' '# Phase 2' '## Task 3.2' '* more' >> plan.md
printf '%s\n' '# New spec' > notes.md
md_only=$(cg_count)
[ "$md_only" -eq 0 ] || { echo "FAIL: prose counted as comments ($md_only)"; exit 1; }

printf '%s\n' '// why: gateway 502s under load' >> app.ts
with_src=$(cg_count)
[ "$with_src" -gt 0 ] || { echo "FAIL: source comment not counted"; exit 1; }

echo "ok: md_only=$md_only source=$with_src"
