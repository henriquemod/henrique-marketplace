#!/usr/bin/env bash
# commit-task.sh — wraps `git commit` ensuring the commit message has the
# `[hspec/<slug>] ` prefix where <slug> is the active task in .hspec/state.json.
#
# Usage:
#   commit-task.sh -m "<message>"
#   commit-task.sh -F <file>
#
# Forbidden flags (anywhere): --amend, --no-verify, --no-gpg-sign, -c.
# Exit codes:
#   2  = usage / forbidden flag
#   4  = no .hspec/
#   5  = state.json missing/invalid
#   6  = no active task
#   9  = message already prefixed with a different slug
#   non-zero otherwise (e.g. not inside a git repo)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

MODE=""
MESSAGE=""
MSG_FILE=""

# Forbidden flag detection over ALL args before consumption.
for arg in "$@"; do
  case "$arg" in
    --amend|--no-verify|--no-gpg-sign|-c)
      echo "Erro: Flag não permitida: $arg" >&2
      exit 2
      ;;
  esac
done

while [[ $# -gt 0 ]]; do
  case "$1" in
    -m)
      [[ $# -ge 2 ]] || { echo "Erro: -m requer um argumento" >&2; exit 2; }
      MODE="m"
      MESSAGE="$2"
      shift 2
      ;;
    -F)
      [[ $# -ge 2 ]] || { echo "Erro: -F requer um argumento" >&2; exit 2; }
      MODE="F"
      MSG_FILE="$2"
      shift 2
      ;;
    *)
      echo "Erro: argumento desconhecido: $1" >&2
      exit 2
      ;;
  esac
done

if [[ -z "$MODE" ]]; then
  echo "Erro: uso: commit-task.sh -m \"<msg>\" | -F <arquivo>" >&2
  exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "Erro: jq é necessário" >&2
  exit 3
fi

HSPEC_ROOT="$(find_hspec_root)" || { echo "Erro: nenhum diretório .hspec/ encontrado a partir de $(pwd)" >&2; exit 4; }
STATE_FILE="$HSPEC_ROOT/.hspec/state.json"

if [[ ! -f "$STATE_FILE" ]]; then
  echo "Erro: $STATE_FILE não encontrado" >&2
  exit 5
fi

ACTIVE_TASK="$(jq -r '.active_task // empty' "$STATE_FILE" 2>/dev/null || true)"
if [[ -z "$ACTIVE_TASK" || "$ACTIVE_TASK" == "null" ]]; then
  echo "Erro: nenhuma tarefa ativa em $STATE_FILE" >&2
  exit 6
fi

# Verify we're inside a git work tree.
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Erro: não está dentro de um repositório git" >&2
  exit 7
fi

PREFIX="[hspec/${ACTIVE_TASK}] "

# Read raw message.
if [[ "$MODE" == "m" ]]; then
  RAW="$MESSAGE"
else
  if [[ ! -f "$MSG_FILE" ]]; then
    echo "Erro: arquivo de mensagem não encontrado: $MSG_FILE" >&2
    exit 2
  fi
  RAW="$(cat "$MSG_FILE")"
fi

# Extract first line.
FIRST_LINE="${RAW%%$'\n'*}"
REST=""
if [[ "$RAW" == *$'\n'* ]]; then
  REST="${RAW#*$'\n'}"
fi

# Detect existing prefix.
if [[ "$FIRST_LINE" == "$PREFIX"* ]]; then
  FINAL_FIRST="$FIRST_LINE"
elif [[ "$FIRST_LINE" =~ ^\[hspec/([^]]+)\]\ (.*)$ ]]; then
  OTHER_SLUG="${BASH_REMATCH[1]}"
  if [[ "$OTHER_SLUG" != "$ACTIVE_TASK" ]]; then
    echo "Erro: mensagem já contém prefixo [hspec/${OTHER_SLUG}] mas a tarefa ativa é '${ACTIVE_TASK}'" >&2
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

if [[ "$MODE" == "m" ]]; then
  git commit -m "$FINAL_MSG"
else
  TMP_MSG="$(mktemp)"
  trap 'rm -f "$TMP_MSG"' EXIT
  printf '%s' "$FINAL_MSG" > "$TMP_MSG"
  git commit -F "$TMP_MSG"
fi
