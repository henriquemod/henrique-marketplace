#!/usr/bin/env bash
# test_skill_body_lint.sh — static lint of hspec-create-plan/SKILL.md anchors.
set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
SKILL="$REPO_ROOT/plugins/engineering/skills/hspec-create-plan/SKILL.md"

pass() { printf '  ok - %s\n' "$1"; }
fail() { printf '  not ok - %s\n' "$1" >&2; exit 1; }

[[ -f "$SKILL" ]] || fail "SKILL.md nao encontrado em $SKILL"

# "exactly once" interpreted as canonical section-header definition (## Step …).
# Cross-references in prose (description, body text) are not section headers.
count_step16=$(grep -c -E '^## Step 1\.6( |$)' "$SKILL" || true)
[[ "$count_step16" -eq 1 ]] || fail "section header '## Step 1.6' deveria aparecer 1x, encontrado $count_step16"
pass "section header '## Step 1.6' aparece 1x"

count_step2b=$(grep -c -E '^## Step 2-B( |$)' "$SKILL" || true)
[[ "$count_step2b" -eq 1 ]] || fail "section header '## Step 2-B' deveria aparecer 1x, encontrado $count_step2b"
pass "section header '## Step 2-B' aparece 1x"

grep -q -F 'For iteration N in 1..3' "$SKILL" \
  || fail "ancora antiga 'For iteration N in 1..3' ausente"
pass "ancora 'For iteration N in 1..3' presente"

# Front-matter description: engine-selector keyword check.
desc_line=$(awk '/^description:/{print; exit}' "$SKILL")
[[ -n "$desc_line" ]] || fail "linha 'description:' nao encontrada no frontmatter"
if echo "$desc_line" | grep -E -iq 'engine|deepseek|harness'; then
  pass "description menciona engine/deepseek/harness"
else
  fail "description nao menciona engine|deepseek|harness: $desc_line"
fi

echo "# all good"
exit 0
