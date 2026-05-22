#!/usr/bin/env bash
# harness-dispatch-impl.sh — entrypoint para delegar execucao de um briefing a
# llm_harness.run. Modelado em
# research-dispatch-impl.sh: pt-BR, stderr para tudo informativo, stdout APENAS
# com o caminho absoluto final retornado pelo harness Python.

set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
export PYTHONPATH="$PLUGIN_ROOT/shared/lib${PYTHONPATH:+:$PYTHONPATH}"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

die() {
  local msg="${1:-erro desconhecido}"
  local code="${2:-1}"
  printf 'Erro: %s\n' "$msg" >&2
  exit "$code"
}

usage() {
  cat >&2 <<'EOF'
Uso:
  harness-dispatch-impl.sh <provider> <caminho-para-briefing.json>

Executa o briefing via llm_harness.run e imprime
no stdout o caminho absoluto do artefato persistido.
EOF
}

# ---------- argument parsing ----------
if [[ $# -ne 2 ]]; then
  usage
  exit 2
fi

PROVIDER="$1"
BRIEFING_PATH="$2"

# ---------- dependency check ----------
if ! command -v jq >/dev/null 2>&1; then
  die "jq e obrigatorio para validar o briefing" 3
fi

# ---------- briefing existence + JSON parse ----------
if [[ ! -f "$BRIEFING_PATH" ]]; then
  die "briefing invalido: $BRIEFING_PATH nao encontrado" 3
fi
if ! jq -e . "$BRIEFING_PATH" >/dev/null 2>&1; then
  die "briefing invalido: $BRIEFING_PATH nao e JSON valido" 3
fi

# ---------- provider consistency check ----------
BRIEFING_PROVIDER="$(jq -r '.provider // empty' "$BRIEFING_PATH")"
if [[ -z "$BRIEFING_PROVIDER" ]]; then
  die "briefing invalido: chave 'provider' ausente em $BRIEFING_PATH" 3
fi
if [[ "$BRIEFING_PROVIDER" != "$PROVIDER" ]]; then
  die "provider divergente: argumento '$PROVIDER' nao coincide com briefing.provider '$BRIEFING_PROVIDER'" 3
fi

# ---------- python + openai availability ----------
if ! command -v python >/dev/null 2>&1; then
  die "python nao encontrado no PATH" 4
fi
if ! python -c "import openai" >/dev/null 2>&1; then
  die "pacote python 'openai' nao instalado" 4
fi

# ---------- resolve active task (reuse helper from lib/hspec_common.sh) ----------
HSPEC_ROOT="$(find_hspec_root)" || die "diretorio .hspec/ nao encontrado a partir de $(pwd)" 5
ROOT_STATE="$HSPEC_ROOT/.hspec/state.json"
if [[ ! -f "$ROOT_STATE" ]]; then
  die "$ROOT_STATE nao encontrado" 5
fi
TASK_SLUG="$(jq -r '.active_task // empty' "$ROOT_STATE" 2>/dev/null || true)"
if [[ -z "$TASK_SLUG" || "$TASK_SLUG" == "null" ]]; then
  die "nenhuma task ativa em $ROOT_STATE" 5
fi
TASK_DIR="$HSPEC_ROOT/.hspec/tasks/$TASK_SLUG"
if [[ ! -d "$TASK_DIR" ]]; then
  die "diretorio da task ativa nao encontrado: $TASK_DIR" 5
fi
export TASK_SLUG TASK_DIR

# ---------- invoke harness ----------
# Stdout do python e o caminho absoluto final; stderr passa direto.
HARNESS_OUT_TMP="$(mktemp -t harness-dispatch-out.XXXXXX)"
if ! python -c "from llm_harness import run; import sys; print(run(sys.argv[1]))" "$BRIEFING_PATH" >"$HARNESS_OUT_TMP"; then
  rm -f "$HARNESS_OUT_TMP"
  die "falha ao executar llm_harness.run para provider=$PROVIDER" 5
fi

FINAL_ABS_PATH="$(tail -n 1 "$HARNESS_OUT_TMP")"
rm -f "$HARNESS_OUT_TMP"

if [[ -z "$FINAL_ABS_PATH" ]]; then
  die "llm_harness.run retornou caminho vazio" 5
fi

printf '%s\n' "$FINAL_ABS_PATH"
