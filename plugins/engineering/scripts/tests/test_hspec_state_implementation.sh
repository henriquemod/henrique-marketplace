#!/usr/bin/env bash
# Harness para os subcomandos de implementation/worktree em hspec-state.sh.
# Convenção do repo: test_*.sh (não bats). Reusa fixture state-initialized.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
SCRIPT="$REPO_ROOT/plugins/engineering/scripts/hspec-state.sh"
FIXTURES="$SCRIPT_DIR/fixtures"

fail() { echo "FAIL: $1" >&2; exit 1; }

setup_tmp() {
  local fixture="$1"
  local tmp
  tmp="$(mktemp -d)"
  cp -R "$FIXTURES/$fixture/." "$tmp/"
  echo "$tmp"
}

cleanup() { rm -rf "$1"; }

STATE_PATH=".hspec/tasks/demo/state.json"

# Case 1: set-implementation-meta grava current_wave/total_waves
tmp="$(setup_tmp state-initialized)"
(cd "$tmp" && bash "$SCRIPT" set-implementation-meta --current-wave 1 --total-waves 3) \
  || fail "set-implementation-meta failed"
cw="$(jq -r '.implementation.current_wave' "$tmp/$STATE_PATH")"
tw="$(jq -r '.implementation.total_waves' "$tmp/$STATE_PATH")"
[[ "$cw" == "1" && "$tw" == "3" ]] || fail "implementation meta not persisted: cw=$cw tw=$tw"
# worktrees[] inicializado como array vazio
wt_type="$(jq -r '.implementation.worktrees | type' "$tmp/$STATE_PATH")"
[[ "$wt_type" == "array" ]] || fail "worktrees should be array, got $wt_type"
cleanup "$tmp"
echo "OK: set-implementation-meta persists current_wave/total_waves"

# Case 2: upsert-worktree cria entrada inicial (stage=dispatched)
tmp="$(setup_tmp state-initialized)"
(cd "$tmp" && bash "$SCRIPT" upsert-worktree \
  --task-id T-01 --branch worktree-agent-abc \
  --path /tmp/wt-abc --stage dispatched) \
  || fail "upsert-worktree initial failed"
count="$(jq -r '.implementation.worktrees | length' "$tmp/$STATE_PATH")"
[[ "$count" == "1" ]] || fail "expected 1 worktree entry, got $count"
stage="$(jq -r '.implementation.worktrees[0].stage' "$tmp/$STATE_PATH")"
[[ "$stage" == "dispatched" ]] || fail "stage expected dispatched, got $stage"
started="$(jq -r '.implementation.worktrees[0].executor_started_at' "$tmp/$STATE_PATH")"
echo "$started" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' \
  || fail "executor_started_at not ISO-8601: $started"

# Case 3: upsert-worktree idempotente (mesmo task_id atualiza, não duplica)
(cd "$tmp" && bash "$SCRIPT" upsert-worktree \
  --task-id T-01 --branch worktree-agent-abc \
  --path /tmp/wt-abc --stage executor-finished-verifier-pending) \
  || fail "upsert-worktree update failed"
count="$(jq -r '.implementation.worktrees | length' "$tmp/$STATE_PATH")"
[[ "$count" == "1" ]] || fail "upsert should not duplicate, got $count entries"
stage="$(jq -r '.implementation.worktrees[0].stage' "$tmp/$STATE_PATH")"
[[ "$stage" == "executor-finished-verifier-pending" ]] \
  || fail "stage not updated, got $stage"
cleanup "$tmp"
echo "OK: upsert-worktree creates then updates idempotently by task_id"

# Case 4: upsert-worktree rejeita stage fora do enum (exit 13)
tmp="$(setup_tmp state-initialized)"
set +e
err="$(cd "$tmp" && bash "$SCRIPT" upsert-worktree \
  --task-id T-01 --branch b --path /tmp/x --stage bogus 2>&1 >/dev/null)"
rc=$?
set -e
[[ $rc -eq 13 ]] || fail "invalid stage expected exit 13, got $rc"
echo "$err" | grep -qi "stage inválido" || fail "stderr missing 'stage inválido': $err"
cleanup "$tmp"
echo "OK: upsert-worktree rejects invalid stage with clear stderr"

# Case 5: set-worktree-stage transiciona entrada existente
tmp="$(setup_tmp state-initialized)"
(cd "$tmp" && bash "$SCRIPT" upsert-worktree \
  --task-id T-02 --branch b2 --path /tmp/wt2 --stage dispatched) \
  || fail "seed upsert failed"
(cd "$tmp" && bash "$SCRIPT" set-worktree-stage \
  --task-id T-02 --stage verifier-flagged-minor --verifier-severity minor) \
  || fail "set-worktree-stage failed"
stage="$(jq -r '.implementation.worktrees[0].stage' "$tmp/$STATE_PATH")"
sev="$(jq -r '.implementation.worktrees[0].verifier_severity' "$tmp/$STATE_PATH")"
[[ "$stage" == "verifier-flagged-minor" ]] || fail "stage not updated: $stage"
[[ "$sev" == "minor" ]] || fail "verifier_severity not set: $sev"
cleanup "$tmp"
echo "OK: set-worktree-stage updates stage + severity"

# Case 6: set-worktree-stage rejeita stage fora do enum
tmp="$(setup_tmp state-initialized)"
(cd "$tmp" && bash "$SCRIPT" upsert-worktree \
  --task-id T-03 --branch b3 --path /tmp/wt3 --stage dispatched) \
  || fail "seed upsert failed"
set +e
err="$(cd "$tmp" && bash "$SCRIPT" set-worktree-stage \
  --task-id T-03 --stage not-a-stage 2>&1 >/dev/null)"
rc=$?
set -e
[[ $rc -eq 13 ]] || fail "invalid stage transition expected exit 13, got $rc"
echo "$err" | grep -qi "stage inválido" || fail "stderr missing pt-BR error: $err"
cleanup "$tmp"
echo "OK: set-worktree-stage rejects invalid stage"

# Case 7: set-worktree-stage para task inexistente → exit 14
tmp="$(setup_tmp state-initialized)"
set +e
err="$(cd "$tmp" && bash "$SCRIPT" set-worktree-stage \
  --task-id T-NOPE --stage merged 2>&1 >/dev/null)"
rc=$?
set -e
[[ $rc -eq 14 ]] || fail "missing entry expected exit 14, got $rc"
echo "$err" | grep -qi "nenhuma entrada" || fail "stderr missing pt-BR message: $err"
cleanup "$tmp"
echo "OK: set-worktree-stage exits 14 when task entry missing"

# Case 8: read-implementation imprime JSON parseável por jq, mesmo vazio
tmp="$(setup_tmp state-initialized)"
out="$(cd "$tmp" && bash "$SCRIPT" read-implementation)"
echo "$out" | jq . >/dev/null 2>&1 || fail "read-implementation output not parseable JSON: $out"
# Após upsert, deve refletir a entrada
(cd "$tmp" && bash "$SCRIPT" upsert-worktree \
  --task-id T-99 --branch bX --path /tmp/wtX --stage dispatched) >/dev/null
out="$(cd "$tmp" && bash "$SCRIPT" read-implementation)"
got_tid="$(echo "$out" | jq -r '.worktrees[0].task_id')"
[[ "$got_tid" == "T-99" ]] || fail "read-implementation did not surface upsert: $out"
cleanup "$tmp"
echo "OK: read-implementation returns parseable JSON reflecting state"

# Case 9: escrita atômica via mktemp + mv (grep no script)
grep -q 'mktemp' "$SCRIPT" || fail "script should use mktemp for atomic writes"
grep -q 'mv "$TMP" "$TASK_STATE"' "$SCRIPT" || fail "script should mv tmp into place"
echo "OK: atomic write pattern (mktemp + mv) present"

# Case 10: subcomandos novos referenciados no script (verification_criteria do plan)
for sc in set-implementation-meta upsert-worktree set-worktree-stage read-implementation; do
  grep -q "$sc" "$SCRIPT" || fail "subcommand '$sc' missing from script"
done
echo "OK: all four new subcommands referenced in script"

echo "All implementation/worktree cases passed."
