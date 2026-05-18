#!/usr/bin/env bash
# Deprecation shim: compute-waves.sh -> hspec plan waves.
# Will be deleted in phase 06 (B-05) per decision #7.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/legacy-shim.sh
source "${SCRIPT_DIR}/../lib/legacy-shim.sh"
hspec_legacy_shim_warn "compute-waves.sh" "hspec plan waves"
exec "${SCRIPT_DIR}/../bin/hspec" plan waves "$@"
