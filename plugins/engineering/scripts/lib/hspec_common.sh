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

# read_profile - lê .hspec/config.json e ecoa o profile.
# Default: balanced (se arquivo, campo ausente ou valor inválido).
# Profiles válidos: balanced, power, fast.
read_profile() {
  local default="balanced"
  local root profile config
  if ! root="$(find_hspec_root)"; then
    echo "$default"
    return 0
  fi
  config="$root/.hspec/config.json"
  if [[ ! -f "$config" ]]; then
    echo "$default"
    return 0
  fi
  profile="$(jq -r '.profile // empty' "$config" 2>/dev/null)"
  if [[ -z "$profile" ]]; then
    echo "$default"
    return 0
  fi
  case "$profile" in
    balanced|power|fast)
      echo "$profile"
      ;;
    *)
      echo "Aviso: profile inválido '$profile' em $config; usando '$default'." >&2
      echo "$default"
      ;;
  esac
}
