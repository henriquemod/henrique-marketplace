#!/usr/bin/env bash
# worktree-helpers.sh — primitives bash para o fluxo worktree do hspec-implement-plan.
#
# Carregado tanto via `source` (para chamar funções) quanto executado diretamente
# (cada função tem um docstring explicando sua interface).
#
# Referência: .hspec/tasks/2026-05-16-add-worktree-support-to-hspec/plan.md (T-02)
# Decisões: #6 (overlap), #7 (submódulo), #8 (cleanup), #9 (capability).

set -euo pipefail

# Carrega utilitários compartilhados (find_hspec_root, die).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

# compute_max_wave_width <canonical_json>
# Lê o JSON canônico produzido por compute-waves.sh (de um arquivo) e imprime
# em stdout o tamanho da maior wave. Exit 0 em sucesso; != 0 se o JSON for inválido.
compute_max_wave_width() {
  local json_file="${1:?uso: compute_max_wave_width <canonical_json_file>}"
  jq -e '[.waves[] | length] | max // 0' "$json_file"
}

# detect_intra_wave_overlap <canonical_json> <wave_index>
# Extrai files_to_touch de cada task da wave (0-indexed) e verifica se há
# arquivos compartilhados entre duas tasks. Sempre exit 0 (não bloqueia caller).
# Imprime "OK" se não há overlap, ou "OVERLAP: <file> shared by <task_a>,<task_b>"
# para cada par detectado. Nunca chama LLM.
detect_intra_wave_overlap() {
  local json_file="${1:?uso: detect_intra_wave_overlap <canonical_json> <wave_index>}"
  local wave_idx="${2:?uso: detect_intra_wave_overlap <canonical_json> <wave_index>}"

  # Espera estrutura: { waves: [[id,...]], tasks: { <id>: { files_to_touch: [...] } } }
  # Se tasks não estiver presente no JSON canônico, aceita fallback via .tasks[] array.
  local overlaps
  overlaps=$(jq -r --argjson w "$wave_idx" '
    def task_files(id):
      (.tasks[id].files_to_touch // .tasks[id] // []) as $direct
      | if ($direct | type) == "array" then $direct
        else (
          (.tasks // []) | map(select(.id == id)) | .[0].files_to_touch // []
        )
        end;
    .waves[$w] as $ids
    | [ range(0; $ids|length) as $i
        | range($i+1; $ids|length) as $j
        | ($ids[$i]) as $a | ($ids[$j]) as $b
        | (task_files($a)) as $fa
        | (task_files($b)) as $fb
        | ($fa - ($fa - $fb))[]
        | "OVERLAP: \(.) shared by \($a),\($b)"
      ]
    | .[]
  ' "$json_file" 2>/dev/null || true)

  if [[ -z "$overlaps" ]]; then
    echo "OK"
  else
    echo "$overlaps"
  fi
  return 0
}

# compute_submodule_paths
# Parseia .gitmodules na raiz do repo (find_hspec_root) e imprime em stdout
# um caminho de submódulo por linha (relativo à raiz). Vazio + exit 0 se não
# há .gitmodules.
compute_submodule_paths() {
  local root
  root="$(find_hspec_root)" || root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
  local gm="$root/.gitmodules"
  if [[ ! -f "$gm" ]]; then
    return 0
  fi
  # Linhas do tipo:  path = some/sub/dir
  awk -F'=' '/^[[:space:]]*path[[:space:]]*=/ { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2 }' "$gm"
}

# task_touches_submodule <task_json_file> <submodule_paths_file>
# Lê uma task em JSON ({ files_to_touch: [...] }) e o arquivo com paths de
# submódulos (um por linha). Exit 0 se algum file_to_touch está dentro de um
# submódulo; exit 1 caso contrário (também 1 se a lista de submódulos é vazia).
task_touches_submodule() {
  local task_json="${1:?uso: task_touches_submodule <task_json> <submodule_paths_file>}"
  local submods_file="${2:?uso: task_touches_submodule <task_json> <submodule_paths_file>}"

  [[ -s "$submods_file" ]] || return 1

  local files
  files=$(jq -r '.files_to_touch[]?' "$task_json" 2>/dev/null || true)
  [[ -n "$files" ]] || return 1

  while IFS= read -r sub; do
    [[ -z "$sub" ]] && continue
    while IFS= read -r f; do
      [[ -z "$f" ]] && continue
      if [[ "$f" == "$sub" || "$f" == "$sub/"* ]]; then
        return 0
      fi
    done <<< "$files"
  done < "$submods_file"

  return 1
}

# merge_worktree_branch <branch> <target_branch> [slug]
# Integra <branch> em <target_branch> via `git merge --no-ff` a partir do
# target branch do orquestrador (assume-se que o caller já fez checkout no
# target). Usa mensagem padronizada "Merge hspec task <slug> into <target>".
# Em conflito, NÃO chama `git merge --abort` — deixa o estado para inspeção
# manual — e retorna 10. Para outras falhas de merge, retorna 2.
merge_worktree_branch() {
  local branch="${1:?uso: merge_worktree_branch <branch> <target_branch> [slug]}"
  local target="${2:?uso: merge_worktree_branch <branch> <target_branch> [slug]}"
  local slug="${3:-$branch}"

  # Verifica se há commits exclusivos para integrar.
  local commits
  commits=$(git rev-list --reverse "$target..$branch" 2>/dev/null || true)
  if [[ -z "$commits" ]]; then
    echo "INFO: nenhum commit exclusivo em $branch para mergear em $target" >&2
    return 0
  fi

  local msg="Merge hspec task $slug into $target"

  if ! git merge --no-ff -m "$msg" "$branch"; then
    # Detecta conflito de merge (presença de MERGE_HEAD) e devolve código 10.
    local git_dir
    git_dir="$(git rev-parse --git-dir 2>/dev/null || echo ".git")"
    if [[ -f "$git_dir/MERGE_HEAD" ]]; then
      echo "MERGE_CONFLICT: branch=$branch target=$target — estado preservado para inspeção (não foi feito merge --abort)" >&2
      return 10
    fi
    echo "MERGE_ERROR: branch=$branch target=$target" >&2
    return 2
  fi
  return 0
}

# cherry_pick_worktree_branch — shim de compatibilidade legado.
# Delega para merge_worktree_branch. Mantido porque test_worktree_helpers.sh
# e hspec-implement-plan/SKILL.md ainda referenciam o nome antigo.
cherry_pick_worktree_branch() {
  merge_worktree_branch "$@"
}

# cleanup_worktree_silent <path> <branch>
# Remove a worktree (force) e deleta a branch local. Usado no caminho feliz
# e nas opções reverter/refazer. Falhas são silenciadas (best-effort cleanup).
cleanup_worktree_silent() {
  local path="${1:?uso: cleanup_worktree_silent <path> <branch>}"
  local branch="${2:?uso: cleanup_worktree_silent <path> <branch>}"
  git worktree remove "$path" --force >/dev/null 2>&1 || true
  git branch -D "$branch" >/dev/null 2>&1 || true
  return 0
}

# apply_worktree_hygiene <worktree-path>
# Aplica configuração local de higiene a uma worktree recém-criada. Deve ser
# invocada pelo orquestrador logo após `git worktree add`. Escopo --local
# (NÃO global): afeta apenas esta worktree.
#
# - Desabilita gc.auto para evitar GC concorrente entre worktrees irmãs que
#   compartilham o object store.
#
# NOTA: `git stash` é PROIBIDO dentro do executor da worktree porque o reflog
# do stash é compartilhado entre todas as worktrees do repo (refs/stash mora
# no .git principal), causando contaminação cruzada entre tasks paralelas.
#
# NOTA: cleanup de worktree DEVE usar `git worktree remove` (ver
# cleanup_worktree_silent / print_manual_cleanup_cmd) — NUNCA `rm -rf`, que
# deixa metadata órfã em .git/worktrees/ e corrompe o índice administrativo.
apply_worktree_hygiene() {
  local wt_path="${1:?uso: apply_worktree_hygiene <worktree-path>}"
  git -C "$wt_path" config --local gc.auto 0
}

# print_manual_cleanup_cmd <path> <branch>
# Emite EXATAMENTE a string literal de cleanup manual (decisão #8). Forma única.
print_manual_cleanup_cmd() {
  local path="${1:?uso: print_manual_cleanup_cmd <path> <branch>}"
  local branch="${2:?uso: print_manual_cleanup_cmd <path> <branch>}"
  echo "git worktree remove $path --force && git branch -D $branch"
}

# detect_worktree_runtime_capability
# Heurística fail-closed (decisão #9 8a): exit 0 se runtime Agent(isolation="worktree")
# está disponível — sinalizado por env CLAUDE_CODE_AGENT_RUNTIME OU pelo marker
# `.claude/agent-runtime` em algum ancestral do cwd. Caso contrário, exit 1.
detect_worktree_runtime_capability() {
  if [[ -n "${CLAUDE_CODE_AGENT_RUNTIME:-}" ]]; then
    return 0
  fi
  local dir
  dir="$(pwd)"
  while [[ "$dir" != "/" ]]; do
    if [[ -e "$dir/.claude/agent-runtime" ]]; then
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

# Permite execução direta com nome da função como primeiro argumento,
# útil para testes shell e debugging ad-hoc.
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  if [[ $# -gt 0 ]]; then
    fn="$1"; shift
    "$fn" "$@"
  fi
fi
