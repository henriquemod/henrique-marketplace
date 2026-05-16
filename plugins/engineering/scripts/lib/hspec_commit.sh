#!/usr/bin/env bash
# Helpers compartilhados para construção de commits hspec (Conventional Commits).
# Uso: source "$(dirname "$0")/lib/hspec_commit.sh"
#
# Biblioteca pura: sem side effects no sourcing, sem chamadas a git, sem
# requisitos sobre a existência de .hspec/. Funções abaixo apenas computam
# strings ou retornam códigos para o chamador decidir.
#
# Funções exportadas:
#   hspec_valid_types         - ecoa tipos válidos do Conventional Commits.
#   hspec_stage_default_type  - mapeia stage -> tipo default (ou vazio).
#   hspec_stage_requires_body - 0 se body obrigatório, 1 caso contrário.
#   hspec_build_subject       - monta `type(slug): subject`.
#   hspec_build_trailers      - monta bloco de trailers Spec-*.
#   hspec_validate_subject    - valida tamanho/forma do subject.
#   hspec_pedagogical_error   - imprime bloco pt-BR de erro pedagógico.

# Lista canônica de tipos aceitos.
hspec_valid_types() {
  echo "feat fix chore docs refactor test perf build ci style revert"
}

# Mapeia stage hspec -> tipo Conventional default.
#   grill | create-plan | audit          -> docs
#   new-task | archive | update-ticket   -> chore
#   implement-plan                       -> (vazio: caller infere)
# Stages reconhecidos: new-task, grill, create-plan, implement-plan, audit,
# archive, update-ticket.
hspec_stage_default_type() {
  local stage="${1:-}"
  case "$stage" in
    grill|create-plan|audit)
      echo "docs"
      ;;
    new-task|archive|update-ticket)
      echo "chore"
      ;;
    implement-plan)
      echo ""
      ;;
    *)
      echo ""
      ;;
  esac
}

# Indica se o stage exige body no commit.
# Retorna 0 (true) para: grill, create-plan, implement-plan, audit, update-ticket.
# Retorna 1 (false) para: new-task, archive (e quaisquer outros).
hspec_stage_requires_body() {
  local stage="${1:-}"
  case "$stage" in
    grill|create-plan|implement-plan|audit|update-ticket)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# Monta a linha de subject: "type(slug): subject_text".
hspec_build_subject() {
  local type="${1:-}"
  local slug="${2:-}"
  local subject_text="${3:-}"
  echo "${type}(${slug}): ${subject_text}"
}

# Monta o bloco de trailers Spec-*.
# Argumentos: <slug> <stage> [plan_task]
# Saída (uma linha por trailer):
#   Spec-Task: <slug>
#   Spec-Stage: <stage>
#   Spec-Plan-Task: <plan_task>   (opcional)
hspec_build_trailers() {
  local slug="${1:-}"
  local stage="${2:-}"
  local plan_task="${3:-}"
  echo "Spec-Task: ${slug}"
  echo "Spec-Stage: ${stage}"
  if [[ -n "$plan_task" ]]; then
    echo "Spec-Plan-Task: ${plan_task}"
  fi
}

# Valida o subject line.
# Códigos de retorno:
#   0  -> ok (1..100 chars, não termina em ponto)
#   10 -> soft warn: >100 e <=200
#   11 -> hard fail: >200
#   12 -> termina em ponto
# Caller decide a reação (warn vs abort).
hspec_validate_subject() {
  local subject="${1:-}"
  local len=${#subject}
  if [[ "${subject: -1}" == "." ]]; then
    return 12
  fi
  if (( len > 200 )); then
    return 11
  fi
  if (( len > 100 )); then
    return 10
  fi
  if (( len < 1 )); then
    return 11
  fi
  return 0
}

# Imprime um bloco pedagógico pt-BR em stderr explicando o problema e a
# invocação corrigida do commit-task.sh. Não termina o processo — caller decide.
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
        echo "Problema: subject acima de 100 caracteres (aviso suave)."
        ;;
      11)
        echo "Problema: subject vazio ou acima de 200 caracteres."
        ;;
      12)
        echo "Problema: subject termina com ponto final."
        ;;
      *)
        echo "Problema: ${context:-erro de validação no commit hspec}."
        ;;
    esac
    if [[ -n "$context" && "$code" =~ ^(10|11|12)$ ]]; then
      echo "Contexto: ${context}"
    fi
    echo ""
    echo "Invocação corrigida (exemplo):"
    echo "  plugins/engineering/scripts/commit-task.sh \\"
    echo "    --stage <stage> \\"
    echo "    --type <feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert> \\"
    echo "    --subject \"<resumo curto, <=100 chars, sem ponto final>\" \\"
    echo "    [--body \"<corpo opcional>\"] \\"
    echo "    [--plan-task <id>]"
    echo ""
    echo "Lembrete: NÃO use git commit direto, re-invoque commit-task.sh com a correção."
    echo "===================================================================="
  } >&2
}
