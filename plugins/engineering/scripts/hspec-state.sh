#!/usr/bin/env bash
# hspec-state.sh — leitura/asserção/transição do status da task hspec ativa.
#
# Subcomandos:
#   get                            imprime o status atual da task ativa.
#   assert --expect <s1[,s2,...]>  exit 0 se status ∈ lista; senão exit 10 com pt-BR.
#   transition --to <status>       valida + atualiza atomicamente state.json; ilegal → exit 11.
#   set-ship-fields <pr_url> <sha> grava pr_url, shipped_at, shipped_commit_sha (idempotente).
#                                  Requer status `audited` ou `shipped`; senão exit 12.
#   set-implementation-meta --current-wave <n> --total-waves <n>
#                                  grava .implementation.current_wave / .total_waves (atômico).
#   upsert-worktree --task-id <id> --branch <b> --path <p> --stage <s>
#                                  [--verifier-severity <sev>] [--rebase-conflict-report-path <path>]
#                                  cria ou atualiza entrada em .implementation.worktrees[]
#                                  por task_id (idempotente). Valida stage contra enum.
#   set-worktree-stage --task-id <id> --stage <s> [--verifier-severity <sev>] [--rebase-conflict-report-path <path>]
#                                  transição validada de stage para entrada existente.
#   read-implementation            imprime .implementation como JSON em stdout (parseável por jq).
#
# Stage enum (worktrees[].stage):
#   dispatched | executor-finished-verifier-pending | verifier-passed |
#   verifier-flagged-minor | verifier-flagged-major | spawned | committed |
#   rebased | merged | removed | failed | blocked_on_rebase_conflict
#
# Stage `blocked_on_rebase_conflict` (decisão #7, T-08): aplicado pelo
# orquestrador quando o executor deixa um `.hspec-rebase-conflict.json` no
# worktree. A transição para esse stage EXIGE `--rebase-conflict-report-path`
# (a sub-rotina rejeita com exit não-zero se ausente). Preserva o worktree em
# disco — caller NÃO deve chamar cleanup. Alcançável a partir de qualquer
# stage não-terminal; terminal (sem transições de saída automatizadas).
#
# Sequência canônica do stage do worktree (executor → orquestrador):
#   spawned → committed → rebased → merged → removed
# Conflito no rebase NÃO transiciona: a entrada permanece em `committed` e o
# campo `rebase_conflict_report_path` é populado com o caminho do relatório.
#
# Worktree record fields (em .implementation.worktrees[]):
#   task_id, branch, path, stage, verifier_severity, executor_started_at,
#   last_update_at, rebase_conflict_report_path (opcional, default null)
#
# Per-task state.json shape (campos opcionais escritos por subcomandos posteriores):
#   pr_url              URL do PR criado por hspec-ship (string)
#   shipped_at          timestamp ISO-8601 UTC do shipping (string)
#   shipped_commit_sha  SHA do commit shipado (string)
#   ticket              identificador de ticket externo (string; criado no bootstrap)
#   research            objeto opcional escrito pelo gate de research em hspec-create-plan
#     status            completed | skipped | failed | not-needed
#     ran_at            ISO-8601 UTC ou null
#     backend           "codex" ou null
#     model             id do modelo (ex: "gpt-5.4") ou null
#     reasoning_effort  "medium" ou null
#     skipped_reason    flag | no-marker-in-findings | user-aborted-after-failure ou null
#     required          bool — escrito pela synthesis-check do grill (D4); leitores
#                       devem assumir false quando o bloco ou o campo ausente
#                       (tasks predando o schema; default ditado por FINDINGS
#                       "Open for planner"). NÃO confundir com `status`: required
#                       é a flag que arma o gatekeeper de hspec-create-plan;
#                       status é o resultado da execução do gate.
#   ui                  bloco flat top-level paralelo a `research`, sem `status`
#     required          bool (ui.required) — escrito pela synthesis-check do grill
#                       (D4) quando anchor terms de UI batem em TASK.md/FINDINGS.md/
#                       decisions.json.
#                       Leitores DEVEM tratar bloco ausente como `required: false`
#                       (default de tasks predando o schema, por D3 + FINDINGS
#                       "Open for planner"). Completude do gate UI é inferida
#                       pela PRESENÇA do arquivo UI-RESEARCH.md na raiz da task,
#                       NÃO por um campo `completed` aqui — artifact-on-disk-as-truth.
#                       "Skip" é uma decisão de runtime (flag --skip-ui-phase de
#                       hspec-create-plan) e NUNCA é persistida neste bloco.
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
#   13 stage inválido (fora do enum) em upsert-worktree/set-worktree-stage
#   14 entrada de worktree não encontrada em set-worktree-stage
#   15 transição de stage de worktree ilegal em set-worktree-stage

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

# ===== WORKTREE STAGE ENUM =====
# Constante reutilizável (decisão #5): valores válidos para .implementation.worktrees[].stage
WORKTREE_STAGES=(
  dispatched
  executor-finished-verifier-pending
  verifier-passed
  verifier-flagged-minor
  verifier-flagged-major
  spawned
  committed
  rebased
  merged
  removed
  failed
  blocked_on_rebase_conflict
)

# Transições legais para stages de worktree.
# Sequência canônica: spawned → committed → rebased → merged → removed.
# `failed` é alcançável a partir de qualquer stage (terminal de erro).
# Stages legados (dispatched/verifier-*) permanecem permissivos para retro-
# compatibilidade — somente a nova sequência canônica é validada estritamente.
legal_worktree_stage_transitions() {
  local from="$1"
  case "$from" in
    spawned)   echo "committed failed blocked_on_rebase_conflict" ;;
    committed) echo "rebased failed blocked_on_rebase_conflict" ;;
    rebased)   echo "merged failed blocked_on_rebase_conflict" ;;
    merged)    echo "removed failed" ;;
    removed)   echo "" ;;
    failed)    echo "" ;;
    blocked_on_rebase_conflict) echo "" ;;
    # Stages legados: aceitam qualquer stage válido (sem validação estrita).
    dispatched|executor-finished-verifier-pending|verifier-passed|verifier-flagged-minor|verifier-flagged-major)
      echo "${WORKTREE_STAGES[*]}"
      ;;
    *) echo "" ;;
  esac
}

is_legal_worktree_stage_transition() {
  local from="$1" to="$2"
  local legal t
  legal="$(legal_worktree_stage_transitions "$from")"
  # Idempotente: mesma transição é sempre legal (no-op).
  [[ "$from" == "$to" ]] && return 0
  for t in $legal; do
    [[ "$t" == "$to" ]] && return 0
  done
  return 1
}

is_valid_worktree_stage() {
  local candidate="$1"
  local s
  for s in "${WORKTREE_STAGES[@]}"; do
    [[ "$s" == "$candidate" ]] && return 0
  done
  return 1
}

worktree_stages_pretty() {
  local IFS='|'
  echo "${WORKTREE_STAGES[*]}"
}
# ===== END WORKTREE STAGE ENUM =====

# ---- Flag parsing ----
SUBCMD="${1:-}"
if [[ -z "$SUBCMD" ]]; then
  echo "Uso: hspec-state.sh {get|assert --expect <list>|transition --to <status>|legal-transitions <status>|next-command <status>|set-ship-fields <pr_url> <commit_sha>|set-implementation-meta --current-wave <n> --total-waves <n>|upsert-worktree --task-id <id> --branch <b> --path <p> --stage <s> [--verifier-severity <sev>] [--rebase-conflict-report-path <path>]|set-worktree-stage --task-id <id> --stage <s> [--verifier-severity <sev>] [--rebase-conflict-report-path <path>]|read-implementation}" >&2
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
IMPL_CURRENT_WAVE=""
IMPL_TOTAL_WAVES=""
WT_TASK_ID=""
WT_BRANCH=""
WT_PATH=""
WT_STAGE=""
WT_SEVERITY=""
WT_REBASE_CONFLICT_REPORT_PATH=""
WT_REBASE_CONFLICT_REPORT_PATH_SET=0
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
      --expect)            EXPECT="${2:-}"; shift 2 ;;
      --to)                TO="${2:-}"; shift 2 ;;
      --current-wave)      IMPL_CURRENT_WAVE="${2:-}"; shift 2 ;;
      --total-waves)       IMPL_TOTAL_WAVES="${2:-}"; shift 2 ;;
      --task-id)           WT_TASK_ID="${2:-}"; shift 2 ;;
      --branch)            WT_BRANCH="${2:-}"; shift 2 ;;
      --path)              WT_PATH="${2:-}"; shift 2 ;;
      --stage)             WT_STAGE="${2:-}"; shift 2 ;;
      --verifier-severity) WT_SEVERITY="${2:-}"; shift 2 ;;
      --rebase-conflict-report-path)
        WT_REBASE_CONFLICT_REPORT_PATH="${2:-}"
        WT_REBASE_CONFLICT_REPORT_PATH_SET=1
        shift 2
        ;;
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

  set-implementation-meta)
    if [[ -z "$IMPL_CURRENT_WAVE" || -z "$IMPL_TOTAL_WAVES" ]]; then
      echo "Uso: hspec-state.sh set-implementation-meta --current-wave <n> --total-waves <n>" >&2
      exit 2
    fi
    if ! [[ "$IMPL_CURRENT_WAVE" =~ ^[0-9]+$ ]] || ! [[ "$IMPL_TOTAL_WAVES" =~ ^[0-9]+$ ]]; then
      echo "Erro: --current-wave e --total-waves devem ser inteiros não-negativos" >&2
      exit 2
    fi
    TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    TMP="$(mktemp "${TASK_STATE}.XXXXXX")"
    jq \
      --argjson cw "$IMPL_CURRENT_WAVE" \
      --argjson tw "$IMPL_TOTAL_WAVES" \
      --arg ts "$TS" \
      '
        .implementation = (.implementation // {worktrees: []})
        | .implementation.current_wave = $cw
        | .implementation.total_waves = $tw
        | .implementation.worktrees = (.implementation.worktrees // [])
        | .implementation.updated_at = $ts
        | .updated_at = $ts
      ' \
      "$TASK_STATE" > "$TMP"
    mv "$TMP" "$TASK_STATE"
    ;;

  upsert-worktree)
    if [[ -z "$WT_TASK_ID" || -z "$WT_BRANCH" || -z "$WT_PATH" || -z "$WT_STAGE" ]]; then
      echo "Uso: hspec-state.sh upsert-worktree --task-id <id> --branch <b> --path <p> --stage <s> [--verifier-severity <sev>] [--rebase-conflict-report-path <path>]" >&2
      exit 2
    fi
    if ! is_valid_worktree_stage "$WT_STAGE"; then
      echo "Erro: stage inválido '$WT_STAGE'. Valores válidos: $(worktree_stages_pretty)" >&2
      exit 13
    fi
    if [[ "$WT_STAGE" == "blocked_on_rebase_conflict" ]]; then
      if [[ "$WT_REBASE_CONFLICT_REPORT_PATH_SET" != "1" || -z "$WT_REBASE_CONFLICT_REPORT_PATH" ]]; then
        echo "Erro: stage 'blocked_on_rebase_conflict' exige --rebase-conflict-report-path <path> não-vazio (decisão #7, T-08)" >&2
        exit 13
      fi
    fi
    TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    TMP="$(mktemp "${TASK_STATE}.XXXXXX")"
    jq \
      --arg tid "$WT_TASK_ID" \
      --arg br "$WT_BRANCH" \
      --arg pa "$WT_PATH" \
      --arg st "$WT_STAGE" \
      --arg sev "$WT_SEVERITY" \
      --arg rcp "$WT_REBASE_CONFLICT_REPORT_PATH" \
      --argjson rcp_set "$WT_REBASE_CONFLICT_REPORT_PATH_SET" \
      --arg ts "$TS" \
      '
        .implementation = (.implementation // {worktrees: []})
        | .implementation.worktrees = (.implementation.worktrees // [])
        | (.implementation.worktrees | map(.task_id) | index($tid)) as $idx
        | if $idx == null then
            .implementation.worktrees += [{
              task_id: $tid,
              branch: $br,
              path: $pa,
              stage: $st,
              verifier_severity: (if $sev == "" then null else $sev end),
              rebase_conflict_report_path: (if $rcp_set == 1 and $rcp != "" then $rcp else null end),
              executor_started_at: $ts,
              last_update_at: $ts
            }]
          else
            .implementation.worktrees[$idx].branch = $br
            | .implementation.worktrees[$idx].path = $pa
            | .implementation.worktrees[$idx].stage = $st
            | (if $sev != "" then .implementation.worktrees[$idx].verifier_severity = $sev else . end)
            | (if $rcp_set == 1 then .implementation.worktrees[$idx].rebase_conflict_report_path = (if $rcp == "" then null else $rcp end) else .implementation.worktrees[$idx].rebase_conflict_report_path = (.implementation.worktrees[$idx].rebase_conflict_report_path // null) end)
            | .implementation.worktrees[$idx].last_update_at = $ts
          end
        | .implementation.updated_at = $ts
        | .updated_at = $ts
      ' \
      "$TASK_STATE" > "$TMP"
    mv "$TMP" "$TASK_STATE"
    ;;

  set-worktree-stage)
    if [[ -z "$WT_TASK_ID" || -z "$WT_STAGE" ]]; then
      echo "Uso: hspec-state.sh set-worktree-stage --task-id <id> --stage <s> [--verifier-severity <sev>] [--rebase-conflict-report-path <path>]" >&2
      exit 2
    fi
    if ! is_valid_worktree_stage "$WT_STAGE"; then
      echo "Erro: stage inválido '$WT_STAGE'. Valores válidos: $(worktree_stages_pretty)" >&2
      exit 13
    fi
    if [[ "$WT_STAGE" == "blocked_on_rebase_conflict" ]]; then
      if [[ "$WT_REBASE_CONFLICT_REPORT_PATH_SET" != "1" || -z "$WT_REBASE_CONFLICT_REPORT_PATH" ]]; then
        echo "Erro: stage 'blocked_on_rebase_conflict' exige --rebase-conflict-report-path <path> não-vazio (decisão #7, T-08)" >&2
        exit 13
      fi
    fi
    EXISTS="$(jq -r --arg tid "$WT_TASK_ID" '
      (.implementation.worktrees // []) | map(.task_id) | index($tid) // "missing"
    ' "$TASK_STATE")"
    if [[ "$EXISTS" == "missing" ]]; then
      echo "Erro: nenhuma entrada de worktree encontrada para task_id='$WT_TASK_ID' em .implementation.worktrees" >&2
      exit 14
    fi
    CURRENT_STAGE="$(jq -r --arg tid "$WT_TASK_ID" '
      (.implementation.worktrees // []) | map(select(.task_id == $tid)) | .[0].stage // ""
    ' "$TASK_STATE")"
    if ! is_legal_worktree_stage_transition "$CURRENT_STAGE" "$WT_STAGE"; then
      legal_pretty="$(legal_worktree_stage_transitions "$CURRENT_STAGE")"
      [[ -z "$legal_pretty" ]] && legal_pretty="(nenhuma; stage terminal)"
      echo "Transição de stage de worktree ilegal: $CURRENT_STAGE → $WT_STAGE. Transições legais a partir de $CURRENT_STAGE: $legal_pretty" >&2
      exit 15
    fi
    TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    TMP="$(mktemp "${TASK_STATE}.XXXXXX")"
    jq \
      --arg tid "$WT_TASK_ID" \
      --arg st "$WT_STAGE" \
      --arg sev "$WT_SEVERITY" \
      --arg rcp "$WT_REBASE_CONFLICT_REPORT_PATH" \
      --argjson rcp_set "$WT_REBASE_CONFLICT_REPORT_PATH_SET" \
      --arg ts "$TS" \
      '
        (.implementation.worktrees | map(.task_id) | index($tid)) as $idx
        | .implementation.worktrees[$idx].stage = $st
        | (if $sev != "" then .implementation.worktrees[$idx].verifier_severity = $sev else . end)
        | (if $rcp_set == 1 then .implementation.worktrees[$idx].rebase_conflict_report_path = (if $rcp == "" then null else $rcp end) else . end)
        | .implementation.worktrees[$idx].last_update_at = $ts
        | .implementation.updated_at = $ts
        | .updated_at = $ts
      ' \
      "$TASK_STATE" > "$TMP"
    mv "$TMP" "$TASK_STATE"
    ;;

  read-implementation)
    jq '.implementation // {current_wave: null, total_waves: null, worktrees: []}' "$TASK_STATE"
    ;;

  *)
    echo "Erro: subcomando desconhecido: $SUBCMD" >&2
    exit 2
    ;;
esac
