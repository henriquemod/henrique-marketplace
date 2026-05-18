# shellcheck shell=bash
# legacy-shim.sh — deprecation warning helper for hspec legacy script shims.
#
# Sourced by thin shim scripts under plugins/engineering/scripts/ that have
# been superseded by `hspec <namespace> <verb>` SDK commands. The shim itself
# exec's into the new SDK command; this helper only emits a deprecation notice
# to stderr so that script consumers reading stdout remain unaffected.
#
# Per decision #7, all shims will be deleted in phase 06 (backlog item B-05).

# Capture the silence flag at source time so that callers using the
# `VAR=1 source legacy-shim.sh; hspec_legacy_shim_warn ...` idiom (where the
# temporary env assignment only persists for the `source` builtin) still
# get the expected suppression behavior. Runtime overrides via an exported
# env var also work because we re-check at call time.
_HSPEC_LEGACY_SHIM_SILENCE_AT_SOURCE="${HSPEC_SILENCE_DEPRECATION:-0}"

hspec_legacy_shim_warn() {
    # Suppress entirely when callers opt out (e.g. Wave-3 smoke walkthrough
    # T-15 and golden-output tests). Honors both source-time and call-time
    # values of HSPEC_SILENCE_DEPRECATION.
    if [ "${HSPEC_SILENCE_DEPRECATION:-0}" = "1" ] \
       || [ "${_HSPEC_LEGACY_SHIM_SILENCE_AT_SOURCE:-0}" = "1" ]; then
        return 0
    fi

    local legacy_name="$1"
    local replacement_invocation="$2"

    {
        printf '[hspec deprecated] plugins/engineering/scripts/%s is a deprecation shim.\n' "$legacy_name"
        printf '[hspec deprecated]   replace with: %s\n' "$replacement_invocation"
        printf '[hspec deprecated]   shim will be deleted in phase 06 (B-05) per decision #7.\n'
    } 1>&2

    return 0
}
