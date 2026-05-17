#!/usr/bin/env bash
# Non-regression: commit-task.sh + find_hspec_root work when cwd is inside
# a git worktree of the main repo, and the new structured-only CLI contract
# is enforced (no Spec-* trailers, no slug-in-subject, no stage-name-in-subject,
# no H2 lines or filename-bullets in body).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Test file lives in scripts/tests/, scripts themselves live one level up.
SCRIPTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
COMMIT_TASK="$SCRIPTS_DIR/commit-task.sh"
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

# --- Caso 2: commit-task.sh dentro da worktree usa o novo CLI estruturado
echo "Case 2: commit-task.sh --stage --subject dentro da worktree"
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

# Helper to assert a commit-task.sh invocation rejects (non-zero) AND produces no new commit.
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

  # Without --slug, commit-task.sh must reject (no active task).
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

echo
read -r PASS FAIL < "$COUNTERS"
echo "Total: $((PASS+FAIL)) | PASS: $PASS | FAIL: $FAIL"
[[ $FAIL -eq 0 ]]
