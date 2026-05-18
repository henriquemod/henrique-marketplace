#!/usr/bin/env bash
# Deprecation shim: hspec-state.sh -> hspec state.
# Will be deleted in phase 06 (B-05) per decision #7.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/legacy-shim.sh
source "${SCRIPT_DIR}/../lib/legacy-shim.sh"
hspec_legacy_shim_warn "hspec-state.sh" "hspec state"
exec "${SCRIPT_DIR}/../bin/hspec" state "$@"
