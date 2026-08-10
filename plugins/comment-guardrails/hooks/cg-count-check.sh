#!/bin/sh
# Self-check: prose/config must not inflate cg_count; source comments must.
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
printf '%s\n' '# heading' > notes.txt
printf '%s\n' '# comment' 'key: 1' > cfg.yaml
printf '%s\n' '# comment' 'key: 1' > cfg.yml
printf '%s\n' '# secret' > .env
git add -A && git commit -qm base
git rev-parse HEAD > "$(cg_state_file).base"

printf '%s\n' '# Phase 2' '## Task 3.2' '* more' >> plan.md
printf '%s\n' '# New spec' > notes.md
printf '%s\n' '# more notes' >> notes.txt
printf '%s\n' '# more' >> cfg.yaml
printf '%s\n' '# more' >> cfg.yml
printf '%s\n' '# more' >> .env
printf '%s\n' 'SECRET=1' > .env.local
prose_only=$(cg_count)
[ "$prose_only" -eq 0 ] || { echo "FAIL: prose/config counted as comments ($prose_only)"; exit 1; }

printf '%s\n' '// why: gateway 502s under load' >> app.ts
with_src=$(cg_count)
[ "$with_src" -gt 0 ] || { echo "FAIL: source comment not counted"; exit 1; }

echo "ok: prose_only=$prose_only source=$with_src"
