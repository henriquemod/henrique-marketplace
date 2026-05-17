#!/usr/bin/env bash
# check-gates.sh — declarative gate checker for hspec-create-plan.
#
# Reads the active task's state.json and reports, for each gate in
# GATES=(ui research), whether the gate is required, whether its artifact is
# present on disk, whether the caller asked to skip it, and whether the
# combined state should block planning.
#
# Output: a single JSON object on stdout (exit 0). The caller (hspec-create-plan)
# parses with jq and decides whether to proceed. JSON was picked over
# exit-code-only because we need to surface per-gate metadata (artifact_path,
# skill_to_invoke) — extending an exit-code-only protocol would break the
# moment a new gate is added.
#
# Usage:
#   check-gates.sh [--skip ui] [--skip research]
#
# Exit codes mirror hspec-state.sh where applicable:
#   0  ran successfully (inspect .any_blocking)
#   2  usage error (unknown flag or unknown gate name in --skip)
#   4  .hspec/ not found
#   5  task state.json missing
#   6  no active task in .hspec/state.json

set -euo pipefail

SCRIPT_DIR_SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR_SELF/lib/hspec_common.sh"

if ! command -v jq >/dev/null 2>&1; then
  echo "Erro: jq é obrigatório" >&2
  exit 3
fi

# Declarative gate list. Order is the human-facing report order.
GATES=(ui research)

# Per-gate static config — single source of truth so adding a future gate is a
# one-spot edit.
gate_artifact_filename() {
  case "$1" in
    ui)        echo "UI-RESEARCH.md" ;;
    research)  echo "RESEARCH.md" ;;
    *) return 1 ;;
  esac
}

gate_skill_to_invoke() {
  case "$1" in
    ui)        echo "/engineering:hspec-ui-research" ;;
    research)  echo "/engineering:hspec-research" ;;
    *) return 1 ;;
  esac
}

is_known_gate() {
  local g="$1"
  for known in "${GATES[@]}"; do
    [[ "$known" == "$g" ]] && return 0
  done
  return 1
}

usage() {
  cat >&2 <<'EOF'
Uso:
  check-gates.sh [--skip <gate>] ...

Onde <gate> é um nome do GATES=(ui research). Múltiplos --skip permitidos.
EOF
}

# --- Parse flags ---
SKIPS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip=*)
      SKIPS+=("${1#*=}")
      shift
      ;;
    --skip)
      [[ $# -ge 2 ]] || { echo "Erro: --skip requer valor" >&2; usage; exit 2; }
      SKIPS+=("$2")
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Erro: argumento desconhecido: $1" >&2
      usage
      exit 2
      ;;
  esac
done

if (( ${#SKIPS[@]} > 0 )); then
  for sk in "${SKIPS[@]}"; do
    if ! is_known_gate "$sk"; then
      echo "Erro: gate desconhecido em --skip: $sk (esperado: ${GATES[*]})" >&2
      exit 2
    fi
  done
fi

# --- Resolve active task ---
HSPEC_ROOT="$(find_hspec_root)" || {
  echo "Erro: nenhum diretório .hspec/ encontrado a partir de $(pwd)" >&2
  exit 4
}
STATE_FILE="$HSPEC_ROOT/.hspec/state.json"
if [[ ! -f "$STATE_FILE" ]]; then
  echo "Erro: $STATE_FILE não encontrado" >&2
  exit 4
fi

ACTIVE_TASK="$(jq -r '.active_task // empty' "$STATE_FILE")"
if [[ -z "$ACTIVE_TASK" || "$ACTIVE_TASK" == "null" ]]; then
  echo "Erro: nenhuma active_task em $STATE_FILE" >&2
  exit 6
fi

TASK_STATE="$HSPEC_ROOT/.hspec/tasks/$ACTIVE_TASK/state.json"
if [[ ! -f "$TASK_STATE" ]]; then
  echo "Erro: state.json da task ausente: $TASK_STATE" >&2
  exit 5
fi

TASK_DIR_REL=".hspec/tasks/$ACTIVE_TASK"

is_skipped() {
  local g="$1"
  if (( ${#SKIPS[@]} > 0 )); then
    for sk in "${SKIPS[@]}"; do
      [[ "$sk" == "$g" ]] && return 0
    done
  fi
  return 1
}

# --- Build gates array ---
gates_json='[]'
any_blocking=false
for g in "${GATES[@]}"; do
  artifact_name="$(gate_artifact_filename "$g")"
  skill="$(gate_skill_to_invoke "$g")"
  artifact_path="$TASK_DIR_REL/$artifact_name"
  required="$(jq -r ".${g}.required // false" "$TASK_STATE")"
  if is_skipped "$g"; then
    skipped=true
  else
    skipped=false
  fi
  if [[ -f "$HSPEC_ROOT/$artifact_path" ]]; then
    has_artifact=true
  else
    has_artifact=false
  fi
  blocking=false
  if [[ "$required" == "true" && "$has_artifact" == "false" && "$skipped" == "false" ]]; then
    blocking=true
    any_blocking=true
  fi
  gates_json="$(
    jq --arg name "$g" \
       --argjson required "$required" \
       --argjson skipped "$skipped" \
       --argjson has_artifact "$has_artifact" \
       --argjson blocking "$blocking" \
       --arg artifact_path "$artifact_path" \
       --arg skill_to_invoke "$skill" \
       '. += [{name:$name, required:$required, skipped:$skipped, has_artifact:$has_artifact, blocking:$blocking, artifact_path:$artifact_path, skill_to_invoke:$skill_to_invoke}]' \
       <<<"$gates_json"
  )"
done

jq -n --arg active_task "$ACTIVE_TASK" \
      --argjson gates "$gates_json" \
      --argjson any_blocking "$any_blocking" \
      '{active_task:$active_task, gates:$gates, any_blocking:$any_blocking}'
