#!/usr/bin/env bash
# Harness for hspec-config.sh `get use_worktrees` — runs verification checks in throwaway tmpdirs.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SH="$SCRIPT_DIR/hspec-config.sh"
INIT_SH="$SCRIPT_DIR/init-hspec.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok: $*"; }

[[ -f "$CONFIG_SH" ]] || fail "hspec-config.sh não encontrado"
pass "hspec-config.sh presente"

# 1. Default true quando .hspec/config.json não tem a chave
TMP1="$(mktemp -d)"
trap 'rm -rf "$TMP1" "${TMP2:-}" "${TMP3:-}" "${TMP4:-}"' EXIT
mkdir -p "$TMP1/.hspec"
printf '%s\n' '{}' > "$TMP1/.hspec/config.json"
OUT="$(cd "$TMP1" && bash "$CONFIG_SH" get use_worktrees)"
[[ "$OUT" == "true" ]] || fail "esperado 'true' quando ausente, obtido: '$OUT'"
pass "default 'true' quando chave ausente"

# 2. Default true quando config.json não existe (script cria com {})
TMP2="$(mktemp -d)"
mkdir -p "$TMP2/.hspec"
OUT="$(cd "$TMP2" && bash "$CONFIG_SH" get use_worktrees)"
[[ "$OUT" == "true" ]] || fail "esperado 'true' quando config.json ausente, obtido: '$OUT'"
pass "default 'true' quando config.json ausente"

# 3. Imprime 'false' quando explicitamente desligado
TMP3="$(mktemp -d)"
mkdir -p "$TMP3/.hspec"
printf '%s\n' '{"use_worktrees": false}' > "$TMP3/.hspec/config.json"
OUT="$(cd "$TMP3" && bash "$CONFIG_SH" get use_worktrees)"
[[ "$OUT" == "false" ]] || fail "esperado 'false' quando definido como false, obtido: '$OUT'"
pass "imprime 'false' quando definido como false"

# 4. Imprime 'true' quando explicitamente ligado
TMP4="$(mktemp -d)"
mkdir -p "$TMP4/.hspec"
printf '%s\n' '{"use_worktrees": true}' > "$TMP4/.hspec/config.json"
OUT="$(cd "$TMP4" && bash "$CONFIG_SH" get use_worktrees)"
[[ "$OUT" == "true" ]] || fail "esperado 'true' quando definido como true, obtido: '$OUT'"
pass "imprime 'true' quando definido como true"

# 5. init-hspec.sh template inclui use_worktrees
grep -q 'use_worktrees' "$INIT_SH" || fail "init-hspec.sh não referencia use_worktrees"
pass "init-hspec.sh referencia use_worktrees no template"

echo "ALL TESTS PASSED"
