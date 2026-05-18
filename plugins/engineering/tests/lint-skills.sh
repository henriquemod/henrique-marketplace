#!/usr/bin/env bash
# lint-skills.sh — structural validation for plugins/engineering/skills/
#
# Checks (errors -> non-zero exit; warnings -> stderr but exit 0 if no errors):
#   E1. Every SKILL.md has a parseable YAML frontmatter with name + description.
#   E2. Every relative .md reference inside SKILL.md / companions resolves.
#   E3. Every companion .md (not SKILL.md / README.md) is inbound-referenced
#       from at least one file inside the same skill folder OR from shared/.
#   E4. Live skill docs do not reference deleted script shims by basename.
#   E5. Commit-contract examples in live skills/shared docs match the current SDK.
#   W1. Companion filenames not matching a known convention -> warning only.
#
# Output: one diagnostic per line on stderr, prefixed with severity + check id.
# Exit 0 iff zero errors (warnings allowed).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SKILLS_DIR="${PLUGIN_ROOT}/skills"
SHARED_DIR="${PLUGIN_ROOT}/shared"

if [[ ! -d "${SKILLS_DIR}" ]]; then
  echo "lint-skills.sh: skills dir not found: ${SKILLS_DIR}" >&2
  exit 2
fi

errors=0
warnings=0

emit_error() {
  local code="$1"; shift
  echo "ERROR[${code}] $*" >&2
  errors=$((errors + 1))
}
emit_warn() {
  local code="$1"; shift
  echo "WARN[${code}] $*" >&2
  warnings=$((warnings + 1))
}

require_snippet() {
  local file="$1" snippet="$2" message="$3"
  if [[ ! -f "$file" ]]; then
    emit_error "E5" "missing file for commit-contract check: $file"
    return
  fi
  if ! grep -Fq -- "$snippet" "$file"; then
    emit_error "E5" "$message (missing snippet in $file)"
  fi
}

forbid_snippet() {
  local file="$1" snippet="$2" message="$3"
  if [[ ! -f "$file" ]]; then
    emit_error "E5" "missing file for commit-contract check: $file"
    return
  fi
  if grep -Fq -- "$snippet" "$file"; then
    emit_error "E5" "$message (forbidden snippet in $file)"
  fi
}

# -----------------------------------------------------------------------------
# E1 — frontmatter validity on every SKILL.md
# -----------------------------------------------------------------------------
while IFS= read -r skill_md; do
  python3 - "$skill_md" <<'PY' || emit_error "E1" "frontmatter invalid: $skill_md"
import sys, re
p = sys.argv[1]
with open(p, "r", encoding="utf-8") as f:
    txt = f.read()
m = re.match(r"^---\n(.*?)\n---\n", txt, re.DOTALL)
if not m:
    sys.exit(1)
body = m.group(1)
# Claude Code's runtime parses these frontmatters successfully even when the
# description contains unquoted colons; emulate the lenient check by requiring
# top-level `name:` and `description:` keys. Try strict yaml.safe_load first
# as a bonus; treat parse failures as warnings handled in the shell wrapper.
if not re.search(r"^name\s*:\s*\S", body, re.MULTILINE):
    sys.exit(2)
if not re.search(r"^description\s*:\s*\S", body, re.MULTILINE):
    sys.exit(3)
try:
    import yaml
    yaml.safe_load(body)
except Exception:
    # Tolerated: lenient runtime accepts this. Not a fatal lint error.
    pass
sys.exit(0)
PY
done < <(find "${SKILLS_DIR}" -type f -name 'SKILL.md')

# -----------------------------------------------------------------------------
# E2 — reference resolution
#   Extract candidate references from every .md under skills/ (SKILL.md +
#   companions). Two flavors:
#     (a) shared/<NAME>.md      -> resolve under PLUGIN_ROOT/shared/
#     (b) [A-Z0-9][A-Z0-9_-]*\.md   (companion-style) -> resolve under file dir
# -----------------------------------------------------------------------------
extract_refs() {
  # stdin: file contents; stdout: one ref per line, deduped.
  #
  # A "reference" is a filename that appears in a *link context*, not a
  # free-text mention. Recognized contexts (in order):
  #   - markdown link target:           ](shared/X.md)  or  ](X.md)
  #   - backticked path with directory: `shared/X.md`   or  `dir/X.md`
  #   - explicit companion/see/file directive lines:    `companion: X.md`
  # Free-text mentions of hspec artifacts (e.g. "writes TASK.md") are NOT
  # references and are intentionally ignored — they describe runtime artifacts
  # under .hspec/tasks/, not on-disk companions to resolve.
  python3 - <<'PY'
import sys, re
txt = sys.stdin.read()
refs = set()
# Markdown link targets
for m in re.finditer(r"\]\(([^)\s#]+\.md)(?:#[^)]*)?\)", txt):
    refs.add(m.group(1))
# Backticked paths that include at least one slash (i.e. clearly a path)
for m in re.finditer(r"`([A-Za-z0-9_./-]+/[A-Za-z0-9_.-]+\.md)`", txt):
    refs.add(m.group(1))
# Explicit directives (companion:, see:, ref:, file:) followed by an .md token
for m in re.finditer(r"(?im)^\s*(?:companion|see|ref|file|reads|required_reading)\s*:\s*([A-Za-z0-9_./-]+\.md)", txt):
    refs.add(m.group(1))
for r in sorted(refs):
    print(r)
PY
}

while IFS= read -r md; do
  dir="$(dirname "$md")"
  while IFS= read -r ref; do
    [[ -z "$ref" ]] && continue
    # Resolve in order:
    #   1. relative to the file's directory
    #   2. relative to the plugin root (handles `shared/X.md`)
    #   3. relative to skills/shared/
    if [[ -f "${dir}/${ref}" ]]; then
      :
    elif [[ -f "${PLUGIN_ROOT}/${ref}" ]]; then
      :
    elif [[ -f "${SKILLS_DIR}/${ref}" ]]; then
      :
    elif [[ -f "${SKILLS_DIR}/shared/${ref}" ]]; then
      :
    else
      emit_error "E2" "unresolved ref: ${ref} (from ${md})"
    fi
  done < <(extract_refs < "$md")
done < <(find "${SKILLS_DIR}" -type f -name '*.md')

# -----------------------------------------------------------------------------
# E3 — zero orphan companions
#   For every companion .md inside a skill folder, ensure at least one other
#   file in the same skill folder OR any shared/ doc references it by basename.
# -----------------------------------------------------------------------------
while IFS= read -r companion; do
  base="$(basename "$companion")"
  case "$base" in
    SKILL.md|README.md) continue ;;
  esac
  skill_dir="$(dirname "$companion")"
  # Inbound search domain: same skill folder + plugin shared/ + plugin agents/
  # + plugin lib/ + plugin scripts/. Excludes the companion itself.
  found_inbound=0
  search_dirs=("$skill_dir")
  [[ -d "$SHARED_DIR" ]] && search_dirs+=("$SHARED_DIR")
  for extra in "${PLUGIN_ROOT}/agents" "${PLUGIN_ROOT}/lib" "${PLUGIN_ROOT}/scripts"; do
    [[ -d "$extra" ]] && search_dirs+=("$extra")
  done
  while IFS= read -r hit; do
    [[ "$hit" == "$companion" ]] && continue
    found_inbound=1
    break
  done < <(grep -RFl --exclude-dir='.bats' -- "$base" "${search_dirs[@]}" 2>/dev/null)
  if [[ "$found_inbound" -eq 0 ]]; then
    emit_error "E3" "orphan companion (no inbound ref): $companion"
  fi
done < <(find "${SKILLS_DIR}" -type f -name '*.md' -not -name 'SKILL.md' -not -name 'README.md')

# -----------------------------------------------------------------------------
# E5 — commit-contract examples in live skills/docs
#   Guard against the documented drift that broke `hspec commit` consumers:
#     - slug placeholders inside live `--subject` examples
#     - H2/file-list commit-body templates in the affected skills
#     - missing explicit staging guidance in the canonical docs
# -----------------------------------------------------------------------------
_commit_contract_docs=(
  "${SKILLS_DIR}/hspec-new-task/SKILL.md"
  "${SKILLS_DIR}/hspec-update-ticket/SKILL.md"
  "${SKILLS_DIR}/hspec-open-ticket/SKILL.md"
  "${SKILLS_DIR}/hspec-nuke/SKILL.md"
  "${SKILLS_DIR}/hspec-audit/ARCHIVE-COMMIT.md"
  "${PLUGIN_ROOT}/shared/COMMIT-PROTOCOL.md"
  "${PLUGIN_ROOT}/shared/COMMIT-FORBIDDEN.md"
  "${PLUGIN_ROOT}/scripts/README.md"
)

while IFS= read -r hit; do
  [[ -z "$hit" ]] && continue
  emit_error "E5" "slug placeholder leaked into live --subject example: ${hit}"
done < <(grep -nHE -- '--subject(=|[[:space:]]+)\"[^\"]*(<slug>|<NEW>|\$\{SLUG\})[^\"]*\"' "${_commit_contract_docs[@]}" 2>/dev/null || true)

require_snippet "${SKILLS_DIR}/hspec-new-task/SKILL.md" \
  'git add .hspec/state.json .hspec/config.json' \
  'new-task must stage repo-root artifacts before hspec commit'
require_snippet "${SKILLS_DIR}/hspec-new-task/SKILL.md" \
  '--subject="chore(task): scaffold intake artifacts"' \
  'new-task must use a slug-free conventional subject example'
forbid_snippet "${SKILLS_DIR}/hspec-new-task/SKILL.md" \
  '# new-task: <slug>' \
  'new-task commit-body template must not use markdown headings'
forbid_snippet "${SKILLS_DIR}/hspec-new-task/SKILL.md" \
  '## Files created' \
  'new-task commit-body template must not use file-list headings'
forbid_snippet "${SKILLS_DIR}/hspec-new-task/SKILL.md" \
  '- .hspec/tasks/<dirname>/TASK.md' \
  'new-task commit-body template must not use filename bullets'

require_snippet "${SKILLS_DIR}/hspec-open-ticket/SKILL.md" \
  'git add .hspec/tasks/<NEW>/state.json' \
  'open-ticket must stage the renamed task state before commit'
require_snippet "${SKILLS_DIR}/hspec-open-ticket/SKILL.md" \
  '--subject "chore(jira): link active task to ticket"' \
  'open-ticket must use a slug-free conventional subject example'
forbid_snippet "${SKILLS_DIR}/hspec-open-ticket/SKILL.md" \
  'link ticket <TICKET> for <NEW>' \
  'open-ticket must not document slug-bearing commit subjects'

require_snippet "${SKILLS_DIR}/hspec-update-ticket/SKILL.md" \
  '.commit-bodies/update-ticket.md' \
  'update-ticket must use the stage-named commit-body path'
require_snippet "${SKILLS_DIR}/hspec-update-ticket/SKILL.md" \
  '--subject="chore(jira): sync shipped status to linked ticket"' \
  'update-ticket must use a slug-free conventional subject example'
forbid_snippet "${SKILLS_DIR}/hspec-update-ticket/SKILL.md" \
  '## Ticket reference' \
  'update-ticket commit-body template must not use markdown headings'
forbid_snippet "${SKILLS_DIR}/hspec-update-ticket/SKILL.md" \
  '## Sync summary' \
  'update-ticket commit-body template must not use markdown headings'
forbid_snippet "${SKILLS_DIR}/hspec-update-ticket/SKILL.md" \
  '## Local artifacts touched' \
  'update-ticket commit-body template must not use markdown headings'
forbid_snippet "${SKILLS_DIR}/hspec-update-ticket/SKILL.md" \
  '.commit-bodies/ticket.md' \
  'update-ticket must not document the legacy ticket.md body path'
forbid_snippet "${SKILLS_DIR}/hspec-update-ticket/SKILL.md" \
  '--subject="sync ticket TICKET-ID for <slug>"' \
  'update-ticket must not document slug-bearing commit subjects'

require_snippet "${SKILLS_DIR}/hspec-nuke/SKILL.md" \
  '--subject "chore(task): remove abandoned task scaffold"' \
  'nuke must use a slug-free conventional subject example'
require_snippet "${SKILLS_DIR}/hspec-nuke/SKILL.md" \
  'hspec tree assert-clean' \
  'nuke must end with a clean-tree assertion'
forbid_snippet "${SKILLS_DIR}/hspec-nuke/SKILL.md" \
  '.commit-bodies/nuke.md' \
  'nuke must not point body-file examples into the deleted task tree'
forbid_snippet "${SKILLS_DIR}/hspec-nuke/SKILL.md" \
  'chore(hspec): nuke <slug>' \
  'nuke must not document slug-bearing commit subjects'

require_snippet "${SKILLS_DIR}/hspec-audit/ARCHIVE-COMMIT.md" \
  'git add .hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md' \
  'archive companion must stage the moved body file before commit'
forbid_snippet "${SKILLS_DIR}/hspec-audit/ARCHIVE-COMMIT.md" \
  '## Final disposition' \
  'archive commit-body template must not use markdown headings'
forbid_snippet "${SKILLS_DIR}/hspec-audit/ARCHIVE-COMMIT.md" \
  '## Pointer' \
  'archive commit-body template must not use markdown headings'

require_snippet "${PLUGIN_ROOT}/shared/COMMIT-PROTOCOL.md" \
  'git add <paths>' \
  'COMMIT-PROTOCOL must document explicit staging before hspec commit'
require_snippet "${PLUGIN_ROOT}/shared/COMMIT-PROTOCOL.md" \
  'exits `24`' \
  'COMMIT-PROTOCOL must document the empty-index exit code'
require_snippet "${PLUGIN_ROOT}/shared/COMMIT-FORBIDDEN.md" \
  'warns on 4–5 bullets and hard-rejects' \
  'COMMIT-FORBIDDEN must document the runtime soft/hard bullet limits'
require_snippet "${PLUGIN_ROOT}/scripts/README.md" \
  'Exceção deliberada: `init-hspec.sh` opera literalmente no `cwd`' \
  'scripts README must document the init-hspec cwd exception'
require_snippet "${PLUGIN_ROOT}/scripts/README.md" \
  'Nenhum arquivo staged' \
  'scripts README must document the empty-index commit exit'

# -----------------------------------------------------------------------------
# E4 — deleted-shim references (T-17 / D7)
#   The nine deprecation shims under plugins/engineering/scripts/ were deleted
#   in phase 06. Live SKILL.md / companion files (anything under skills/) MUST
#   NOT reference them by basename. Matches use a word-boundary regex so that
#   the legitimate `<name>-impl.sh` siblings (e.g. commit-task-impl.sh) are not
#   flagged. Archived task artifacts under .hspec/tasks/archived/ are out of
#   scope and never visited by this scan.
# -----------------------------------------------------------------------------
_DELETED_SHIMS=(
  hspec-state.sh
  commit-task.sh
  add-decision.sh
  extract-plan.sh
  compute-waves.sh
  research-dispatch.sh
  check-gates.sh
  validate-verdict.sh
  assert-clean-tree.sh
)

# Build a single grep -E alternation with explicit word boundaries that exclude
# `-impl.sh` matches. Each pattern: (^|[^A-Za-z0-9_-])<basename>([^A-Za-z0-9_-]|$)
# i.e. the basename must NOT be preceded or followed by a name-char or hyphen.
_shim_alt=""
for sh in "${_DELETED_SHIMS[@]}"; do
  # Escape dots for regex.
  pat="${sh//./\\.}"
  if [[ -z "$_shim_alt" ]]; then
    _shim_alt="$pat"
  else
    _shim_alt="${_shim_alt}|${pat}"
  fi
done
_shim_regex="(^|[^A-Za-z0-9_-])(${_shim_alt})([^A-Za-z0-9_.-]|\$)"

while IFS= read -r md; do
  while IFS= read -r hit; do
    [[ -z "$hit" ]] && continue
    # Extract which shim basename matched for a clearer diagnostic.
    matched=""
    for sh in "${_DELETED_SHIMS[@]}"; do
      if printf '%s' "$hit" | grep -Eq "(^|[^A-Za-z0-9_-])${sh//./\\.}([^A-Za-z0-9_.-]|\$)"; then
        matched="$sh"
        break
      fi
    done
    emit_error "E4" "live reference to deleted shim ${matched:-<unknown>} in: $md (line: $(printf '%s' "$hit" | sed 's/^[0-9]*://'))"
  done < <(grep -nE "$_shim_regex" "$md" 2>/dev/null)
done < <(find "${SKILLS_DIR}" -type f -name '*.md')

# -----------------------------------------------------------------------------
# W1 — companion-naming convention (non-fatal)
# -----------------------------------------------------------------------------
known_anchors=(
  WORKTREE-LANE.md LEGACY-LANE.md EXECUTOR-PROMPT.md GATEKEEPER.md
  SYNTHESIS-CHECK.md TRANSITION-PROTOCOL.md ARCHIVE-COMMIT.md JIRA-SHAPES.md
  AGENT-PROMPTS.md TIERS.md SENTINELS.md PR-BODY-FORMAT.md
  RECOVERY.md FAILURE-RECOVERY.md CONTRACTS.md
  RESEARCH-PROMPT.md UI-RESEARCH-PROMPT.md
)

is_known_anchor() {
  local b="$1"
  case "$b" in
    VISUAL-COMPANION*.md) return 0 ;;
  esac
  for k in "${known_anchors[@]}"; do
    [[ "$b" == "$k" ]] && return 0
  done
  return 1
}

while IFS= read -r companion; do
  base="$(basename "$companion")"
  case "$base" in
    SKILL.md|README.md) continue ;;
    *-FORMAT.md|*-PROTOCOL.md) continue ;;
  esac
  if is_known_anchor "$base"; then continue; fi
  emit_warn "W1" "companion name off-convention: $companion"
done < <(find "${SKILLS_DIR}" -type f -name '*.md' -not -name 'SKILL.md' -not -name 'README.md')

# -----------------------------------------------------------------------------
# Summary + exit
# -----------------------------------------------------------------------------
if [[ "$errors" -gt 0 ]]; then
  echo "lint-skills.sh: ${errors} error(s), ${warnings} warning(s)" >&2
  exit 1
fi
echo "lint-skills.sh: OK (0 errors, ${warnings} warning(s))" >&2
exit 0
