# test_helper.bash — single source of truth for bats test bootstrap.
#
# Every .bats file under plugins/engineering/tests/ MUST start with:
#
#     load test_helper
#
# This file:
#   - Resolves HSPEC_ROOT to the absolute path of plugins/engineering/.
#   - Puts the in-tree bin/hspec ahead of any system copy on PATH.
#   - Loads the vendored bats-support and bats-assert helper libraries.
#   - Provides setup()/teardown() hooks that manage a per-test temp dir.
#
# Wave-2 namespace tests may extend this file. They MUST NOT define their
# own private bootstrap.

# Resolve HSPEC_ROOT once. BATS_TEST_DIRNAME is set by bats per test file;
# fall back to BASH_SOURCE when sourced outside a bats run.
if [[ -n "${BATS_TEST_DIRNAME:-}" ]]; then
  _hspec_helper_dir="${BATS_TEST_DIRNAME}"
else
  _hspec_helper_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
HSPEC_ROOT="$(cd "${_hspec_helper_dir}/.." && pwd)"
export HSPEC_ROOT

# Put the in-tree dispatcher ahead of any system copy.
PATH="${HSPEC_ROOT}/bin:${PATH}"
export PATH

# Load vendored bats helpers. Paths are relative to this file.
# shellcheck source=/dev/null
load "${_hspec_helper_dir}/.bats/bats-support/load.bash"
# shellcheck source=/dev/null
load "${_hspec_helper_dir}/.bats/bats-assert/load.bash"

setup() {
  HSPEC_TEST_TMPDIR="$(mktemp -d "${TMPDIR:-/tmp}/hspec-bats.XXXXXX")"
  export HSPEC_TEST_TMPDIR
}

teardown() {
  if [[ -n "${HSPEC_TEST_TMPDIR:-}" && -d "${HSPEC_TEST_TMPDIR}" ]]; then
    rm -rf "${HSPEC_TEST_TMPDIR}"
  fi
}
