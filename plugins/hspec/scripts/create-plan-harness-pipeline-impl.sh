#!/usr/bin/env bash
# create-plan-harness-pipeline-impl.sh — orchestration shim do hspec-create-plan.
# Roda ate 3 iteracoes do loop "harness gera PLAN.md -> codex revisa -> veredito".
# Sentinelas em stdout: PASS, BLOCK, CAP_EXHAUSTED. Toda chatter vai para stderr.
# NUNCA imprime conteudo do PLAN.md em stdout (apenas paths emitidos pelos
# subcomandos hspec, que ja sao caminhos de artefato).
#
# Uso:
#   create-plan-harness-pipeline-impl.sh OUTPUT_PLAN_PATH REVIEWS_DIR [--phase PHASE_SLUG]
#
# Exit codes:
#   0 PASS | 2 usage | 4 DEEPSEEK_API_KEY ausente | 7 BLOCK | 8 CAP_EXHAUSTED
#   outros: propagados de `hspec harness run` / `hspec research dispatch codex`.

set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"
# shellcheck source=lib/create-plan-harness-briefings.sh
source "$SCRIPT_DIR/lib/create-plan-harness-briefings.sh"

usage() {
  cat >&2 <<'EOF'
Uso:
  create-plan-harness-pipeline-impl.sh OUTPUT_PLAN_PATH REVIEWS_DIR [--phase PHASE_SLUG]

Sentinelas stdout: PASS | BLOCK | CAP_EXHAUSTED.
Exit codes: 0=PASS, 2=usage, 4=DEEPSEEK_API_KEY ausente, 7=BLOCK, 8=CAP_EXHAUSTED.
EOF
}

# ---------- argument parsing ----------
PHASE_SLUG=""
POS_ARGS=()
i=1
while [[ $i -le $# ]]; do
  arg="${!i}"
  case "$arg" in
    --phase)
      i=$((i + 1))
      if [[ $i -gt $# ]]; then
        echo "Erro: flag --phase requer valor" >&2
        usage
        exit 2
      fi
      PHASE_SLUG="${!i}"
      ;;
    -h|--help)
      usage
      exit 2
      ;;
    *)
      POS_ARGS+=("$arg")
      ;;
  esac
  i=$((i + 1))
done

if [[ ${#POS_ARGS[@]} -ne 2 ]]; then
  usage
  exit 2
fi

OUTPUT_PLAN_PATH="${POS_ARGS[0]}"
REVIEWS_DIR="${POS_ARGS[1]}"

# ---------- env validation ----------
if [[ -z "${DEEPSEEK_API_KEY:-}" ]]; then
  echo "Erro: variavel de ambiente DEEPSEEK_API_KEY nao definida; exporte-a antes de rodar a pipeline." >&2
  exit 4
fi

# ---------- resolve active task ----------
HSPEC_ROOT="$(find_hspec_root)" || die "diretorio .hspec/ nao encontrado a partir de $(pwd)" 2
ROOT_STATE="$HSPEC_ROOT/.hspec/state.json"
if [[ ! -f "$ROOT_STATE" ]]; then
  die "$ROOT_STATE nao encontrado" 2
fi
TASK_SLUG="$(jq -r '.active_task // empty' "$ROOT_STATE" 2>/dev/null || true)"
if [[ -z "$TASK_SLUG" || "$TASK_SLUG" == "null" ]]; then
  die "nenhuma task ativa em $ROOT_STATE" 2
fi

case "$OUTPUT_PLAN_PATH" in
  /*) ;;
  *) OUTPUT_PLAN_PATH="$HSPEC_ROOT/$OUTPUT_PLAN_PATH" ;;
esac

case "$REVIEWS_DIR" in
  /*) ;;
  *) REVIEWS_DIR="$HSPEC_ROOT/$REVIEWS_DIR" ;;
esac

mkdir -p "$REVIEWS_DIR"

PREV_PLAN=""
PREV_REVIEW=""

normalize_plan_artifact() {
  local plan_path="$1"
  local tmp
  tmp="$(mktemp -t cpp-plan-normalized.XXXXXX)"
  if ! python - "$plan_path" "$tmp" <<'PY'
import re
import sys
from pathlib import Path

src = Path(sys.argv[1])
dst = Path(sys.argv[2])
text = src.read_text(encoding="utf-8")
if text.startswith("\ufeff"):
    text = text[1:]

frontmatter_re = re.compile(r"\A---[ \t]*\r?\n")
task_re = re.compile(r"<task\b")

def is_plan(candidate: str) -> bool:
    candidate = candidate.lstrip("\ufeff").strip()
    return bool(frontmatter_re.match(candidate)) and bool(task_re.search(candidate))

candidates = []

if is_plan(text):
    candidates.append(text)

fence_re = re.compile(r"```[^\n`]*\r?\n(.*?)\r?\n```", re.DOTALL)
for match in fence_re.finditer(text):
    block = match.group(1)
    if is_plan(block):
        candidates.append(block)

for match in re.finditer(r"(?m)^---[ \t]*\r?$", text):
    block = text[match.start():]
    if is_plan(block):
        candidates.append(block)

if not candidates:
    print(
        "normalizacao PLAN.md: nenhum candidato com frontmatter inicial e bloco <task> encontrado",
        file=sys.stderr,
    )
    sys.exit(1)

normalized = candidates[0].lstrip("\ufeff").strip()
dst.write_text(normalized.rstrip() + "\n", encoding="utf-8")
PY
  then
    rm -f "$tmp"
    return 1
  fi
  mv "$tmp" "$plan_path"
}

write_synthetic_revise_review() {
  local review_path="$1"
  local problem_path="$2"
  local summary
  summary="$(sed -n '1p' "$problem_path" | cut -c1-240)"
  if [[ -z "$summary" ]]; then
    summary="PLAN.md invalido antes da revisao Codex"
  fi
  jq -n \
    --arg summary "$summary" \
    --rawfile problem "$problem_path" \
    '{
      verdict: "REVISE",
      summary: $summary,
      issues: [
        {
          severity: "major",
          location: "global",
          problem: $problem,
          evidence: "create-plan-harness-pipeline normalize_plan_artifact + hspec plan extract --validate-only",
          suggested_fix: "Reemitir somente o PLAN.md cru: frontmatter YAML iniciando com --- no primeiro byte, sem fences, preambulo ou epilogo."
        }
      ]
    }' >"$review_path"
}

for iteration in 1 2 3; do
  echo "[pipeline] iteracao ${iteration}/3 — harness deepseek gerando PLAN.md em $OUTPUT_PLAN_PATH" >&2

  briefing="$(mktemp -t cpp-harness-brief.XXXXXX)"
  if ! build_harness_plan_briefing "$TASK_SLUG" "$PHASE_SLUG" "$iteration" "$OUTPUT_PLAN_PATH" "$PREV_PLAN" "$PREV_REVIEW" >"$briefing"; then
    echo "Erro: falha ao montar briefing do harness (iteracao $iteration)" >&2
    rm -f "$briefing"
    exit 1
  fi

  set +e
  hspec harness run deepseek "$briefing" >/dev/null
  rc=$?
  set -e
  rm -f "$briefing"
  if [[ $rc -ne 0 ]]; then
    echo "Erro: hspec harness run deepseek falhou (iteracao $iteration, exit $rc)" >&2
    exit "$rc"
  fi

  iter_dir="$REVIEWS_DIR/iter-${iteration}"
  mkdir -p "$iter_dir"
  if [[ ! -f "$OUTPUT_PLAN_PATH" ]]; then
    echo "Erro: harness nao gravou PLAN.md em $OUTPUT_PLAN_PATH (iteracao $iteration)" >&2
    exit 1
  fi

  norm_err="$(mktemp -t cpp-plan-normalize-err.XXXXXX)"
  set +e
  normalize_plan_artifact "$OUTPUT_PLAN_PATH" 2>"$norm_err"
  norm_rc=$?
  set -e

  validate_err="$(mktemp -t cpp-plan-validate-err.XXXXXX)"
  set +e
  hspec plan extract --validate-only "$OUTPUT_PLAN_PATH" >/dev/null 2>"$validate_err"
  validate_rc=$?
  set -e

  cp "$OUTPUT_PLAN_PATH" "$iter_dir/plan.md"

  if [[ $norm_rc -ne 0 || $validate_rc -ne 0 ]]; then
    problem_tmp="$(mktemp -t cpp-plan-synthetic-review.XXXXXX)"
    if [[ $norm_rc -ne 0 ]]; then
      cat "$norm_err" >>"$problem_tmp"
    fi
    if [[ $validate_rc -ne 0 ]]; then
      if [[ -s "$problem_tmp" ]]; then
        printf '\n' >>"$problem_tmp"
      fi
      cat "$validate_err" >>"$problem_tmp"
    fi
    write_synthetic_revise_review "$iter_dir/review.json" "$problem_tmp"
    rm -f "$norm_err" "$validate_err" "$problem_tmp"

    echo "[pipeline] iteracao ${iteration}: PLAN.md invalido antes do Codex — REVISE sintetico." >&2
    PREV_PLAN="$OUTPUT_PLAN_PATH"
    PREV_REVIEW="$iter_dir/review.json"
    continue
  fi
  rm -f "$norm_err" "$validate_err"

  echo "[pipeline] iteracao ${iteration}/3 — codex revisando PLAN.md" >&2
  review_briefing="$(mktemp -t cpp-codex-brief.XXXXXX)"
  if ! build_codex_review_briefing "$OUTPUT_PLAN_PATH" "$TASK_SLUG" "$iteration" >"$review_briefing"; then
    echo "Erro: falha ao montar briefing de review codex (iteracao $iteration)" >&2
    rm -f "$review_briefing"
    exit 1
  fi

  set +e
  review_path="$(hspec research dispatch --strict codex "$review_briefing")"
  rc=$?
  set -e
  rm -f "$review_briefing"
  if [[ $rc -ne 0 ]]; then
    echo "Erro: hspec research dispatch codex falhou (iteracao $iteration, exit $rc)" >&2
    exit "$rc"
  fi
  # `hspec research dispatch` pode emitir varias linhas; pegamos a ultima (path).
  review_path="$(printf '%s\n' "$review_path" | tail -n1)"
  if [[ ! -f "$review_path" ]]; then
    echo "Erro: artefato de review codex nao encontrado em '$review_path' (iteracao $iteration)" >&2
    exit 1
  fi
  cp "$review_path" "$iter_dir/review.json"

  # ---------- verdict validation ----------
  set +e
  hspec research verdict "$iter_dir/review.json" >/dev/null 2>&1
  verdict_rc=$?
  set -e

  if [[ $verdict_rc -ne 0 ]]; then
    echo "[pipeline] iteracao ${iteration}: hspec research verdict retornou $verdict_rc — tratando como REVISE." >&2
    verdict="REVISE"
  else
    verdict="$(jq -r '.verdict // empty' "$iter_dir/review.json" 2>/dev/null || true)"
    if [[ -z "$verdict" ]]; then
      echo "[pipeline] iteracao ${iteration}: review.json sem campo .verdict — tratando como REVISE." >&2
      verdict="REVISE"
    fi
  fi

  case "$verdict" in
    PASS)
      echo "[pipeline] iteracao ${iteration}: PASS — encerrando." >&2
      printf '%s\n' "PASS"
      exit 0
      ;;
    BLOCK)
      echo "[pipeline] iteracao ${iteration}: BLOCK — issues:" >&2
      jq -r '.issues // [] | .[] | "- " + (.severity // "?") + ": " + (.summary // .message // (tostring))' \
        "$iter_dir/review.json" >&2 2>/dev/null || true
      printf '%s\n' "BLOCK"
      exit 7
      ;;
    REVISE|*)
      echo "[pipeline] iteracao ${iteration}: REVISE — alimentando proxima iteracao." >&2
      PREV_PLAN="$OUTPUT_PLAN_PATH"
      PREV_REVIEW="$iter_dir/review.json"
      ;;
  esac
done

echo "[pipeline] 3 iteracoes esgotadas sem PASS. Sumarios acumulados:" >&2
for iteration in 1 2 3; do
  rj="$REVIEWS_DIR/iter-${iteration}/review.json"
  [[ -f "$rj" ]] || continue
  echo "--- iter-${iteration} ---" >&2
  jq -r '"verdict: " + (.verdict // "?"), (.issues // [] | .[] | "- " + (.severity // "?") + ": " + (.summary // .message // (tostring)))' \
    "$rj" >&2 2>/dev/null || true
done
printf '%s\n' "CAP_EXHAUSTED"
exit 8
