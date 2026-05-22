# cmd-doctor.sh — 'doctor' namespace handler.
#
# Dependency gate for hspec. Per ADR-0001 (Morpheus CLI as a hard requirement
# for hspec) and decisions #9, #10, #11, this subcommand:
#
#   1. Verifies `morpheus` is installed (install hint emitted otherwise).
#   2. Ensures per-repo readiness by invoking `morpheus init` when the project
#      is registered but not bootstrapped. init is idempotent and cheap.
#   3. Refuses to silently run `morpheus bootstrap` when the index requires a
#      full rebuild. The user must invoke `morpheus bootstrap` themselves.
#
# Standalone: `hspec doctor` MUST be useful outside any hspec task. It does
# NOT read .hspec/state.json and does NOT require an active_task — it is a
# pure dependency gate. Forward-compatible: future dependencies (gh, etc.,
# per ADR-0001 Consequences) can plug in here without breaking the surface.
#
# Output discipline: success path emits a single one-line stdout confirmation
# ("hspec doctor: ok") so callers can grep; all diagnostic chatter goes to
# stderr. Exit codes are distinct from cmd-state and cmd-commit (which use
# 4-24) so callers can pattern-match.

# Source-or-skip dispatch helpers (mirrors bin/hspec pattern).
if [[ -z "${HSPEC_DISPATCH_LOADED:-}" ]]; then
  _cmd_doctor_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "${_cmd_doctor_self_dir}/dispatch.sh" ]]; then
    # shellcheck source=/dev/null
    source "${_cmd_doctor_self_dir}/dispatch.sh"
  fi
fi

cmd_doctor_usage() {
  cat <<'EOF'
hspec doctor — dependency gate (Morpheus installed + repo initialized)

Usage:
  hspec doctor
  hspec doctor --help

Checks performed:
  1. `morpheus` is installed and on PATH.
  2. The current repository is registered and bootstrapped (runs
     `morpheus init` if not — idempotent).
  3. The index does NOT need a full rebuild. If it does, doctor refuses
     to call `morpheus bootstrap` silently and instructs you to do so
     manually.

Exit codes:
  0   all checks pass
  2   invalid usage
  30  morpheus not installed
  31  `morpheus init` failed
  32  full rebuild required — run `morpheus bootstrap` manually

See: docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md
EOF
}

# Parse `morpheus status` JSON and extract a top-level field. Pure bash —
# no jq dependency so doctor works on minimal installs.
_cmd_doctor_json_field() {
  local field="$1"
  local json="$2"
  # Match: "field": <value>  where value is a string, true/false, or null.
  printf '%s' "${json}" | awk -v key="\"${field}\"" '
    {
      idx = index($0, key)
      if (idx == 0) next
      rest = substr($0, idx + length(key))
      # strip leading colon and whitespace
      sub(/^[[:space:]]*:[[:space:]]*/, "", rest)
      # take up to the next comma/newline/brace
      if (match(rest, /[,\n}]/)) {
        rest = substr(rest, 1, RSTART - 1)
      }
      # trim trailing whitespace and surrounding quotes
      sub(/[[:space:]]+$/, "", rest)
      sub(/^"/, "", rest); sub(/"$/, "", rest)
      print rest
      exit
    }
  '
}

cmd_doctor_main() {
  if [[ $# -gt 0 ]]; then
    case "$1" in
      --help|-h)
        cmd_doctor_usage
        return 0
        ;;
      *)
        printf 'hspec doctor: unexpected argument %q\n' "$1" >&2
        printf '\n' >&2
        cmd_doctor_usage >&2
        return 2
        ;;
    esac
  fi

  # Check 1: install check.
  if ! command -v morpheus >/dev/null 2>&1; then
    cat >&2 <<'EOF'
hspec doctor: morpheus CLI not found on PATH.

Morpheus is a hard requirement of hspec (see ADR-0001). Install it with:

  cargo install --path crates/morpheus

then re-run `hspec doctor`.
EOF
    return 30
  fi

  # Check 2 + 3: per-repo readiness and rebuild-refusal.
  local status_json
  if ! status_json="$(morpheus status 2>/dev/null)"; then
    printf 'hspec doctor: `morpheus status` failed; see `morpheus status` output for diagnostics.\n' >&2
    return 31
  fi

  local ready last_bootstrap
  ready="$(_cmd_doctor_json_field ready "${status_json}")"
  last_bootstrap="$(_cmd_doctor_json_field last_bootstrap_at "${status_json}")"

  if [[ "${ready}" == "true" ]]; then
    printf 'hspec doctor: ok\n'
    return 0
  fi

  # Not ready. If never bootstrapped (last_bootstrap_at is null), run init.
  # init is idempotent per Morpheus design.
  if [[ "${last_bootstrap}" == "null" || -z "${last_bootstrap}" ]]; then
    if ! morpheus init >/dev/null 2>&1; then
      printf 'hspec doctor: `morpheus init` failed; run `morpheus init` directly to see the error.\n' >&2
      return 31
    fi
    # Re-check readiness after init.
    if ! status_json="$(morpheus status 2>/dev/null)"; then
      printf 'hspec doctor: `morpheus status` failed after `morpheus init`.\n' >&2
      return 31
    fi
    ready="$(_cmd_doctor_json_field ready "${status_json}")"
    if [[ "${ready}" == "true" ]]; then
      printf 'hspec doctor: ok\n'
      return 0
    fi
  fi

  # Still not ready after init (or already-bootstrapped but stale schema).
  # Per decision #10, doctor refuses to call `morpheus bootstrap` itself.
  cat >&2 <<'EOF'
hspec doctor: Morpheus index requires a full rebuild.

Doctor will not call `morpheus bootstrap` for you (decision #10) — a full
rebuild is potentially destructive and is owned by the user. Run:

  morpheus bootstrap

then re-run `hspec doctor`.
EOF
  return 32
}
