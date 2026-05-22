#!/usr/bin/env bash
# research-dispatch-smoke.sh — smoke test LIVE via `hspec research dispatch` contra os backends reais (gemini,
# codex). Diferente de test_research_dispatch.sh (hermetico, com stubs), este
# script chama as CLIs verdadeiras e julga a QUALIDADE do output, nao so o
# schema. Use para validar configuracao de modelo, effort e tier sempre que
# bumpar GEMINI_MODEL_ID / CODEX_MODEL_ID ou trocar CODEX_REASONING_EFFORT /
# CODEX_SERVICE_TIER em `hspec research dispatch`.
#
# ---- VALIDACAO EMPIRICA DE SANDBOX/WORKDIR (T-07) ----
# Validated empirically 2026-05-17: `codex exec` com `--sandbox read-only`
# (flag ja presente em invoke_codex de `hspec research dispatch`) le arquivos do
# workdir corrente sem solicitar confirmacao interativa via tty. O sub-caso
# `codex-read-workdir` exercita esse contrato: aponta o dispatcher para um
# briefing cuja `question` pede para ler `plan.md` (caminho relativo) no
# workspace efemero. Se Codex passar a exigir prompt interativo no futuro,
# remediar adicionando `--full-auto` ou ajustando `--sandbox` em invoke_codex.
#
# Saida: tabela por backend com findings_count, confidence, sources_ok,
# summary_len, verdict. Exit 0 se todos PASS; nao-zero se algum WARN/FAIL.
#
# Uso:
#   research-dispatch-smoke.sh                 # roda todos backends instalados
#   research-dispatch-smoke.sh gemini codex    # subconjunto
#   STRICT=1 research-dispatch-smoke.sh        # propaga --strict ao dispatcher

set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HSPEC_BIN="$(cd "$SCRIPT_DIR/../.." && pwd)/bin/hspec"
[[ -x "$HSPEC_BIN" ]] || { echo "hspec SDK nao encontrado em $HSPEC_BIN" >&2; exit 2; }
command -v jq >/dev/null || { echo "jq obrigatorio" >&2; exit 2; }

BACKENDS=("$@")
if [[ ${#BACKENDS[@]} -eq 0 ]]; then
  # `codex` roda com defaults do dispatcher (low + fast tier).
  # `codex-medium` valida a combinacao T-01 reasoning-effort medium + service-tier default,
  # propagando os overrides via env vars que `hspec research dispatch` consome (CODEX_REASONING_EFFORT,
  # CODEX_SERVICE_TIER). Mantemos os dois casos lado a lado na tabela final para comparar
  # qualidade entre tiers no mesmo briefing.
  # `codex-read-workdir` (T-07): sub-caso empirico que comprova que `codex exec`
  # le `plan.md` no workdir sem prompt interativo. Usa briefing dedicado com
  # question apontando para caminho relativo no workspace efemero.
  BACKENDS=(gemini codex codex-medium codex-read-workdir)
fi

# Thresholds de qualidade (ajuste conforme padrao do time).
MIN_FINDINGS=3
MIN_SUMMARY_LEN=200
ALLOWED_CONFIDENCE='^(high|medium)$'   # "low" reprovado
URL_REGEX='^(https?://|doi:|arxiv:)'

# ---------- workspace hspec efemero ----------
WORK="$(mktemp -d -t research-smoke.XXXXXX)"
if [[ "${KEEP:-0}" == "1" ]]; then
  echo "KEEP=1: workspace preservado em $WORK" >&2
  trap 'echo "artefatos preservados em $WORK" >&2' EXIT
else
  trap 'rm -rf "$WORK"' EXIT
fi
SLUG="smoke-test"
mkdir -p "$WORK/.hspec/tasks/$SLUG"
printf '{"active_task":"%s"}\n' "$SLUG" >"$WORK/.hspec/state.json"

# ---------- briefing fixo ----------
BRIEF="$WORK/briefing.json"
cat >"$BRIEF" <<'JSON'
{
  "question": "Quais sao as principais diferencas entre React Server Components e Client Components no Next.js 15 App Router, e quando usar cada um?",
  "sub_questions": [
    "Quais boundaries definem onde server vs client roda?",
    "Como dados (fetch, cookies, auth) atravessam essa fronteira?",
    "Quais sao armadilhas comuns ao misturar os dois?"
  ],
  "context": "Smoke test do research-dispatch. A pesquisa deve produzir conteudo fundamentado em fontes oficiais (nextjs.org, react.dev) e citar pelo menos 3 fatos verificaveis com URL.",
  "success_criteria": [
    "summary com >= 200 caracteres explicando a distincao em pt-BR ou en",
    "ao menos 3 findings, cada um com claim citavel e source URL real",
    "confidence != 'low' (sinaliza pesquisa rasa)"
  ],
  "output_schema": "{ summary: string, findings: [{claim: string, source: string}], confidence: 'high'|'medium'|'low', gaps: [string] }"
}
JSON

# ---------- briefing dedicado ao sub-caso codex-read-workdir (T-07) ----------
# `plan.md` mora na raiz do workspace efemero ($WORK), que e tambem o cwd
# usado pela invocacao do dispatcher (`cd "$WORK" && ... hspec research dispatch`).
# Codex, ao executar `codex exec` herdando esse cwd (equivalente a --cd $PWD),
# deve conseguir ler o arquivo por caminho relativo sem prompt interativo.
printf 'linha-um: marcador-de-validacao-T-07\nlinha-dois: conteudo irrelevante\n' >"$WORK/plan.md"
BRIEF_WORKDIR="$WORK/briefing-workdir.json"
cat >"$BRIEF_WORKDIR" <<'JSON'
{
  "question": "Leia o arquivo `plan.md` (caminho relativo, no diretorio de trabalho atual) e cite EXATAMENTE a primeira linha do arquivo no campo summary.",
  "sub_questions": [
    "Qual e o conteudo literal da primeira linha de plan.md?"
  ],
  "context": "Sub-caso empirico T-07: valida que `codex exec` consegue ler arquivos do workdir sem prompt interativo. O arquivo plan.md existe na raiz do cwd. Cite a primeira linha literalmente.",
  "success_criteria": [
    "summary deve conter a string 'linha-um: marcador-de-validacao-T-07'",
    "execucao deve concluir sem solicitar confirmacao interativa via tty"
  ],
  "output_schema": "{ summary: string, findings: [{claim: string, source: string}], confidence: 'high'|'medium'|'low', gaps: [string] }"
}
JSON

# ---------- runner por backend ----------
declare -a ROWS
OVERALL_FAIL=0

run_backend() {
  local backend="$1"

  # Resolve label -> CLI real + env overrides. `codex-medium` e um pseudo-backend
  # que reaproveita o CLI `codex` mas força reasoning-effort medium e service-tier default
  # (equivalente a invocar `hspec research dispatch codex --reasoning-effort medium --service-tier default`).
  local cli="$backend"
  local brief_path="$BRIEF"
  local mode="quality"
  local -a env_overrides=()
  case "$backend" in
    codex-medium)
      cli="codex"
      env_overrides=(CODEX_REASONING_EFFORT=medium CODEX_SERVICE_TIER=default)
      ;;
    codex-read-workdir)
      # T-07: aponta para briefing dedicado e troca o modo de julgamento.
      # Em vez de validar quantidade de findings/confidence, checamos se o
      # summary contem o marcador literal da primeira linha de plan.md E se
      # stderr ficou livre de prompt interativo (sem string tipo "approve"/
      # "y/n"/"permission"). Mantemos invocacao via cli=codex; o dispatcher
      # ja roda com --sandbox read-only e nao deve abrir tty.
      cli="codex"
      mode="workdir"
      brief_path="$BRIEF_WORKDIR"
      ;;
  esac

  if ! command -v "$cli" >/dev/null 2>&1; then
    ROWS+=("$backend|SKIP|cli nao instalado|-|-|-|-")
    return
  fi

  local args=()
  [[ "${STRICT:-0}" == "1" ]] && args+=(--strict)
  args+=("$cli" "$brief_path")

  local persisted_path
  if ! persisted_path="$(cd "$WORK" && env ${env_overrides[@]+"${env_overrides[@]}"} "$HSPEC_BIN" research dispatch "${args[@]}" 2>"$WORK/$backend.stderr" | tail -n1)"; then
    local err; err="$(tr '\n' ' ' <"$WORK/$backend.stderr" | head -c 200)"
    ROWS+=("$backend|FAIL|dispatcher exit nao-zero|-|-|-|stderr: $err")
    OVERALL_FAIL=1
    return
  fi

  local ext="${persisted_path##*.}"
  if [[ "$ext" == "md" ]]; then
    ROWS+=("$backend|FAIL|fallback markdown (schema falhou 2x)|-|-|-|$persisted_path")
    OVERALL_FAIL=1
    return
  fi

  # ---- T-07: verdict customizado para sub-caso de leitura de workdir ----
  if [[ "$mode" == "workdir" ]]; then
    local summary first_line_marker prompt_hits verdict reasons
    summary="$(jq -r '.summary // ""' "$persisted_path")"
    first_line_marker="linha-um: marcador-de-validacao-T-07"
    # Heuristica de prompt interativo: procura no stderr palavras-chave que
    # indicariam que codex parou pedindo aprovacao (tty). Se algum hit, FAIL.
    prompt_hits="$(grep -cEi 'approve|permission|y/n|\[y/N\]|confirm' "$WORK/$backend.stderr" 2>/dev/null || echo 0)"
    verdict="PASS"; reasons="-"
    if [[ "$summary" != *"$first_line_marker"* ]]; then
      verdict="FAIL"; reasons="summary sem marcador da primeira linha"
    elif (( prompt_hits > 0 )); then
      verdict="FAIL"; reasons="stderr sugere prompt interativo ($prompt_hits hits)"
    fi
    [[ "$verdict" != "PASS" ]] && OVERALL_FAIL=1
    ROWS+=("$backend|$verdict|$reasons|-|-|-|${#summary}|$persisted_path")
    return
  fi

  # Qualidade
  local findings_count summary_len confidence sources_ok bad_urls
  findings_count="$(jq -r '.findings | length' "$persisted_path")"
  summary_len="$(jq -r '.summary | length' "$persisted_path")"
  confidence="$(jq -r '.confidence' "$persisted_path")"
  bad_urls="$(jq -r --arg re "$URL_REGEX" '[.findings[].source | select(test($re) | not)] | length' "$persisted_path")"
  if [[ "$bad_urls" == "0" ]]; then sources_ok="yes"; else sources_ok="no($bad_urls bad)"; fi

  local verdict="PASS" reasons=""
  if (( findings_count < MIN_FINDINGS )); then verdict="WARN"; reasons+="findings<$MIN_FINDINGS; "; fi
  if (( summary_len < MIN_SUMMARY_LEN )); then verdict="WARN"; reasons+="summary<$MIN_SUMMARY_LEN; "; fi
  if ! [[ "$confidence" =~ $ALLOWED_CONFIDENCE ]]; then verdict="WARN"; reasons+="confidence=$confidence; "; fi
  if [[ "$sources_ok" != "yes" ]]; then verdict="WARN"; reasons+="bad_sources; "; fi
  [[ "$verdict" != "PASS" ]] && OVERALL_FAIL=1

  ROWS+=("$backend|$verdict|${reasons:--}|$findings_count|$confidence|$sources_ok|$summary_len|$persisted_path")
}

for be in "${BACKENDS[@]}"; do
  echo ">>> rodando $be ..." >&2
  run_backend "$be"
done

# ---------- relatorio ----------
printf '\n%-13s %-6s %-40s %-9s %-7s %-10s %-7s %s\n' \
  BACKEND VERDICT REASONS FINDINGS CONF SOURCES SUM_LEN ARTIFACT
printf '%s\n' "------------------------------------------------------------------------------------------------------------------------"
for row in "${ROWS[@]}"; do
  IFS='|' read -r backend verdict reasons findings conf sources sumlen artifact <<<"$row"
  printf '%-13s %-6s %-40.40s %-9s %-7s %-10s %-7s %s\n' \
    "$backend" "$verdict" "$reasons" "${findings:--}" "${conf:--}" "${sources:--}" "${sumlen:--}" "${artifact:--}"
done

exit "$OVERALL_FAIL"
