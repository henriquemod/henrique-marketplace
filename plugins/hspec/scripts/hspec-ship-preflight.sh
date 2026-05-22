#!/usr/bin/env bash
# hspec-ship-preflight.sh — pré-checks para ship de uma tarefa hspec
# Uso: hspec-ship-preflight.sh <slug>
# Coleta TODOS os erros antes de falhar (sem fail-fast).

set -euo pipefail

# --- Mensagens canônicas em pt-BR (grepáveis: ERRO_*) -----------------------
readonly ERRO_DIRTY_TREE="ERRO_DIRTY_TREE: árvore de trabalho não está limpa — faça commit ou stash das alterações pendentes antes de prosseguir."
readonly ERRO_BASE_BRANCH="ERRO_BASE_BRANCH: a branch atual é a branch base do repositório — crie uma feature branch antes de abrir o PR."
readonly ERRO_GH_AUTH="ERRO_GH_AUTH: GitHub CLI (gh) não autenticado — execute 'gh auth login' antes de prosseguir."
readonly ERRO_INVALID_STATE="ERRO_INVALID_STATE: estado da tarefa inválido para ship — esperado 'audited', ou 'shipped' com pr_url presente."
readonly ERRO_MISSING_SLUG="ERRO_MISSING_SLUG: slug da tarefa não foi informado — uso: hspec-ship-preflight.sh <slug>."
readonly ERRO_MISSING_STATE_FILE="ERRO_MISSING_STATE_FILE: arquivo .hspec/tasks/<slug>/state.json não encontrado."

ERRORS=()

# --- Args -------------------------------------------------------------------
SLUG="${1:-}"
if [[ -z "$SLUG" ]]; then
  echo "$ERRO_MISSING_SLUG" >&2
  exit 2
fi

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
STATE_FILE="$REPO_ROOT/.hspec/tasks/$SLUG/state.json"

# --- 1. working tree clean --------------------------------------------------
if [[ -n "$(git -C "$REPO_ROOT" status --porcelain 2>/dev/null || echo dirty)" ]]; then
  ERRORS+=("$ERRO_DIRTY_TREE")
fi

# --- 2. current branch != base branch --------------------------------------
CURRENT_BRANCH="$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")"
BASE_BRANCH="$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || echo "main")"
if [[ -z "$BASE_BRANCH" ]]; then
  BASE_BRANCH="main"
fi
if [[ "$CURRENT_BRANCH" == "$BASE_BRANCH" ]]; then
  ERRORS+=("$ERRO_BASE_BRANCH")
fi

# --- 3. gh auth status ------------------------------------------------------
if ! gh auth status >/dev/null 2>&1; then
  ERRORS+=("$ERRO_GH_AUTH")
fi

# --- 4. state.json status check --------------------------------------------
if [[ ! -f "$STATE_FILE" ]]; then
  ERRORS+=("$ERRO_MISSING_STATE_FILE")
else
  STATUS="$(jq -r '.status // ""' "$STATE_FILE" 2>/dev/null || echo "")"
  PR_URL="$(jq -r '.pr_url // ""' "$STATE_FILE" 2>/dev/null || echo "")"
  if [[ "$STATUS" == "audited" ]]; then
    : # ok
  elif [[ "$STATUS" == "shipped" && -n "$PR_URL" && "$PR_URL" != "null" ]]; then
    : # ok (re-entry permitido)
  else
    ERRORS+=("$ERRO_INVALID_STATE (status atual: '${STATUS:-vazio}', pr_url: '${PR_URL:-vazio}')")
  fi
fi

# --- Reporta ----------------------------------------------------------------
if (( ${#ERRORS[@]} > 0 )); then
  for e in "${ERRORS[@]}"; do
    echo "$e" >&2
  done
  exit 1
fi

echo "OK: pré-checks de ship passaram para '$SLUG'."
exit 0
