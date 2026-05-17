#!/usr/bin/env bash
# Runner for the vendored bats-core test framework.
#
# Forwards all arguments to the vendored bats binary. When invoked with a
# directory argument (or with no positional arguments other than flags), runs
# recursively. The empty-suite case ("no tests found") is tolerated and exits
# 0 by design — Wave-2 namespace tasks start with an empty suite and add
# .bats files incrementally.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BATS_BIN="${SCRIPT_DIR}/.bats/bats-core/bin/bats"

if [[ ! -x "${BATS_BIN}" ]]; then
  echo "run-bats.sh: vendored bats binary not found at ${BATS_BIN}" >&2
  echo "run-bats.sh: see plugins/engineering/tests/.bats/README.md for provisioning." >&2
  exit 2
fi

# Discover .bats files under the supplied directory args, excluding the
# vendored framework's own test tree under .bats/. This avoids running
# bats-core's upstream test suite (which needs bats-support installed system-
# wide) when the caller passes a parent directory like
# `plugins/engineering/tests/`.
declare -a bats_args=()
declare -a discovered=()
any_dir=0
for arg in "$@"; do
  case "${arg}" in
    -*)
      bats_args+=("${arg}")
      ;;
    *)
      if [[ -d "${arg}" ]]; then
        any_dir=1
        while IFS= read -r f; do
          discovered+=("${f}")
        done < <(find "${arg}" -type f -name '*.bats' -not -path '*/.bats/*' | sort)
      else
        bats_args+=("${arg}")
      fi
      ;;
  esac
done

# Empty-suite tolerance: if any directory was supplied and yielded no .bats
# files, succeed silently per the runner contract.
if [[ "${any_dir}" -eq 1 && "${#discovered[@]}" -eq 0 ]]; then
  echo "run-bats.sh: no .bats files found — empty-suite exit 0 per runner contract." >&2
  exit 0
fi

set +e
output="$("${BATS_BIN}" "${bats_args[@]+"${bats_args[@]}"}" "${discovered[@]+"${discovered[@]}"}" 2>&1)"
rc=$?
set -e

printf '%s\n' "${output}"

if [[ ${rc} -ne 0 ]] && printf '%s' "${output}" | grep -qiE 'no .*\.bats files? found|no tests found'; then
  exit 0
fi

exit ${rc}
