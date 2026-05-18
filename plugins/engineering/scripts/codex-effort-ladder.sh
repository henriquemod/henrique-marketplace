#!/usr/bin/env bash
# codex-effort-ladder.sh — funções shell para o ladder de effort do codex-executor.
#
# Lê `agents.executor_effort_ladder` via hspec-config.sh (default "low,medium,high")
# e expõe:
#
#   initial_effort           → echo do primeiro tier do ladder.
#                              Primeira dispatch de qualquer task é SEMPRE este valor (D5).
#
#   next_effort <current>    → echo do próximo tier no ladder.
#                              Se <current> é o último tier, exit-code 2 (teto; sem auto-retry).
#                              Se <current> não está no ladder, exit-code 3 (input inválido).
#
# Escalada acontece apenas no caminho humano "Refazer task" do AskUserQuestion
# de desvio major (D6). Nunca em retry automático.
#
# Uso:
#   source plugins/engineering/scripts/codex-effort-ladder.sh
#   initial_effort
#   next_effort low

set -uo pipefail

_ladder_csv() {
  local script_dir
  script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  bash "$script_dir/hspec-config.sh" get executor_effort_ladder
}

initial_effort() {
  local csv tiers
  csv="$(_ladder_csv)"
  IFS=',' read -r -a tiers <<< "$csv"
  echo "${tiers[0]}"
}

next_effort() {
  local current="${1:-}"
  [[ -n "$current" ]] || { echo "next_effort: current tier obrigatório" >&2; return 2; }

  local csv tiers i
  csv="$(_ladder_csv)"
  IFS=',' read -r -a tiers <<< "$csv"

  for i in "${!tiers[@]}"; do
    if [[ "${tiers[$i]}" == "$current" ]]; then
      local next_i=$((i + 1))
      if [[ $next_i -ge ${#tiers[@]} ]]; then
        return 2  # teto atingido
      fi
      echo "${tiers[$next_i]}"
      return 0
    fi
  done
  return 3  # current não está no ladder
}
