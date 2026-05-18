#!/usr/bin/env bash
# hspec research dispatch — ponto de entrada unico para delegar pesquisa web a
# um backend de CLI (gemini, codex ou claude) a partir de comandos hspec (grill,
# create-plan, audit). Esta task (T-01) implementa apenas o esqueleto: parse de
# argumentos, validacao do nome do backend, validacao estrutural do JSON de
# briefing e helper slugify_query. A invocacao real do backend (T-03), a
# validacao do output_schema (T-04) e a persistencia do artefato (T-05) chegam
# em waves posteriores.

set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

# Model IDs (GEMINI_MODEL_ID, CODEX_MODEL_ID) and codex tuning knobs
# (CODEX_REASONING_EFFORT, CODEX_SERVICE_TIER) live in lib/research-config.sh
# alongside their refresh-procedure docs. Single source of truth — also sourced
# by plugins/engineering/lib/cmd-research.sh (SDK-side entrypoint).
RESEARCH_CONFIG_PATH="$SCRIPT_DIR/../lib/research-config.sh"
# shellcheck source=../lib/research-config.sh
source "$RESEARCH_CONFIG_PATH"

# Path to the externalized prompt template (heredoc body moved out of this
# script). Substitution is done via `eval cat <<EOF` so `$question`,
# `$sub_questions`, etc. expand exactly as they did inline — verbatim move.
RESEARCH_PROMPT_TMPL="$SCRIPT_DIR/../lib/research-prompt.tmpl"

# die "mensagem" <codigo>
# Emite mensagem em pt-BR no stderr e encerra com o codigo informado.
die() {
  local msg="${1:-erro desconhecido}"
  local code="${2:-1}"
  echo "Erro: $msg" >&2
  exit "$code"
}

usage() {
  cat >&2 <<'EOF'
Uso:
  hspec research dispatch [--strict] <backend> <caminho-para-briefing.json>

Backends suportados: gemini, codex, claude.
O briefing precisa ser um JSON valido contendo as chaves:
  question (string nao vazia), sub_questions (array), context (string),
  success_criteria (array de strings), output_schema (string).
Chave opcional:
  output_kind ("research" | "verdict"; default: "research").
EOF
}

# slugify_query <texto>
# Converte um texto livre em slug: lowercase, sem pontuacao, espacos colapsados
# em "-", trim de "-" nas pontas, truncado em 60 caracteres. Reutilizado por
# T-05 para nomear artefatos persistidos.
slugify_query() {
  local input="${1:-}"
  local slug
  slug="$(printf '%s' "$input" \
    | tr '[:upper:]' '[:lower:]' \
    | LC_ALL=C sed -E 's/[^a-z0-9[:space:]-]+//g' \
    | LC_ALL=C sed -E 's/[[:space:]]+/-/g' \
    | LC_ALL=C sed -E 's/-+/-/g' \
    | LC_ALL=C sed -E 's/^-+//; s/-+$//')"
  printf '%s' "${slug:0:60}"
}

# ---------- argument parsing ----------
# `--strict` pode aparecer em qualquer posicao; filtramos antes do parse posicional
# para manter o contrato base "<backend> <briefing.json>". Em modo --strict, a
# falha dupla de schema vira exit nao-zero (sem fallback Markdown). Decisao 3 do plano.
# Flags key/value `--reasoning-effort` e `--service-tier` tambem sao filtradas antes
# do parse posicional. Sobrescrevem CODEX_REASONING_EFFORT / CODEX_SERVICE_TIER apenas
# para a invocacao corrente (variaveis locais, sem mutar as constantes globais).
# Para backends gemini/claude, as flags sao aceitas mas ignoradas com warning no stderr.
STRICT=0
REASONING_EFFORT_OVERRIDE=""
SERVICE_TIER_OVERRIDE=""
POS_ARGS=()
i=1
while [[ $i -le $# ]]; do
  arg="${!i}"
  case "$arg" in
    --strict)
      STRICT=1
      ;;
    --reasoning-effort)
      i=$((i + 1))
      if [[ $i -gt $# ]]; then
        echo "Erro: flag --reasoning-effort requer valor (minimal|low|medium|high)" >&2
        exit 2
      fi
      REASONING_EFFORT_OVERRIDE="${!i}"
      case "$REASONING_EFFORT_OVERRIDE" in
        minimal|low|medium|high) ;;
        *)
          echo "Erro: valor invalido para --reasoning-effort: '$REASONING_EFFORT_OVERRIDE'. Esperado: minimal|low|medium|high." >&2
          exit 2
          ;;
      esac
      ;;
    --service-tier)
      i=$((i + 1))
      if [[ $i -gt $# ]]; then
        echo "Erro: flag --service-tier requer valor (fast|priority|default)" >&2
        exit 2
      fi
      SERVICE_TIER_OVERRIDE="${!i}"
      case "$SERVICE_TIER_OVERRIDE" in
        fast|priority|default) ;;
        *)
          echo "Erro: valor invalido para --service-tier: '$SERVICE_TIER_OVERRIDE'. Esperado: fast|priority|default." >&2
          exit 2
          ;;
      esac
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

BACKEND="${POS_ARGS[0]}"
BRIEFING_PATH="${POS_ARGS[1]}"

# ---------- backend validation ----------
case "$BACKEND" in
  gemini|codex|claude) ;;
  *)
    echo "Erro: backend desconhecido: $BACKEND. Esperado: gemini, codex ou claude." >&2
    exit 2
    ;;
esac

# ---------- dependency check ----------
if ! command -v jq >/dev/null 2>&1; then
  die "jq e obrigatorio para validar o briefing" 3
fi

# ---------- briefing existence ----------
if [[ ! -f "$BRIEFING_PATH" ]]; then
  echo "Erro: briefing invalido: $BRIEFING_PATH nao e JSON valido (arquivo nao encontrado)" >&2
  exit 3
fi

# ---------- briefing JSON parse ----------
if ! jq -e . "$BRIEFING_PATH" >/dev/null 2>&1; then
  echo "Erro: briefing invalido: $BRIEFING_PATH nao e JSON valido" >&2
  exit 3
fi

# ---------- briefing schema validation ----------
# question: string nao vazia
question_type="$(jq -r 'if has("question") then (.question | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$question_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'question' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$question_type" != "string" ]]; then
  echo "Erro: briefing invalido: chave 'question' deve ser string (tipo atual: $question_type) em $BRIEFING_PATH" >&2
  exit 3
fi
question_value="$(jq -r '.question' "$BRIEFING_PATH")"
if [[ -z "$question_value" ]]; then
  echo "Erro: briefing invalido: chave 'question' nao pode ser vazia em $BRIEFING_PATH" >&2
  exit 3
fi

# sub_questions: array (pode ser vazio)
sub_questions_type="$(jq -r 'if has("sub_questions") then (.sub_questions | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$sub_questions_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'sub_questions' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$sub_questions_type" != "array" ]]; then
  echo "Erro: briefing invalido: chave 'sub_questions' deve ser array (tipo atual: $sub_questions_type) em $BRIEFING_PATH" >&2
  exit 3
fi

# context: string
context_type="$(jq -r 'if has("context") then (.context | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$context_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'context' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$context_type" != "string" ]]; then
  echo "Erro: briefing invalido: chave 'context' deve ser string (tipo atual: $context_type) em $BRIEFING_PATH" >&2
  exit 3
fi

# success_criteria: array de strings
success_type="$(jq -r 'if has("success_criteria") then (.success_criteria | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$success_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'success_criteria' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$success_type" != "array" ]]; then
  echo "Erro: briefing invalido: chave 'success_criteria' deve ser array (tipo atual: $success_type) em $BRIEFING_PATH" >&2
  exit 3
fi
non_string_count="$(jq -r '[.success_criteria[] | select(type != "string")] | length' "$BRIEFING_PATH")"
if [[ "$non_string_count" != "0" ]]; then
  echo "Erro: briefing invalido: chave 'success_criteria' deve conter apenas strings em $BRIEFING_PATH" >&2
  exit 3
fi

# output_schema: string
output_schema_type="$(jq -r 'if has("output_schema") then (.output_schema | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$output_schema_type" == "missing" ]]; then
  echo "Erro: briefing invalido: chave obrigatoria 'output_schema' ausente em $BRIEFING_PATH" >&2
  exit 3
fi
if [[ "$output_schema_type" != "string" ]]; then
  echo "Erro: briefing invalido: chave 'output_schema' deve ser string (tipo atual: $output_schema_type) em $BRIEFING_PATH" >&2
  exit 3
fi

# output_kind: research (default) ou verdict
output_kind_type="$(jq -r 'if has("output_kind") then (.output_kind | type) else "missing" end' "$BRIEFING_PATH")"
if [[ "$output_kind_type" == "missing" ]]; then
  OUTPUT_KIND="research"
elif [[ "$output_kind_type" != "string" ]]; then
  echo "Erro: briefing invalido: chave 'output_kind' deve ser string (tipo atual: $output_kind_type) em $BRIEFING_PATH" >&2
  exit 3
else
  OUTPUT_KIND="$(jq -r '.output_kind' "$BRIEFING_PATH")"
fi
case "$OUTPUT_KIND" in
  research|verdict) ;;
  *)
    echo "Erro: briefing invalido: chave 'output_kind' deve ser research ou verdict (valor atual: $OUTPUT_KIND)" >&2
    exit 3
    ;;
esac

# ---------- resolve active task (reuse helper from lib/hspec_common.sh) ----------
# Resolve TASK_SLUG via find_hspec_root + .hspec/state.json. Mantemos o mesmo
# contrato dos demais comandos hspec (`hspec commit run`, `hspec state`). O slug sera
# usado por T-05 para roteirizar o caminho do artefato persistido.
HSPEC_ROOT="$(find_hspec_root)" || die "diretorio .hspec/ nao encontrado a partir de $(pwd)" 4
ROOT_STATE="$HSPEC_ROOT/.hspec/state.json"
if [[ ! -f "$ROOT_STATE" ]]; then
  die "$ROOT_STATE nao encontrado" 5
fi
TASK_SLUG="$(jq -r '.active_task // empty' "$ROOT_STATE" 2>/dev/null || true)"
if [[ -z "$TASK_SLUG" || "$TASK_SLUG" == "null" ]]; then
  die "nenhuma task ativa em $ROOT_STATE" 6
fi
TASK_DIR="$HSPEC_ROOT/.hspec/tasks/$TASK_SLUG"
if [[ ! -d "$TASK_DIR" ]]; then
  die "diretorio da task ativa nao encontrado: $TASK_DIR" 5
fi

# Exporta variaveis para que tasks subsequentes (T-03/T-05) possam reaproveitar
# este script via `source`, caso a estrategia evolua. Por enquanto, apenas log.
export TASK_SLUG TASK_DIR

# ---------- backend invocations (T-03) ----------
# Compose o prompt unico a partir das chaves do briefing. Cada secao tem cabecalho
# em pt-BR para orientar o backend e termina ordenando saida JSON estrita conforme
# o output_schema literal embutido no briefing. Saida final em $1 (tempfile).
compose_prompt() {
  local briefing="$1"
  local question sub_questions context success_criteria output_schema
  question="$(jq -r '.question' "$briefing")"
  sub_questions="$(jq -r '.sub_questions | map("- " + .) | join("\n")' "$briefing")"
  context="$(jq -r '.context' "$briefing")"
  success_criteria="$(jq -r '.success_criteria | map("- " + .) | join("\n")' "$briefing")"
  output_schema="$(jq -r '.output_schema' "$briefing")"
  # Read the template and let bash expand $question, $sub_questions, $context,
  # $success_criteria, $output_schema in the local scope. `eval cat <<EOF`
  # preserves verbatim semantics of the original inline heredoc.
  local tmpl_body
  tmpl_body="$(cat "$RESEARCH_PROMPT_TMPL")"
  eval "cat <<EOF
${tmpl_body}
EOF"
}

# invoke_gemini <briefing> <output-tempfile>
# Precondicao: `gemini` no PATH. Falha com exit 4 ("gemini CLI nao instalado")
# ou exit 5 (erro do backend, surfaceando stderr capturado em pt-BR).
invoke_gemini() {
  local briefing="$1"
  local outfile="$2"
  if ! command -v gemini >/dev/null 2>&1; then
    die "gemini CLI nao instalado" 4
  fi
  local prompt err_tmp raw_tmp
  prompt="$(compose_prompt "$briefing")"
  err_tmp="$(mktemp -t research-dispatch-gemini-err.XXXXXX)"
  raw_tmp="$(mktemp -t research-dispatch-gemini-raw.XXXXXX)"
  # --skip-trust: aceita o CWD como trusted para a sessao (sem essa flag, o
  # gemini recusa rodar fora de um workspace previamente confiado).
  if ! gemini --skip-trust -p "$prompt" -o json --model "$GEMINI_MODEL_ID" >"$raw_tmp" 2>"$err_tmp"; then
    local err_contents
    err_contents="$(cat "$err_tmp" 2>/dev/null || true)"
    rm -f "$err_tmp" "$raw_tmp"
    die "falha ao invocar gemini (modelo=$GEMINI_MODEL_ID): $err_contents" 5
  fi
  rm -f "$err_tmp"
  # Gemini -o json embrulha a resposta em um envelope { session_id, response: "<JSON string>", stats }.
  # Extraimos .response (string) para entregar JSON cru ao validador. Se nao houver
  # envelope (ex.: outro formato), passa o raw direto e deixa o validador opinar.
  if jq -e '.response | type == "string"' "$raw_tmp" >/dev/null 2>&1; then
    jq -r '.response' "$raw_tmp" >"$outfile"
  else
    cp "$raw_tmp" "$outfile"
  fi
  rm -f "$raw_tmp"
}

# invoke_codex <briefing> <output-tempfile>
# Simetrico a invoke_gemini. Usa `codex exec` (modo nao-interativo). Refresh:
# rode `codex exec --help` para confirmar flags antes de bumpar $CODEX_MODEL_ID.
invoke_codex() {
  local briefing="$1"
  local outfile="$2"
  # Effort/tier opcionais por call-site: se vazios, herdam as constantes globais.
  local effort="${3:-$CODEX_REASONING_EFFORT}"
  local tier="${4:-$CODEX_SERVICE_TIER}"
  if ! command -v codex >/dev/null 2>&1; then
    die "codex CLI nao instalado" 4
  fi
  local prompt err_tmp
  prompt="$(compose_prompt "$briefing")"
  err_tmp="$(mktemp -t research-dispatch-codex-err.XXXXXX)"
  # `codex exec` e o modo headless; --model fixa o id. Caso o shape do CLI mude,
  # ajustar aqui (ver comentario no topo sobre refresh).
  # Effort/tier via -c overrides — explicitos para nao depender de config global.
  # --skip-git-repo-check: permite rodar fora de repo git (ex.: workspace
  # efemero do smoke test) ou em repos nao-trusted.
  # --sandbox read-only: dispatch nao precisa escrever; mantem o blast radius
  # minimo mesmo se o modelo tentar tool-use.
  if ! codex exec \
       --skip-git-repo-check \
       --sandbox read-only \
       -c model_reasoning_effort="$effort" \
       -c service_tier="$tier" \
       --model "$CODEX_MODEL_ID" \
       "$prompt" >"$outfile" 2>"$err_tmp"; then
    local err_contents
    err_contents="$(cat "$err_tmp" 2>/dev/null || true)"
    rm -f "$err_tmp"
    die "falha ao invocar codex (modelo=$CODEX_MODEL_ID, effort=$effort, tier=$tier): $err_contents" 5
  fi
  rm -f "$err_tmp"
}

# invoke_claude <briefing> <output-tempfile>
# Sentinela interno: sempre sucesso. Indica ao consumidor que a pesquisa deve
# ser executada inline pelo Claude que chamou o subagent (sem CLI externo).
invoke_claude() {
  local _briefing="$1"
  local outfile="$2"
  jq -n '{
    summary: "<delegated to inline Claude>",
    findings: [],
    confidence: "low",
    gaps: ["search not performed; caller must execute inline"],
    delegated: "claude-internal"
  }' >"$outfile"
}

# dispatch <backend> <briefing> <output-tempfile>
# Roteador fail-closed: NUNCA tenta um backend alternativo em caso de falha
# (decisao 7 do plano). O consumidor do script (skill web-research) e quem
# decide se promove o usuario a escolher outro backend.
dispatch() {
  local backend="$1"
  local briefing="$2"
  local outfile="$3"
  local effort="${4:-}"
  local tier="${5:-}"
  case "$backend" in
    gemini) invoke_gemini "$briefing" "$outfile" ;;
    codex)  invoke_codex  "$briefing" "$outfile" "$effort" "$tier" ;;
    claude) invoke_claude "$briefing" "$outfile" ;;
    *) die "backend desconhecido em dispatch: $backend" 2 ;;
  esac
}

# ---------- schema validation (T-04) ----------
# validate_research_schema <arquivo-json>
# Aplica o output_schema canonico definido pela skill web-research:
#   { summary: string, findings: [{claim: string, source: string}, ...],
#     confidence: "high"|"medium"|"low", gaps: [string, ...] }
# Decisao 3 do plano: backends 1M devem obedecer ao schema; em caso de miss,
# fazemos exatamente 1 retry com instrucao reforcada antes de cair para fallback
# Markdown (ou exit nao-zero quando --strict). Retorna 0 em sucesso, nao-zero em
# falha, sempre emitindo a primeira assercao quebrada em pt-BR no stderr.
validate_research_schema() {
  local file="$1"
  if ! jq -e 'type == "object"' "$file" >/dev/null 2>&1; then
    echo "schema invalido: topo deve ser objeto JSON" >&2
    return 1
  fi
  if ! jq -e '.summary | type == "string"' "$file" >/dev/null 2>&1; then
    echo "schema invalido: .summary deve ser string" >&2
    return 1
  fi
  if ! jq -e '.findings | type == "array"' "$file" >/dev/null 2>&1; then
    echo "schema invalido: .findings deve ser array" >&2
    return 1
  fi
  if ! jq -e 'all(.findings[]; type == "object" and (.claim | type == "string") and (.source | type == "string"))' "$file" >/dev/null 2>&1; then
    echo "schema invalido: cada item de .findings deve ter .claim (string) e .source (string)" >&2
    return 1
  fi
  if ! jq -e '.confidence | type == "string" and (. == "high" or . == "medium" or . == "low")' "$file" >/dev/null 2>&1; then
    echo "schema invalido: .confidence deve ser high|medium|low" >&2
    return 1
  fi
  if ! jq -e '.gaps | type == "array" and all(.[]; type == "string")' "$file" >/dev/null 2>&1; then
    echo "schema invalido: .gaps deve ser array de strings" >&2
    return 1
  fi
  return 0
}

validate_verdict_schema() {
  local file="$1"
  local err
  if ! err="$(bash "$SCRIPT_DIR/validate-verdict-impl.sh" --quiet "$file" 2>&1 >/dev/null)"; then
    printf '%s\n' "$err" >&2
    return 1
  fi
  return 0
}

validate_schema() {
  local file="$1"
  case "$OUTPUT_KIND" in
    research) validate_research_schema "$file" ;;
    verdict)  validate_verdict_schema "$file" ;;
    *) echo "schema invalido: output_kind desconhecido: $OUTPUT_KIND" >&2; return 1 ;;
  esac
}

# dispatch_with_retry_instruction <backend> <briefing> <outfile>
# Reinjeta o briefing com uma linha extra de instrucao reforcando o schema. Como
# o prompt e composto a partir do JSON, geramos um briefing temporario com a
# instrucao extra anexada ao campo `context` para nao depender de assinaturas
# diferentes em invoke_*.
dispatch_with_retry_instruction() {
  local backend="$1"
  local briefing="$2"
  local outfile="$3"
  local retry_briefing
  retry_briefing="$(mktemp -t research-dispatch-retry-brief.XXXXXX)"
  jq '.context = (.context + "\n\nATENCAO: a tentativa anterior nao respeitou o schema. Responda APENAS com JSON conforme o schema.")' \
    "$briefing" >"$retry_briefing"
  dispatch "$backend" "$retry_briefing" "$outfile" "$REASONING_EFFORT_OVERRIDE" "$SERVICE_TIER_OVERRIDE"
  rm -f "$retry_briefing"
}

# ---------- backend-specific flag compatibility ----------
# As flags --reasoning-effort / --service-tier so afetam codex. Para gemini e
# claude, emitimos warning em stderr e prosseguimos ignorando os overrides.
if [[ "$BACKEND" != "codex" ]]; then
  if [[ -n "$REASONING_EFFORT_OVERRIDE" ]]; then
    echo "Aviso: flag --reasoning-effort ignorada para backend $BACKEND" >&2
  fi
  if [[ -n "$SERVICE_TIER_OVERRIDE" ]]; then
    echo "Aviso: flag --service-tier ignorada para backend $BACKEND" >&2
  fi
fi

# ---------- main flow ----------
OUTPUT_TMPFILE="$(mktemp -t research-dispatch-output.XXXXXX)"
dispatch "$BACKEND" "$BRIEFING_PATH" "$OUTPUT_TMPFILE" "$REASONING_EFFORT_OVERRIDE" "$SERVICE_TIER_OVERRIDE"

FINAL_TMPFILE="$OUTPUT_TMPFILE"
FINAL_EXT="json"

if ! validate_schema "$OUTPUT_TMPFILE"; then
  # Primeira falha de schema — retry exatamente 1x com instrucao reforcada.
  echo "Aviso: schema invalido na primeira tentativa; refazendo com instrucao reforcada." >&2
  RETRY_TMPFILE="$(mktemp -t research-dispatch-output-retry.XXXXXX)"
  dispatch_with_retry_instruction "$BACKEND" "$BRIEFING_PATH" "$RETRY_TMPFILE"
  if validate_schema "$RETRY_TMPFILE"; then
    FINAL_TMPFILE="$RETRY_TMPFILE"
    FINAL_EXT="json"
  else
    # Segunda falha. Em --strict, morre. Caso contrario, fallback Markdown
    # persistindo o output da segunda tentativa (decisao do implementador:
    # preservar a tentativa mais recente, que ja recebeu a instrucao reforcada).
    if [[ "$STRICT" -eq 1 ]]; then
      die "modo --strict: backend $BACKEND falhou o schema duas vezes consecutivas" 6
    fi
    echo "Aviso: schema invalido apos retry; usando fallback Markdown com output bruto da segunda tentativa." >&2
    FALLBACK_TMPFILE="$(mktemp -t research-dispatch-output-fallback.XXXXXX).md"
    cp "$RETRY_TMPFILE" "$FALLBACK_TMPFILE"
    FINAL_TMPFILE="$FALLBACK_TMPFILE"
    FINAL_EXT="md"
  fi
fi

# ---------- persistence (T-05) ----------
# Move o artefato final (validado ou fallback Markdown) para o diretorio
# .hspec/tasks/<slug>/research/ sob nome <UTC-timestamp>-<query-slug>.<ext>.
# Contrato: a ULTIMA linha de stdout deve ser o caminho absoluto persistido.
# Qualquer outra saida informativa ja foi redirecionada para stderr acima.
RESEARCH_DIR="$TASK_DIR/research"
mkdir -p "$RESEARCH_DIR"

TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
QUERY_SLUG="$(slugify_query "$question_value")"
if [[ -z "$QUERY_SLUG" ]]; then
  QUERY_SLUG="research"
fi
FINAL_NAME="${TIMESTAMP}-${QUERY_SLUG}.${FINAL_EXT}"
FINAL_PATH="$RESEARCH_DIR/$FINAL_NAME"

mv "$FINAL_TMPFILE" "$FINAL_PATH"

# Resolve para caminho absoluto (sem depender de `realpath`, que pode faltar).
FINAL_ABS_PATH="$(cd "$(dirname "$FINAL_PATH")" && pwd)/$(basename "$FINAL_PATH")"

printf '%s\n' "$FINAL_ABS_PATH"
