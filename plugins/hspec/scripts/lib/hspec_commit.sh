#!/usr/bin/env bash
# Helpers compartilhados para construção de commits hspec (Conventional Commits).
# Uso: source "$(dirname "$0")/lib/hspec_commit.sh"
#
# Biblioteca pura: sem side effects no sourcing além de definições de função
# e variáveis-guardião. Sem chamadas a git, sem requisitos sobre existência
# de .hspec/ no momento do source. Cada função apenas computa strings ou
# retorna códigos para o chamador decidir como reagir.
#
# Funções exportadas:
#   hspec_valid_types         - ecoa tipos válidos do Conventional Commits.
#   hspec_stage_default_type  - mapeia stage -> tipo default (ou vazio).
#   hspec_stage_requires_body - 0 se body obrigatório, 1 caso contrário.
#   hspec_build_subject       - normaliza whitespace de um subject pronto.
#   hspec_validate_subject    - valida tamanho/forma/leaks/tokens do subject.
#   hspec_validate_body       - valida estrutura de um body file.
#   hspec_pedagogical_error   - imprime bloco pt-BR de erro pedagógico.

# Lista canônica de tipos aceitos.
hspec_valid_types() {
  echo "feat fix chore docs refactor test perf build ci style revert"
}

# Mapeia stage hspec -> tipo Conventional default.
#   grill | create-plan | audit | debrief  -> docs
#   new-task | archive | update-ticket     -> chore
#   implement-plan | implement             -> (vazio: caller infere)
#
# Nota: `pr-review` NÃO aparece em nenhum branch que ecoe tipo (cai no default
# vazio). É intencional: uma rodada de pr-review mistura fix, refactor, chore,
# perf e docs por commit conforme a natureza do comentário sendo resolvido, então
# exigimos `--type` explícito a cada commit para forçar a decisão consciente.
hspec_stage_default_type() {
  local stage="${1:-}"
  case "$stage" in
    grill|create-plan|audit|debrief)
      echo "docs"
      ;;
    new-task|archive|update-ticket|nuke|open-ticket)
      echo "chore"
      ;;
    implement-plan|implement)
      echo ""
      ;;
    *)
      echo ""
      ;;
  esac
}

# Indica se o stage exige body no commit.
# Retorna 0 (true) para: grill, create-plan, implement-plan, implement, audit,
# debrief, update-ticket.
# Retorna 1 (false) para: new-task, archive (e quaisquer outros).
#
# Nota: `pr-review` NÃO aparece na lista que retorna 0 — body é opcional para
# este stage. Cada commit de pr-review resolve um comentário isolado e o subject
# já carrega o contexto; forçar corpo gerava ruído (bullets reescrevendo o
# título) na maioria dos casos.
hspec_stage_requires_body() {
  local stage="${1:-}"
  case "$stage" in
    grill|create-plan|implement-plan|implement|audit|debrief|update-ticket)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# Normaliza um subject já formatado pelo caller (Conventional Commits completo,
# ex.: "feat(commits): refactor body validator").
# Apenas colapsa runs de espaços e remove whitespace nas pontas — NÃO injeta
# slug, type, ou qualquer outra coisa. O caller é o único responsável por
# montar o header Conventional Commits final.
hspec_build_subject() {
  local raw="${1:-}"
  # collapse runs of whitespace, trim leading/trailing
  # shellcheck disable=SC2001
  local s
  s="$(printf '%s' "$raw" | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//')"
  printf '%s' "$s"
}

# Localiza .hspec/state.json subindo a árvore a partir de $PWD.
# Em sucesso ecoa o caminho completo do arquivo e retorna 0. Em falha retorna 1.
# Helper interno usado pelo leak guard de hspec_validate_subject.
_hspec_find_state_file() {
  local dir
  dir="$(pwd)"
  while [[ "$dir" != "/" ]]; do
    if [[ -f "$dir/.hspec/state.json" ]]; then
      echo "$dir/.hspec/state.json"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

# Resolve o slug ativo para o leak guard.
# Preferência: variável de ambiente HSPEC_TASK_SLUG; fallback: .active_task em
# .hspec/state.json mais próximo. Eco vazio se nada for encontrado.
_hspec_resolve_active_slug() {
  if [[ -n "${HSPEC_TASK_SLUG:-}" ]]; then
    printf '%s' "$HSPEC_TASK_SLUG"
    return 0
  fi
  local state_file slug
  if state_file="$(_hspec_find_state_file 2>/dev/null)"; then
    if command -v jq >/dev/null 2>&1; then
      slug="$(jq -r '.active_task // empty' "$state_file" 2>/dev/null || true)"
      [[ "$slug" == "null" ]] && slug=""
      printf '%s' "$slug"
      return 0
    fi
  fi
  printf '%s' ""
}

# Valida o subject line já normalizado (Conventional Commits completo).
# Regras (todas hard-reject, exit não-zero, exceto o aviso de 72 chars):
#   - subject vazio                  -> reject
#   - termina em '.'                 -> reject
#   - length > 200                   -> reject
#   - length > 72                    -> warn em stderr (exit 0)
#   - contém o slug da task ativa    -> reject (leak guard contra "feat(x): grill <slug>")
#   - contém token whitespace-delim. -> reject (grill|plan|audit|implement-plan|implement|debrief)
# Em qualquer reject, imprime em stderr: "hspec_validate_subject: <reason>: <subject>".
hspec_validate_subject() {
  local subject="${1:-}"
  local len=${#subject}

  if (( len < 1 )); then
    echo "hspec_validate_subject: subject empty: ${subject}" >&2
    return 1
  fi
  if [[ "${subject: -1}" == "." ]]; then
    echo "hspec_validate_subject: ends with period: ${subject}" >&2
    return 1
  fi
  if (( len > 200 )); then
    echo "hspec_validate_subject: length ${len} > 200: ${subject}" >&2
    return 1
  fi

  # Leak guard: subject must not contain the active task slug substring.
  local slug
  slug="$(_hspec_resolve_active_slug)"
  if [[ -n "$slug" && "$subject" == *"$slug"* ]]; then
    echo "hspec_validate_subject: contains task slug '${slug}': ${subject}" >&2
    return 1
  fi

  # Forbidden standalone tokens (stage names leaking into commit subjects).
  # Match as whitespace/colon/end-delimited tokens, longest first.
  if [[ "$subject" =~ (^|[[:space:]])(implement-plan|pr-review|grill|plan|audit|implement|debrief)([[:space:]]|:|$) ]]; then
    echo "hspec_validate_subject: contains forbidden stage token '${BASH_REMATCH[2]}': ${subject}" >&2
    return 1
  fi

  if (( len > 72 )); then
    echo "hspec_validate_subject: warn: length ${len} > 72 (soft): ${subject}" >&2
    return 0
  fi
  return 0
}

# Valida um body file de commit. Vazio/ausente é legal (0 bullets permitido).
# Regras:
#   - rejeita qualquer linha "^## " (H2 proibido)
#   - conta bullets "^- "; se > 5 rejeita; se > 3 emite warn em stderr (exit 0)
#   - rejeita bullets que parecem caminho (slash) ou nome de arquivo com
#     extensão de código.
# Sempre que rejeita, imprime em stderr explicando o motivo e o número da linha.
hspec_validate_body() {
  local body_file="${1:-}"
  if [[ -z "$body_file" || ! -f "$body_file" ]]; then
    return 0
  fi

  local lineno=0
  local bullet_count=0
  local content
  while IFS= read -r content || [[ -n "$content" ]]; do
    lineno=$((lineno + 1))
    if [[ "$content" =~ ^##\  ]]; then
      echo "hspec_validate_body: H2 heading forbidden on line ${lineno}: ${content}" >&2
      return 1
    fi
    if [[ "$content" =~ ^-\  ]]; then
      bullet_count=$((bullet_count + 1))
      # path-with-slash: "- foo/bar..."
      if [[ "$content" =~ ^-\ [^\ ]*/[^\ ]+$ ]]; then
        echo "hspec_validate_body: bullet looks like a filename on line ${lineno}: ${content}" >&2
        return 1
      fi
      # bare filename with code-ish ext
      if [[ "$content" =~ ^-\ [^\ ]+\.(ts|tsx|js|jsx|sh|md|json|py|yml|yaml|toml|rs|go|java|rb)$ ]]; then
        echo "hspec_validate_body: bullet looks like a filename on line ${lineno}: ${content}" >&2
        return 1
      fi
    fi
  done < "$body_file"

  if (( bullet_count > 5 )); then
    echo "hspec_validate_body: too many bullets (${bullet_count} > 5)" >&2
    return 1
  fi
  if (( bullet_count > 3 )); then
    echo "hspec_validate_body: warn: ${bullet_count} bullets (>3 soft cap)" >&2
    return 0
  fi
  return 0
}

# Imprime um bloco pedagógico pt-BR em stderr explicando o problema e a
# invocação corrigida de `hspec commit run`. Não termina o processo — caller decide.
# Argumentos: <code> <context>
hspec_pedagogical_error() {
  local code="${1:-}"
  local context="${2:-}"
  {
    echo ""
    echo "===================================================================="
    echo "Erro de commit hspec (código: ${code})"
    echo "--------------------------------------------------------------------"
    case "$code" in
      10)
        echo "Problema: subject acima do limite recomendado."
        ;;
      11)
        echo "Problema: subject vazio ou acima de 200 caracteres."
        ;;
      12)
        echo "Problema: subject termina com ponto final."
        ;;
      24)
        echo "Problema: nenhum arquivo staged no índice."
        echo "Stage os arquivos exatos com \`git add <paths>\` antes de re-invocar o commit."
        ;;
      *)
        echo "Problema: ${context:-erro de validação no commit hspec}."
        ;;
    esac
    if [[ -n "$context" && "$code" =~ ^(10|11|12|24)$ ]]; then
      echo "Contexto: ${context}"
    fi
    echo ""
    if [[ "$code" == "24" ]]; then
      echo "Sequência corrigida (exemplo):"
      echo "  git add <paths>"
      echo "  hspec commit run \\"
      echo "    --stage <stage> \\"
      echo "    --type <feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert> \\"
      echo "    --subject \"<conventional commits header completo>\" \\"
      echo "    [--body \"<corpo opcional>\" | --body-file <path>] \\"
      echo "    [--plan-task <id>]"
    else
      echo "Invocação corrigida (exemplo):"
      echo "  hspec commit run \\"
      echo "    --stage <stage> \\"
      echo "    --type <feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert> \\"
      echo "    --subject \"<conventional commits header completo>\" \\"
      echo "    [--body \"<corpo opcional>\" | --body-file <path>] \\"
      echo "    [--plan-task <id>]"
    fi
    echo ""
    echo "Lembrete: NÃO use git commit direto, re-invoque \`hspec commit run\` com a correção."
    echo "===================================================================="
  } >&2
}
