#!/usr/bin/env bash
# codex-executor-dispatch.sh — single-shot dispatch de uma task ao codex-executor.
#
# Invocado pelo orquestrador (hspec-implement-plan, lane worktree+codex) DENTRO
# de um worktree previamente criado. O script NÃO cria nem remove worktree.
#
# Argumentos (flags):
#   --task-id T-XX          Identificador da task no PLAN.md (obrigatório)
#   --worktree <path>       Caminho do worktree git já criado pelo orquestrador (obrigatório)
#   --effort <tier>         Tier de effort (low|medium|high|minimal|xhigh) (obrigatório)
#   --slug <task-slug>      Slug da hspec task (obrigatório, usado para logs/)
#   --prompt-file <path>    Arquivo com o prompt renderizado (obrigatório, lido em stdin)
#   --attempt <n>           Número da tentativa (1-based, obrigatório)
#   --model <model>         Default: gpt-5.3-codex
#
# Comportamento:
#   1. Valida que o worktree é um git work-tree.
#   2. Garante .hspec/tasks/<slug>/logs/ (mkdir -p).
#   3. Invoca: codex exec -c model="<model>" -c model_reasoning_effort=<effort> --cd <worktree> < <prompt-file>
#      Stdout/stderr são tee'd para .hspec/tasks/<slug>/logs/codex-executor-<task-id>.log.
#   4. NÃO parseia stdout. Canal estruturado é exit-code + sinais on-disk (D11).
#   5. NÃO faz pre-flight auth (D9). Auth fail aparece como exit-code não-zero.
#   6. Mede duração em segundos (epoch antes/depois).
#   7. Emite JSON em stdout para o orquestrador consumir.
#   8. Exit-code do helper = exit-code do `codex exec`.
#
# Saída (stdout, uma linha JSON):
#   {"task_id": "...", "exit_code": <int>, "duration_s": <int>, "log_path": "...",
#    "model": "...", "effort": "...", "attempt": <int>}

set -euo pipefail

die() { echo "codex-executor-dispatch: $*" >&2; exit 2; }

TASK_ID=""
WORKTREE=""
EFFORT=""
SLUG=""
PROMPT_FILE=""
ATTEMPT=""
MODEL="gpt-5.3-codex"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --task-id)     TASK_ID="$2"; shift 2 ;;
    --worktree)    WORKTREE="$2"; shift 2 ;;
    --effort)      EFFORT="$2"; shift 2 ;;
    --slug)        SLUG="$2"; shift 2 ;;
    --prompt-file) PROMPT_FILE="$2"; shift 2 ;;
    --attempt)     ATTEMPT="$2"; shift 2 ;;
    --model)       MODEL="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,30p' "$0"
      exit 0
      ;;
    *) die "argumento desconhecido: $1" ;;
  esac
done

[[ -n "$TASK_ID" ]]     || die "--task-id é obrigatório"
[[ -n "$WORKTREE" ]]    || die "--worktree é obrigatório"
[[ -n "$EFFORT" ]]      || die "--effort é obrigatório"
[[ -n "$SLUG" ]]        || die "--slug é obrigatório"
[[ -n "$PROMPT_FILE" ]] || die "--prompt-file é obrigatório"
[[ -n "$ATTEMPT" ]]     || die "--attempt é obrigatório"

[[ -d "$WORKTREE" ]] || die "worktree não existe: $WORKTREE"
git -C "$WORKTREE" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || die "não é um git worktree: $WORKTREE"
[[ -f "$PROMPT_FILE" ]] || die "prompt-file não existe: $PROMPT_FILE"

# Resolve HSPEC root para localizar .hspec/tasks/<slug>/logs/.
# Caminhar pra cima a partir do PWD do orquestrador (NÃO do worktree, que pode
# estar fora do main work-tree principal).
find_hspec_root() {
  local dir; dir="$(pwd)"
  while [[ "$dir" != "/" ]]; do
    [[ -d "$dir/.hspec" ]] && { echo "$dir"; return 0; }
    dir="$(dirname "$dir")"
  done
  return 1
}
HSPEC_ROOT="$(find_hspec_root)" || die "nenhum .hspec/ encontrado a partir de $(pwd)"

LOG_DIR="$HSPEC_ROOT/.hspec/tasks/$SLUG/logs"
mkdir -p "$LOG_DIR"
LOG_PATH="$LOG_DIR/codex-executor-$TASK_ID.log"

START_EPOCH=$(date +%s)

# Invoca codex exec. Stdin recebe o prompt; stdout+stderr são tee'd.
# Set +e localmente para capturar exit-code do codex sem matar o helper.
set +e
codex exec \
  -c model="$MODEL" \
  -c model_reasoning_effort="$EFFORT" \
  --cd "$WORKTREE" \
  < "$PROMPT_FILE" \
  2>&1 \
  | tee "$LOG_PATH"
# PIPESTATUS[0] é o exit do codex exec (não do tee).
CODEX_EXIT=${PIPESTATUS[0]}
set -e

END_EPOCH=$(date +%s)
DURATION=$((END_EPOCH - START_EPOCH))

# JSON de retorno em stdout para consumo pelo orquestrador.
# jq -cn garante compactação determinística.
jq -cn \
  --arg task_id "$TASK_ID" \
  --argjson exit_code "$CODEX_EXIT" \
  --argjson duration_s "$DURATION" \
  --arg log_path "$LOG_PATH" \
  --arg model "$MODEL" \
  --arg effort "$EFFORT" \
  --argjson attempt "$ATTEMPT" \
  '{task_id:$task_id, exit_code:$exit_code, duration_s:$duration_s, log_path:$log_path, model:$model, effort:$effort, attempt:$attempt}'

exit "$CODEX_EXIT"
