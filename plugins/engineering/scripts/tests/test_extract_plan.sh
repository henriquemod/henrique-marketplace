#!/usr/bin/env bash
# Harness para `hspec plan extract` — roda os critérios de verificação do plano.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FIXTURES="$SCRIPT_DIR/fixtures"
HSPEC="$PLUGIN_ROOT/bin/hspec"

ok() { echo "OK: $1"; }

# 1. SDK executável
test -x "$HSPEC"
ok "hspec SDK é executável"

# 2. plan-valid-minimal: plan_id presente, 1 task, id T-01
"$HSPEC" plan extract "$FIXTURES/plan-valid-minimal.md" \
  | jq -e '.plan.plan_id and (.tasks | length == 1) and (.tasks[0].id == "T-01")' > /dev/null
ok "plan-valid-minimal parseia com 1 task T-01"

# 3. plan-valid-multi-task: 3 tasks, T-02.depends_on == ["T-01"]
"$HSPEC" plan extract "$FIXTURES/plan-valid-multi-task.md" \
  | jq -e '(.tasks | length == 3) and (.tasks[1].depends_on == ["T-01"])' > /dev/null
ok "plan-valid-multi-task parseia com 3 tasks e deps corretos"

# 3b. T-03 depende de [T-01, T-02]
"$HSPEC" plan extract "$FIXTURES/plan-valid-multi-task.md" \
  | jq -e '.tasks[2].depends_on == ["T-01","T-02"]' > /dev/null
ok "plan-valid-multi-task: T-03 depende de [T-01, T-02]"

# 4. plan-missing-field: exit != 0 e stderr menciona campo + id
set +e
ERR=$("$HSPEC" plan extract "$FIXTURES/plan-missing-field.md" 2>&1 >/dev/null)
RC=$?
set -e
if [ "$RC" -eq 0 ]; then
  echo "FALHA: plan-missing-field deveria falhar" >&2
  exit 1
fi
echo "$ERR" | grep -qi "files_to_touch" || { echo "FALHA: stderr não menciona campo faltante" >&2; exit 1; }
echo "$ERR" | grep -qi "T-01" || { echo "FALHA: stderr não menciona id da task" >&2; exit 1; }
ok "plan-missing-field falha com mensagem que cita campo e id"

# 5. plan-bad-yaml: stderr menciona "frontmatter"
set +e
ERR=$("$HSPEC" plan extract "$FIXTURES/plan-bad-yaml.md" 2>&1 >/dev/null)
RC=$?
set -e
if [ "$RC" -eq 0 ]; then
  echo "FALHA: plan-bad-yaml deveria falhar" >&2
  exit 1
fi
echo "$ERR" | grep -qi "frontmatter" || { echo "FALHA: stderr não menciona 'frontmatter'" >&2; exit 1; }
ok "plan-bad-yaml falha com mensagem citando 'frontmatter'"

# 6. --validate-only não emite JSON em stdout
OUT=$("$HSPEC" plan extract --validate-only "$FIXTURES/plan-valid-minimal.md")
if [ -n "$OUT" ]; then
  echo "FALHA: --validate-only não deveria emitir stdout" >&2
  exit 1
fi
ok "--validate-only não emite stdout"

echo "Todos os checks passaram."
