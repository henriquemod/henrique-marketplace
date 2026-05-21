#!/usr/bin/env bash
# hspec commit run — wrapper around `git commit` for hspec workflows.
#
# Single structured entry point (Conventional Commits, NO Spec-* trailers):
#
#   hspec commit run --stage <stage> [--type <type>] --subject "<text>" \
#                  [--body "<inline>" | --body-file <path>] [--plan-task T-NN+] \
#                  [--slug <slug>]
#
# Behavior:
#   - --subject must already be a full Conventional Commits header. The script
#     does NOT prefix slug/type; it only normalizes whitespace and validates.
#   - Body source priority: --body > --body-file > default
#     .hspec/tasks/<slug>/.commit-bodies/<stage>.md > empty (legal).
#   - No trailers are emitted. No "Spec-Task" / "Spec-Stage" / "Spec-Plan-Task".
#   - State transitions still flow through hspec-state.sh (unchanged).
#   - Slug resolution: if --slug is provided, it bypasses reading active_task
#     from .hspec/state.json. Required for the archive stage, which is committed
#     AFTER active_task has been cleared (see hspec-audit SKILL.md Step 5 / B.5).
#
# Forbidden flags (anywhere): --amend, --no-verify, --no-gpg-sign, -c.
#
# Exit codes:
#   2  = usage / forbidden flag / missing required flag
#   3  = jq missing
#   4  = no .hspec/
#   5  = state.json missing/invalid
#   6  = no active task
#   7  = not inside a git work tree
#   20 = invalid --type
#   21 = invalid --subject (length / period / leak / forbidden token)
#   22 = invalid body (H2 / too many bullets / filename-like bullet / missing required)
#   23 = unknown --stage
#   24 = no staged files

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"
# shellcheck source=lib/hspec_commit.sh
source "$SCRIPT_DIR/lib/hspec_commit.sh"

usage() {
  cat >&2 <<'EOF'
Uso:
  hspec commit run --stage <stage> [--type <type>] --subject "<conventional commits header>" \
                 [--body "<inline>" | --body-file <arquivo>] [--plan-task T-NN+] \
                 [--slug <slug>]

Stages válidos: new-task, grill, create-plan, plan, implement-plan, implement,
                audit, debrief, archive, update-ticket, pr-review, nuke, open-ticket.
Flags proibidas: --amend, --no-verify, --no-gpg-sign, -c.

Notas:
  - Stage os arquivos exatos com `git add ...` antes do commit. O script NÃO
    faz auto-stage; se o índice estiver vazio, sai 24 com orientação explícita.
  - O --subject deve ser o header Conventional Commits completo
    (ex.: "feat(commits): refactor body validator"). O script NÃO injeta
    type/slug automaticamente.
  - Sem trailers Spec-*. Sem prefixo [hspec/<slug>].
  - Se nenhum --body / --body-file for fornecido e existir
    .hspec/tasks/<slug>/.commit-bodies/<stage>.md, ele é usado como body.
  - --slug é opcional; quando omitido, o slug vem de .hspec/state.json
    (active_task). Use --slug=<slug> no stage 'archive', em que active_task
    já foi limpo antes do commit.
EOF
}

# ---------- forbidden-flag sweep over all args ----------
for arg in "$@"; do
  case "$arg" in
    --amend|--no-verify|--no-gpg-sign|-c)
      echo "Erro: Flag não permitida: $arg" >&2
      exit 2
      ;;
  esac
done

if [[ $# -eq 0 ]]; then
  usage
  exit 2
fi

# ---------- argument parsing ----------
STAGE=""
TYPE=""
SUBJECT=""
BODY_INLINE=""
BODY_FILE=""
BODY_INLINE_SET=0
PLAN_TASK=""
TYPE_EXPLICIT=0
SLUG_OVERRIDE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --stage=*)      STAGE="${1#*=}"; shift ;;
    --stage)        [[ $# -ge 2 ]] || { echo "Erro: --stage requer valor" >&2; exit 2; }; STAGE="$2"; shift 2 ;;
    --type=*)       TYPE="${1#*=}"; TYPE_EXPLICIT=1; shift ;;
    --type)         [[ $# -ge 2 ]] || { echo "Erro: --type requer valor" >&2; exit 2; }; TYPE="$2"; TYPE_EXPLICIT=1; shift 2 ;;
    --subject=*)    SUBJECT="${1#*=}"; shift ;;
    --subject)      [[ $# -ge 2 ]] || { echo "Erro: --subject requer valor" >&2; exit 2; }; SUBJECT="$2"; shift 2 ;;
    --body=*)       BODY_INLINE="${1#*=}"; BODY_INLINE_SET=1; shift ;;
    --body)         [[ $# -ge 2 ]] || { echo "Erro: --body requer valor" >&2; exit 2; }; BODY_INLINE="$2"; BODY_INLINE_SET=1; shift 2 ;;
    --body-file=*)  BODY_FILE="${1#*=}"; shift ;;
    --body-file)    [[ $# -ge 2 ]] || { echo "Erro: --body-file requer valor" >&2; exit 2; }; BODY_FILE="$2"; shift 2 ;;
    --plan-task=*)  PLAN_TASK="${1#*=}"; shift ;;
    --plan-task)    [[ $# -ge 2 ]] || { echo "Erro: --plan-task requer valor" >&2; exit 2; }; PLAN_TASK="$2"; shift 2 ;;
    --slug=*)       SLUG_OVERRIDE="${1#*=}"; shift ;;
    --slug)         [[ $# -ge 2 ]] || { echo "Erro: --slug requer valor" >&2; exit 2; }; SLUG_OVERRIDE="$2"; shift 2 ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "Erro: argumento desconhecido: $1" >&2
      usage
      exit 2
      ;;
  esac
done

# ---------- git work tree check ----------
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Erro: não está dentro de um repositório git" >&2
  exit 7
fi

# ---------- staged-index preflight ----------
if git diff --cached --quiet --exit-code; then
  echo "Erro: nenhum arquivo staged no índice" >&2
  hspec_pedagogical_error 24 "nenhum arquivo staged; rode git add nos arquivos exatos antes de re-invocar o commit"
  exit 24
fi

# ---------- helper: resolve active slug from .hspec/state.json ----------
resolve_active_slug() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "Erro: jq é necessário" >&2
    exit 3
  fi
  local hspec_root state_file slug
  hspec_root="$(find_hspec_root)" || { echo "Erro: nenhum diretório .hspec/ encontrado a partir de $(pwd)" >&2; exit 4; }
  state_file="$hspec_root/.hspec/state.json"
  if [[ ! -f "$state_file" ]]; then
    echo "Erro: $state_file não encontrado" >&2
    exit 5
  fi
  slug="$(jq -r '.active_task // empty' "$state_file" 2>/dev/null || true)"
  if [[ -z "$slug" || "$slug" == "null" ]]; then
    echo "Erro: nenhuma tarefa ativa em $state_file" >&2
    exit 6
  fi
  echo "$slug"
}

# ---------- validate --stage ----------
case "$STAGE" in
  new-task|grill|create-plan|plan|implement-plan|implement|audit|debrief|archive|update-ticket|pr-review|nuke|open-ticket) ;;
  "")
    echo "Erro: --stage é obrigatório" >&2
    hspec_pedagogical_error 23 "stage ausente; informe --stage=<grill|create-plan|plan|implement-plan|implement|audit|debrief|new-task|archive|update-ticket|pr-review|nuke|open-ticket>"
    exit 23
    ;;
  *)
    echo "Erro: stage desconhecido: $STAGE" >&2
    hspec_pedagogical_error 23 "stages válidos: new-task, grill, create-plan, plan, implement-plan, implement, audit, debrief, archive, update-ticket, pr-review, nuke, open-ticket"
    exit 23
    ;;
esac

if [[ -z "$SUBJECT" ]]; then
  echo "Erro: --subject é obrigatório" >&2
  exit 2
fi

if [[ $BODY_INLINE_SET -eq 1 && -n "$BODY_FILE" ]]; then
  echo "Erro: use --body OU --body-file, não ambos" >&2
  exit 2
fi

if [[ -n "$SLUG_OVERRIDE" ]]; then
  SLUG="$SLUG_OVERRIDE"
else
  SLUG="$(resolve_active_slug)"
fi
export HSPEC_TASK_SLUG="$SLUG"

# ---------- derive/validate type (informational; not injected into subject) ----------
if [[ $TYPE_EXPLICIT -eq 0 || -z "$TYPE" ]]; then
  TYPE="$(hspec_stage_default_type "$STAGE")"
fi

if [[ -n "$TYPE" ]]; then
  VALID_TYPES="$(hspec_valid_types)"
  type_ok=0
  for t in $VALID_TYPES; do
    if [[ "$t" == "$TYPE" ]]; then type_ok=1; break; fi
  done
  if [[ $type_ok -eq 0 ]]; then
    echo "Erro: --type inválido: '$TYPE'. Válidos: $VALID_TYPES" >&2
    hspec_pedagogical_error 20 "type inválido; escolha um dos: $VALID_TYPES"
    exit 20
  fi
fi

# ---------- normalize + validate subject ----------
FINAL_SUBJECT="$(hspec_build_subject "$SUBJECT")"
if ! hspec_validate_subject "$FINAL_SUBJECT"; then
  hspec_pedagogical_error 21 "subject final: $FINAL_SUBJECT"
  exit 21
fi

# ---------- resolve body source ----------
TMP_BODY="$(mktemp)"
TMP_MSG="$(mktemp)"
trap 'rm -f "$TMP_BODY" "$TMP_MSG"' EXIT

DEFAULT_BODY_FILE=""
if HSPEC_ROOT="$(find_hspec_root 2>/dev/null)"; then
  DEFAULT_BODY_FILE="$HSPEC_ROOT/.hspec/tasks/$SLUG/.commit-bodies/$STAGE.md"
fi

BODY_RESOLVED=""
if [[ $BODY_INLINE_SET -eq 1 ]]; then
  printf '%s' "$BODY_INLINE" > "$TMP_BODY"
  BODY_RESOLVED="inline"
elif [[ -n "$BODY_FILE" ]]; then
  if [[ ! -f "$BODY_FILE" ]]; then
    echo "Erro: --body-file não encontrado: $BODY_FILE" >&2
    exit 22
  fi
  cat "$BODY_FILE" > "$TMP_BODY"
  BODY_RESOLVED="file:$BODY_FILE"
elif [[ -n "$DEFAULT_BODY_FILE" && -f "$DEFAULT_BODY_FILE" ]]; then
  cat "$DEFAULT_BODY_FILE" > "$TMP_BODY"
  BODY_RESOLVED="default:$DEFAULT_BODY_FILE"
else
  : > "$TMP_BODY"
  BODY_RESOLVED="empty"
fi

# ---------- validate body ----------
if ! hspec_validate_body "$TMP_BODY"; then
  hspec_pedagogical_error 22 "body source: $BODY_RESOLVED"
  exit 22
fi

# ---------- compose final commit message (no trailers) ----------
BODY_CONTENT="$(cat "$TMP_BODY")"
if [[ -n "$BODY_CONTENT" ]]; then
  printf '%s\n\n%s\n' "$FINAL_SUBJECT" "$BODY_CONTENT" > "$TMP_MSG"
else
  printf '%s\n' "$FINAL_SUBJECT" > "$TMP_MSG"
fi

git commit -F "$TMP_MSG"

# ---------- post-commit dirty-tree warning (state-transition surface preserved) ----------
LEFTOVER="$(git status --porcelain || true)"
if [[ -n "$LEFTOVER" ]]; then
  {
    echo ""
    echo "===================================================================="
    echo "Aviso: working tree ainda contém arquivos pendentes após o commit"
    echo "--------------------------------------------------------------------"
    echo "Arquivos pendentes (git status --porcelain):"
    echo "$LEFTOVER" | sed 's/^/  /'
    echo ""
    echo "Re-staging necessário: rode 'git add <arquivos>' e re-invoque"
    echo "hspec commit run --stage ${STAGE} ... para cobrir o restante."
    echo "NÃO use git commit direto — re-invoque hspec commit run."
    echo "===================================================================="
  } >&2
fi

# ---------- post-commit morpheus sync (best-effort, decision #14) ----------
# Index freshness is the choke-point invariant: every hspec mutation flows
# through this script, so wiring `morpheus sync` here covers codex
# apply_patch, manual merges, and any path that escapes Claude Code
# PostToolUse hooks. The commit has ALREADY succeeded; sync is a freshness
# optimization, not a correctness gate — never fail the script if sync
# fails. `hspec doctor` is the upstream install gate; we silently skip when
# morpheus is absent so this script remains useful even outside doctor's
# umbrella.
if [[ -z "${HSPEC_COMMIT_SKIP_MORPHEUS_SYNC:-}" ]] && command -v morpheus >/dev/null 2>&1; then
  if ! morpheus sync >/dev/null 2>/dev/null; then
    printf 'warning: morpheus sync failed (best-effort); index may be stale — run "morpheus sync" manually or "hspec doctor" to diagnose\n' >&2
  fi
fi

exit 0
