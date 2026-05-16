#!/usr/bin/env bash
# hspec-state.sh — leitura/asserção/transição do status da task hspec ativa.
#
# Subcomandos:
#   get                            imprime o status atual da task ativa.
#   assert --expect <s1[,s2,...]>  exit 0 se status ∈ lista; senão exit 10 com pt-BR.
#   transition --to <status>       valida + atualiza atomicamente state.json; ilegal → exit 11.
#   set-ship-fields <pr_url> <sha> grava pr_url, shipped_at, shipped_commit_sha (idempotente).
#                                  Requer status `audited` ou `shipped`; senão exit 12.
#
# Per-task state.json shape (campos opcionais escritos por subcomandos posteriores):
#   pr_url              URL do PR criado por hspec-ship (string)
#   shipped_at          timestamp ISO-8601 UTC do shipping (string)
#   shipped_commit_sha  SHA do commit shipado (string)
#   ticket              identificador de ticket externo (string; criado no bootstrap)
#
# Exit codes:
#   0  ok
#   2  uso inválido
#   3  dependência ausente (jq)
#   4  .hspec/ não encontrado
#   5  state.json da task ausente
#   6  active_task ausente em .hspec/state.json
#   10 assert falhou
#   11 transição ilegal
#   12 set-ship-fields chamado em estado inválido

set -euo pipefail

SCRIPT_DIR_SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR_SELF/lib/hspec_common.sh"

if ! command -v jq >/dev/null 2>&1; then
  echo "Erro: jq é obrigatório" >&2
  exit 3
fi

# ===== STATE MACHINE TABLES =====
legal_transitions() {
  local from="$1"
  case "$from" in
    initialized)  echo "grilling" ;;
    grilling)     echo "grilled" ;;
    grilled)      echo "planning" ;;
    planning)     echo "planned grilled" ;;
    planned)      echo "implementing" ;;
    implementing) echo "implemented" ;;
    implemented)  echo "auditing" ;;
    auditing)     echo "audited" ;;
    audited)      echo "shipped archived" ;;
    shipped)      echo "archived" ;;
    *) echo "" ;;
  esac
}

next_command_for() {
  local s="$1"
  case "$s" in
    initialized)  echo "engineering:hspec-grill" ;;
    grilling)     echo "engineering:hspec-grill" ;;
    grilled)      echo "engineering:hspec-create-plan" ;;
    planning)     echo "engineering:hspec-create-plan" ;;
    planned)      echo "engineering:hspec-implement-plan" ;;
    implementing) echo "engineering:hspec-implement-plan" ;;
    implemented)  echo "engineering:hspec-audit" ;;
    auditing)     echo "engineering:hspec-audit" ;;
    audited)      echo "engineering:hspec-ship" ;;
    shipped)      echo "engineering:hspec-archive" ;;
    *) echo "" ;;
  esac
}
# ===== END STATE MACHINE TABLES =====

# ---- Flag parsing ----
SUBCMD="${1:-}"
if [[ -z "$SUBCMD" ]]; then
  echo "Uso: hspec-state.sh {get|assert --expect <list>|transition --to <status>|legal-transitions <status>|next-command <status>|set-ship-fields <pr_url> <commit_sha>}" >&2
  exit 2
fi
shift || true

# Query subcommands that operate on a status argument and bypass the active-task lookup.
case "$SUBCMD" in
  legal-transitions)
    QARG="${1:-}"
    if [[ -z "$QARG" ]]; then
      echo "Uso: hspec-state.sh legal-transitions <status>" >&2
      exit 2
    fi
    legal_transitions "$QARG"
    exit 0
    ;;
  next-command)
    QARG="${1:-}"
    if [[ -z "$QARG" ]]; then
      echo "Uso: hspec-state.sh next-command <status>" >&2
      exit 2
    fi
    nxt="$(next_command_for "$QARG")"
    # Verification expects `hspec-ship`/`hspec-archive` (short form), so strip plugin prefix.
    echo "${nxt#engineering:}"
    exit 0
    ;;
esac

EXPECT=""
TO=""
SHIP_PR_URL=""
SHIP_SHA=""
if [[ "$SUBCMD" == "set-ship-fields" ]]; then
  if [[ $# -ne 2 ]]; then
    echo "Uso: hspec-state.sh set-ship-fields <pr_url> <commit_sha>" >&2
    exit 2
  fi
  SHIP_PR_URL="$1"
  SHIP_SHA="$2"
  shift 2
else
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --expect) EXPECT="${2:-}"; shift 2 ;;
      --to)     TO="${2:-}"; shift 2 ;;
      *) echo "Erro: flag desconhecida: $1" >&2; exit 2 ;;
    esac
  done
fi

# Emite em stderr a sugestão canônica de próximo passo (com /clear) baseada no status.
# Silencioso se next_command_for retornar vazio.
emit_next_step_hint() {
  local status="$1"
  local nxt
  nxt="$(next_command_for "$status")"
  if [[ -z "$nxt" ]]; then
    return 0
  fi
  local short="${nxt#engineering:hspec-}"
  echo "Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-${short}." >&2
}

# ---- Locate active task state ----
HSPEC_ROOT="$(find_hspec_root)" || { echo "Erro: diretório .hspec/ não encontrado a partir de $(pwd)" >&2; exit 4; }
ROOT_STATE="$HSPEC_ROOT/.hspec/state.json"
if [[ ! -f "$ROOT_STATE" ]]; then
  echo "Erro: $ROOT_STATE não encontrado" >&2
  exit 5
fi

ACTIVE_TASK="$(jq -r '.active_task // empty' "$ROOT_STATE")"
if [[ -z "$ACTIVE_TASK" || "$ACTIVE_TASK" == "null" ]]; then
  echo "Erro: nenhuma task ativa em $ROOT_STATE" >&2
  exit 6
fi

TASK_STATE="$HSPEC_ROOT/.hspec/tasks/$ACTIVE_TASK/state.json"
if [[ ! -f "$TASK_STATE" ]]; then
  echo "Erro: $TASK_STATE não encontrado" >&2
  exit 5
fi

CURRENT="$(jq -r '.status' "$TASK_STATE")"

# ---- Dispatch ----
case "$SUBCMD" in
  get)
    echo "$CURRENT"
    ;;

  assert)
    if [[ -z "$EXPECT" ]]; then
      echo "Uso: hspec-state.sh assert --expect <s1[,s2,...]>" >&2
      exit 2
    fi
    # split CSV
    IFS=',' read -r -a EXPECTED_ARR <<< "$EXPECT"
    found=0
    for s in "${EXPECTED_ARR[@]}"; do
      s_trim="$(echo "$s" | tr -d '[:space:]')"
      if [[ "$s_trim" == "$CURRENT" ]]; then
        found=1
        break
      fi
    done
    if [[ $found -eq 1 ]]; then
      exit 0
    fi
    # build "s1 ou s2 ou s3"
    pretty=""
    for i in "${!EXPECTED_ARR[@]}"; do
      v="$(echo "${EXPECTED_ARR[$i]}" | tr -d '[:space:]')"
      if [[ -z "$pretty" ]]; then
        pretty="$v"
      else
        pretty="$pretty ou $v"
      fi
    done
    echo "Estado atual: $CURRENT. Esperado: $pretty." >&2
    emit_next_step_hint "$CURRENT"
    exit 10
    ;;

  transition)
    if [[ -z "$TO" ]]; then
      echo "Uso: hspec-state.sh transition --to <status>" >&2
      exit 2
    fi
    legal="$(legal_transitions "$CURRENT")"
    ok=0
    for t in $legal; do
      if [[ "$t" == "$TO" ]]; then
        ok=1
        break
      fi
    done
    if [[ $ok -ne 1 ]]; then
      if [[ -z "$legal" ]]; then
        legal_pretty="nenhuma"
      else
        legal_pretty=""
        for t in $legal; do
          if [[ -z "$legal_pretty" ]]; then
            legal_pretty="$t"
          else
            legal_pretty="$legal_pretty ou $t"
          fi
        done
      fi
      echo "Transição ilegal: $CURRENT → $TO. Transições legais a partir de $CURRENT: $legal_pretty" >&2
      exit 11
    fi
    TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    TMP="$TASK_STATE.tmp"
    jq --arg s "$TO" --arg t "$TS" '.status = $s | .updated_at = $t' "$TASK_STATE" > "$TMP"
    mv "$TMP" "$TASK_STATE"
    emit_next_step_hint "$TO"
    ;;

  set-ship-fields)
    if [[ "$CURRENT" != "audited" && "$CURRENT" != "shipped" ]]; then
      echo "Erro: set-ship-fields requer status 'audited' ou 'shipped' (atual: $CURRENT)" >&2
      exit 12
    fi
    EXISTING_URL="$(jq -r '.pr_url // ""' "$TASK_STATE")"
    EXISTING_SHA="$(jq -r '.shipped_commit_sha // ""' "$TASK_STATE")"
    if [[ "$EXISTING_URL" == "$SHIP_PR_URL" && "$EXISTING_SHA" == "$SHIP_SHA" ]]; then
      # Idempotent no-op: same content already on disk.
      exit 0
    fi
    TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    TMP="$TASK_STATE.tmp"
    jq \
      --arg url "$SHIP_PR_URL" \
      --arg sha "$SHIP_SHA" \
      --arg ts "$TS" \
      '.pr_url = $url | .shipped_commit_sha = $sha | .shipped_at = $ts | .updated_at = $ts' \
      "$TASK_STATE" > "$TMP"
    mv "$TMP" "$TASK_STATE"
    ;;

  *)
    echo "Erro: subcomando desconhecido: $SUBCMD" >&2
    exit 2
    ;;
esac
