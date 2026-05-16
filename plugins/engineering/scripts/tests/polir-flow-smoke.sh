#!/usr/bin/env bash
# polir-flow-smoke.sh — End-to-end smoke test for the polir-hspec-flow task.
#
# Cobre:
#   1. dispatch-agent.sh sem .hspec/config.json → defaults para balanced.
#   2. dispatch-agent.sh com profile=power → log + model corretos.
#   3. hspec-state.sh transition emite hint canônico com /clear.
#   4. hspec-state.sh assert (estado errado) emite hint canônico com /clear.
#   5. Sweep de frontmatter: agents + SKILL.md têm model_tier ∈ {opus,sonnet,haiku}.
#
# Idempotente. Não muta o .hspec/state.json real — usa fixture isolado em tmpdir
# para cenários 3 e 4. Para 1 e 2, salva config.json em .bak e restaura via trap.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
PLUGIN_ROOT="$REPO_ROOT/plugins/engineering"
DISPATCH="$PLUGIN_ROOT/scripts/dispatch-agent.sh"
STATE_SH="$PLUGIN_ROOT/scripts/hspec-state.sh"
CONFIG="$REPO_ROOT/.hspec/config.json"
CONFIG_BAK="$CONFIG.smoke.bak"

TMPDIRS=""
FAILED=0

cleanup() {
  # Restaura config.json se foi mexido.
  if [[ -f "$CONFIG_BAK" ]]; then
    mv -f "$CONFIG_BAK" "$CONFIG"
  fi
  if [[ -n "$TMPDIRS" ]]; then
    for d in $TMPDIRS; do
      [[ -d "$d" ]] && rm -rf "$d"
    done
  fi
}
trap cleanup EXIT INT TERM

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1: $2" >&2; FAILED=1; }

mk_tmp() {
  local d
  d="$(mktemp -d)"
  TMPDIRS="$TMPDIRS $d"
  echo "$d"
}

# ---------- backup config (cenários 1 e 2 mexem nele) ----------
if [[ -f "$CONFIG" ]]; then
  cp "$CONFIG" "$CONFIG_BAK"
fi

# ============================================================
# Cenário 1: dispatch-agent.sh sem .hspec/config.json
# ============================================================
NAME="dispatch sem config → defaults para balanced"
rm -f "$CONFIG"
set +e
OUT_STDERR="$(bash "$DISPATCH" --agent plan-builder 2>&1 >/dev/null)"
RC=$?
set -e
if [[ $RC -ne 0 ]]; then
  fail "$NAME" "exit code $RC (esperado 0). stderr: $OUT_STDERR"
elif ! echo "$OUT_STDERR" | grep -q "profile=balanced"; then
  fail "$NAME" "stderr não contém 'profile=balanced': $OUT_STDERR"
else
  pass "$NAME"
fi
# Restaura para próximo cenário
if [[ -f "$CONFIG_BAK" ]]; then
  cp "$CONFIG_BAK" "$CONFIG"
fi

# ============================================================
# Cenário 2: profile=power emite log + model da tabela power
# ============================================================
NAME="dispatch com profile=power emite profile=power e model esperado"
echo '{"profile": "power"}' > "$CONFIG"
set +e
OUT_STDOUT="$(bash "$DISPATCH" --agent plan-builder 2>/tmp/polir-smoke-stderr.$$)"
RC=$?
OUT_STDERR="$(cat /tmp/polir-smoke-stderr.$$)"
rm -f /tmp/polir-smoke-stderr.$$
set -e
# plan-builder tem model_tier=opus → power:opus → claude-opus-4
if [[ $RC -ne 0 ]]; then
  fail "$NAME" "exit code $RC. stderr: $OUT_STDERR"
elif ! echo "$OUT_STDERR" | grep -q "profile=power"; then
  fail "$NAME" "stderr não contém 'profile=power': $OUT_STDERR"
elif ! echo "$OUT_STDOUT" | grep -q "^model=claude-opus-4$"; then
  fail "$NAME" "stdout não contém model=claude-opus-4: $OUT_STDOUT"
else
  pass "$NAME"
fi
# Restaura
if [[ -f "$CONFIG_BAK" ]]; then
  cp "$CONFIG_BAK" "$CONFIG"
fi

# ============================================================
# Cenário 3: transition emite frase canônica com /clear
# Usa fixture isolado (NÃO toca o state.json real).
# ============================================================
NAME="transition emite hint canônico com /clear"
TMP3="$(mk_tmp)"
cp -R "$SCRIPT_DIR/fixtures/state-initialized/." "$TMP3/"
set +e
ERR3="$(cd "$TMP3" && bash "$STATE_SH" transition --to grilling 2>&1 >/dev/null)"
RC=$?
set -e
EXPECTED3="Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-grill."
if [[ $RC -ne 0 ]]; then
  fail "$NAME" "exit $RC. stderr: $ERR3"
elif ! echo "$ERR3" | grep -qF "$EXPECTED3"; then
  fail "$NAME" "stderr não contém frase canônica.\n  esperado: $EXPECTED3\n  obtido:   $ERR3"
else
  pass "$NAME"
fi

# ============================================================
# Cenário 4: assert (estado errado) emite frase canônica com /clear
# ============================================================
NAME="assert em estado errado emite hint canônico com /clear"
TMP4="$(mk_tmp)"
cp -R "$SCRIPT_DIR/fixtures/state-initialized/." "$TMP4/"
set +e
ERR4="$(cd "$TMP4" && bash "$STATE_SH" assert --expect planned 2>&1 >/dev/null)"
RC=$?
set -e
EXPECTED4="Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-grill."
if [[ $RC -ne 10 ]]; then
  fail "$NAME" "exit $RC (esperado 10). stderr: $ERR4"
elif ! echo "$ERR4" | grep -qF "$EXPECTED4"; then
  fail "$NAME" "stderr não contém frase canônica.\n  esperado: $EXPECTED4\n  obtido:   $ERR4"
else
  pass "$NAME"
fi

# ============================================================
# Cenário 5: Sweep de frontmatter — agents + SKILL.md com model_tier válido
# ============================================================
NAME="sweep model_tier em agents + SKILL.md"
SWEEP_OK=1
SWEEP_ERR=""

# Coleta arquivos: agents/*.md (topo) + skills/*/SKILL.md
FILES_LIST="$(
  find "$PLUGIN_ROOT/agents" -maxdepth 1 -type f -name '*.md'
  find "$PLUGIN_ROOT/skills" -type f -name 'SKILL.md'
)"

FILE_COUNT=0
if [[ -z "$FILES_LIST" ]]; then
  SWEEP_OK=0
  SWEEP_ERR="nenhum arquivo de agent/skill encontrado"
fi

while IFS= read -r f; do
  [[ -z "$f" ]] && continue
  FILE_COUNT=$((FILE_COUNT + 1))
  tier="$(awk '
    /^---[[:space:]]*$/ { fm++; next }
    fm == 1 && /^[[:space:]]*model_tier:[[:space:]]*/ {
      sub(/^[[:space:]]*model_tier:[[:space:]]*/, "")
      gsub(/[[:space:]]+$/, "")
      gsub(/^["'\'']|["'\'']$/, "")
      print
      exit
    }
  ' "$f")"
  case "$tier" in
    opus|sonnet|haiku) ;;
    "")
      SWEEP_OK=0
      SWEEP_ERR="${SWEEP_ERR}\n  $f: model_tier ausente"
      ;;
    *)
      SWEEP_OK=0
      SWEEP_ERR="${SWEEP_ERR}\n  $f: model_tier inválido '$tier'"
      ;;
  esac
done <<EOF
$FILES_LIST
EOF

if [[ $SWEEP_OK -eq 1 ]]; then
  pass "$NAME ($FILE_COUNT arquivos)"
else
  fail "$NAME" "$(printf '%b' "$SWEEP_ERR")"
fi

# ============================================================
echo
if [[ $FAILED -eq 0 ]]; then
  echo "All smoke scenarios passed."
  exit 0
else
  echo "Smoke test FAILED." >&2
  exit 1
fi
