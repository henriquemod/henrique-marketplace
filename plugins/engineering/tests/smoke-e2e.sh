#!/usr/bin/env bash
# smoke-e2e.sh — E2E smoke harness for affected hspec skills (T-16 / D5 layer c).
#
# Behavior:
#   1. Loads plugins/engineering/tests/smoke-cases.yml.
#   2. Enforces set equality with trigger-surface.fixtures.yml's skill set.
#   3. Copies the archived audit task to a scratch tempdir so the original
#      archive is never mutated (defensive: even though no case writes to it).
#   4. For each case, runs the invocation; verifies exit code matches
#      `expected_exit` and stdout matches `stdout_regex` via `grep -E`.
#   5. Emits per-skill PASS/FAIL lines. Exits 0 iff all pass.
#
# Invocations are relative to plugins/engineering (HSPEC_ROOT).

set -u
set -o pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HSPEC_ROOT="$(cd "${HERE}/.." && pwd)"
REPO_ROOT="$(cd "${HSPEC_ROOT}/../.." && pwd)"

CASES_YML="${HERE}/smoke-cases.yml"
FIXTURES_YML="${HERE}/trigger-surface.fixtures.yml"
ARCHIVE_REL=".hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv"
ARCHIVE_ABS="${REPO_ROOT}/${ARCHIVE_REL}"

if [[ ! -f "${CASES_YML}" ]]; then
  echo "FAIL reason=missing-smoke-cases-yml path=${CASES_YML}" >&2
  exit 2
fi
if [[ ! -f "${FIXTURES_YML}" ]]; then
  echo "FAIL reason=missing-trigger-fixtures-yml path=${FIXTURES_YML}" >&2
  exit 2
fi
if [[ ! -d "${ARCHIVE_ABS}" ]]; then
  echo "FAIL reason=missing-archive-task path=${ARCHIVE_ABS}" >&2
  exit 2
fi

# --- Set equality check between smoke skills and trigger-diff skills ----------
python3 - "${CASES_YML}" "${FIXTURES_YML}" <<'PY' || exit 3
import sys, re
cases_path, fixtures_path = sys.argv[1], sys.argv[2]

def extract_skills(path):
    skills = set()
    with open(path, "r", encoding="utf-8") as fh:
        for line in fh:
            m = re.match(r'\s*-\s*skill:\s*([A-Za-z0-9_\-]+)', line)
            if m:
                skills.add(m.group(1))
    return skills

smoke = extract_skills(cases_path)
fixtures = extract_skills(fixtures_path)
if smoke != fixtures:
    missing = sorted(fixtures - smoke)
    extra = sorted(smoke - fixtures)
    print(f"FAIL reason=skill-set-mismatch missing={missing} extra={extra}", file=sys.stderr)
    sys.exit(3)
if len(smoke) < 13:
    print(f"FAIL reason=too-few-cases count={len(smoke)}", file=sys.stderr)
    sys.exit(3)
PY

# --- Scratch copy of the archive (defensive; never mutated) -------------------
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/hspec-smoke.XXXXXX")"
trap 'rm -rf "${SCRATCH}"' EXIT
SCRATCH_TASK="${SCRATCH}/scratch/hspec-task-archive-copy"
mkdir -p "$(dirname "${SCRATCH_TASK}")"
cp -R "${ARCHIVE_ABS}" "${SCRATCH_TASK}"

# --- Parse cases into a tab-separated stream ---------------------------------
CASES_TSV="$(python3 - "${CASES_YML}" <<'PY'
import sys, re
path = sys.argv[1]
cases = []
cur = None
with open(path, "r", encoding="utf-8") as fh:
    for raw in fh:
        line = raw.rstrip("\n")
        m = re.match(r'\s*-\s*skill:\s*(\S+)', line)
        if m:
            if cur: cases.append(cur)
            cur = {"skill": m.group(1)}
            continue
        if cur is None: continue
        for key in ("invocation", "expected_exit", "stdout_regex"):
            m2 = re.match(r'\s+' + key + r':\s*(.+?)\s*$', line)
            if m2:
                val = m2.group(1)
                if (val.startswith("'") and val.endswith("'")) or (val.startswith('"') and val.endswith('"')):
                    val = val[1:-1]
                cur[key] = val
if cur: cases.append(cur)
for c in cases:
    print("\t".join([c["skill"], c["invocation"], c["expected_exit"], c["stdout_regex"]]))
PY
)"

if [[ -z "${CASES_TSV}" ]]; then
  echo "FAIL reason=no-cases-parsed" >&2
  exit 4
fi

# --- Run each case ------------------------------------------------------------
fail_count=0
total=0
cd "${HSPEC_ROOT}"

while IFS=$'\t' read -r skill invocation expected_exit stdout_regex; do
  [[ -z "${skill}" ]] && continue
  total=$((total + 1))
  out="$(eval "${invocation}" 2>&1)"
  actual_exit=$?
  if [[ "${actual_exit}" != "${expected_exit}" ]]; then
    echo "FAIL skill=${skill} reason=exit-mismatch expected=${expected_exit} actual=${actual_exit}"
    fail_count=$((fail_count + 1))
    continue
  fi
  if ! printf '%s\n' "${out}" | grep -Eq "${stdout_regex}"; then
    echo "FAIL skill=${skill} reason=stdout-regex-no-match regex=${stdout_regex}"
    fail_count=$((fail_count + 1))
    continue
  fi
  echo "PASS skill=${skill}"
done <<< "${CASES_TSV}"

echo "---"
echo "summary total=${total} failed=${fail_count} scratch=${SCRATCH_TASK}"

if [[ "${fail_count}" -ne 0 ]]; then
  exit 1
fi
exit 0
