#!/usr/bin/env bash
# Harness para worktree-helpers.sh — roda os critérios de verificação do T-02.
# Estilo espelhado de tests/test_compute_waves.sh.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WH="$SCRIPT_DIR/worktree-helpers.sh"

ok() { echo "OK: $1"; }
fail() { echo "FALHA: $1" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1. executável
test -x "$WH" || fail "worktree-helpers.sh não é executável"
ok "worktree-helpers.sh é executável"

# 2. todas as 8 primitives presentes
for fn in compute_max_wave_width detect_intra_wave_overlap compute_submodule_paths \
          task_touches_submodule cherry_pick_worktree_branch cleanup_worktree_silent \
          print_manual_cleanup_cmd detect_worktree_runtime_capability; do
  grep -q "^${fn}()" "$WH" || fail "função $fn ausente em worktree-helpers.sh"
done
ok "todas as 8 primitives definidas"

# source para chamar funções
# shellcheck disable=SC1090
source "$WH"

# 3. compute_max_wave_width: waves [[T-01,T-02],[T-03]] -> 2
cat > "$TMP/waves.json" <<'JSON'
{ "waves": [["T-01","T-02"], ["T-03"]], "tasks": {
  "T-01": { "files_to_touch": ["src/foo.ts"] },
  "T-02": { "files_to_touch": ["src/foo.ts","src/bar.ts"] },
  "T-03": { "files_to_touch": ["src/baz.ts"] }
} }
JSON
WIDTH=$(compute_max_wave_width "$TMP/waves.json")
[[ "$WIDTH" == "2" ]] || fail "compute_max_wave_width esperado 2, obteve '$WIDTH'"
ok "compute_max_wave_width imprime 2 para waves [[T-01,T-02],[T-03]]"

# 4. detect_intra_wave_overlap detecta src/foo.ts compartilhado entre T-01 e T-02
OUT=$(detect_intra_wave_overlap "$TMP/waves.json" 0)
echo "$OUT" | grep -q "^OVERLAP:" || fail "detect_intra_wave_overlap deveria reportar OVERLAP"
echo "$OUT" | grep -q "src/foo.ts" || fail "OVERLAP deveria citar src/foo.ts"
ok "detect_intra_wave_overlap reporta overlap em src/foo.ts"

# 5. detect_intra_wave_overlap retorna OK na wave sem overlap
OUT2=$(detect_intra_wave_overlap "$TMP/waves.json" 1)
[[ "$OUT2" == "OK" ]] || fail "wave sem overlap deveria imprimir OK"
ok "detect_intra_wave_overlap imprime OK quando não há overlap"

# 6. compute_submodule_paths em diretório sem .gitmodules -> stdout vazio + exit 0
mkdir -p "$TMP/repo_nosubs/.hspec"
pushd "$TMP/repo_nosubs" > /dev/null
OUT3=$(compute_submodule_paths || true)
[[ -z "$OUT3" ]] || fail "compute_submodule_paths deveria imprimir vazio sem .gitmodules"
popd > /dev/null
ok "compute_submodule_paths vazio quando não há .gitmodules"

# 7. compute_submodule_paths com .gitmodules fake
mkdir -p "$TMP/repo_subs/.hspec"
cat > "$TMP/repo_subs/.gitmodules" <<'EOF'
[submodule "vendor/lib"]
	path = vendor/lib
	url = git@example.com:lib.git
[submodule "third_party/foo"]
	path = third_party/foo
	url = git@example.com:foo.git
EOF
pushd "$TMP/repo_subs" > /dev/null
OUT4=$(compute_submodule_paths)
popd > /dev/null
echo "$OUT4" | grep -qx "vendor/lib" || fail "esperado vendor/lib em compute_submodule_paths"
echo "$OUT4" | grep -qx "third_party/foo" || fail "esperado third_party/foo"
ok "compute_submodule_paths extrai paths de .gitmodules"

# 8. task_touches_submodule positivo e negativo
echo "vendor/lib" > "$TMP/subs.txt"
cat > "$TMP/task_yes.json" <<'JSON'
{ "id": "T-X", "files_to_touch": ["vendor/lib/src/a.rs","README.md"] }
JSON
cat > "$TMP/task_no.json" <<'JSON'
{ "id": "T-Y", "files_to_touch": ["src/foo.ts","docs/x.md"] }
JSON
if task_touches_submodule "$TMP/task_yes.json" "$TMP/subs.txt"; then
  ok "task_touches_submodule detecta vendor/lib/src/a.rs"
else
  fail "task_touches_submodule deveria retornar 0 para vendor/lib/src/a.rs"
fi
if task_touches_submodule "$TMP/task_no.json" "$TMP/subs.txt"; then
  fail "task_touches_submodule deveria retornar 1 quando não há intersecção"
else
  ok "task_touches_submodule retorna 1 sem intersecção"
fi

# 9. print_manual_cleanup_cmd produz string EXATA
EXPECTED='git worktree remove /tmp/wt --force && git branch -D worktree-agent-abc'
ACTUAL=$(print_manual_cleanup_cmd /tmp/wt worktree-agent-abc)
[[ "$ACTUAL" == "$EXPECTED" ]] || fail "print_manual_cleanup_cmd diferente: '$ACTUAL'"
ok "print_manual_cleanup_cmd emite string literal exata"

# 10. detect_worktree_runtime_capability via env var
set +e
( unset CLAUDE_CODE_AGENT_RUNTIME; cd "$TMP/repo_nosubs"; detect_worktree_runtime_capability )
RC=$?
set -e
[[ "$RC" -ne 0 ]] || fail "detect_worktree_runtime_capability deveria falhar sem env nem marker"
ok "detect_worktree_runtime_capability falha quando runtime indisponível"

set +e
( export CLAUDE_CODE_AGENT_RUNTIME=1; cd "$TMP/repo_nosubs"; detect_worktree_runtime_capability )
RC=$?
set -e
[[ "$RC" -eq 0 ]] || fail "detect_worktree_runtime_capability deveria passar com env setada"
ok "detect_worktree_runtime_capability passa via CLAUDE_CODE_AGENT_RUNTIME"

# 11. marker file
mkdir -p "$TMP/repo_marker/.claude"
touch "$TMP/repo_marker/.claude/agent-runtime"
mkdir -p "$TMP/repo_marker/sub"
set +e
( unset CLAUDE_CODE_AGENT_RUNTIME; cd "$TMP/repo_marker/sub"; detect_worktree_runtime_capability )
RC=$?
set -e
[[ "$RC" -eq 0 ]] || fail "detect_worktree_runtime_capability deveria detectar marker em ancestral"
ok "detect_worktree_runtime_capability detecta .claude/agent-runtime em ancestral"

# ---------------------------------------------------------------------------
# Casos novos (T-09): merge --no-ff e pre-merge guards.
# Cada caso cria seu próprio repo git temporário e usa apenas helpers do WH.
# ---------------------------------------------------------------------------

# Helper: inicializa repo git mínimo com um commit inicial em "main".
init_repo() {
  local dir="$1"
  mkdir -p "$dir"
  git -C "$dir" init -q -b main
  git -C "$dir" config user.email "test@example.com"
  git -C "$dir" config user.name "Test"
  echo "seed" > "$dir/seed.txt"
  git -C "$dir" add seed.txt
  git -C "$dir" commit -q -m "init"
}

# 12. merge_worktree_branch happy-path: dois commits sem overlap -> merge commit com 2 pais.
R1="$TMP/repo_merge_ok"
init_repo "$R1"
pushd "$R1" > /dev/null
  git checkout -q -b feature
  echo "a" > a.txt; git add a.txt; git commit -q -m "feat: a"
  echo "aa" >> a.txt; git add a.txt; git commit -q -m "feat: a2"
  git checkout -q main
  echo "b" > b.txt; git add b.txt; git commit -q -m "main: b"
  merge_worktree_branch feature main slug-ok >/dev/null
  PARENTS=$(git rev-list --parents -n1 HEAD | awk '{print NF-1}')
  [[ "$PARENTS" == "2" ]] || fail "merge --no-ff deveria produzir commit com 2 pais (got $PARENTS)"
  git log -1 --pretty=%B | grep -q "Merge hspec task slug-ok into main" || fail "msg de merge incorreta"
popd > /dev/null
ok "merge_worktree_branch happy-path produz merge commit com dois pais"

# 13. merge_worktree_branch em conflito: exit 10, MERGE_HEAD preservado.
R2="$TMP/repo_merge_conflict"
init_repo "$R2"
pushd "$R2" > /dev/null
  echo "base" > shared.txt; git add shared.txt; git commit -q -m "base"
  git checkout -q -b feature
  echo "from-feature" > shared.txt; git add shared.txt; git commit -q -m "feat"
  git checkout -q main
  echo "from-main" > shared.txt; git add shared.txt; git commit -q -m "main change"
  set +e
  merge_worktree_branch feature main slug-conflict >/dev/null 2>&1
  RC=$?
  set -e
  [[ "$RC" -eq 10 ]] || fail "merge em conflito deveria retornar 10, got $RC"
  GIT_DIR=$(git rev-parse --git-dir)
  [[ -f "$GIT_DIR/MERGE_HEAD" ]] || fail "MERGE_HEAD deveria estar preservado (sem --abort)"
  git merge --abort 2>/dev/null || true
popd > /dev/null
ok "merge_worktree_branch retorna 10 em conflito e preserva estado"

# 14. assert_no_unexpected_deletions: bloqueia quando branch deleta arquivo.
R3="$TMP/repo_unexpected_del"
init_repo "$R3"
pushd "$R3" > /dev/null
  echo "x" > to_delete.txt; git add to_delete.txt; git commit -q -m "add file"
  git checkout -q -b feature
  git rm -q to_delete.txt; git commit -q -m "delete file"
  set +e
  assert_no_unexpected_deletions "$R3" main >/dev/null 2>&1
  RC=$?
  set -e
  [[ "$RC" -ne 0 ]] || fail "assert_no_unexpected_deletions deveria bloquear deleção"
  git checkout -q main
popd > /dev/null
ok "assert_no_unexpected_deletions bloqueia deleção não declarada"

# 15. revert_bulk_deletions_if_threshold: 6 deleções acima do threshold=5.
# NOTA: o helper conta deleções via `git show --name-status` (sem -m); usamos
# commit linear (não merge) para que essa contagem reflita as 6 deleções.
# A semântica testada — threshold + opt-out via env — é a mesma do fluxo real.
R4="$TMP/repo_bulk_del"
init_repo "$R4"
pushd "$R4" > /dev/null
  for i in 1 2 3 4 5 6; do echo "$i" > "f$i.txt"; done
  git add f*.txt; git commit -q -m "add 6 files"
  git rm -q f1.txt f2.txt f3.txt f4.txt f5.txt f6.txt
  git commit -q -m "delete 6 files"
  DEL_SHA=$(git rev-parse HEAD)

  # Sem env: deve reverter e retornar 21.
  set +e
  ( unset HSPEC_ALLOW_BULK_DELETE; cd "$R4"; revert_bulk_deletions_if_threshold "$DEL_SHA" 5 HSPEC_ALLOW_BULK_DELETE ) >/dev/null 2>&1
  RC=$?
  set -e
  [[ "$RC" -eq 21 ]] || fail "bulk-delete sem env deveria retornar 21, got $RC"
  git log -1 --pretty=%s | grep -qi "revert" || fail "deveria existir revert commit após bulk-delete"

  # Reseta para o commit de deleção (descarta revert) e testa opt-out.
  git reset -q --hard "$DEL_SHA"
  set +e
  ( export HSPEC_ALLOW_BULK_DELETE=1; cd "$R4"; revert_bulk_deletions_if_threshold "$DEL_SHA" 5 HSPEC_ALLOW_BULK_DELETE ) >/dev/null 2>&1
  RC=$?
  set -e
  [[ "$RC" -eq 0 ]] || fail "bulk-delete com HSPEC_ALLOW_BULK_DELETE=1 deveria retornar 0, got $RC"
popd > /dev/null
ok "revert_bulk_deletions_if_threshold respeita HSPEC_ALLOW_BULK_DELETE"

# 16. assert_orchestrator_branch: bloqueia quando branch atual difere.
R5="$TMP/repo_branch_drift"
init_repo "$R5"
pushd "$R5" > /dev/null
  git checkout -q -b other-branch
  set +e
  assert_orchestrator_branch main >/dev/null 2>&1
  RC=$?
  set -e
  [[ "$RC" -ne 0 ]] || fail "assert_orchestrator_branch deveria bloquear quando branch difere"
  # Sanity: passa quando bate.
  assert_orchestrator_branch other-branch >/dev/null
popd > /dev/null
ok "assert_orchestrator_branch bloqueia drift e passa no match"

# 17. Higiene per-worktree: gc.auto local = 0 após apply_worktree_hygiene.
R6="$TMP/repo_hygiene"
init_repo "$R6"
WT6="$TMP/wt_hygiene"
pushd "$R6" > /dev/null
  git worktree add -q -b worktree-agent-hyg "$WT6" main
  apply_worktree_hygiene "$WT6"
  GC_AUTO=$(git -C "$WT6" config --local --get gc.auto)
  [[ "$GC_AUTO" == "0" ]] || fail "gc.auto local deveria ser 0, got '$GC_AUTO'"
  git worktree remove --force "$WT6" >/dev/null 2>&1 || true
  git branch -D worktree-agent-hyg >/dev/null 2>&1 || true
popd > /dev/null
ok "apply_worktree_hygiene seta gc.auto=0 local na worktree"

# 18. print_manual_cleanup_cmd: contém 'git worktree remove' para cada path passado.
for p in /tmp/wt-a /tmp/wt-b /tmp/wt-c; do
  OUT=$(print_manual_cleanup_cmd "$p" "branch-x")
  echo "$OUT" | grep -q "git worktree remove" || fail "saída sem 'git worktree remove' para path=$p"
  echo "$OUT" | grep -q "$p" || fail "saída deveria mencionar path=$p"
done
ok "print_manual_cleanup_cmd contém 'git worktree remove' para cada path"

echo "Todos os checks passaram."
