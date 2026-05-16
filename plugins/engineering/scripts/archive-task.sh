#!/usr/bin/env bash
# archive-task.sh — move .hspec/tasks/<slug>/ para .hspec/tasks/archived/<slug>/.
#
# Uso: archive-task.sh [<slug>] [--suffix=ts | --force]
#
# Comportamento:
#   - Localiza .hspec/ via find_hspec_root.
#   - Slug posicional opcional; se omitido, usa active_task do state.json
#     (exit 6 se também ausente).
#   - Colisão em archived/<slug>/:
#       sem flag    -> exit 12 (origem preservada).
#       --suffix=ts -> anexa UTC YYYYMMDDTHHMMSSZ; se colidir, -2/-3/...
#       --force     -> rm -rf no destino antes do mv (warning em stderr).
#   - Atualiza state.json (active_task=null) APENAS se slug arquivado for o ativo.
#   - Não interage com hspec-state.sh (ortogonal à máquina de estado).
#   - Mensagens em pt-BR.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

SLUG=""
MODE="abort"  # abort | suffix | force

for arg in "$@"; do
  case "$arg" in
    --suffix=ts)
      [[ "$MODE" != "abort" ]] && die "flags --suffix=ts e --force são mutuamente exclusivas" 2
      MODE="suffix"
      ;;
    --force)
      [[ "$MODE" != "abort" ]] && die "flags --suffix=ts e --force são mutuamente exclusivas" 2
      MODE="force"
      ;;
    -h|--help)
      echo "Uso: $(basename "$0") [<slug>] [--suffix=ts | --force]"
      exit 0
      ;;
    --*)
      die "flag desconhecida: $arg" 2
      ;;
    *)
      [[ -n "$SLUG" ]] && die "slug duplicado: '$SLUG' vs '$arg'" 2
      SLUG="$arg"
      ;;
  esac
done

ROOT="$(find_hspec_root)" || die "não foi possível localizar .hspec/ a partir de $(pwd)" 4
STATE_FILE="$ROOT/.hspec/state.json"

ACTIVE_TASK="$(jq -r '.active_task // ""' "$STATE_FILE" 2>/dev/null || echo "")"

if [[ -z "$SLUG" ]]; then
  if [[ -z "$ACTIVE_TASK" || "$ACTIVE_TASK" == "null" ]]; then
    die "nenhum slug informado e active_task está vazio em state.json" 6
  fi
  SLUG="$ACTIVE_TASK"
fi

SRC="$ROOT/.hspec/tasks/$SLUG"
ARCHIVED_DIR="$ROOT/.hspec/tasks/archived"
DST="$ARCHIVED_DIR/$SLUG"

if [[ ! -d "$SRC" ]]; then
  die "tarefa não encontrada: .hspec/tasks/$SLUG/" 1
fi

mkdir -p "$ARCHIVED_DIR"

FINAL_DST="$DST"

if [[ -e "$DST" ]]; then
  case "$MODE" in
    abort)
      echo "Erro: já existe .hspec/tasks/archived/$SLUG/. Use --suffix=ts para anexar timestamp UTC, ou --force para sobrescrever." >&2
      exit 12
      ;;
    suffix)
      TS="$(date -u +%Y%m%dT%H%M%SZ)"
      CAND="$ARCHIVED_DIR/${SLUG}-${TS}"
      if [[ -e "$CAND" ]]; then
        i=2
        while [[ -e "${CAND}-${i}" ]]; do
          i=$((i+1))
        done
        CAND="${CAND}-${i}"
      fi
      FINAL_DST="$CAND"
      ;;
    force)
      echo "Aviso: sobrescrevendo .hspec/tasks/archived/$SLUG/ (--force)." >&2
      rm -rf "$DST"
      ;;
  esac
fi

mv "$SRC" "$FINAL_DST"

# Zera active_task se o slug arquivado for o ativo.
if [[ "$ACTIVE_TASK" == "$SLUG" ]]; then
  TMP="$STATE_FILE.tmp"
  jq '.active_task = null' "$STATE_FILE" > "$TMP" && mv "$TMP" "$STATE_FILE"
fi

exit 0
