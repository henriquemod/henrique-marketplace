#!/usr/bin/env bash
# create-plan-harness-briefings.sh — builders de briefings JSON usados pelo
# hspec-create-plan para (1) gerar PLAN.md via llm_harness (DeepSeek v4 Pro)
# e (2) revisar PLAN.md via codex (research-dispatch). Sourceable; sem efeitos
# colaterais no topo (apenas definicoes de funcao).
#
# Funcoes publicas:
#   build_harness_plan_briefing  TASK_SLUG PHASE_SLUG_OR_EMPTY ITERATION \
#                                OUTPUT_PLAN_PATH PREV_PLAN_OR_EMPTY \
#                                PREV_REVIEW_OR_EMPTY
#   build_codex_review_briefing  PLAN_PATH TASK_SLUG ITERATION
#
# Dependencias: jq, git. Todas as mensagens humanas em pt-BR vao para stderr.

set -o pipefail

# _cpb_err "mensagem" — sempre stderr, pt-BR. Nome prefixado para nao colidir
# com helpers de outros scripts que tambem fazem source deste arquivo.
_cpb_err() {
  printf 'Erro: %s\n' "${1:-erro desconhecido}" >&2
}

# _cpb_repo_root — resolve a raiz do projeto consumidor via git rev-parse.
# Retorna 1 se nao estiver dentro de um repo git.
_cpb_repo_root() {
  git rev-parse --show-toplevel 2>/dev/null
}

# _cpb_plugin_root — resolve a raiz do plugin engineering instalado/fonte a
# partir deste arquivo (scripts/lib/ -> plugin root). Nunca use repo_root para
# artefatos do plugin: em instalacoes reais o projeto consumidor nao contem
# plugins/engineering/.
_cpb_plugin_root() {
  local self_dir
  self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || return 1
  cd "$self_dir/../.." && pwd
}

# _cpb_is_abs <path> — retorna 0 se o caminho for absoluto (comeca com "/").
_cpb_is_abs() {
  case "${1:-}" in
    /*) return 0 ;;
    *)  return 1 ;;
  esac
}

# _cpb_task_dir <task_slug> — ecoa o diretorio absoluto da task. Retorna 1 se
# nao encontrar .hspec/tasks/<slug>/ a partir da raiz do repo.
_cpb_task_dir() {
  local slug="${1:-}"
  local root
  root="$(_cpb_repo_root)" || return 1
  local dir="$root/.hspec/tasks/$slug"
  [[ -d "$dir" ]] || return 1
  printf '%s' "$dir"
}

# build_harness_plan_briefing
#   $1 TASK_SLUG            (obrigatorio)
#   $2 PHASE_SLUG_OR_EMPTY  (opcional; quando preenchido injeta phase-context)
#   $3 ITERATION            (obrigatorio; inteiro >= 1)
#   $4 OUTPUT_PLAN_PATH     (obrigatorio; deve ser absoluto)
#   $5 PREV_PLAN_OR_EMPTY   (opcional; caminho do PLAN.md da iteracao anterior)
#   $6 PREV_REVIEW_OR_EMPTY (opcional; caminho do review.json anterior)
#
# Imprime no stdout um JSON que respeita o schema de briefing do llm_harness
# (plugins/engineering/shared/lib/llm_harness/schema.py).
build_harness_plan_briefing() {
  local task_slug="${1:-}"
  local phase_slug="${2:-}"
  local iteration="${3:-}"
  local output_plan_path="${4:-}"
  local prev_plan="${5:-}"
  local prev_review="${6:-}"

  if [[ -z "$task_slug" || -z "$iteration" || -z "$output_plan_path" ]]; then
    _cpb_err "build_harness_plan_briefing requer TASK_SLUG, ITERATION e OUTPUT_PLAN_PATH"
    return 1
  fi

  if ! _cpb_is_abs "$output_plan_path"; then
    _cpb_err "OUTPUT_PLAN_PATH deve ser absoluto (recebido: '$output_plan_path')"
    return 1
  fi

  local repo_root
  repo_root="$(_cpb_repo_root)" || { _cpb_err "nao foi possivel resolver a raiz do repo via git"; return 1; }

  local plugin_root
  plugin_root="$(_cpb_plugin_root)" || { _cpb_err "nao foi possivel resolver a raiz do plugin"; return 1; }

  local task_dir
  task_dir="$(_cpb_task_dir "$task_slug")" || { _cpb_err "diretorio da task nao encontrado: .hspec/tasks/$task_slug"; return 1; }

  local task_md="$task_dir/TASK.md"
  local findings_md="$task_dir/FINDINGS.md"
  local decisions_json="$task_dir/decisions.json"
  local roadmap_md="$task_dir/ROADMAP.md"

  for f in "$task_md" "$findings_md" "$decisions_json"; do
    if [[ ! -f "$f" ]]; then
      _cpb_err "arquivo obrigatorio ausente: $f"
      return 1
    fi
  done

  local plan_format_md="$plugin_root/skills/hspec-create-plan/PLAN-FORMAT.md"
  if [[ ! -f "$plan_format_md" ]]; then
    _cpb_err "PLAN-FORMAT.md nao encontrado em $plan_format_md"
    return 1
  fi

  # Monta o conteudo do system: persona create-plan + PLAN-FORMAT.md verbatim.
  local persona
  persona="$(cat <<'EOF'
Voce e o agente plan-builder da skill hspec-create-plan. Sua tarefa e produzir um PLAN.md valido conforme PLAN-FORMAT.md, inlined abaixo.

Regras de saida obrigatorias:
- Responda APENAS com o conteudo cru do PLAN.md.
- O primeiro byte persistivel da resposta deve ser o primeiro "-" do frontmatter YAML.
- Nao envolva a resposta em fences markdown, yaml, xml ou qualquer outro bloco.
- Nao adicione preambulo, epilogo, saudacao, explicacao, nem frases como "Agora vou gerar..." ou "Segue o plano".
- Nao produza ROADMAP.md dentro deste output; quando houver phase, produza somente o PLAN.md daquela phase.

Exemplo minimo de abertura valida:
---
plan_id: example-task/01-example-phase
task_slug: example-task
mode: multi-phase
phase: 01-example-phase
generated: 2026-05-18
iteration: 1
---

# PLAN: Example phase
EOF
)"

  local system_tmp
  system_tmp="$(mktemp -t cpb-system.XXXXXX)" || { _cpb_err "mktemp falhou"; return 1; }
  {
    printf '%s\n\n' "$persona"
    printf '<plan-format>\n'
    cat "$plan_format_md"
    printf '\n</plan-format>\n'
  } >"$system_tmp"

  # Monta o conteudo do user: TASK.md, FINDINGS.md, decisions.json, ROADMAP.md
  # (se existir) e, quando phase_slug nao for vazio, phase-context + planos das
  # fases anteriores em ordem alfabetica.
  local user_tmp
  user_tmp="$(mktemp -t cpb-user.XXXXXX)" || { _cpb_err "mktemp falhou"; rm -f "$system_tmp"; return 1; }
  {
    printf '<task-md path="%s">\n' "$task_md"
    cat "$task_md"
    printf '\n</task-md>\n\n'

    printf '<findings-md path="%s">\n' "$findings_md"
    cat "$findings_md"
    printf '\n</findings-md>\n\n'

    printf '<decisions-json path="%s">\n' "$decisions_json"
    cat "$decisions_json"
    printf '\n</decisions-json>\n\n'

    if [[ -f "$roadmap_md" ]]; then
      printf '<roadmap-md path="%s">\n' "$roadmap_md"
      cat "$roadmap_md"
      printf '\n</roadmap-md>\n\n'
    fi

    if [[ -n "$phase_slug" ]]; then
      printf '<phase-context phase="%s">\n' "$phase_slug"
      printf 'Voce esta planejando a fase "%s" (mode: multi-phase). Use frontmatter mode: multi-phase e phase: %s. Os planos das fases anteriores estao inlined abaixo para garantir continuidade e nao duplicar tarefas.\n' "$phase_slug" "$phase_slug"
      printf 'Produza somente o PLAN.md desta fase. Nao gere nem reescreva ROADMAP.md neste output.\n'
      printf '</phase-context>\n\n'

      local phases_dir="$task_dir/phases"
      if [[ -d "$phases_dir" ]]; then
        local prev_phase
        # Lista alfabetica de diretorios de fase < phase_slug.
        while IFS= read -r prev_phase; do
          [[ -z "$prev_phase" ]] && continue
          local prev_plan_path="$phases_dir/$prev_phase/PLAN.md"
          if [[ -f "$prev_plan_path" ]]; then
            printf '<previous-phase-plan phase="%s" path="%s">\n' "$prev_phase" "$prev_plan_path"
            cat "$prev_plan_path"
            printf '\n</previous-phase-plan>\n\n'
          fi
        done < <(
          if [[ -d "$phases_dir" ]]; then
            find "$phases_dir" -mindepth 1 -maxdepth 1 -type d \
              -exec basename {} \; 2>/dev/null \
              | LC_ALL=C sort \
              | awk -v target="$phase_slug" '$0 < target'
          fi
        )
      fi
    fi
  } >"$user_tmp"

  # Mensagem de revisao (iteracao > 1) so e adicionada se ambos os arquivos
  # anteriores existirem.
  local have_revision=0
  local revision_tmp=""
  if [[ -n "$prev_plan" && -n "$prev_review" ]]; then
    if [[ ! -f "$prev_plan" ]]; then
      _cpb_err "PREV_PLAN nao encontrado: $prev_plan"
      rm -f "$system_tmp" "$user_tmp"
      return 1
    fi
    if [[ ! -f "$prev_review" ]]; then
      _cpb_err "PREV_REVIEW nao encontrado: $prev_review"
      rm -f "$system_tmp" "$user_tmp"
      return 1
    fi
    revision_tmp="$(mktemp -t cpb-revision.XXXXXX)" || { _cpb_err "mktemp falhou"; rm -f "$system_tmp" "$user_tmp"; return 1; }
    {
      printf 'Aborde cada issue major listado no review anterior antes de propor mudancas.\n\n'
      printf '<previous-plan path="%s">\n' "$prev_plan"
      cat "$prev_plan"
      printf '\n</previous-plan>\n\n'
      printf '<previous-review path="%s">\n' "$prev_review"
      cat "$prev_review"
      printf '\n</previous-review>\n'
    } >"$revision_tmp"
    have_revision=1
  fi

  local purpose="plan-iter-${iteration}"

  # jq -n com --rawfile garante que conteudos com aspas/backslashes sejam
  # serializados como strings JSON validas sem concatenacao manual.
  local jq_status=0
  if [[ "$have_revision" -eq 1 ]]; then
    jq -n \
      --arg provider "deepseek" \
      --arg model "deepseek-v4-pro" \
      --arg reasoning_effort "max" \
      --argjson streaming true \
      --arg purpose "$purpose" \
      --arg output_path "$output_plan_path" \
      --arg allowlist_root "$repo_root" \
      --argjson max_calls 64 \
      --rawfile sys "$system_tmp" \
      --rawfile usr "$user_tmp" \
      --rawfile rev "$revision_tmp" \
      '{
        provider: $provider,
        model: $model,
        reasoning_effort: $reasoning_effort,
        streaming: $streaming,
        purpose: $purpose,
        output_path: $output_path,
        tools: {
          allowlist_root: $allowlist_root,
          enabled: ["read_file","list_dir","grep"],
          max_calls: $max_calls
        },
        messages: [
          { role: "system", content: $sys },
          { role: "user",   content: $usr },
          { role: "user",   content: $rev }
        ]
      }'
    jq_status=$?
  else
    jq -n \
      --arg provider "deepseek" \
      --arg model "deepseek-v4-pro" \
      --arg reasoning_effort "max" \
      --argjson streaming true \
      --arg purpose "$purpose" \
      --arg output_path "$output_plan_path" \
      --arg allowlist_root "$repo_root" \
      --argjson max_calls 64 \
      --rawfile sys "$system_tmp" \
      --rawfile usr "$user_tmp" \
      '{
        provider: $provider,
        model: $model,
        reasoning_effort: $reasoning_effort,
        streaming: $streaming,
        purpose: $purpose,
        output_path: $output_path,
        tools: {
          allowlist_root: $allowlist_root,
          enabled: ["read_file","list_dir","grep"],
          max_calls: $max_calls
        },
        messages: [
          { role: "system", content: $sys },
          { role: "user",   content: $usr }
        ]
      }'
    jq_status=$?
  fi

  rm -f "$system_tmp" "$user_tmp"
  [[ -n "$revision_tmp" ]] && rm -f "$revision_tmp"

  if [[ "$jq_status" -ne 0 ]]; then
    _cpb_err "jq falhou ao montar briefing do harness (status $jq_status)"
    return 1
  fi
  return 0
}

# build_codex_review_briefing
#   $1 PLAN_PATH   (obrigatorio; PLAN.md a ser revisado; absoluto ou relativo)
#   $2 TASK_SLUG   (obrigatorio)
#   $3 ITERATION   (obrigatorio; usado apenas como contexto textual)
#
# Imprime no stdout um JSON que respeita o schema do research-dispatch
# (chaves: question, sub_questions, context, success_criteria, output_schema).
build_codex_review_briefing() {
  local plan_path="${1:-}"
  local task_slug="${2:-}"
  local iteration="${3:-}"

  if [[ -z "$plan_path" || -z "$task_slug" || -z "$iteration" ]]; then
    _cpb_err "build_codex_review_briefing requer PLAN_PATH, TASK_SLUG e ITERATION"
    return 1
  fi
  if [[ ! -f "$plan_path" ]]; then
    _cpb_err "PLAN.md nao encontrado em $plan_path"
    return 1
  fi

  local repo_root
  repo_root="$(_cpb_repo_root)" || { _cpb_err "nao foi possivel resolver a raiz do repo via git"; return 1; }

  local plugin_root
  plugin_root="$(_cpb_plugin_root)" || { _cpb_err "nao foi possivel resolver a raiz do plugin"; return 1; }

  local task_dir
  task_dir="$(_cpb_task_dir "$task_slug")" || { _cpb_err "diretorio da task nao encontrado: .hspec/tasks/$task_slug"; return 1; }

  local task_md="$task_dir/TASK.md"
  local findings_md="$task_dir/FINDINGS.md"
  local decisions_json="$task_dir/decisions.json"
  for f in "$task_md" "$findings_md" "$decisions_json"; do
    if [[ ! -f "$f" ]]; then
      _cpb_err "arquivo obrigatorio ausente: $f"
      return 1
    fi
  done

  local plan_format_md="$plugin_root/skills/hspec-create-plan/PLAN-FORMAT.md"
  local verdict_format_md="$plugin_root/skills/shared/VERDICT-FORMAT.md"
  if [[ ! -f "$plan_format_md" ]]; then
    _cpb_err "PLAN-FORMAT.md nao encontrado em $plan_format_md"
    return 1
  fi
  if [[ ! -f "$verdict_format_md" ]]; then
    _cpb_err "VERDICT-FORMAT.md nao encontrado em $verdict_format_md"
    return 1
  fi

  # Bloco unico de context com todos os artefatos relevantes inlined.
  local ctx_tmp
  ctx_tmp="$(mktemp -t cpb-codex-ctx.XXXXXX)" || { _cpb_err "mktemp falhou"; return 1; }
  {
    printf 'Iteracao da revisao: %s\n\n' "$iteration"
    printf '<task-md path="%s">\n' "$task_md"
    cat "$task_md"
    printf '\n</task-md>\n\n'

    printf '<findings-md path="%s">\n' "$findings_md"
    cat "$findings_md"
    printf '\n</findings-md>\n\n'

    printf '<decisions-json path="%s">\n' "$decisions_json"
    cat "$decisions_json"
    printf '\n</decisions-json>\n\n'

    printf '<plan-md path="%s">\n' "$plan_path"
    cat "$plan_path"
    printf '\n</plan-md>\n\n'

    printf '<plan-format path="%s">\n' "$plan_format_md"
    cat "$plan_format_md"
    printf '\n</plan-format>\n'
  } >"$ctx_tmp"

  local question="Revise o PLAN.md em $plan_path seguindo VERDICT-FORMAT.md e retorne somente JSON de veredito (PASS, REVISE ou BLOCK), sem markdown fences ou prosa."

  jq -n \
    --arg question "$question" \
    --rawfile context "$ctx_tmp" \
    --rawfile output_schema "$verdict_format_md" \
    '{
       question: $question,
       sub_questions: [
         "O frontmatter YAML esta presente, bem-formado e com todos os campos obrigatorios (plan_id, task_slug, mode, generated, iteration; phase quando mode == multi-phase)?",
         "Todos os blocos <task> tem ids no formato T-NN (>=2 digitos), unicos e sequenciais, com children obrigatorios nao vazios?",
         "Cada referencia em <depends_on> resolve para um id existente no mesmo plano e o grafo nao tem ciclos?",
         "O plano respeita decisions.json e nao contradiz ADRs ou itens travados em FINDINGS.md?",
         "O escopo se mantem dentro do que foi grilhado em FINDINGS.md, sem widening silencioso ou novas premissas?",
         "Os criterios de verificacao sao mecanicamente checaveis (comandos, asserts) em vez de subjetivos?"
       ],
       context: $context,
       success_criteria: [
         "Frontmatter YAML presente e bem-formado com todos os campos obrigatorios",
         "Campo phase presente se-e-somente-se mode == multi-phase",
         "Todos os ids de task casam com ^T-\\d{2,}$ e sao unicos e sequenciais",
         "Children obrigatorios (<name>, <description>, <files_to_touch>, <depends_on>, <verification_criteria>) presentes e nao vazios",
         "Toda referencia em depends_on resolve para outra task do mesmo plano",
         "Grafo de depends_on aciclico",
         "Nenhuma task contradiz entrada de decisions.json",
         "Nenhuma task viola ADRs do projeto",
         "Escopo limitado ao que foi grilhado em FINDINGS.md (sem widening)",
         "Entry points sugeridos em FINDINGS.md aparecem em <files_to_touch> da task correspondente (ou divergencia explicada)"
       ],
       output_schema: $output_schema,
       output_kind: "verdict"
     }'
  local status=$?
  rm -f "$ctx_tmp"
  if [[ "$status" -ne 0 ]]; then
    _cpb_err "jq falhou ao montar briefing do codex (status $status)"
    return 1
  fi
  return 0
}
