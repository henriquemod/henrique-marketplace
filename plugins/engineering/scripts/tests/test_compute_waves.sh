#!/usr/bin/env bash
# Harness para `hspec plan waves` — roda os critérios de verificação de waves.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FIXTURES="$SCRIPT_DIR/fixtures"
HSPEC="$PLUGIN_ROOT/bin/hspec"

ok() { echo "OK: $1"; }

# 1. SDK executável
test -x "$HSPEC"
ok "hspec SDK é executável"

# 2. linear: 3 ondas, primeira == [T-01]
cat "$FIXTURES/waves-linear.json" | "$HSPEC" plan waves \
  | jq -e '.total_waves == 3 and (.waves[0] == ["T-01"])' > /dev/null
ok "linear produz 3 ondas, primeira [T-01]"

# 3. parallel: segunda onda tem >=2
cat "$FIXTURES/waves-parallel.json" | "$HSPEC" plan waves \
  | jq -e '.waves[1] | length >= 2' > /dev/null
ok "parallel: segunda onda com >=2 tasks"

# 4. cycle: exit != 0 e stderr contém 'ciclo' e os ids
set +e
ERR=$(cat "$FIXTURES/waves-cycle.json" | "$HSPEC" plan waves 2>&1 >/dev/null)
RC=$?
set -e
if [ "$RC" -eq 0 ]; then
  echo "FALHA: ciclo deveria falhar" >&2; exit 1
fi
echo "$ERR" | grep -qi "ciclo" || { echo "FALHA: stderr não menciona 'ciclo'" >&2; exit 1; }
echo "$ERR" | grep -q "T-01" || { echo "FALHA: stderr não cita T-01" >&2; exit 1; }
echo "$ERR" | grep -q "T-02" || { echo "FALHA: stderr não cita T-02" >&2; exit 1; }
ok "ciclo: falha com mensagem citando 'ciclo' e ids envolvidos"

# 5. bad-ref: stderr menciona referência inválida ou depends_on
set +e
ERR=$(cat "$FIXTURES/waves-bad-ref.json" | "$HSPEC" plan waves 2>&1 >/dev/null)
RC=$?
set -e
if [ "$RC" -eq 0 ]; then
  echo "FALHA: bad-ref deveria falhar" >&2; exit 1
fi
echo "$ERR" | grep -qiE "referência inválida|depends_on" \
  || { echo "FALHA: stderr não menciona ref inválida/depends_on" >&2; exit 1; }
ok "bad-ref: falha com mensagem adequada"

# 6. --from-plan com plan-valid-multi-task.md
"$HSPEC" plan waves --from-plan "$FIXTURES/plan-valid-multi-task.md" \
  | jq -e '.total_waves >= 1' > /dev/null
ok "--from-plan: roda hspec plan extract e produz total_waves >= 1"

# 7. --format text smoke
OUT=$(cat "$FIXTURES/waves-parallel.json" | "$HSPEC" plan waves --format text)
echo "$OUT" | grep -q "^Wave 1: T-01$" || { echo "FALHA: text wave 1" >&2; exit 1; }
echo "$OUT" | grep -q "^Wave 2: T-02, T-03$" || { echo "FALHA: text wave 2" >&2; exit 1; }
ok "--format text imprime ondas no formato esperado"

echo "Todos os checks passaram."
