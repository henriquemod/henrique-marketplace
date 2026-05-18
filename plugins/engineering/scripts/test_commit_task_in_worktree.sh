#!/usr/bin/env bash
# Non-regression: `hspec commit run` + find_hspec_root work when cwd is inside
# a git worktree of the main repo. Repo convention is test_*.sh (não bats).
#
# Cenário:
#   1. Cria repo temp com .hspec/state.json comprometido (active_task=demo).
#   2. Faz `git worktree add` numa branch nova.
#   3. De dentro da worktree, source lib/hspec_common.sh e chama find_hspec_root —
#      deve resolver para a raiz da worktree (que contém .hspec/ via checkout).
#   4. Chama `hspec commit run` dentro da worktree e confere que o subject
#      estruturado é preservado.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HSPEC_BIN="$(cd "$SCRIPT_DIR/.." && pwd)/bin/hspec"
COMMON_SH="$SCRIPT_DIR/lib/hspec_common.sh"

[[ -x "$HSPEC_BIN" ]] || { echo "FAIL: $HSPEC_BIN não executável" >&2; exit 1; }
[[ -f "$COMMON_SH"   ]] || { echo "FAIL: $COMMON_SH ausente" >&2; exit 1; }

COUNTERS="$(mktemp)"
printf '0 0\n' > "$COUNTERS"
pass() {
  read -r p f < "$COUNTERS"; printf '%s %s\n' "$((p+1))" "$f" > "$COUNTERS"
  echo "  ok: $1"
}
fail() {
  read -r p f < "$COUNTERS"; printf '%s %s\n' "$p" "$((f+1))" > "$COUNTERS"
  echo "  FAIL: $1" >&2
}

GIT_CFG=(-c user.email=test@test.local -c user.name=test -c commit.gpgsign=false)

TD="$(mktemp -d)"
WT="$(mktemp -d)"
rmdir "$WT"  # git worktree add precisa que o destino não exista
cleanup() {
  # Remove worktree primeiro, depois o repo principal.
  if [[ -d "$WT" ]]; then
    git -C "$TD" worktree remove --force "$WT" >/dev/null 2>&1 || true
    rm -rf "$WT"
  fi
  rm -rf "$TD"
  rm -f "$COUNTERS"
}
trap cleanup EXIT

# --- Setup: repo principal com .hspec/ comprometido na branch main.
(
  cd "$TD"
  git "${GIT_CFG[@]}" init -q -b main
  mkdir -p .hspec/tasks/demo
  printf '{"active_task": "demo", "version": 1}\n' > .hspec/state.json
  echo "seed" > seed.txt
  git "${GIT_CFG[@]}" add .hspec seed.txt
  git "${GIT_CFG[@]}" commit -q -m "seed: hspec scaffold"
  git "${GIT_CFG[@]}" worktree add -b wt-branch "$WT" >/dev/null
)

# --- Caso 1: find_hspec_root dentro da worktree resolve para a worktree
echo "Case 1: find_hspec_root dentro da worktree"
(
  cd "$WT"
  # Sanity: worktree tem .hspec/ no working tree (checkout do commit seed)
  [[ -d "$WT/.hspec" ]] || { echo "FAIL: worktree não tem .hspec/ checked out" >&2; exit 1; }
  # shellcheck disable=SC1090
  source "$COMMON_SH"
  ROOT="$(find_hspec_root)"
  if [[ "$ROOT" == "$WT" ]]; then
    pass "find_hspec_root retorna a raiz da worktree ($ROOT)"
  else
    fail "esperado '$WT', obtido '$ROOT'"
  fi
)

# --- Caso 2: hspec commit run dentro da worktree preserva subject estruturado
echo "Case 2: hspec commit run dentro da worktree"
(
  cd "$WT"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
  echo "from worktree" > wt-file.txt
  git add wt-file.txt
  "$HSPEC_BIN" commit run \
    --stage implement \
    --subject "feat(commits): add worktree fixture file" \
    --body "Exercise commit root discovery from an isolated worktree." >/dev/null
  subj="$(git log -1 --pretty=%s)"
  if [[ "$subj" == "feat(commits): add worktree fixture file" ]]; then
    pass "subject preservado dentro da worktree: $subj"
  else
    fail "esperado subject estruturado preservado, obtido '$subj'"
  fi
)

echo
read -r PASS FAIL < "$COUNTERS"
echo "Total: $((PASS+FAIL)) | PASS: $PASS | FAIL: $FAIL"
[[ $FAIL -eq 0 ]]
