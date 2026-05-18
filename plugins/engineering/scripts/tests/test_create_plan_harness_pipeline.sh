#!/usr/bin/env bash
# test_create_plan_harness_pipeline.sh — smoke tests for Phase-02 T-01/T-02
# (briefing library + harness pipeline shim). Pure Bash, offline.
set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
LIB="$REPO_ROOT/plugins/engineering/scripts/lib/create-plan-harness-briefings.sh"
SHIM="$REPO_ROOT/plugins/engineering/scripts/create-plan-harness-pipeline-impl.sh"
HSPEC_BIN="$REPO_ROOT/plugins/engineering/bin/hspec"
PLUGIN_ROOT="$REPO_ROOT/plugins/engineering"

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

# -------- 2b) public SDK subcommand exposes the shim --------
echo "# 2b) hspec plan harness-pipeline --help"
help_out="$(bash "$HSPEC_BIN" plan harness-pipeline --help)"
echo "$help_out" | grep -q "hspec plan harness-pipeline" || fail "help nao mencionou harness-pipeline: $help_out"
pass "hspec plan harness-pipeline --help OK"

# -------- prepare tmp fixture --------
TMPDIR_FIX="$(mktemp -d -t cpp-fix.XXXXXX)"
cleanup() { rm -rf "$TMPDIR_FIX"; }
trap cleanup EXIT

mkdir -p "$TMPDIR_FIX/.hspec/tasks/test-slug"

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

[[ ! -e "$TMPDIR_FIX/plugins" ]] || fail "fixture consumidor nao deve conter plugins/engineering"

# -------- 3) missing DEEPSEEK_API_KEY -> exit 4 --------
echo "# 3) DEEPSEEK_API_KEY ausente"
set +e
stderr_out="$(cd "$TMPDIR_FIX" && env -u DEEPSEEK_API_KEY bash "$HSPEC_BIN" plan harness-pipeline /tmp/p.md /tmp/r 2>&1 >/dev/null)"
rc=$?
set -e
[[ $rc -eq 4 ]] || fail "esperado exit 4, obtido $rc; stderr: $stderr_out"
echo "$stderr_out" | grep -q "DEEPSEEK_API_KEY" || fail "stderr nao mencionou DEEPSEEK_API_KEY: $stderr_out"
pass "hspec plan harness-pipeline exit 4 + stderr menciona DEEPSEEK_API_KEY"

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
  and (.messages[0].content | contains("<plan-format>"))
  and (.messages[0].content | contains("# Plan Format"))
  and (.messages[0].content | contains("primeiro byte"))
  and (.messages[0].content | contains("Nao envolva a resposta em fences"))
' >/dev/null || fail "briefing JSON nao casa: $brief_out"
pass "briefing harness: provider/model/reasoning_effort/messages OK"

# -------- 5) build_codex_review_briefing --------
echo "# 5) build_codex_review_briefing"
echo "# dummy plan" >/tmp/plan.md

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
  and (.output_schema | contains("\"verdict\""))
  and .output_kind == "verdict"
  and (.context | contains("# Plan Format"))
' >/dev/null || fail "codex review briefing JSON nao casa: $codex_out"
pass "codex review briefing: question/success_criteria/output_schema OK"

# -------- 6) installed-layout Python import smoke --------
echo "# 6) llm_harness import sem pacote plugins"
TMP_IMPORT="$(mktemp -d -t cpp-import.XXXXXX)"
import_out="$(
  cd "$TMP_IMPORT"
  PYTHONPATH="$PLUGIN_ROOT/shared/lib${PYTHONPATH:+:$PYTHONPATH}" \
    python -c 'from llm_harness import run; print(run.__name__)'
)"
rm -rf "$TMP_IMPORT"
[[ "$import_out" == "run" ]] || fail "import llm_harness falhou: $import_out"
pass "llm_harness import OK sem plugins/engineering no cwd"

echo "# all good"
exit 0
