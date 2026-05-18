# research-config.sh — pinned model IDs + tuning knobs for `hspec research dispatch`.
#
# Sourced by:
#   - plugins/engineering/scripts/research-dispatch-impl.sh (consumes the vars)
#   - plugins/engineering/lib/cmd-research.sh (SDK-side entrypoint; exposes a
#     single place for downstream tooling to read provider model IDs)
#
# GEMINI_MODEL_ID / CODEX_MODEL_ID — pinned 1M-context model identifiers.
# Refresh procedure: run `gemini --help` (or visit Google AI docs) to find the
# current 1M-context model id; similarly `codex exec --help` or OpenAI docs for
# codex. Update these constants when providers rotate model ids. Do NOT
# auto-fallback between providers on failure (decision 7 do plano).
GEMINI_MODEL_ID="gemini-3.1-flash-lite-preview"   # placeholder — confirm against `gemini --help` at apply-time
CODEX_MODEL_ID="gpt-5.4"                          # placeholder — confirm against `codex exec --help` at apply-time

# Codex tuning — explicitos para NAO depender de ~/.codex/config.toml.
# codex exec nao tem flags dedicadas; tudo passa via `-c key=value` (TOML override).
#   CODEX_REASONING_EFFORT: minimal|low|medium|high
#   CODEX_SERVICE_TIER: "fast" liga o fast mode (equivalente ao toggle /fast no TUI)
CODEX_REASONING_EFFORT="low"
CODEX_SERVICE_TIER="fast"
