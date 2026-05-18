#!/usr/bin/env bash
# Deprecation shim: check-gates.sh -> hspec research gates.
# Will be deleted in phase 06 (B-05) per decision #7.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/legacy-shim.sh
source "${SCRIPT_DIR}/../lib/legacy-shim.sh"
hspec_legacy_shim_warn "check-gates.sh" "hspec research gates"
exec "${SCRIPT_DIR}/../bin/hspec" research gates "$@"
