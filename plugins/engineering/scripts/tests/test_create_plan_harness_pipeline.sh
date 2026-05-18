#!/usr/bin/env bash
# test_create_plan_harness_pipeline.sh — smoke tests for Phase-02 T-01/T-02
# (briefing library + harness pipeline shim). Pure Bash, offline.
set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
LIB="$REPO_ROOT/plugins/engineering/scripts/lib/create-plan-harness-briefings.sh"
SHIM="$REPO_ROOT/plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh"
PLAN_FORMAT="$REPO_ROOT/plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md"

pass() { printf '  ok - %s\n' "$1"; }
fail() { printf '  not ok - %s\n' "$1" >&2; exit 1; }

# -------- 1) bash -n on lib + shim --------
echo "# 1) syntax check (bash -n)"
bash -n "$LIB"  || fail "bash -n falhou em $LIB"
pass "bash -n $LIB"
bash -n "$SHIM" || fail "bash -n falhou em $SHIM"
pass "bash -n $SHIM"

# -------- 2) shim with no args -> non-zero --------
echo "# 2) shim sem args"
set +e
bash "$SHIM" >/dev/null 2>&1
rc=$?
set -e
[[ $rc -ne 0 ]] || fail "shim sem args deveria sair != 0 (rc=$rc)"
pass "shim sem args saiu $rc (!=0)"

# -------- prepare tmp fixture --------
TMPDIR_FIX="$(mktemp -d -t cpp-fix.XXXXXX)"
cleanup() { rm -rf "$TMPDIR_FIX"; }
trap cleanup EXIT

mkdir -p "$TMPDIR_FIX/.hspec/tasks/test-slug"
mkdir -p "$TMPDIR_FIX/plugins/engineering/skills/hspec-create-plan"
cp "$PLAN_FORMAT" "$TMPDIR_FIX/plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md"

cat >"$TMPDIR_FIX/.hspec/state.json" <<'JSON'
{ "active_task": "test-slug" }
JSON
cat >"$TMPDIR_FIX/.hspec/tasks/test-slug/TASK.md" <<'MD'
# Test slug
goal: smoke
MD
cat >"$TMPDIR_FIX/.hspec/tasks/test-slug/FINDINGS.md" <<'MD'
# Findings
- nothing
MD
cat >"$TMPDIR_FIX/.hspec/tasks/test-slug/decisions.json" <<'JSON'
{"decisions": []}
JSON

(
  cd "$TMPDIR_FIX"
  git init -q
  git add -A
  git -c user.email=t@t -c user.name=t commit -q -m init
)

# -------- 3) missing DEEPSEEK_API_KEY -> exit 4 --------
echo "# 3) DEEPSEEK_API_KEY ausente"
set +e
stderr_out="$(cd "$TMPDIR_FIX" && env -u DEEPSEEK_API_KEY bash "$SHIM" /tmp/p.md /tmp/r 2>&1 >/dev/null)"
rc=$?
set -e
[[ $rc -eq 4 ]] || fail "esperado exit 4, obtido $rc; stderr: $stderr_out"
echo "$stderr_out" | grep -q "DEEPSEEK_API_KEY" || fail "stderr nao mencionou DEEPSEEK_API_KEY: $stderr_out"
pass "exit 4 + stderr menciona DEEPSEEK_API_KEY"

# -------- 4) build_harness_plan_briefing happy path --------
echo "# 4) build_harness_plan_briefing happy path"
brief_out="$(
  cd "$TMPDIR_FIX"
  # shellcheck disable=SC1090
  source "$LIB"
  build_harness_plan_briefing test-slug "" 1 /tmp/plan.md "" ""
)"
echo "$brief_out" | jq -e '
  .provider == "deepseek"
  and .model == "deepseek-v4-pro"
  and .reasoning_effort == "max"
  and (.messages | length) >= 2
' >/dev/null || fail "briefing JSON nao casa: $brief_out"
pass "briefing harness: provider/model/reasoning_effort/messages OK"

# -------- 5) build_codex_review_briefing --------
echo "# 5) build_codex_review_briefing"
echo "# dummy plan" >/tmp/plan.md
# VERDICT-FORMAT.md is also required by the codex builder — copy into fixture.
mkdir -p "$TMPDIR_FIX/plugins/engineering/skills/shared"
cp "$REPO_ROOT/plugins/engineering/skills/shared/VERDICT-FORMAT.md" \
   "$TMPDIR_FIX/plugins/engineering/skills/shared/VERDICT-FORMAT.md"

codex_out="$(
  cd "$TMPDIR_FIX"
  # shellcheck disable=SC1090
  source "$LIB"
  build_codex_review_briefing /tmp/plan.md test-slug 1
)"
echo "$codex_out" | jq -e '
  (.question | type) == "string"
  and (.success_criteria | type) == "array"
  and (.output_schema | type) == "string"
' >/dev/null || fail "codex review briefing JSON nao casa: $codex_out"
pass "codex review briefing: question/success_criteria/output_schema OK"

echo "# all good"
exit 0
