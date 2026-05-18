#!/usr/bin/env bash
# hspec research verdict — Valida arquivos de verdict emitidos por judges hspec.
# Schema (alinhado com plugins/engineering/skills/shared/VERDICT-FORMAT.md):
#   { "verdict": "PASS"|"REVISE"|"BLOCK",
#     "summary": <string não-vazia>,
#     "issues": [ { "severity": "blocker"|"major"|"minor",
#                   "problem":  <string não-vazia> }, ... ] }
# Campos extras (location, evidence, suggested_fix) são tolerados (forward-compat).
#
# Exit codes:
#   0  válido
#   2  uso incorreto
#   3  jq ausente
#   14 schema inválido
set -euo pipefail

QUIET=0
SRC=""

usage() {
  cat >&2 <<'EOF'
Uso: hspec research verdict [--quiet] <path-to-verdict.json>
     hspec research verdict [--quiet] -        (lê de stdin)
EOF
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
    --quiet) QUIET=1; shift ;;
    -h|--help) usage ;;
    --) shift; break ;;
    -) SRC="-"; shift ;;
    -*)
      echo "validate-verdict: flag desconhecida: $1" >&2
      usage
      ;;
    *)
      if [ -n "$SRC" ]; then
        echo "validate-verdict: argumento posicional duplicado: $1" >&2
        usage
      fi
      SRC="$1"; shift
      ;;
  esac
done

[ -n "$SRC" ] || usage

if ! command -v jq >/dev/null 2>&1; then
  echo "validate-verdict: dependência ausente: jq" >&2
  exit 3
fi

# Lê o conteúdo (stdin ou arquivo)
if [ "$SRC" = "-" ]; then
  CONTENT="$(cat)"
else
  if [ ! -f "$SRC" ]; then
    echo "validate-verdict: arquivo não encontrado: $SRC" >&2
    exit 2
  fi
  CONTENT="$(cat -- "$SRC")"
fi

# 1. Parse JSON
if ! printf '%s' "$CONTENT" | jq -e . >/dev/null 2>&1; then
  echo "validate-verdict: JSON inválido — não foi possível parsear o conteúdo." >&2
  exit 14
fi

# 2. Top-level deve ser objeto
TYPE="$(printf '%s' "$CONTENT" | jq -r 'type')"
if [ "$TYPE" != "object" ]; then
  echo "validate-verdict: JSON inválido — raiz deve ser objeto, recebido: $TYPE." >&2
  exit 14
fi

# Coleta de violações via jq num passe só
ERRORS="$(printf '%s' "$CONTENT" | jq -r '
  [
    (if has("verdict") then empty else "campo obrigatório ausente: verdict" end),
    (if has("summary") then empty else "campo obrigatório ausente: summary" end),
    (if has("issues")  then empty else "campo obrigatório ausente: issues"  end),
    (if has("verdict") then
       (if (.verdict | type) != "string" then "campo verdict: deve ser string"
        elif ([.verdict] | inside(["PASS","REVISE","BLOCK"])) | not
          then "campo verdict: valor inválido \"\(.verdict)\"; aceitos: PASS, REVISE, BLOCK"
        else empty end)
     else empty end),
    (if has("summary") then
       (if (.summary | type) != "string" then "campo summary: deve ser string"
        elif (.summary | length) == 0 then "campo summary: string vazia não permitida"
        else empty end)
     else empty end),
    (if has("issues") then
       (if (.issues | type) != "array" then "campo issues: deve ser array"
        else
          ( .issues
            | to_entries
            | map(
                .key as $i | .value as $it
                | (if ($it | type) != "object"
                     then ["issues[\($i)]: deve ser objeto"]
                   else
                     [
                       (if ($it | has("severity")) then empty else "issues[\($i)]: campo obrigatório ausente: severity" end),
                       (if ($it | has("problem"))  then empty else "issues[\($i)]: campo obrigatório ausente: problem"  end),
                       (if ($it | has("severity")) then
                          (if ($it.severity | type) != "string" then "issues[\($i)].severity: deve ser string"
                           elif ([$it.severity] | inside(["blocker","major","minor"])) | not
                             then "issues[\($i)].severity: valor inválido \"\($it.severity)\"; aceitos: blocker, major, minor"
                           else empty end)
                        else empty end),
                       (if ($it | has("problem")) then
                          (if ($it.problem | type) != "string" then "issues[\($i)].problem: deve ser string"
                           elif ($it.problem | length) == 0 then "issues[\($i)].problem: string vazia não permitida"
                           else empty end)
                        else empty end)
                     ]
                   end)
              )
            | add // []
          )[]
        end)
     else empty end)
  ]
  | .[]
')"

if [ -n "$ERRORS" ]; then
  echo "validate-verdict: verdict inválido — violações encontradas:" >&2
  printf '%s\n' "$ERRORS" | sed 's/^/  - /' >&2
  exit 14
fi

if [ "$QUIET" -eq 0 ]; then
  : # default already silent on success
fi
exit 0
