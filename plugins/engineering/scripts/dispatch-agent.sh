#!/usr/bin/env bash
set -euo pipefail

# dispatch-agent.sh — resolve canonical model name for an hspec agent dispatch.
#
# Usage:
#   dispatch-agent.sh --agent <name> [--tier <opus|sonnet|haiku>]
#
# If --tier is omitted, reads `model_tier:` from the agent frontmatter at
# plugins/engineering/agents/<name>.md.
#
# Exit codes:
#   0  ok
#   2  invalid args
#   3  invalid tier
#   4  invalid profile

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/hspec_common.sh
source "$SCRIPT_DIR/lib/hspec_common.sh"

usage() {
  echo "Usage: dispatch-agent.sh --agent <name> [--tier <opus|sonnet|haiku>]" >&2
}

AGENT=""
TIER=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      AGENT="$2"
      shift 2
      ;;
    --tier)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      TIER="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done

if [[ -z "$AGENT" ]]; then
  usage
  exit 2
fi

# Resolve plugin root (the directory holding agents/ and scripts/).
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AGENT_FILE="$PLUGIN_ROOT/agents/$AGENT.md"

if [[ -z "$TIER" ]]; then
  if [[ ! -f "$AGENT_FILE" ]]; then
    echo "Erro: agent file não encontrado: $AGENT_FILE" >&2
    exit 2
  fi
  # Parse simple YAML frontmatter for `model_tier:` (first occurrence).
  TIER="$(awk '
    /^---[[:space:]]*$/ { fm++; next }
    fm == 1 && /^[[:space:]]*model_tier:[[:space:]]*/ {
      sub(/^[[:space:]]*model_tier:[[:space:]]*/, "")
      gsub(/[[:space:]]+$/, "")
      gsub(/^["'\'']|["'\'']$/, "")
      print
      exit
    }
  ' "$AGENT_FILE")"
  if [[ -z "$TIER" ]]; then
    echo "Erro: model_tier ausente no frontmatter de $AGENT_FILE" >&2
    exit 3
  fi
fi

case "$TIER" in
  opus|sonnet|haiku) ;;
  *)
    echo "Erro: tier inválido '$TIER' (esperado: opus|sonnet|haiku)" >&2
    exit 3
    ;;
esac

PROFILE="$(read_profile)"
case "$PROFILE" in
  balanced|power|fast) ;;
  *)
    echo "Erro: profile inválido '$PROFILE'" >&2
    exit 4
    ;;
esac

# Canonical profile×tier → model table. THIS IS THE ONLY PLACE.
MODEL=""
case "$PROFILE:$TIER" in
  balanced:opus)   MODEL="claude-opus-4" ;;
  balanced:sonnet) MODEL="claude-sonnet-4-5" ;;
  balanced:haiku)  MODEL="claude-haiku-4-5" ;;
  power:opus)      MODEL="claude-opus-4" ;;
  power:sonnet)    MODEL="claude-opus-4" ;;
  power:haiku)     MODEL="claude-sonnet-4-5" ;;
  fast:opus)       MODEL="claude-sonnet-4-5" ;;
  fast:sonnet)     MODEL="claude-haiku-4-5" ;;
  fast:haiku)      MODEL="claude-haiku-4-5" ;;
esac

echo "[hspec] dispatching $AGENT ($MODEL, profile=$PROFILE)" >&2
echo "model=$MODEL"
