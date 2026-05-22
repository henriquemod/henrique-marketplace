#!/usr/bin/env bash
# Test harness for `hspec research dispatch`.
#
# Hermetic strategy:
#   - O dispatcher resolve a task ativa via find_hspec_root (lib/hspec_common.sh),
#     que sobe a partir de $PWD procurando .hspec/. Por isso cada scenario faz
#     `cd` para um diretorio tmp que contem .hspec/state.json + tasks/<slug>/,
#     mantendo o teste totalmente isolado da task real deste repo.
#   - O PATH e scrubado para `<stub_dir>:/usr/bin:/bin` em cada scenario; os
#     binarios reais `gemini`/`codex` nao sao invocados.

set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HSPEC_BIN="$(cd "$SCRIPT_DIR/../.." && pwd)/bin/hspec"

fail() { echo "FAIL: $*" >&2; exit 1; }
assert() {
  # assert <descricao> <comando...>
  local desc="$1"; shift
  if "$@"; then
    echo "ok: $desc"
  else
    fail "$desc (cmd: $*)"
  fi
}

[[ -f "$HSPEC_BIN" ]] || fail "hspec SDK nao encontrado em $HSPEC_BIN"
[[ -x "$HSPEC_BIN" ]] || fail "hspec SDK nao e executavel"

# make_hspec_layout <root> <slug>
# Cria um esqueleto .hspec/ valido em <root> com a task <slug> como ativa.
make_hspec_layout() {
  local root="$1" slug="$2"
  mkdir -p "$root/.hspec/tasks/$slug"
  printf '{"active_task":"%s"}\n' "$slug" >"$root/.hspec/state.json"
}

# write_valid_briefing <path>
write_valid_briefing() {
  cat >"$1" <<'EOF'
{
  "question": "What is the test question?",
  "sub_questions": ["sq1"],
  "context": "ctx",
  "success_criteria": ["sc1"],
  "output_schema": "{summary,findings,confidence,gaps}"
}
EOF
}

# write_verdict_briefing <path>
write_verdict_briefing() {
  cat >"$1" <<'EOF'
{
  "question": "Review this plan.",
  "sub_questions": ["Does it match PLAN-FORMAT?"],
  "context": "ctx",
  "success_criteria": ["Return a valid verdict JSON"],
  "output_schema": "VERDICT-FORMAT",
  "output_kind": "verdict"
}
EOF
}

# make_stub_gemini <stub_dir> <body_script>
# Escreve um stub `gemini` que ignora flags e executa <body_script> com bash.
make_stub_gemini() {
  local stub_dir="$1"; shift
  local body="$1"
  mkdir -p "$stub_dir"
  cat >"$stub_dir/gemini" <<EOF
#!/usr/bin/env bash
$body
EOF
  chmod +x "$stub_dir/gemini"
}

# ============================================================================
# SCENARIO a — Invalid briefing JSON triggers exit 3 + stderr mentions briefing
# ============================================================================
(
  TMP_A="$(mktemp -d)"
  trap 'rm -rf "$TMP_A"' EXIT
  make_hspec_layout "$TMP_A" "task-a"
  BRIEF="$TMP_A/briefing.json"
  printf '%s\n' '{not valid json' >"$BRIEF"
  STUB="$TMP_A/stub"
  mkdir -p "$STUB"
  export PATH="$STUB:/usr/bin:/bin"

  set +e
  ERR_FILE="$TMP_A/err.log"
  ( cd "$TMP_A" && "$HSPEC_BIN" research dispatch gemini "$BRIEF" ) 2>"$ERR_FILE" >/dev/null
  RC=$?
  set -e
  [[ "$RC" == "3" ]] || fail "scenario a: esperado exit 3, obtido $RC"
  grep -qi 'briefing' "$ERR_FILE" || fail "scenario a: stderr nao mencionou 'briefing'"
  echo "ok: SCENARIO a — invalid briefing JSON exit 3"
)

# ============================================================================
# SCENARIO b — Backend not installed (gemini missing on PATH) → exit 4
# ============================================================================
(
  TMP_B="$(mktemp -d)"
  trap 'rm -rf "$TMP_B"' EXIT
  make_hspec_layout "$TMP_B" "task-b"
  BRIEF="$TMP_B/briefing.json"
  write_valid_briefing "$BRIEF"
  STUB="$TMP_B/stub"
  mkdir -p "$STUB"
  # NO gemini stub; PATH lacks gemini entirely.
  export PATH="$STUB:/usr/bin:/bin"

  set +e
  ERR_FILE="$TMP_B/err.log"
  ( cd "$TMP_B" && "$HSPEC_BIN" research dispatch gemini "$BRIEF" ) 2>"$ERR_FILE" >/dev/null
  RC=$?
  set -e
  [[ "$RC" == "4" ]] || fail "scenario b: esperado exit 4, obtido $RC (stderr=$(cat "$ERR_FILE"))"
  grep -q 'nao instalado' "$ERR_FILE" || fail "scenario b: stderr nao mencionou 'nao instalado'"
  echo "ok: SCENARIO b — backend nao instalado exit 4"
)

# ============================================================================
# SCENARIO c — Happy path: stub gemini emite JSON valido conforme schema
# ============================================================================
(
  TMP_C="$(mktemp -d)"
  trap 'rm -rf "$TMP_C"' EXIT
  make_hspec_layout "$TMP_C" "task-c"
  BRIEF="$TMP_C/briefing.json"
  write_valid_briefing "$BRIEF"
  STUB="$TMP_C/stub"
  make_stub_gemini "$STUB" 'cat <<JSON
{"summary":"ok","findings":[{"claim":"c1","source":"s1"}],"confidence":"high","gaps":["g1"]}
JSON'
  export PATH="$STUB:/usr/bin:/bin"

  set +e
  OUT_FILE="$TMP_C/out.log"
  ERR_FILE="$TMP_C/err.log"
  ( cd "$TMP_C" && "$HSPEC_BIN" research dispatch gemini "$BRIEF" ) >"$OUT_FILE" 2>"$ERR_FILE"
  RC=$?
  set -e
  [[ "$RC" == "0" ]] || fail "scenario c: esperado exit 0, obtido $RC (stderr=$(cat "$ERR_FILE"))"
  LAST="$(tail -n 1 "$OUT_FILE")"
  [[ -f "$LAST" ]] || fail "scenario c: ultima linha do stdout nao e arquivo existente: $LAST"
  [[ "$LAST" == *.json ]] || fail "scenario c: extensao esperada .json, obtido $LAST"
  [[ "$LAST" == *"/research/"* ]] || fail "scenario c: path nao contem /research/: $LAST"
  jq -e '.summary and .findings and .confidence and .gaps' "$LAST" >/dev/null \
    || fail "scenario c: arquivo nao tem chaves obrigatorias"
  echo "ok: SCENARIO c — happy path persists .json"
)

# ============================================================================
# SCENARIO d — Primeira chamada falha schema; segunda passa → retry, .json
# ============================================================================
(
  TMP_D="$(mktemp -d)"
  trap 'rm -rf "$TMP_D"' EXIT
  make_hspec_layout "$TMP_D" "task-d"
  BRIEF="$TMP_D/briefing.json"
  write_valid_briefing "$BRIEF"
  STUB="$TMP_D/stub"
  COUNTER="$TMP_D/counter"
  printf '0' >"$COUNTER"
  make_stub_gemini "$STUB" "
COUNTER_FILE='$COUNTER'
n=\$(cat \"\$COUNTER_FILE\")
n=\$((n+1))
printf '%s' \"\$n\" >\"\$COUNTER_FILE\"
if [[ \"\$n\" -eq 1 ]]; then
  printf '%s\n' '{\"summary\":\"x\"}'
else
  printf '%s\n' '{\"summary\":\"ok\",\"findings\":[{\"claim\":\"c\",\"source\":\"s\"}],\"confidence\":\"medium\",\"gaps\":[]}'
fi
"
  export PATH="$STUB:/usr/bin:/bin"

  set +e
  OUT_FILE="$TMP_D/out.log"
  ERR_FILE="$TMP_D/err.log"
  ( cd "$TMP_D" && "$HSPEC_BIN" research dispatch gemini "$BRIEF" ) >"$OUT_FILE" 2>"$ERR_FILE"
  RC=$?
  set -e
  [[ "$RC" == "0" ]] || fail "scenario d: esperado exit 0, obtido $RC (stderr=$(cat "$ERR_FILE"))"
  CNT="$(cat "$COUNTER")"
  [[ "$CNT" == "2" ]] || fail "scenario d: esperado counter==2 (retry), obtido $CNT"
  LAST="$(tail -n 1 "$OUT_FILE")"
  [[ -f "$LAST" ]] || fail "scenario d: arquivo nao existe: $LAST"
  [[ "$LAST" == *.json ]] || fail "scenario d: extensao esperada .json, obtido $LAST"
  echo "ok: SCENARIO d — retry on schema miss → .json"
)

# ============================================================================
# SCENARIO e — Duas falhas seguidas: sem --strict cai pra .md; com --strict falha
# ============================================================================
(
  TMP_E="$(mktemp -d)"
  trap 'rm -rf "$TMP_E"' EXIT
  make_hspec_layout "$TMP_E" "task-e"
  BRIEF="$TMP_E/briefing.json"
  write_valid_briefing "$BRIEF"
  STUB="$TMP_E/stub"
  RAW='{"summary":"only"}'
  make_stub_gemini "$STUB" "printf '%s\n' '$RAW'"
  export PATH="$STUB:/usr/bin:/bin"

  # Sem --strict → fallback Markdown
  set +e
  OUT_FILE="$TMP_E/out.log"
  ERR_FILE="$TMP_E/err.log"
  ( cd "$TMP_E" && "$HSPEC_BIN" research dispatch gemini "$BRIEF" ) >"$OUT_FILE" 2>"$ERR_FILE"
  RC=$?
  set -e
  [[ "$RC" == "0" ]] || fail "scenario e (no-strict): esperado exit 0, obtido $RC (stderr=$(cat "$ERR_FILE"))"
  LAST="$(tail -n 1 "$OUT_FILE")"
  [[ -f "$LAST" ]] || fail "scenario e: arquivo nao existe: $LAST"
  [[ "$LAST" == *.md ]] || fail "scenario e (no-strict): esperado .md, obtido $LAST"
  grep -q 'only' "$LAST" || fail "scenario e (no-strict): conteudo bruto nao preservado em $LAST"

  # Com --strict → exit nao-zero
  set +e
  OUT2="$TMP_E/out2.log"
  ERR2="$TMP_E/err2.log"
  ( cd "$TMP_E" && "$HSPEC_BIN" research dispatch --strict gemini "$BRIEF" ) >"$OUT2" 2>"$ERR2"
  RC2=$?
  set -e
  [[ "$RC2" != "0" ]] || fail "scenario e (strict): esperado exit nao-zero, obtido 0"
  echo "ok: SCENARIO e — double miss → .md fallback; --strict aborta"
)

# ============================================================================
# SCENARIO f — claude-internal sentinel (sem stub necessario)
# ============================================================================
(
  TMP_F="$(mktemp -d)"
  trap 'rm -rf "$TMP_F"' EXIT
  make_hspec_layout "$TMP_F" "task-f"
  BRIEF="$TMP_F/briefing.json"
  write_valid_briefing "$BRIEF"
  STUB="$TMP_F/stub"
  mkdir -p "$STUB"
  export PATH="$STUB:/usr/bin:/bin"

  set +e
  OUT_FILE="$TMP_F/out.log"
  ERR_FILE="$TMP_F/err.log"
  ( cd "$TMP_F" && "$HSPEC_BIN" research dispatch claude "$BRIEF" ) >"$OUT_FILE" 2>"$ERR_FILE"
  RC=$?
  set -e
  [[ "$RC" == "0" ]] || fail "scenario f: esperado exit 0, obtido $RC (stderr=$(cat "$ERR_FILE"))"
  LAST="$(tail -n 1 "$OUT_FILE")"
  [[ -f "$LAST" ]] || fail "scenario f: arquivo nao existe: $LAST"
  [[ "$LAST" == *.json ]] || fail "scenario f: extensao esperada .json, obtido $LAST"
  jq -e '.delegated == "claude-internal"' "$LAST" >/dev/null \
    || fail "scenario f: sentinel .delegated != claude-internal"
  echo "ok: SCENARIO f — claude-internal sentinel"
)

# ============================================================================
# SCENARIO g — output_kind=verdict aceita VERDICT-FORMAT
# ============================================================================
(
  TMP_G="$(mktemp -d)"
  trap 'rm -rf "$TMP_G"' EXIT
  make_hspec_layout "$TMP_G" "task-g"
  BRIEF="$TMP_G/briefing.json"
  write_verdict_briefing "$BRIEF"
  STUB="$TMP_G/stub"
  make_stub_gemini "$STUB" 'cat <<JSON
{"verdict":"PASS","summary":"ok","issues":[]}
JSON'
  export PATH="$STUB:/usr/bin:/bin"

  set +e
  OUT_FILE="$TMP_G/out.log"
  ERR_FILE="$TMP_G/err.log"
  ( cd "$TMP_G" && "$HSPEC_BIN" research dispatch gemini "$BRIEF" ) >"$OUT_FILE" 2>"$ERR_FILE"
  RC=$?
  set -e
  [[ "$RC" == "0" ]] || fail "scenario g: esperado exit 0, obtido $RC (stderr=$(cat "$ERR_FILE"))"
  LAST="$(tail -n 1 "$OUT_FILE")"
  [[ -f "$LAST" ]] || fail "scenario g: arquivo nao existe: $LAST"
  [[ "$LAST" == *.json ]] || fail "scenario g: extensao esperada .json, obtido $LAST"
  jq -e '.verdict == "PASS" and (.issues | type == "array")' "$LAST" >/dev/null \
    || fail "scenario g: verdict JSON invalido"
  echo "ok: SCENARIO g — output_kind=verdict persists valid verdict JSON"
)

# ============================================================================
# SCENARIO h — output_kind=verdict invalido em --strict falha fechado
# ============================================================================
(
  TMP_H="$(mktemp -d)"
  trap 'rm -rf "$TMP_H"' EXIT
  make_hspec_layout "$TMP_H" "task-h"
  BRIEF="$TMP_H/briefing.json"
  write_verdict_briefing "$BRIEF"
  STUB="$TMP_H/stub"
  make_stub_gemini "$STUB" 'printf "%s\n" "{\"summary\":\"not a verdict\"}"'
  export PATH="$STUB:/usr/bin:/bin"

  set +e
  OUT_FILE="$TMP_H/out.log"
  ERR_FILE="$TMP_H/err.log"
  ( cd "$TMP_H" && "$HSPEC_BIN" research dispatch --strict gemini "$BRIEF" ) >"$OUT_FILE" 2>"$ERR_FILE"
  RC=$?
  set -e
  [[ "$RC" != "0" ]] || fail "scenario h: esperado exit nao-zero"
  [[ ! -s "$OUT_FILE" ]] || fail "scenario h: strict invalido nao deveria emitir path em stdout"
  grep -q 'modo --strict' "$ERR_FILE" || fail "scenario h: stderr nao mencionou modo --strict"
  echo "ok: SCENARIO h — invalid verdict with --strict aborts"
)

echo "[OK] all scenarios passed"
exit 0
