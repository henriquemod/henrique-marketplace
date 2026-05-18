#!/usr/bin/env bash
# hspec tree assert-clean
# Garante que a working tree está limpa ao final de uma etapa hspec.
# Sem flags. Não commita nada — apenas verifica e orienta.
#
# Códigos de saída:
#   0  - working tree limpa
#   7  - não está dentro de um git work tree
#   30 - working tree suja (pedagógico)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

# Verifica se estamos dentro de um git work tree.
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  die "este script precisa rodar dentro de um repositório git (git work tree)" 7
fi

# Coleta o status porcelain.
status_output="$(git status --porcelain)"

if [[ -z "$status_output" ]]; then
  exit 0
fi

{
  echo "Erro: a etapa hspec não pode terminar com working tree sujo."
  echo ""
  echo "Arquivos pendentes:"
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    echo "    $line"
  done <<< "$status_output"
  echo ""
  echo "Como resolver:"
  echo "  rode hspec commit run --stage=<stage> com --body-file apontando para"
  echo "  .hspec/tasks/<slug>/.commit-bodies/<step>.md;"
  echo "  NÃO use git add + git commit direto."
} >&2

exit 30
