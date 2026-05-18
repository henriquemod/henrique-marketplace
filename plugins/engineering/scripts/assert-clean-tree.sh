#!/usr/bin/env bash
# Deprecation shim: assert-clean-tree.sh -> hspec tree assert-clean.
# Will be deleted in phase 06 (B-05) per decision #7.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/legacy-shim.sh
source "${SCRIPT_DIR}/../lib/legacy-shim.sh"
hspec_legacy_shim_warn "assert-clean-tree.sh" "hspec tree assert-clean"
exec "${SCRIPT_DIR}/../bin/hspec" tree assert-clean "$@"
