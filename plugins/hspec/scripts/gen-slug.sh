#!/usr/bin/env bash
# gen-slug.sh — gera slug determinístico no formato YYYY-MM-DD-<kebab>.
# Uso: gen-slug.sh "<título>" [--no-disambiguate]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

title=""
disambiguate=1

for arg in "$@"; do
  case "$arg" in
    --no-disambiguate)
      disambiguate=0
      ;;
    --)
      ;;
    -*)
      die "argumento desconhecido: $arg" 13
      ;;
    *)
      if [[ -z "$title" ]]; then
        title="$arg"
      else
        die "argumento posicional extra: $arg" 13
      fi
      ;;
  esac
done

if [[ -z "$title" ]]; then
  die "título vazio" 13
fi

prefix="$(date -u +%Y-%m-%d)"

# Lowercase + transliterate to ASCII.
lower="$(printf '%s' "$title" | tr '[:upper:]' '[:lower:]')"
if command -v iconv >/dev/null 2>&1; then
  body="$(printf '%s' "$lower" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null; true)"
  if [[ -z "$body" ]]; then
    body="$lower"
  fi
else
  body="$lower"
fi

# Drop combining/quoting marks iconv introduces (e.g. é -> 'e), then map.
body="$(printf '%s' "$body" | LC_ALL=C tr -d "'\`^\"~")"
# Replace anything not [a-z0-9] with '-'.
body="$(printf '%s' "$body" | LC_ALL=C tr -c 'a-z0-9' '-')"
# Collapse repeated '-' and trim.
body="$(printf '%s' "$body" | sed -E 's/-+/-/g; s/^-+//; s/-+$//')"

if [[ -z "$body" ]]; then
  die "título normaliza para vazio" 13
fi

slug="${prefix}-${body}"
# Truncate to 60 chars total, then re-trim trailing '-'.
if [[ ${#slug} -gt 60 ]]; then
  slug="${slug:0:60}"
  slug="$(printf '%s' "$slug" | sed -E 's/-+$//')"
fi

if [[ "$disambiguate" -eq 1 ]]; then
  if root="$(find_hspec_root 2>/dev/null)"; then
    base="$slug"
    n=2
    candidate="$slug"
    while [[ -d "$root/.hspec/tasks/$candidate" ]]; do
      suffix="-$n"
      max_base=$((60 - ${#suffix}))
      trimmed="$base"
      if [[ ${#trimmed} -gt $max_base ]]; then
        trimmed="${trimmed:0:max_base}"
        trimmed="$(printf '%s' "$trimmed" | sed -E 's/-+$//')"
      fi
      candidate="${trimmed}${suffix}"
      n=$((n + 1))
    done
    slug="$candidate"
  fi
fi

printf '%s\n' "$slug"
