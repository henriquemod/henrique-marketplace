#!/usr/bin/env bash
# Best-effort `morpheus sync` hook inside `hspec commit run` (decision #14).
#
# Setup: ephemeral repo + a tempdir-rooted stub `morpheus` on PATH that logs
# its argv so the test can confirm whether sync was called.
#
# Cases:
#   1. sync succeeds — commit lands, stub log shows one sync invocation.
#   2. sync fails    — commit STILL lands (sync is best-effort), wrapper
#                      emits the canonical warning line on stderr.
#   3. opt-out env   — HSPEC_COMMIT_SKIP_MORPHEUS_SYNC=1 skips sync entirely.
#   4. morpheus      — binary absent from PATH; commit lands silently.
#      missing
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HSPEC_BIN="$(cd "$SCRIPT_DIR/.." && pwd)/bin/hspec"

[[ -x "$HSPEC_BIN" ]] || { echo "FAIL: $HSPEC_BIN não executável" >&2; exit 1; }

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

# Build a stub morpheus tempdir. Optional exit code for `sync`.
make_stub_dir() {
  local sync_exit="$1"
  local stub_dir="$2"
  local log_file="$stub_dir/morpheus.log"
  mkdir -p "$stub_dir"
  cat > "$stub_dir/morpheus" <<EOF
#!/usr/bin/env bash
echo "\$@" >> "$log_file"
if [[ "\${1:-}" == "sync" ]]; then
  printf 'boom\n' >&2
  exit $sync_exit
fi
exit 0
EOF
  chmod +x "$stub_dir/morpheus"
  printf '' > "$log_file"
}

setup_repo() {
  local td="$1"
  (
    cd "$td"
    git "${GIT_CFG[@]}" init -q -b main
    mkdir -p .hspec/tasks/syncprobe
    printf '{"active_task": "syncprobe", "version": 1}\n' > .hspec/state.json
    echo "seed" > seed.txt
    git "${GIT_CFG[@]}" add .hspec seed.txt
    git "${GIT_CFG[@]}" commit -q -m "seed: hspec scaffold"
  )
}

# Run hspec commit run inside $td, with PATH prefixed by $stub_dir.
# stderr captured separately so we can grep the wrapper warning.
run_commit() {
  local td="$1" stub_dir="$2" extra_env="${3:-}"
  (
    cd "$td"
    git config user.email test@test.local
    git config user.name test
    git config commit.gpgsign false
    echo "case-file" > f.txt
    git add f.txt
    if [[ -n "$stub_dir" ]]; then
      env PATH="$stub_dir:$PATH" $extra_env "$HSPEC_BIN" commit run \
        --stage implement \
        --subject "test(commits): exercise sync hook fixture" \
        --body "exercise sync" 1>/dev/null 2>"$td/stderr.log"
    else
      # No stub: ensure morpheus is NOT on PATH.
      env PATH="/usr/bin:/bin" $extra_env "$HSPEC_BIN" commit run \
        --stage implement \
        --subject "test(commits): exercise sync hook fixture" \
        --body "exercise sync" 1>/dev/null 2>"$td/stderr.log"
    fi
  )
}

# --- Case 1: sync succeeds ---
echo "Case 1: morpheus sync succeeds"
TD1="$(mktemp -d)"; STUB1="$(mktemp -d)"
trap 'rm -rf "$TD1" "$STUB1"' EXIT
make_stub_dir 0 "$STUB1"
setup_repo "$TD1"
run_commit "$TD1" "$STUB1" || true
subj="$(git -C "$TD1" log -1 --pretty=%s)"
if [[ "$subj" == "test(commits): exercise sync hook fixture" ]]; then
  pass "commit landed: $subj"
else
  fail "expected commit, got '$subj'"
fi
sync_count="$(grep -c '^sync' "$STUB1/morpheus.log" || true)"
if [[ "$sync_count" -eq 1 ]]; then
  pass "morpheus sync called exactly once (count=$sync_count)"
else
  fail "expected 1 sync invocation, got $sync_count"
fi

# --- Case 2: sync fails, commit still succeeds ---
echo "Case 2: morpheus sync fails (exit 17), commit still succeeds"
TD2="$(mktemp -d)"; STUB2="$(mktemp -d)"
trap 'rm -rf "$TD1" "$STUB1" "$TD2" "$STUB2"' EXIT
make_stub_dir 17 "$STUB2"
setup_repo "$TD2"
run_commit "$TD2" "$STUB2" || true
subj="$(git -C "$TD2" log -1 --pretty=%s)"
if [[ "$subj" == "test(commits): exercise sync hook fixture" ]]; then
  pass "commit landed despite sync failure"
else
  fail "commit did NOT land, subject='$subj'"
fi
if grep -q 'warning: morpheus sync failed' "$TD2/stderr.log"; then
  pass "canonical warning emitted to stderr"
else
  fail "expected 'warning: morpheus sync failed' in stderr"
  cat "$TD2/stderr.log" >&2
fi
sync_count="$(grep -c '^sync' "$STUB2/morpheus.log" || true)"
if [[ "$sync_count" -ge 1 ]]; then
  pass "sync was attempted (count=$sync_count)"
else
  fail "sync attempt not recorded"
fi

# --- Case 3: opt-out env var skips sync entirely ---
echo "Case 3: HSPEC_COMMIT_SKIP_MORPHEUS_SYNC=1 skips sync"
TD3="$(mktemp -d)"; STUB3="$(mktemp -d)"
trap 'rm -rf "$TD1" "$STUB1" "$TD2" "$STUB2" "$TD3" "$STUB3"' EXIT
make_stub_dir 0 "$STUB3"
setup_repo "$TD3"
run_commit "$TD3" "$STUB3" "HSPEC_COMMIT_SKIP_MORPHEUS_SYNC=1" || true
subj="$(git -C "$TD3" log -1 --pretty=%s)"
if [[ "$subj" == "test(commits): exercise sync hook fixture" ]]; then
  pass "commit landed"
else
  fail "commit failed, subject='$subj'"
fi
sync_count="$(grep -c '^sync' "$STUB3/morpheus.log" || true)"
if [[ "$sync_count" -eq 0 ]]; then
  pass "sync NOT invoked under opt-out (count=$sync_count)"
else
  fail "expected 0 sync invocations under opt-out, got $sync_count"
fi

# --- Case 4: morpheus binary absent from PATH ---
echo "Case 4: morpheus missing from PATH"
TD4="$(mktemp -d)"
trap 'rm -rf "$TD1" "$STUB1" "$TD2" "$STUB2" "$TD3" "$STUB3" "$TD4"' EXIT
setup_repo "$TD4"
run_commit "$TD4" "" "" || true
subj="$(git -C "$TD4" log -1 --pretty=%s)"
if [[ "$subj" == "test(commits): exercise sync hook fixture" ]]; then
  pass "commit landed silently without morpheus"
else
  fail "commit failed, subject='$subj'"
fi
if ! grep -q 'morpheus sync failed' "$TD4/stderr.log"; then
  pass "no sync-failed warning emitted (silent skip)"
else
  fail "unexpected sync warning when binary missing"
fi

echo
read -r PASS FAILED < "$COUNTERS"
echo "Total: $((PASS+FAILED)) | PASS: $PASS | FAIL: $FAILED"
rm -f "$COUNTERS"
[[ $FAILED -eq 0 ]]
