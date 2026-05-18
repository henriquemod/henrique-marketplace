#!/usr/bin/env bats
# cmd-vault.bats — Wave 2 / T-10 namespace coverage for `hspec vault`.
#
# Contract: `hspec vault` is a thin passthrough wrapper around
# plugins/engineering/scripts/grill_vault.py. These tests pin:
#   - --help renders the SDK preamble plus a fragment of the Python --help.
#   - python3 dependency is asserted by sourcing the wrapper directly.
#   - Round-trip parity: `hspec vault context --help` ≡ direct python3
#     invocation of grill_vault.py with the same argv (non-mutating fixture).
#   - Unknown subcommand is rejected by the Python argparse (exit 2).

load test_helper

_grill_vault_path() {
  printf '%s/scripts/grill_vault.py' "${HSPEC_ROOT}"
}

# --- --help -----------------------------------------------------------------

@test "vault --help exits 0 and prints SDK preamble" {
  run hspec vault --help
  assert_success
  assert_output --partial "hspec vault"
  assert_output --partial "passthrough to"
}

@test "vault --help includes distinctive grill_vault.py --help fragment" {
  run hspec vault --help
  assert_success
  # Distinctive literal from grill_vault.py's argparse description.
  assert_output --partial "Canal único de mutações granulares do Obsidian vault hspec"
}

# --- python3 dependency ------------------------------------------------------

@test "cmd-vault.sh asserts python3 dependency via hspec_require_cmd" {
  run grep -q 'hspec_require_cmd python3' "${HSPEC_ROOT}/lib/cmd-vault.sh"
  assert_success
}

# --- round-trip parity -------------------------------------------------------

@test "vault context --help matches direct grill_vault.py context --help" {
  local wrapped direct
  wrapped="$(hspec vault context --help)"
  direct="$(python3 "$(_grill_vault_path)" context --help)"
  [ "${wrapped}" = "${direct}" ]
}

# --- argparse error passthrough ---------------------------------------------

@test "vault with unknown subcommand exits non-zero (argparse rejects)" {
  run hspec vault definitely-not-a-subcommand
  [ "$status" -ne 0 ]
}

# --- syntax sanity -----------------------------------------------------------

@test "cmd-vault.sh parses with bash -n" {
  run bash -n "${HSPEC_ROOT}/lib/cmd-vault.sh"
  assert_success
}
