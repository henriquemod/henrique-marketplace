#!/usr/bin/env bash
# Helpers compartilhados para scripts hspec (Bash).
# Uso: source "$(dirname "$0")/lib/hspec_common.sh"
#
# Funções exportadas:
#   find_hspec_root  - sobe a árvore a partir de $PWD procurando .hspec/.
#                      Em sucesso, ecoa o diretório pai (que contém .hspec/) e retorna 0.
#                      Em falha, retorna 1 (cabe ao chamador decidir como morrer).
#   die              - die "mensagem" [código]; imprime no stderr e sai.

# Localiza .hspec/ subindo a partir do diretório corrente.
find_hspec_root() {
  local dir
  dir="$(pwd)"
  while [[ "$dir" != "/" ]]; do
    if [[ -d "$dir/.hspec" ]]; then
      echo "$dir"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

# die "mensagem" [código]
die() {
  local msg="${1:-erro desconhecido}"
  local code="${2:-1}"
  echo "Erro: $msg" >&2
  exit "$code"
}
