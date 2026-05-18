#!/usr/bin/env bash
# Harness para `hspec research verdict` — cobre os critérios de verificação de T-04.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HSPEC="$(cd "$SCRIPT_DIR/../.." && pwd)/bin/hspec"
FIXTURES="$SCRIPT_DIR/fixtures"

ok() { echo "OK: $1"; }
fail() { echo "FALHA: $1" >&2; exit 1; }

# 1. executável
test -x "$HSPEC" || fail "hspec SDK não é executável"
ok "hspec SDK é executável"

# 2. fixtures válidos: exit 0
for f in verdict-pass.json verdict-revise-with-issues.json verdict-block.json; do
  "$HSPEC" research verdict "$FIXTURES/$f" >/dev/null 2>&1 || fail "$f deveria ser válido"
  ok "$f válido"
done

# 3. missing-summary → exit 14, stderr menciona "summary"
set +e
ERR=$("$HSPEC" research verdict "$FIXTURES/verdict-missing-summary.json" 2>&1 >/dev/null)
RC=$?
set -e
[ "$RC" -eq 14 ] || fail "missing-summary deveria sair 14 (saiu $RC)"
echo "$ERR" | grep -qiE "summary" || fail "stderr de missing-summary não menciona 'summary'"
ok "missing-summary: exit 14 e cita 'summary'"

# 4. bad-enum → exit 14, stderr menciona PASS, REVISE, BLOCK
set +e
ERR=$("$HSPEC" research verdict "$FIXTURES/verdict-bad-enum.json" 2>&1 >/dev/null)
RC=$?
set -e
[ "$RC" -eq 14 ] || fail "bad-enum deveria sair 14 (saiu $RC)"
echo "$ERR" | grep -q "PASS" || fail "stderr não menciona PASS"
echo "$ERR" | grep -q "REVISE" || fail "stderr não menciona REVISE"
echo "$ERR" | grep -q "BLOCK" || fail "stderr não menciona BLOCK"
ok "bad-enum: exit 14 e cita PASS/REVISE/BLOCK"

# 5. issue-bad-severity → exit 14, stderr menciona major/minor
set +e
ERR=$("$HSPEC" research verdict "$FIXTURES/verdict-issue-bad-severity.json" 2>&1 >/dev/null)
RC=$?
set -e
[ "$RC" -eq 14 ] || fail "issue-bad-severity deveria sair 14 (saiu $RC)"
echo "$ERR" | grep -q "blocker" || fail "stderr não menciona 'blocker'"
echo "$ERR" | grep -q "major" || fail "stderr não menciona 'major'"
echo "$ERR" | grep -q "minor" || fail "stderr não menciona 'minor'"
ok "issue-bad-severity: exit 14 e cita blocker/major/minor"

# 6. not-json → exit 14, mensagem pt-BR sobre JSON inválido
set +e
ERR=$("$HSPEC" research verdict "$FIXTURES/verdict-not-json.txt" 2>&1 >/dev/null)
RC=$?
set -e
[ "$RC" -eq 14 ] || fail "not-json deveria sair 14 (saiu $RC)"
echo "$ERR" | grep -qiE "JSON inválido|json invalido" || fail "stderr não cita 'JSON inválido'"
ok "not-json: exit 14 e mensagem pt-BR sobre JSON inválido"

# 7. stdin mode
cat "$FIXTURES/verdict-pass.json" | "$HSPEC" research verdict - >/dev/null 2>&1 || fail "modo stdin deveria validar"
ok "modo stdin (-) valida fixture pass"

# 8. uso incorreto → exit 2
set +e
"$HSPEC" research verdict >/dev/null 2>&1
RC=$?
set -e
[ "$RC" -eq 2 ] || fail "sem argumentos deveria sair 2 (saiu $RC)"
ok "sem argumentos: exit 2"

echo "Todos os checks passaram."
