#!/usr/bin/env bash
# Smoke e2e for grill_vault.py — exercises context set/get and adr new/set-section
# with SPEC_OBSIDIAN_VAULT both on and off, validating D5 layout, D6 dual-write,
# D8 vault-first reads, and idempotency.
set -euo pipefail

HARNESS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "$HARNESS_DIR/../../../.." && pwd)"
GRILL="$PLUGIN_ROOT/plugins/engineering/scripts/grill_vault.py"

if [[ ! -f "$GRILL" ]]; then
  echo "FAIL: grill_vault.py not found at $GRILL" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d 2>/dev/null || mktemp -d -t hspec_grill_vault)"
cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

REPO="$WORK_DIR/repo"
VAULT="$WORK_DIR/vault"
mkdir -p "$REPO" "$VAULT"

(
  cd "$REPO"
  git init -q -b main
  git remote add origin "git@github.com:acme/widget.git"
  git config user.email "test@example.com"
  git config user.name "Test"
  git commit -q --allow-empty -m "init"
) || fail "could not init synthetic repo"

sha256() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    sha256sum "$1" | awk '{print $1}'
  fi
}

# --- Test 1: --help
help_out="$(python3 "$GRILL" --help 2>&1)" || fail "--help exited non-zero"
echo "$help_out" | grep -q "context" || fail "--help stdout missing 'context'"
echo "$help_out" | grep -q "adr" || fail "--help stdout missing 'adr'"

# --- Test 2: context set with vault → both files contain **FOO**:
export SPEC_OBSIDIAN_VAULT="$VAULT"
(
  cd "$REPO"
  python3 "$GRILL" context set --term FOO --body "definição"
) >/dev/null || fail "context set FOO (vault on) exited non-zero"

LOCAL_CTX="$REPO/CONTEXT.md"
VAULT_CTX="$VAULT/acme/widget/CONTEXT.md"

[[ -f "$LOCAL_CTX" ]] || fail "local CONTEXT.md not created"
[[ -f "$VAULT_CTX" ]] || fail "vault CONTEXT.md not created at $VAULT_CTX"
grep -qF '**FOO**:' "$LOCAL_CTX" || fail "local CONTEXT.md missing **FOO**:"
grep -qF '**FOO**:' "$VAULT_CTX" || fail "vault CONTEXT.md missing **FOO**:"

# --- Test 3: idempotency — re-run, both files byte-identical
local_sha_before="$(sha256 "$LOCAL_CTX")"
vault_sha_before="$(sha256 "$VAULT_CTX")"
(
  cd "$REPO"
  python3 "$GRILL" context set --term FOO --body "definição"
) >/dev/null || fail "context set FOO (re-run) exited non-zero"
local_sha_after="$(sha256 "$LOCAL_CTX")"
vault_sha_after="$(sha256 "$VAULT_CTX")"
[[ "$local_sha_before" == "$local_sha_after" ]] || fail "local CONTEXT.md changed on re-run (not idempotent)"
[[ "$vault_sha_before" == "$vault_sha_after" ]] || fail "vault CONTEXT.md changed on re-run (not idempotent)"

# --- Test 4: env off → only local written, no new vault dirs
unset SPEC_OBSIDIAN_VAULT
vault_sha_before_off="$(sha256 "$VAULT_CTX")"
(
  cd "$REPO"
  python3 "$GRILL" context set --term BAR --body "y"
) >/dev/null || fail "context set BAR (vault off) exited non-zero"
grep -qF '**BAR**:' "$LOCAL_CTX" || fail "local CONTEXT.md missing **BAR**: after env-off set"
# Vault file should be unchanged (still has only FOO, not BAR)
grep -qF '**BAR**:' "$VAULT_CTX" && fail "vault CONTEXT.md got BAR even though env was unset"
vault_sha_after_off="$(sha256 "$VAULT_CTX")"
[[ "$vault_sha_before_off" == "$vault_sha_after_off" ]] || fail "vault CONTEXT.md mutated while env was unset"

# Also verify no other widget-dir was created under VAULT
extra_dirs="$(find "$VAULT" -type d ! -path "$VAULT" ! -path "$VAULT/acme" ! -path "$VAULT/acme/widget" 2>/dev/null || true)"
[[ -z "$extra_dirs" ]] || fail "unexpected directories created under vault while env unset: $extra_dirs"

# --- Test 5: vault-first read
export SPEC_OBSIDIAN_VAULT="$VAULT"
read_out="$(cd "$REPO" && python3 "$GRILL" context get --term FOO 2>/dev/null)" || fail "context get FOO (vault on) exited non-zero"
echo "$read_out" | grep -q "definição" || fail "vault-first read did not return body for FOO"

# --- Test 6: delete vault file, get falls back to local with pt-BR warn on stderr
rm -f "$VAULT_CTX"
tmp_err="$WORK_DIR/err.txt"
read_out="$(cd "$REPO" && python3 "$GRILL" context get --term FOO 2>"$tmp_err")" || fail "context get FOO fallback exited non-zero"
echo "$read_out" | grep -q "definição" || fail "fallback read did not return body for FOO"
grep -qi "vault" "$tmp_err" || fail "stderr missing 'vault' warn on fallback (got: $(cat "$tmp_err"))"

# --- Test 6b: context dump falls back to local, then prefers vault
dump_out="$(cd "$REPO" && python3 "$GRILL" context dump)" || fail "context dump fallback exited non-zero"
echo "$dump_out" | grep -qF '**FOO**:' || fail "context dump fallback missing FOO"
mkdir -p "$(dirname "$VAULT_CTX")"
cat > "$VAULT_CTX" <<'EOF'
# Context

## Language

**VAULT_ONLY**:
from vault
EOF
dump_out="$(cd "$REPO" && python3 "$GRILL" context dump)" || fail "context dump vault-first exited non-zero"
echo "$dump_out" | grep -qF '**VAULT_ONLY**:' || fail "context dump did not prefer vault"
echo "$dump_out" | grep -qF '**BAR**:' && fail "context dump returned local content while vault file existed"

# --- Test 6c: missing context dump is empty success
EMPTY_REPO="$WORK_DIR/empty-repo"
mkdir -p "$EMPTY_REPO"
(cd "$EMPTY_REPO" && git init -q -b main)
unset SPEC_OBSIDIAN_VAULT
dump_out="$(cd "$EMPTY_REPO" && python3 "$GRILL" context dump)" || fail "context dump missing-context exited non-zero"
[[ -z "$dump_out" ]] || fail "context dump missing-context should be empty"
export SPEC_OBSIDIAN_VAULT="$VAULT"

# --- Test 7: adr new — both local docs/adr and vault adr/ get the file (no docs/ in vault)
(
  cd "$REPO"
  python3 "$GRILL" adr new --id 0099 --title "teste" --body "primeira frase"
) >/dev/null || fail "adr new 0099 exited non-zero"

LOCAL_ADR="$REPO/docs/adr/0099-teste.md"
VAULT_ADR="$VAULT/acme/widget/adr/0099-teste.md"
[[ -f "$LOCAL_ADR" ]] || fail "local ADR not created at $LOCAL_ADR"
[[ -f "$VAULT_ADR" ]] || fail "vault ADR not created at $VAULT_ADR"
# Sanity: vault path must NOT contain docs/
[[ "$VAULT_ADR" != *"/docs/"* ]] || fail "vault ADR path unexpectedly contains docs/"

# --- Test 8: adr set-section — adds ## Decision; idempotent
(
  cd "$REPO"
  python3 "$GRILL" adr set-section --id 0099 --section Decision --body "decidimos X"
) >/dev/null || fail "adr set-section exited non-zero"

grep -q "^## Decision" "$LOCAL_ADR" || fail "local ADR missing '## Decision' block"
grep -qF "decidimos X" "$LOCAL_ADR" || fail "local ADR missing 'decidimos X'"

local_adr_sha="$(sha256 "$LOCAL_ADR")"
(
  cd "$REPO"
  python3 "$GRILL" adr set-section --id 0099 --section Decision --body "decidimos X"
) >/dev/null || fail "adr set-section re-run exited non-zero"
local_adr_sha_after="$(sha256 "$LOCAL_ADR")"
[[ "$local_adr_sha" == "$local_adr_sha_after" ]] || fail "adr set-section not idempotent"

# --- Test 9: adr list --format json and dump-all use vault-first corpus
list_out="$(cd "$REPO" && python3 "$GRILL" adr list --format json)" || fail "adr list json exited non-zero"
echo "$list_out" | jq -e 'length == 1 and .[0].id == "0099" and (.[0].path | contains("/vault/"))' >/dev/null \
  || fail "adr list json did not report vault ADR first: $list_out"

dump_all_out="$(cd "$REPO" && python3 "$GRILL" adr dump-all)" || fail "adr dump-all exited non-zero"
echo "$dump_all_out" | grep -q 'ADR 0099' || fail "adr dump-all missing ADR marker"
echo "$dump_all_out" | grep -qF 'decidimos X' || fail "adr dump-all missing ADR content"

echo "PASS"
