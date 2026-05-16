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

echo "Todos os checks passaram."
