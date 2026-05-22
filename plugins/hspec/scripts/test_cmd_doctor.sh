#!/usr/bin/env bash
# `hspec doctor` cases: install missing, init happy path, rebuild refusal,
# idempotence, and standalone runnability outside a .hspec/ project.
#
# Stub strategy: a tempdir-rooted `morpheus` shell script on PATH that logs
# its argv and emits configurable status JSON. No real morpheus install is
# required.
set -uo pipefail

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

# make_stub <stub_dir> <mode>
#   mode = ready          | always reports ready=true
#   mode = need-init      | first status: not-ready + last_bootstrap=null;
#                         | subsequent (post-init): ready=true
#   mode = needs-rebuild  | always reports ready=false + last_bootstrap populated
#   mode = init-fails     | init exits 7; status reports need-init
make_stub() {
  local stub_dir="$1" mode="$2"
  local log_file="$stub_dir/morpheus.log"
  local state_file="$stub_dir/state"
  mkdir -p "$stub_dir"
  echo "$mode" > "$state_file"
  printf '' > "$log_file"
  cat > "$stub_dir/morpheus" <<EOF
#!/usr/bin/env bash
echo "\$@" >> "$log_file"
state="\$(cat "$state_file")"
case "\${1:-}" in
  status)
    case "\$state" in
      ready)
        cat <<JSON
{"schema_version": "2", "ready": true, "hooks_installed": true, "last_bootstrap_at": "2026-05-21T00:00:00Z", "indexed_files": 1}
JSON
        ;;
      need-init|init-fails)
        cat <<JSON
{"schema_version": "2", "ready": false, "hooks_installed": false, "last_bootstrap_at": null, "indexed_files": 0}
JSON
        ;;
      needs-rebuild)
        cat <<JSON
{"schema_version": "2", "ready": false, "hooks_installed": true, "last_bootstrap_at": "2026-05-21T00:00:00Z", "indexed_files": 1}
JSON
        ;;
    esac
    exit 0
    ;;
  init)
    if [[ "\$state" == "init-fails" ]]; then
      echo "init boom" >&2
      exit 7
    fi
    # successful init flips state so subsequent status reports ready=true
    echo "ready" > "$state_file"
    cat <<JSON
{"hooks_status": "installed", "hooks_installed": true}
JSON
    exit 0
    ;;
  bootstrap)
    echo "bootstrap should never be invoked by doctor" >&2
    exit 99
    ;;
esac
exit 0
EOF
  chmod +x "$stub_dir/morpheus"
}

# Run doctor with PATH limited to the stub dir (so no real morpheus leaks in).
# stderr captured separately for assertions.
run_doctor() {
  local stub_dir="$1" cwd="${2:-$PWD}"
  if [[ -n "$stub_dir" ]]; then
    ( cd "$cwd" && PATH="$stub_dir:/usr/bin:/bin" "$HSPEC_BIN" doctor 1>"$cwd/stdout.log" 2>"$cwd/stderr.log" )
  else
    ( cd "$cwd" && PATH="/usr/bin:/bin" "$HSPEC_BIN" doctor 1>"$cwd/stdout.log" 2>"$cwd/stderr.log" )
  fi
}

# --- Case 1: install missing ---
echo "Case 1: morpheus binary absent — exit 30"
TD1="$(mktemp -d)"
run_doctor "" "$TD1"
rc=$?
if [[ $rc -eq 30 ]]; then
  pass "exit code 30 (rc=$rc)"
else
  fail "expected exit 30, got $rc"
fi
if grep -q 'cargo install' "$TD1/stderr.log" && grep -q 'morpheus' "$TD1/stderr.log"; then
  pass "stderr names install hint"
else
  fail "expected install hint in stderr"
  cat "$TD1/stderr.log" >&2
fi
rm -rf "$TD1"

# --- Case 2: init happy path ---
echo "Case 2: status=need-init → init invoked once → ready"
TD2="$(mktemp -d)"; STUB2="$(mktemp -d)"
make_stub "$STUB2" need-init
run_doctor "$STUB2" "$TD2"
rc=$?
if [[ $rc -eq 0 ]]; then
  pass "exit 0 after init (rc=$rc)"
else
  fail "expected exit 0, got $rc"
  cat "$TD2/stderr.log" >&2
fi
if grep -q '^hspec doctor: ok' "$TD2/stdout.log"; then
  pass "stdout: single-line ok"
else
  fail "expected 'hspec doctor: ok' on stdout"
  cat "$TD2/stdout.log" >&2
fi
init_count="$(grep -c '^init' "$STUB2/morpheus.log" || true)"
if [[ "$init_count" -eq 1 ]]; then
  pass "morpheus init invoked exactly once"
else
  fail "expected 1 init call, got $init_count"
fi
rm -rf "$TD2" "$STUB2"

# --- Case 3: rebuild refusal ---
echo "Case 3: status reports rebuild-needed → exit 32, no bootstrap"
TD3="$(mktemp -d)"; STUB3="$(mktemp -d)"
make_stub "$STUB3" needs-rebuild
run_doctor "$STUB3" "$TD3"
rc=$?
if [[ $rc -eq 32 ]]; then
  pass "exit 32 (rc=$rc)"
else
  fail "expected exit 32, got $rc"
  cat "$TD3/stderr.log" >&2
fi
if grep -q 'morpheus bootstrap' "$TD3/stderr.log" \
   && grep -qiE 'manual|manually|re-run|by the user' "$TD3/stderr.log"; then
  pass "stderr instructs to run morpheus bootstrap manually"
else
  fail "expected bootstrap manual-instruction text"
  cat "$TD3/stderr.log" >&2
fi
if grep -q '^init' "$STUB3/morpheus.log"; then
  fail "morpheus init was invoked but should NOT be"
else
  pass "morpheus init NOT invoked"
fi
if grep -q '^bootstrap' "$STUB3/morpheus.log"; then
  fail "morpheus bootstrap was invoked — doctor must refuse"
else
  pass "morpheus bootstrap NOT invoked"
fi
rm -rf "$TD3" "$STUB3"

# --- Case 4: idempotence ---
echo "Case 4: status already ready → exit 0, no init"
TD4="$(mktemp -d)"; STUB4="$(mktemp -d)"
make_stub "$STUB4" ready
run_doctor "$STUB4" "$TD4"
rc=$?
if [[ $rc -eq 0 ]]; then
  pass "exit 0"
else
  fail "expected exit 0, got $rc"
fi
if grep -q '^init' "$STUB4/morpheus.log"; then
  fail "morpheus init was invoked but should be skipped when ready"
else
  pass "morpheus init NOT invoked when status=ready"
fi
rm -rf "$TD4" "$STUB4"

# --- Case 5: standalone (no .hspec/) ---
echo "Case 5: standalone runnability — no .hspec/ in cwd"
TD5="$(mktemp -d)"; STUB5="$(mktemp -d)"
make_stub "$STUB5" ready
# cwd is empty — no .hspec/ directory
[[ ! -d "$TD5/.hspec" ]] || { fail "test bug: TD5 should not have .hspec/"; }
run_doctor "$STUB5" "$TD5"
rc=$?
if [[ $rc -eq 0 ]]; then
  pass "doctor exits 0 with no .hspec/ present (standalone)"
else
  fail "expected exit 0 standalone, got $rc"
  cat "$TD5/stderr.log" >&2
fi
rm -rf "$TD5" "$STUB5"

echo
read -r PASS FAILED < "$COUNTERS"
echo "Total: $((PASS+FAILED)) | PASS: $PASS | FAIL: $FAILED"
rm -f "$COUNTERS"
[[ $FAILED -eq 0 ]]
