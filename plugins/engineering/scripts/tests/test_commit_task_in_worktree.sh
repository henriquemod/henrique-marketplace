#!/usr/bin/env bash
# Non-regression: commit-task-impl.sh + find_hspec_root work when cwd is inside
# a git worktree of the main repo, and the new structured-only CLI contract
# is enforced (no Spec-* trailers, no slug-in-subject, no stage-name-in-subject,
# no H2 lines or filename-bullets in body).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Test file lives in scripts/tests/, scripts themselves live one level up.
SCRIPTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
COMMIT_TASK="$SCRIPTS_DIR/commit-task-impl.sh"
COMMON_SH="$SCRIPTS_DIR/lib/hspec_common.sh"

[[ -x "$COMMIT_TASK" ]] || { echo "FAIL: $COMMIT_TASK não executável" >&2; exit 1; }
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

SLUG="2026-05-17-revisar-enforcement-de-commits-hspec"

TD="$(mktemp -d)"
WT="$(mktemp -d)"
rmdir "$WT"  # git worktree add precisa que o destino não exista
cleanup() {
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
  mkdir -p ".hspec/tasks/$SLUG"
  printf '{"active_task": "%s", "version": 1}\n' "$SLUG" > .hspec/state.json
  echo "seed" > seed.txt
  git "${GIT_CFG[@]}" add .hspec seed.txt
  git "${GIT_CFG[@]}" commit -q -m "seed: hspec scaffold"
  git "${GIT_CFG[@]}" worktree add -b wt-branch "$WT" >/dev/null
)

# --- Caso 1: find_hspec_root dentro da worktree resolve para a worktree
echo "Case 1: find_hspec_root dentro da worktree"
(
  cd "$WT"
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

# Configure git inside the worktree once for all subsequent cases.
(
  cd "$WT"
  git config user.email test@test.local
  git config user.name test
  git config commit.gpgsign false
)

# --- Caso 2: commit-task-impl.sh dentro da worktree usa o novo CLI estruturado
echo "Case 2: commit-task-impl.sh --stage --subject dentro da worktree"
(
  cd "$WT"
  echo "from worktree" > wt-file.txt
  git add wt-file.txt
  SUBJ="feat(commits): add worktree fixture file"
  "$COMMIT_TASK" --stage grill --subject "$SUBJ" >/dev/null
  got_subj="$(git log -1 --pretty=%s)"
  if [[ "$got_subj" == "$SUBJ" ]]; then
    pass "subject preservado verbatim: $got_subj"
  else
    fail "esperado '$SUBJ', obtido '$got_subj'"
  fi

  full_msg="$(git log -1 --format=%B)"

  # Positive: no Spec-* trailers.
  if echo "$full_msg" | grep -E '^Spec-' >/dev/null; then
    fail "mensagem contém trailer Spec-*:\n$full_msg"
  else
    pass "nenhum trailer Spec-* presente"
  fi

  # Positive: subject does not contain the slug.
  if [[ "$got_subj" == *"$SLUG"* ]]; then
    fail "subject vazou o slug: $got_subj"
  else
    pass "subject não contém o slug"
  fi

  # Positive: subject does not contain stage-name tokens.
  if echo "$got_subj" | grep -Eqw 'grill|plan|audit|implement-plan|implement|debrief'; then
    fail "subject vazou nome de stage: $got_subj"
  else
    pass "subject não contém nome de stage como token"
  fi

  # Positive: body has zero `^## ` lines.
  if echo "$full_msg" | grep -E '^## ' >/dev/null; then
    fail "body contém linha '## ':\n$full_msg"
  else
    pass "body tem zero linhas '## '"
  fi

  # Working tree should be clean after commit.
  if [[ -z "$(git status --porcelain)" ]]; then
    pass "working tree limpa após commit"
  else
    fail "working tree suja após commit: $(git status --porcelain)"
  fi
)

# --- Caso 2b: índice vazio → exit 24 com orientação de stage
echo "Case 2b: commit-task-impl.sh rejeita índice vazio com exit 24"
(
  cd "$WT"
  before="$(git rev-parse HEAD)"
  set +e
  err_out="$("$COMMIT_TASK" --stage grill --subject "feat(commits): explain staged preflight" 2>&1)"
  rc=$?
  set -e
  after="$(git rev-parse HEAD)"
  if [[ $rc -eq 24 && "$before" == "$after" && "$err_out" == *"nenhum arquivo staged"* && "$err_out" == *"git add <paths>"* ]]; then
    pass "índice vazio retorna 24 sem criar commit"
  else
    fail "esperado rc=24, HEAD estável e dica de stage; obtido rc=$rc before=$before after=$after err=$err_out"
  fi
)

# Helper to assert a commit-task-impl.sh invocation rejects (non-zero) AND produces no new commit.
assert_reject() {
  local label="$1"; shift
  local stage_file_marker="$WT/.reject-marker-$RANDOM"
  (
    cd "$WT"
    local before after
    before="$(git rev-parse HEAD)"
    # Stage some change so commit could otherwise succeed.
    echo "noise-$RANDOM" > "$stage_file_marker"
    git add "$stage_file_marker"
    set +e
    "$COMMIT_TASK" "$@" >/dev/null 2>&1
    local rc=$?
    set -e
    after="$(git rev-parse HEAD)"
    # Restore state for next case regardless of outcome.
    git reset -q HEAD -- "$stage_file_marker" >/dev/null 2>&1 || true
    rm -f "$stage_file_marker"
    if [[ $rc -ne 0 && "$before" == "$after" ]]; then
      pass "$label rejeitado (rc=$rc, sem novo commit)"
    else
      fail "$label deveria rejeitar (rc=$rc, before=$before after=$after)"
    fi
  )
}

# --- Caso 3: subject contendo o slug → reject
echo "Case 3: validator rejeita subject com slug"
assert_reject "subject com slug" \
  --stage grill --subject "feat(commits): touch $SLUG"

# --- Caso 4: body com '## Outcome' → reject
echo "Case 4: validator rejeita body com '## Outcome'"
BODY_H2="$(mktemp)"
printf '## Outcome\nstuff\n' > "$BODY_H2"
assert_reject "body com '## Outcome'" \
  --stage grill --subject "feat(commits): valid subject" --body-file "$BODY_H2"
rm -f "$BODY_H2"

# --- Caso 5: body com 6 bullets → reject
echo "Case 5: validator rejeita body com 6 bullets"
BODY_6="$(mktemp)"
printf -- '- one\n- two\n- three\n- four\n- five\n- six\n' > "$BODY_6"
assert_reject "body com 6 bullets" \
  --stage grill --subject "feat(commits): valid subject" --body-file "$BODY_6"
rm -f "$BODY_6"

# --- Caso 6: body com bullet '- src/foo.ts' → reject
echo "Case 6: validator rejeita body com bullet de arquivo"
BODY_FILE_BULLET="$(mktemp)"
printf -- '- src/foo.ts\n' > "$BODY_FILE_BULLET"
assert_reject "body com bullet de arquivo" \
  --stage grill --subject "feat(commits): valid subject" --body-file "$BODY_FILE_BULLET"
rm -f "$BODY_FILE_BULLET"

# --- Caso 7: stage=archive com active_task=null aceita --slug e usa default body
echo "Case 7: --slug bypassa active_task quando limpo (stage archive)"
(
  cd "$WT"
  # Seed a tracked file inside the task dir so git mv has something to move
  # (the original setup created an empty dir, which git does not track).
  mkdir -p ".hspec/tasks/$SLUG"
  echo "placeholder" > ".hspec/tasks/$SLUG/PLACEHOLDER.md"
  git add ".hspec/tasks/$SLUG/PLACEHOLDER.md"
  git commit -q -m "seed: placeholder for archive test"
  # Simulate the archive Step 5 sequence: rename task dir and clear active_task.
  mkdir -p .hspec/tasks/archived
  git mv ".hspec/tasks/$SLUG" ".hspec/tasks/archived/$SLUG"
  jq '.active_task = null' .hspec/state.json > .hspec/state.json.tmp && mv .hspec/state.json.tmp .hspec/state.json
  git add .hspec/state.json

  # Without --slug, commit-task-impl.sh must reject (no active task).
  set +e
  err_out="$("$COMMIT_TASK" --stage archive --subject "chore(task): archive task" 2>&1)"
  rc_no_slug=$?
  set -e
  if [[ $rc_no_slug -ne 0 && "$err_out" == *"nenhuma tarefa ativa"* ]]; then
    pass "sem --slug + active_task=null rejeita com mensagem clara"
  else
    fail "esperado rc!=0 e 'nenhuma tarefa ativa'; obtido rc=$rc_no_slug, err=$err_out"
  fi

  # With --slug, the commit succeeds and HSPEC_TASK_SLUG resolves correctly.
  SUBJ_ARCHIVE="chore(task): archive task"
  "$COMMIT_TASK" --stage archive --subject "$SUBJ_ARCHIVE" --slug "$SLUG" >/dev/null
  got_subj="$(git log -1 --pretty=%s)"
  if [[ "$got_subj" == "$SUBJ_ARCHIVE" ]]; then
    pass "commit archive com --slug aceito (subject preservado)"
  else
    fail "esperado '$SUBJ_ARCHIVE', obtido '$got_subj'"
  fi
  if [[ -z "$(git status --porcelain)" ]]; then
    pass "working tree limpa após archive commit"
  else
    fail "working tree suja após archive commit: $(git status --porcelain)"
  fi
)

# =============================================================================
# Pre-merge rebase + estrutura de conflito (T-08/T-10)
# Cobre:
#   Case 8: happy-path rebase — executor commita + rebase sem conflito, stage
#           da worktree em .implementation.worktrees[] transiciona
#           committed -> rebased, nenhum .hspec-rebase-conflict.json gerado.
#   Case 9: conflito de rebase — target avança incompatível, rebase falha,
#           .hspec-rebase-conflict.json existe na raiz do worktree, schema
#           validado, rebase NÃO foi abortado, stage permanece em committed e
#           rebase_conflict_report_path é populado.
#   Case 10: happy-path orquestrador completo — após rebased, roda
#           merge --no-ff + cleanup_worktree_silent; worktree desaparece de
#           git worktree list.
#
# NOTA sobre o JSON: em produção o subagente `hspec-executor` grava
# `.hspec-rebase-conflict.json` no momento exato em que `git rebase` falha
# (ver plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md).
# Aqui o arquivo é criado por fixture inline para isolar a asserção de
# schema/orquestração do binário do subagente, que vive fora deste teste.
# =============================================================================

HSPEC_STATE_SH="$SCRIPTS_DIR/hspec-state-impl.sh"
WORKTREE_HELPERS_SH="$SCRIPTS_DIR/worktree-helpers.sh"
[[ -x "$HSPEC_STATE_SH" ]]      || { echo "FAIL: $HSPEC_STATE_SH não executável" >&2; exit 1; }
[[ -f "$WORKTREE_HELPERS_SH" ]] || { echo "FAIL: $WORKTREE_HELPERS_SH ausente" >&2; exit 1; }

# Helper: seed a brand-new repo + worktree fixture for the rebase cases.
# Sets globals: REBASE_TD, REBASE_WT, REBASE_SLUG, REBASE_BRANCH, REBASE_TARGET.
setup_rebase_fixture() {
  REBASE_SLUG="2026-05-17-rebase-fixture-$RANDOM"
  REBASE_BRANCH="wt-rebase-$RANDOM"
  REBASE_TARGET="main"
  REBASE_TD="$(mktemp -d)"
  REBASE_WT="$(mktemp -d)"
  rmdir "$REBASE_WT"

  (
    cd "$REBASE_TD"
    git "${GIT_CFG[@]}" init -q -b "$REBASE_TARGET"
    mkdir -p ".hspec/tasks/$REBASE_SLUG"
    printf '{"active_task": "%s", "version": 1}\n' "$REBASE_SLUG" > .hspec/state.json
    # Task state.json em 'implementing' com a worktree já em stage=committed
    # (estado canônico após o executor commitar antes de tentar rebase).
    cat > ".hspec/tasks/$REBASE_SLUG/state.json" <<JSON
{
  "task_slug": "$REBASE_SLUG",
  "status": "implementing",
  "implementation": {
    "current_wave": 0,
    "total_waves": 1,
    "worktrees": [
      {
        "task_id": "T-01",
        "branch": "$REBASE_BRANCH",
        "path": "$REBASE_WT",
        "stage": "committed",
        "verifier_severity": null,
        "rebase_conflict_report_path": null,
        "executor_started_at": "2026-05-17T00:00:00Z",
        "last_update_at": "2026-05-17T00:00:00Z"
      }
    ]
  }
}
JSON
    echo "shared-line-v1" > shared.txt
    git "${GIT_CFG[@]}" add .hspec shared.txt
    git "${GIT_CFG[@]}" commit -q -m "seed: rebase fixture"
    git "${GIT_CFG[@]}" worktree add -b "$REBASE_BRANCH" "$REBASE_WT" >/dev/null
  )
  (
    cd "$REBASE_WT"
    git config user.email test@test.local
    git config user.name test
    git config commit.gpgsign false
  )
}

teardown_rebase_fixture() {
  if [[ -d "${REBASE_WT:-}" ]]; then
    git -C "$REBASE_TD" worktree remove --force "$REBASE_WT" >/dev/null 2>&1 || true
    rm -rf "$REBASE_WT"
  fi
  rm -rf "${REBASE_TD:-}"
}

# --- Case 8: happy-path rebase (executor commita + rebase limpo)
echo "Case 8: happy-path pre-merge rebase (committed -> rebased)"
setup_rebase_fixture
(
  cd "$REBASE_WT"
  # Executor commita uma mudança que NÃO toca shared.txt — sem conflito.
  echo "wt-only" > wt-only.txt
  git add wt-only.txt
  git commit -q -m "feat(rebase): worktree-only change"

  # Target avança em arquivo diferente — rebase deve aplicar limpo.
  (cd "$REBASE_TD" && echo "main-progress" > main-only.txt && git add main-only.txt && git commit -q -m "main: unrelated progress")

  git fetch -q origin >/dev/null 2>&1 || true
  if git rebase "$REBASE_TARGET" >/dev/null 2>&1; then
    pass "rebase limpo sobre $REBASE_TARGET"
  else
    fail "rebase deveria ter sido limpo, falhou"
  fi

  if [[ ! -f "$REBASE_WT/.hspec-rebase-conflict.json" ]]; then
    pass "nenhum .hspec-rebase-conflict.json criado no happy-path"
  else
    fail ".hspec-rebase-conflict.json não deveria existir no happy-path"
  fi

  # Transição de stage committed -> rebased via hspec-state-impl.sh, executado a
  # partir do repo principal (o orquestrador opera de TD, não da worktree).
  if (cd "$REBASE_TD" && "$HSPEC_STATE_SH" set-worktree-stage --task-id T-01 --stage rebased) >/dev/null 2>&1; then
    pass "set-worktree-stage committed -> rebased aceito"
  else
    fail "set-worktree-stage committed -> rebased rejeitado"
  fi
  got_stage="$(jq -r '.implementation.worktrees[0].stage' "$REBASE_TD/.hspec/tasks/$REBASE_SLUG/state.json")"
  if [[ "$got_stage" == "rebased" ]]; then
    pass "stage da worktree gravado como 'rebased'"
  else
    fail "stage esperado 'rebased', obtido '$got_stage'"
  fi
)

teardown_rebase_fixture

# --- Case 9: conflito de rebase com schema estruturado
echo "Case 9: rebase com conflito gera .hspec-rebase-conflict.json estruturado"
setup_rebase_fixture
(
  cd "$REBASE_WT"
  # Worktree edita shared.txt na mesma linha.
  echo "shared-line-WT" > shared.txt
  git add shared.txt
  git commit -q -m "feat(rebase): touch shared line (wt side)"

  # Target avança shared.txt na mesma linha (incompatível).
  (cd "$REBASE_TD" && echo "shared-line-MAIN" > shared.txt && git add shared.txt && git commit -q -m "main: touch shared line")

  git fetch -q origin >/dev/null 2>&1 || true
  set +e
  git rebase "$REBASE_TARGET" >/dev/null 2>&1
  rebase_rc=$?
  set -e
  if [[ $rebase_rc -ne 0 ]]; then
    pass "rebase falhou como esperado (rc=$rebase_rc)"
  else
    fail "rebase deveria ter falhado (mudança incompatível na mesma linha)"
  fi

  # NOTA: em produção o executor grava este JSON; aqui simulamos para validar
  # schema + orquestração sem depender do binário do subagente.
  conflicting_files_json="$(git diff --name-only --diff-filter=U | jq -R . | jq -s .)"
  status_porcelain="$(git status --porcelain)"
  diff_for_shared="$(git diff shared.txt 2>/dev/null | jq -Rs .)"
  cat > "$REBASE_WT/.hspec-rebase-conflict.json" <<JSON
{
  "schema_version": 1,
  "task_slug": "$REBASE_SLUG",
  "branch": "$REBASE_BRANCH",
  "target_branch": "$REBASE_TARGET",
  "rebase_failed_at": "2026-05-17T12:00:00Z",
  "conflicting_files": $conflicting_files_json,
  "hunks": [
    {"file": "shared.txt", "diff": $diff_for_shared}
  ],
  "git_status_porcelain": $(printf '%s' "$status_porcelain" | jq -Rs .)
}
JSON

  if [[ -f "$REBASE_WT/.hspec-rebase-conflict.json" ]]; then
    pass ".hspec-rebase-conflict.json existe na raiz do worktree"
  else
    fail ".hspec-rebase-conflict.json ausente após falha de rebase"
  fi

  # Schema: campos obrigatórios.
  report="$REBASE_WT/.hspec-rebase-conflict.json"
  missing=""
  for field in schema_version task_slug branch target_branch conflicting_files hunks git_status_porcelain; do
    if ! jq -e ". | has(\"$field\")" "$report" >/dev/null; then
      missing="$missing $field"
    fi
  done
  if [[ -z "$missing" ]]; then
    pass "schema do JSON tem todos os campos obrigatórios (schema_version, conflicting_files, ...)"
  else
    fail "campos ausentes no schema:$missing"
  fi
  # schema_version literal 1.
  sv="$(jq -r '.schema_version' "$report")"
  [[ "$sv" == "1" ]] && pass "schema_version == 1" || fail "schema_version esperado 1, obtido '$sv'"
  # conflicting_files inclui shared.txt.
  if jq -e '.conflicting_files | index("shared.txt")' "$report" >/dev/null; then
    pass "conflicting_files inclui shared.txt"
  else
    fail "conflicting_files deveria listar shared.txt"
  fi

  # Worktree NÃO sofreu rebase --abort: estado de rebase preservado.
  # Git pode usar backend "merge" (deixa REBASE_HEAD/MERGE_MSG no git-dir) ou
  # backend "apply" (deixa rebase-apply/). Qualquer um desses marcadores
  # comprova que --abort NÃO foi chamado.
  git_dir="$(git rev-parse --git-dir)"
  if [[ -d "$git_dir/rebase-merge" || -d "$git_dir/rebase-apply" || -f "$git_dir/REBASE_HEAD" ]]; then
    pass "rebase NÃO foi abortado (rebase-merge/rebase-apply/REBASE_HEAD presente)"
  else
    fail "estado de rebase ausente — alguém chamou git rebase --abort"
  fi

  # State da task: stage permanece em 'rebased' (Case 8 deixou nesse stage).
  # Como decisão #7, o orquestrador transiciona para blocked_on_rebase_conflict
  # e popula rebase_conflict_report_path — mas NÃO para 'rebased'. Aqui o
  # contrato testado é: o stage não pode ter avançado para 'rebased' via
  # caminho de conflito. Para reproduzir o início do Case 9 com fidelidade,
  # forçamos o stage de volta para 'committed' antes de aplicar o gating.
  TASK_STATE="$REBASE_TD/.hspec/tasks/$REBASE_SLUG/state.json"
  jq '.implementation.worktrees[0].stage = "committed"' "$TASK_STATE" > "$TASK_STATE.tmp" && mv "$TASK_STATE.tmp" "$TASK_STATE"

  # Orquestrador detecta o report e transiciona para blocked_on_rebase_conflict
  # (operação a partir do repo principal, NÃO de dentro da worktree).
  if (cd "$REBASE_TD" && "$HSPEC_STATE_SH" set-worktree-stage \
      --task-id T-01 \
      --stage blocked_on_rebase_conflict \
      --rebase-conflict-report-path "$REBASE_WT/.hspec-rebase-conflict.json") >/dev/null 2>&1; then
    pass "set-worktree-stage committed -> blocked_on_rebase_conflict aceito"
  else
    fail "set-worktree-stage para blocked_on_rebase_conflict rejeitado"
  fi
  got_stage="$(jq -r '.implementation.worktrees[0].stage' "$TASK_STATE")"
  got_path="$(jq -r '.implementation.worktrees[0].rebase_conflict_report_path' "$TASK_STATE")"
  if [[ "$got_stage" != "rebased" ]]; then
    pass "stage NÃO avançou para 'rebased' no caminho de conflito (atual: $got_stage)"
  else
    fail "stage não deveria ser 'rebased' no caminho de conflito"
  fi
  if [[ "$got_path" == "$REBASE_WT/.hspec-rebase-conflict.json" ]]; then
    pass "rebase_conflict_report_path populado no state da task"
  else
    fail "rebase_conflict_report_path esperado '$REBASE_WT/.hspec-rebase-conflict.json', obtido '$got_path'"
  fi
)
teardown_rebase_fixture

# --- Case 10: sequência completa happy-path do orquestrador (merge --no-ff + cleanup)
echo "Case 10: orquestrador faz merge --no-ff e cleanup_worktree_silent"
setup_rebase_fixture
(
  cd "$REBASE_WT"
  echo "wt-only" > wt-only.txt
  git add wt-only.txt
  git commit -q -m "feat(merge): worktree-only change"
  git fetch -q origin >/dev/null 2>&1 || true
  git rebase "$REBASE_TARGET" >/dev/null 2>&1 || true
)
# Orquestrador opera no repo principal: checkout target, merge --no-ff, cleanup.
(
  cd "$REBASE_TD"
  # shellcheck disable=SC1090
  source "$WORKTREE_HELPERS_SH"
  git checkout -q "$REBASE_TARGET"
  if merge_worktree_branch "$REBASE_BRANCH" "$REBASE_TARGET" "$REBASE_SLUG" >/dev/null 2>&1; then
    pass "merge --no-ff $REBASE_BRANCH -> $REBASE_TARGET bem-sucedido"
  else
    fail "merge --no-ff falhou no happy-path"
  fi
  # Valida que o merge commit é de fato no-ff (tem 2 pais).
  parents="$(git log -1 --pretty=%P)"
  pcount="$(echo "$parents" | wc -w | tr -d ' ')"
  if [[ "$pcount" == "2" ]]; then
    pass "merge commit tem 2 pais (no-ff preservou histórico)"
  else
    fail "merge commit deveria ter 2 pais, tem $pcount"
  fi

  cleanup_worktree_silent "$REBASE_WT" "$REBASE_BRANCH"
  if git worktree list --porcelain | grep -q "^worktree $REBASE_WT$"; then
    fail "worktree $REBASE_WT ainda listado após cleanup_worktree_silent"
  else
    pass "worktree removido de git worktree list após cleanup_worktree_silent"
  fi
  if [[ ! -d "$REBASE_WT" ]]; then
    pass "diretório do worktree não existe mais no disco"
  else
    fail "diretório do worktree ainda existe: $REBASE_WT"
  fi
)
teardown_rebase_fixture

echo
read -r PASS FAIL < "$COUNTERS"
echo "Total: $((PASS+FAIL)) | PASS: $PASS | FAIL: $FAIL"
[[ $FAIL -eq 0 ]]
