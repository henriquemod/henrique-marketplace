#!/usr/bin/env bash
# codex-executor-telemetry.sh — telemetria JSONL + bump de state.json para o codex-executor.
#
# `codex-runs.jsonl` é versionado (sem .gitignore) — D7. Logs em
# .hspec/tasks/<slug>/logs/codex-executor-*.log também são versionados.
#
# Subcommands:
#   record-run   --slug <s> --task-id <T-XX> --model <m> --effort <tier> \
#                --exit-code <int> --duration-s <int> --attempt <int>
#                → append uma linha JSON em .hspec/tasks/<slug>/codex-runs.jsonl
#                  com schema:
#                  {"task_id": str, "agent": "codex-executor", "model": str,
#                   "effort": str, "exit_code": int, "duration_s": int,
#                   "attempt": int, "timestamp": ISO8601}
#
#   bump-state   --slug <s> --task-id <T-XX> --effort <tier>
#                → atualiza .hspec/tasks/<slug>/state.json incrementando
#                  executor_attempts[T-XX] em 1 e sobrescrevendo last_effort[T-XX].
#                  Preserva todos os demais campos. Escrita atômica (tmp + mv).

set -euo pipefail

die() { echo "codex-executor-telemetry: $*" >&2; exit 2; }

find_hspec_root() {
  local dir; dir="$(pwd)"
  while [[ "$dir" != "/" ]]; do
    [[ -d "$dir/.hspec" ]] && { echo "$dir"; return 0; }
    dir="$(dirname "$dir")"
  done
  return 1
}

cmd_record_run() {
  local slug="" task_id="" model="" effort="" exit_code="" duration_s="" attempt=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --slug)        slug="$2"; shift 2 ;;
      --task-id)     task_id="$2"; shift 2 ;;
      --model)       model="$2"; shift 2 ;;
      --effort)      effort="$2"; shift 2 ;;
      --exit-code)   exit_code="$2"; shift 2 ;;
      --duration-s)  duration_s="$2"; shift 2 ;;
      --attempt)     attempt="$2"; shift 2 ;;
      *) die "record-run: argumento desconhecido: $1" ;;
    esac
  done
  [[ -n "$slug" && -n "$task_id" && -n "$model" && -n "$effort" \
     && -n "$exit_code" && -n "$duration_s" && -n "$attempt" ]] \
     || die "record-run: todos os flags são obrigatórios"

  local root; root="$(find_hspec_root)" || die "nenhum .hspec/ encontrado"
  local out="$root/.hspec/tasks/$slug/codex-runs.jsonl"
  mkdir -p "$(dirname "$out")"
  local ts; ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  jq -cn \
    --arg task_id "$task_id" \
    --arg model "$model" \
    --arg effort "$effort" \
    --argjson exit_code "$exit_code" \
    --argjson duration_s "$duration_s" \
    --argjson attempt "$attempt" \
    --arg timestamp "$ts" \
    '{task_id:$task_id, agent:"codex-executor", model:$model, effort:$effort,
      exit_code:$exit_code, duration_s:$duration_s, attempt:$attempt,
      timestamp:$timestamp}' >> "$out"
}

cmd_bump_state() {
  local slug="" task_id="" effort=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --slug)     slug="$2"; shift 2 ;;
      --task-id)  task_id="$2"; shift 2 ;;
      --effort)   effort="$2"; shift 2 ;;
      *) die "bump-state: argumento desconhecido: $1" ;;
    esac
  done
  [[ -n "$slug" && -n "$task_id" && -n "$effort" ]] \
    || die "bump-state: --slug, --task-id e --effort são obrigatórios"

  local root; root="$(find_hspec_root)" || die "nenhum .hspec/ encontrado"
  local state="$root/.hspec/tasks/$slug/state.json"
  [[ -f "$state" ]] || die "state.json não existe: $state"

  local tmp; tmp="$(mktemp)"
  jq \
    --arg tid "$task_id" \
    --arg eff "$effort" \
    '
      .executor_attempts = (.executor_attempts // {}) |
      .executor_attempts[$tid] = ((.executor_attempts[$tid] // 0) + 1) |
      .last_effort = (.last_effort // {}) |
      .last_effort[$tid] = $eff
    ' \
    "$state" > "$tmp" && mv "$tmp" "$state"
}

[[ $# -ge 1 ]] || die "uso: $0 {record-run|bump-state} [flags]"

SUB="$1"; shift
case "$SUB" in
  record-run)  cmd_record_run "$@" ;;
  bump-state)  cmd_bump_state "$@" ;;
  -h|--help)
    sed -n '2,25p' "$0"
    ;;
  *) die "subcomando desconhecido: $SUB" ;;
esac
