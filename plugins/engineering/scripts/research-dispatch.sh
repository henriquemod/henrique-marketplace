#!/usr/bin/env bash
# research-dispatch.sh — ponto de entrada unico para delegar pesquisa web a um
# backend de CLI (gemini, codex ou claude) a partir de comandos hspec (grill,
# create-plan, audit). Esta task (T-01) implementa apenas o esqueleto: parse de
# argumentos, validacao do nome do backend, validacao estrutural do JSON de
# briefing e helper slugify_query. A invocacao real do backend (T-03), a
# validacao do output_schema (T-04) e a persistencia do artefato (T-05) chegam
# em waves posteriores.

set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

# die "mensagem" <codigo>
# Emite mensagem em pt-BR no stderr e encerra com o codigo informado.
die() {
  local msg="${1:-erro desconhecido}"
  local code="${2:-1}"
  echo "Erro: $msg" >&2
  exit "$code"
}

usage() {
  cat >&2 <<'EOF'
Uso:
  research-dispatch.sh <backend> <caminho-para-briefing.json>

Backends suportados: gemini, codex, claude.
O briefing precisa ser um JSON valido contendo as chaves:
  question (string nao vazia), sub_questions (array), context (string),
  success_criteria (array de strings), output_schema (string).
EOF
}

# slugify_query <texto>
# Converte um texto livre em slug: lowercase, sem pontuacao, espacos colapsados
# em "-", trim de "-" nas pontas, truncado em 60 caracteres. Reutilizado por
# T-05 para nomear artefatos persistidos.
slugify_query() {
  local input="${1:-}"
  local slug
  slug="$(printf '%s' "$input" \
    | tr '[:upper:]' '[:lower:]' \
    | LC_ALL=C sed -E 's/[^a-z0-9[:space:]-]+//g' \
    | LC_ALL=C sed -E 's/[[:space:]]+/-/g' \
    | LC_ALL=C sed -E 's/-+/-/g' \
    | LC_ALL=C sed -E 's/^-+//; s/-+$//')"
  printf '%s' "${slug:0:60}"
}

# ---------- argument parsing ----------
if [[ $# -ne 2 ]]; then
  usage
  exit 2
fi

BACKEND="$1"
BRIEFING_PATH="$2"

# ---------- backend validation ----------
case "$BACKEND" in
  gemini|codex|claude) ;;
  *)
    echo "Erro: backend desconhecido: $BACKEND. Esperado: gemini, codex ou claude." >&2
    exit 2
    ;;
esac

# ---------- dependency check ----------
if ! command -v jq >/dev/null 2>&1; then
  die "jq e obrigatorio para validar o briefing" 3
fi

# ---------- briefing existence ----------
if [[ ! -f "$BRIEFING_PATH" ]]; then
  echo "Erro: briefing invalido: $BRIEFING_PATH nao e JSON valido (arquivo nao encontrado)" >&2
  exit 3
fi

# ---------- briefing JSON parse ----------
if ! jq -e . "$BRIEFING_PATH" >/dev/null 2>&1; then
  echo "Erro: briefing invalido: $BRIEFING_PATH nao e JSON valido" >&2
  exit 3
fi

# ---------- briefing schema validation ----------
# question: string nao vazia
question_type="$(jq -r 'if has("question") then (.question | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$question_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'question' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$question_type" != "string" ]]; then
  echo "Erro: briefing invalido: chave 'question' deve ser string (tipo atual: $question_type) em $BRIEFING_PATH" >&2
  exit 3
fi
question_value="$(jq -r '.question' "$BRIEFING_PATH")"
if [[ -z "$question_value" ]]; then
  echo "Erro: briefing invalido: chave 'question' nao pode ser vazia em $BRIEFING_PATH" >&2
  exit 3
fi

# sub_questions: array (pode ser vazio)
sub_questions_type="$(jq -r 'if has("sub_questions") then (.sub_questions | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$sub_questions_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'sub_questions' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$sub_questions_type" != "array" ]]; then
  echo "Erro: briefing invalido: chave 'sub_questions' deve ser array (tipo atual: $sub_questions_type) em $BRIEFING_PATH" >&2
  exit 3
fi

# context: string
context_type="$(jq -r 'if has("context") then (.context | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$context_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'context' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$context_type" != "string" ]]; then
  echo "Erro: briefing invalido: chave 'context' deve ser string (tipo atual: $context_type) em $BRIEFING_PATH" >&2
  exit 3
fi

# success_criteria: array de strings
success_type="$(jq -r 'if has("success_criteria") then (.success_criteria | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$success_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'success_criteria' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$success_type" != "array" ]]; then
  echo "Erro: briefing invalido: chave 'success_criteria' deve ser array (tipo atual: $success_type) em $BRIEFING_PATH" >&2
  exit 3
fi
non_string_count="$(jq -r '[.success_criteria[] | select(type != "string")] | length' "$BRIEFING_PATH")"
if [[ "$non_string_count" != "0" ]]; then
  echo "Erro: briefing invalido: chave 'success_criteria' deve conter apenas strings em $BRIEFING_PATH" >&2
  exit 3
fi

# output_schema: string
output_schema_type="$(jq -r 'if has("output_schema") then (.output_schema | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$output_schema_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'output_schema' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$output_schema_type" != "string" ]]; then
  echo "Erro: briefing invalido: chave 'output_schema' deve ser string (tipo atual: $output_schema_type) em $BRIEFING_PATH" >&2
  exit 3
fi

# ---------- resolve active task (reuse helper from lib/hspec_common.sh) ----------
# Resolve TASK_SLUG via find_hspec_root + .hspec/state.json. Mantemos o mesmo
# contrato dos demais scripts (commit-task.sh, hspec-state.sh). O slug sera
# usado por T-05 para roteirizar o caminho do artefato persistido.
HSPEC_ROOT="$(find_hspec_root)" || die "diretorio .hspec/ nao encontrado a partir de $(pwd)" 4
ROOT_STATE="$HSPEC_ROOT/.hspec/state.json"
if [[ ! -f "$ROOT_STATE" ]]; then
  die "$ROOT_STATE nao encontrado" 5
fi
TASK_SLUG="$(jq -r '.active_task // empty' "$ROOT_STATE" 2>/dev/null || true)"
if [[ -z "$TASK_SLUG" || "$TASK_SLUG" == "null" ]]; then
  die "nenhuma task ativa em $ROOT_STATE" 6
fi
TASK_DIR="$HSPEC_ROOT/.hspec/tasks/$TASK_SLUG"
if [[ ! -d "$TASK_DIR" ]]; then
  die "diretorio da task ativa nao encontrado: $TASK_DIR" 5
fi

# Exporta variaveis para que tasks subsequentes (T-03/T-05) possam reaproveitar
# este script via `source`, caso a estrategia evolua. Por enquanto, apenas log.
export TASK_SLUG TASK_DIR

# ---------- stub success line (substituido por T-05) ----------
printf 'ok backend=%s briefing=%s\n' "$BACKEND" "$BRIEFING_PATH"
