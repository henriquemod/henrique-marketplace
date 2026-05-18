#!/usr/bin/env bash
# Re-vendor the bats runtime from GitHub source archives.
#
# This keeps tests offline at runtime while avoiding manual git clones and
# stripping the vendored trees down to only the files our test runner needs.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENDOR_DIR="${SCRIPT_DIR}/.bats"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/vendor-bats.XXXXXX")"

cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "vendor-bats.sh: missing required command: $1" >&2
    exit 2
  fi
}

require_cmd curl
require_cmd tar
require_cmd mktemp

fetch_archive() {
  local owner_repo="$1"
  local ref="$2"
  local dest_name="$3"
  local url="https://codeload.github.com/${owner_repo}/tar.gz/${ref}"
  local archive="${TMP_DIR}/${dest_name}.tar.gz"
  local extract_root="${TMP_DIR}/extract-${dest_name}"
  local source_dir

  mkdir -p "${extract_root}"
  echo "vendor-bats.sh: downloading ${owner_repo}@${ref}" >&2
  curl -fsSL "${url}" -o "${archive}"
  tar -xzf "${archive}" -C "${extract_root}"

  source_dir="$(find "${extract_root}" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  if [[ -z "${source_dir}" ]]; then
    echo "vendor-bats.sh: failed to extract ${owner_repo}@${ref}" >&2
    exit 1
  fi

  rm -rf "${VENDOR_DIR:?}/${dest_name}"
  mv "${source_dir}" "${VENDOR_DIR}/${dest_name}"
}

prune_bats_core() {
  local dir="${VENDOR_DIR}/bats-core"
  find "${dir}" -mindepth 1 -maxdepth 1 \
    ! -name 'bin' \
    ! -name 'lib' \
    ! -name 'libexec' \
    ! -name 'LICENSE.md' \
    ! -name 'README.md' \
    -exec rm -rf {} +
}

prune_helper_lib() {
  local dir="$1"
  find "${dir}" -mindepth 1 -maxdepth 1 \
    ! -name 'load.bash' \
    ! -name 'src' \
    ! -name 'LICENSE' \
    ! -name 'README.md' \
    -exec rm -rf {} +
}

mkdir -p "${VENDOR_DIR}"

fetch_archive 'bats-core/bats-core' 'v1.11.0' 'bats-core'
fetch_archive 'bats-core/bats-support' '0954abb9925cad550424cebca2b99255d4eabe96' 'bats-support'
fetch_archive 'bats-core/bats-assert' '697471b7a89d3ab38571f38c6c7c4b460d1f5e35' 'bats-assert'

prune_bats_core
prune_helper_lib "${VENDOR_DIR}/bats-support"
prune_helper_lib "${VENDOR_DIR}/bats-assert"

chmod +x "${VENDOR_DIR}/bats-core/bin/bats"

echo "vendor-bats.sh: vendored bats runtime refreshed under ${VENDOR_DIR}" >&2
