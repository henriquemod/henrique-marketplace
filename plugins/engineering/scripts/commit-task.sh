#!/usr/bin/env bash
# commit-task.sh — wrapper around `git commit` for hspec workflows.
#
# Two coexisting modes:
#
# MODE 1 — Structured hspec (primary, Conventional Commits + Spec-* trailers):
#   commit-task.sh --stage=<stage> [--type=<type>] --subject=<text> \
#                  --body-file=<path> [--plan-task=T-XX]
#
# MODE 2 — Legacy (preserved during migration; deprecated):
#   commit-task.sh -m "<msg>" | -F <file> [--no-task]
#
# Forbidden flags (anywhere): --amend, --no-verify, --no-gpg-sign, -c.
#
# Exit codes:
#   2  = usage / forbidden flag / missing required flag in structured mode
#   3  = jq missing
#   4  = no .hspec/
#   5  = state.json missing/invalid
#   6  = no active task
#   7  = not inside a git work tree
#   9  = legacy message already prefixed with a different slug
#   20 = invalid --type
#   21 = invalid --subject (length/period)
#   22 = missing required body
#   23 = unknown --stage

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"
# shellcheck source=lib/hspec_commit.sh
source "$SCRIPT_DIR/lib/hspec_commit.sh"

usage() {
  cat >&2 <<'EOF'
Uso:
  commit-task.sh --stage=<stage> [--type=<type>] --subject=<texto> \
                 --body-file=<arquivo> [--plan-task=T-XX]

  commit-task.sh -m "<mensagem>" | -F <arquivo> [--no-task]   (legacy)

Stages válidos: new-task, grill, create-plan, implement-plan, audit, archive, update-ticket.
Flags proibidas: --amend, --no-verify, --no-gpg-sign, -c.
EOF
}

# ---------- forbidden-flag sweep over all args ----------
for arg in "$@"; do
  case "$arg" in
    --amend|--no-verify|--no-gpg-sign|-c)
      echo "Erro: Flag não permitida: $arg" >&2
      exit 2
      ;;
  esac
done

if [[ $# -eq 0 ]]; then
  usage
  exit 2
fi

# ---------- argument parsing ----------
MODE=""               # "structured" | "legacy-m" | "legacy-F"
STAGE=""
TYPE=""
SUBJECT=""
BODY_FILE=""
PLAN_TASK=""
MESSAGE=""
MSG_FILE=""
NO_TASK=0
TYPE_EXPLICIT=0

set_mode() {
  local m="$1"
  if [[ -n "$MODE" && "$MODE" != "$m" ]]; then
    echo "Erro: não é possível misturar modo estruturado (--stage) com modo legado (-m/-F)" >&2
    exit 2
  fi
  MODE="$m"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --stage=*)      set_mode "structured"; STAGE="${1#*=}"; shift ;;
    --stage)        set_mode "structured"; [[ $# -ge 2 ]] || { echo "Erro: --stage requer valor" >&2; exit 2; }; STAGE="$2"; shift 2 ;;
    --type=*)       TYPE="${1#*=}"; TYPE_EXPLICIT=1; shift ;;
    --type)         [[ $# -ge 2 ]] || { echo "Erro: --type requer valor" >&2; exit 2; }; TYPE="$2"; TYPE_EXPLICIT=1; shift 2 ;;
    --subject=*)    set_mode "structured"; SUBJECT="${1#*=}"; shift ;;
    --subject)      set_mode "structured"; [[ $# -ge 2 ]] || { echo "Erro: --subject requer valor" >&2; exit 2; }; SUBJECT="$2"; shift 2 ;;
    --body-file=*)  BODY_FILE="${1#*=}"; shift ;;
    --body-file)    [[ $# -ge 2 ]] || { echo "Erro: --body-file requer valor" >&2; exit 2; }; BODY_FILE="$2"; shift 2 ;;
    --plan-task=*)  PLAN_TASK="${1#*=}"; shift ;;
    --plan-task)    [[ $# -ge 2 ]] || { echo "Erro: --plan-task requer valor" >&2; exit 2; }; PLAN_TASK="$2"; shift 2 ;;
    --no-task)      NO_TASK=1; shift ;;
    -m)
      set_mode "legacy-m"
      [[ $# -ge 2 ]] || { echo "Erro: -m requer um argumento" >&2; exit 2; }
      MESSAGE="$2"; shift 2 ;;
    -F)
      set_mode "legacy-F"
      [[ $# -ge 2 ]] || { echo "Erro: -F requer um argumento" >&2; exit 2; }
      MSG_FILE="$2"; shift 2 ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "Erro: argumento desconhecido: $1" >&2
      usage
      exit 2
      ;;
  esac
done

if [[ -z "$MODE" ]]; then
  usage
  exit 2
fi

# ---------- git work tree check (common) ----------
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Erro: não está dentro de um repositório git" >&2
  exit 7
fi

# ---------- helper: resolve active slug ----------
resolve_active_slug() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "Erro: jq é necessário" >&2
    exit 3
  fi
  local hspec_root state_file slug
  hspec_root="$(find_hspec_root)" || { echo "Erro: nenhum diretório .hspec/ encontrado a partir de $(pwd)" >&2; exit 4; }
  state_file="$hspec_root/.hspec/state.json"
  if [[ ! -f "$state_file" ]]; then
    echo "Erro: $state_file não encontrado" >&2
    exit 5
  fi
  slug="$(jq -r '.active_task // empty' "$state_file" 2>/dev/null || true)"
  if [[ -z "$slug" || "$slug" == "null" ]]; then
    echo "Erro: nenhuma tarefa ativa em $state_file" >&2
    exit 6
  fi
  echo "$slug"
}

# ====================================================================
# MODE 1 — STRUCTURED
# ====================================================================
if [[ "$MODE" == "structured" ]]; then
  # Validate stage enum
  case "$STAGE" in
    new-task|grill|create-plan|implement-plan|audit|archive|update-ticket) ;;
    "")
      echo "Erro: --stage é obrigatório no modo estruturado" >&2
      hspec_pedagogical_error 23 "stage ausente; informe --stage=<new-task|grill|create-plan|implement-plan|audit|archive|update-ticket>"
      exit 23
      ;;
    *)
      echo "Erro: stage desconhecido: $STAGE" >&2
      hspec_pedagogical_error 23 "stages válidos: new-task, grill, create-plan, implement-plan, audit, archive, update-ticket"
      exit 23
      ;;
  esac

  if [[ -z "$SUBJECT" ]]; then
    echo "Erro: --subject é obrigatório no modo estruturado" >&2
    exit 2
  fi

  SLUG="$(resolve_active_slug)"

  # Derive/validate type
  if [[ $TYPE_EXPLICIT -eq 0 || -z "$TYPE" ]]; then
    TYPE="$(hspec_stage_default_type "$STAGE")"
    if [[ -z "$TYPE" ]]; then
      # implement-plan requires explicit --type
      echo "Erro: stage '$STAGE' exige --type explícito (feat|fix|refactor|test|perf|chore|docs|build|ci|style|revert)" >&2
      hspec_pedagogical_error 2 "para implement-plan o agent escolhe o type por task; re-invoque commit-task.sh com --type=<...>"
      exit 2
    fi
  fi

  VALID_TYPES="$(hspec_valid_types)"
  type_ok=0
  for t in $VALID_TYPES; do
    if [[ "$t" == "$TYPE" ]]; then type_ok=1; break; fi
  done
  if [[ $type_ok -eq 0 ]]; then
    echo "Erro: --type inválido: '$TYPE'. Válidos: $VALID_TYPES" >&2
    hspec_pedagogical_error 20 "type inválido; escolha um dos: $VALID_TYPES"
    exit 20
  fi

  # Build + validate subject (final form: type(slug): subject)
  FINAL_SUBJECT="$(hspec_build_subject "$TYPE" "$SLUG" "$SUBJECT")"
  set +e
  hspec_validate_subject "$FINAL_SUBJECT"
  vcode=$?
  set -e
  case "$vcode" in
    0) ;;
    10)
      echo "Aviso: subject com $(printf '%s' "$FINAL_SUBJECT" | wc -c | tr -d ' ') chars (>100, <=200). Considere encurtar." >&2
      ;;
    11)
      echo "Erro: subject vazio ou acima de 200 caracteres" >&2
      hspec_pedagogical_error 11 "subject final: $FINAL_SUBJECT"
      exit 21
      ;;
    12)
      echo "Erro: subject termina com ponto final" >&2
      hspec_pedagogical_error 12 "remova o ponto final de: $FINAL_SUBJECT"
      exit 21
      ;;
    *)
      echo "Erro: validação de subject falhou (código $vcode)" >&2
      exit 21
      ;;
  esac

  # Body handling
  BODY_CONTENT=""
  if [[ -n "$BODY_FILE" ]]; then
    if [[ ! -f "$BODY_FILE" ]]; then
      echo "Erro: --body-file não encontrado: $BODY_FILE" >&2
      exit 22
    fi
    BODY_CONTENT="$(cat "$BODY_FILE")"
  fi

  if hspec_stage_requires_body "$STAGE"; then
    if [[ -z "$BODY_FILE" || -z "$BODY_CONTENT" ]]; then
      echo "Erro: stage '$STAGE' exige --body-file com conteúdo não vazio" >&2
      step="$STAGE"
      [[ "$STAGE" == "implement-plan" && -n "$PLAN_TASK" ]] && step="$PLAN_TASK"
      hspec_pedagogical_error 22 "crie .hspec/tasks/${SLUG}/.commit-bodies/${step}.md e re-invoque com --body-file=.hspec/tasks/${SLUG}/.commit-bodies/${step}.md"
      exit 22
    fi
  fi

  # Compose message — trailers are Spec-Task / Spec-Stage / Spec-Plan-Task,
  # emitted by hspec_build_trailers (see lib/hspec_commit.sh).
  TRAILERS="$(hspec_build_trailers "$SLUG" "$STAGE" "$PLAN_TASK")"
  TMP_MSG="$(mktemp)"
  trap 'rm -f "$TMP_MSG"' EXIT

  if [[ -n "$BODY_CONTENT" ]]; then
    {
      printf '%s\n\n' "$FINAL_SUBJECT"
      printf '%s\n\n' "$BODY_CONTENT"
      printf '%s\n' "$TRAILERS"
    } > "$TMP_MSG"
  else
    {
      printf '%s\n\n' "$FINAL_SUBJECT"
      printf '%s\n' "$TRAILERS"
    } > "$TMP_MSG"
  fi

  git commit -F "$TMP_MSG"

  # Post-commit: detect leftover dirty tree
  LEFTOVER="$(git status --porcelain || true)"
  if [[ -n "$LEFTOVER" ]]; then
    {
      echo ""
      echo "===================================================================="
      echo "Aviso: working tree ainda contém arquivos pendentes após o commit"
      echo "--------------------------------------------------------------------"
      echo "Arquivos pendentes (git status --porcelain):"
      echo "$LEFTOVER" | sed 's/^/  /'
      echo ""
      echo "Re-staging necessário: rode 'git add <arquivos>' e re-invoque"
      echo "commit-task.sh --stage=${STAGE} ... para cobrir o restante."
      echo "NÃO use git commit direto — re-invoque commit-task.sh."
      echo "===================================================================="
    } >&2
  fi
  exit 0
fi

# ====================================================================
# MODE 2 — LEGACY (-m / -F [--no-task])
# ====================================================================
echo "DEPRECATED: legacy mode; use --stage=... whenever possible" >&2

# Read raw message
if [[ "$MODE" == "legacy-m" ]]; then
  RAW="$MESSAGE"
else
  if [[ ! -f "$MSG_FILE" ]]; then
    echo "Erro: arquivo de mensagem não encontrado: $MSG_FILE" >&2
    exit 2
  fi
  RAW="$(cat "$MSG_FILE")"
fi

if [[ $NO_TASK -eq 1 ]]; then
  # Raw passthrough; no slug resolution, state file not required.
  TMP_MSG="$(mktemp)"
  trap 'rm -f "$TMP_MSG"' EXIT
  printf '%s' "$RAW" > "$TMP_MSG"
  git commit -F "$TMP_MSG"
  exit 0
fi

SLUG="$(resolve_active_slug)"
PREFIX="[hspec/${SLUG}] "

FIRST_LINE="${RAW%%$'\n'*}"
REST=""
if [[ "$RAW" == *$'\n'* ]]; then
  REST="${RAW#*$'\n'}"
fi

if [[ "$FIRST_LINE" == "$PREFIX"* ]]; then
  FINAL_FIRST="$FIRST_LINE"
elif [[ "$FIRST_LINE" =~ ^\[hspec/([^]]+)\]\ (.*)$ ]]; then
  OTHER_SLUG="${BASH_REMATCH[1]}"
  if [[ "$OTHER_SLUG" != "$SLUG" ]]; then
    echo "Erro: mensagem já contém prefixo [hspec/${OTHER_SLUG}] mas a tarefa ativa é '${SLUG}'" >&2
    exit 9
  fi
  FINAL_FIRST="$FIRST_LINE"
else
  FINAL_FIRST="${PREFIX}${FIRST_LINE}"
fi

if [[ "$RAW" == *$'\n'* ]]; then
  FINAL_MSG="${FINAL_FIRST}"$'\n'"${REST}"
else
  FINAL_MSG="$FINAL_FIRST"
fi

TMP_MSG="$(mktemp)"
trap 'rm -f "$TMP_MSG"' EXIT
printf '%s' "$FINAL_MSG" > "$TMP_MSG"
git commit -F "$TMP_MSG"
