#!/usr/bin/env bash
# init-hspec.sh — inicializa a estrutura .hspec/ no diretório corrente.
#
# Uso: init-hspec.sh [--idempotent]
#
# Comportamento:
#   - Opera literalmente em $PWD (NÃO sobe pela árvore).
#   - Cria .hspec/, .hspec/tasks/, .hspec/tasks/archived/.
#   - Se .hspec/state.json não existe: escreve {"active_task": null, "version": 1} atomicamente.
#   - Se existe e é JSON válido com o campo active_task: avisa em pt-BR e sai 15
#     (ou sai 0 silencioso com --idempotent).
#   - Se existe mas é inválido (JSON quebrado OU sem active_task): sai 5 sem tocar no arquivo.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

IDEMPOTENT=0
for arg in "$@"; do
  case "$arg" in
    --idempotent) IDEMPOTENT=1 ;;
    -h|--help)
      echo "Uso: $(basename "$0") [--idempotent]"
      exit 0
      ;;
    *)
      die "argumento desconhecido: $arg" 2
      ;;
  esac
done

ROOT="$(pwd)"
STATE_FILE="$ROOT/.hspec/state.json"

mkdir -p "$ROOT/.hspec"
mkdir -p "$ROOT/.hspec/tasks"
mkdir -p "$ROOT/.hspec/tasks/archived"

if [[ -e "$STATE_FILE" ]]; then
  # Tenta validar JSON e presença de active_task sem mutar nada.
  if jq -e 'has("active_task")' "$STATE_FILE" >/dev/null 2>&1; then
    if [[ "$IDEMPOTENT" -eq 1 ]]; then
      exit 0
    fi
    echo ".hspec/ já inicializado em $ROOT" >&2
    exit 15
  else
    echo "Erro: $STATE_FILE existe mas é inválido (JSON quebrado ou sem 'active_task'). Não será sobrescrito." >&2
    exit 5
  fi
fi

# Escrita atômica: grava em .tmp e renomeia com mv.
printf '%s\n' '{"active_task": null, "version": 1}' > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"

# Template de config.json — inclui toggle use_worktrees explícito (default true)
# e bloco agents com defaults documentados em D2/D3 (decisions.json desta task).
# use_worktrees controla se hspec-implement-plan dispara executores em git worktrees
# isolados (true) ou roda sequencial na branch atual (false). Default: true.
# agents.implement_plan_executor e agents.audit selecionam o backend ("claude",
# "codex" ou "gemini" — "gemini" aceito léxico, sem wiring nesta fase).
# agents.executor_effort_ladder define a escala de effort do codex-executor.
CONFIG_FILE="$ROOT/.hspec/config.json"
if [[ ! -e "$CONFIG_FILE" ]]; then
  printf '%s\n' '{"use_worktrees": true, "agents": {"implement_plan_executor": "claude", "audit": "claude", "executor_effort_ladder": ["low", "medium", "high"]}}' > "$CONFIG_FILE.tmp" && mv "$CONFIG_FILE.tmp" "$CONFIG_FILE"
fi
