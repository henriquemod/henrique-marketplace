#!/usr/bin/env bash
# run-trigger-diff.sh — D5 layer b trigger-surface diff orchestrator.
#
# Two modes:
#
#   Static (default, CI/bats):
#     Parse trigger-surface.fixtures.yml, validate schema, and confirm that
#     every skill referenced by the fixture resolves to a real SKILL.md under
#     plugins/engineering/skills/<name>/SKILL.md. No LLM is invoked. Exit 0
#     on success.
#
#   Live (operator only):
#     If HSPEC_ROUTER_TESTER_AGENT=1, emit a one-line instruction telling the
#     operator to invoke the skill-router-tester subagent against the fixture,
#     then exit 0. The actual routing inference happens out-of-band.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HSPEC_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
FIXTURE="${SCRIPT_DIR}/trigger-surface.fixtures.yml"
SKILLS_DIR="${HSPEC_ROOT}/skills"
AGENT_FILE="${HSPEC_ROOT}/agents/skill-router-tester.md"

if [[ ! -f "${FIXTURE}" ]]; then
  echo "run-trigger-diff: fixture not found: ${FIXTURE}" >&2
  exit 2
fi

# Live mode: defer to the subagent, which is out of bats scope.
if [[ "${HSPEC_ROUTER_TESTER_AGENT:-0}" == "1" ]]; then
  if [[ ! -f "${AGENT_FILE}" ]]; then
    echo "run-trigger-diff: live mode requested but agent contract missing: ${AGENT_FILE}" >&2
    exit 2
  fi
  echo "LIVE MODE: invoke the 'skill-router-tester' subagent with fixture=${FIXTURE} (contract: ${AGENT_FILE})."
  exit 0
fi

# Static mode: schema + existence checks via python3 stdlib.
python3 - "${FIXTURE}" "${SKILLS_DIR}" <<'PY'
import ast
import os
import re
import sys

fixture_path, skills_dir = sys.argv[1], sys.argv[2]

KEY_VALUE_RE = re.compile(r"^([A-Za-z_][A-Za-z0-9_]*):(?:\s*(.*))?$")


def parse_scalar(raw):
    raw = (raw or "").strip()
    if not raw:
        return ""
    if raw[0] in {"'", '"'}:
        try:
            return ast.literal_eval(raw)
        except (SyntaxError, ValueError) as exc:
            raise ValueError(f"invalid quoted scalar {raw!r}: {exc}") from exc
    return raw


def parse_key_value(text):
    match = KEY_VALUE_RE.match(text)
    if not match:
        raise ValueError(f"expected key/value line, got {text!r}")
    return match.group(1), parse_scalar(match.group(2) or "")


def parse_fixture(path):
    scenarios = []
    current = None
    current_list = None
    current_entry = None
    saw_root = False

    with open(path, "r", encoding="utf-8") as fh:
        for lineno, raw_line in enumerate(fh, 1):
            line = raw_line.rstrip("\n")
            stripped = line.strip()
            if not stripped or stripped.startswith("#"):
                continue
            indent = len(line) - len(line.lstrip(" "))

            if indent == 0:
                if stripped != "scenarios:":
                    raise ValueError(f"line {lineno}: only top-level 'scenarios:' is supported")
                saw_root = True
                continue

            if not saw_root:
                raise ValueError(f"line {lineno}: content before scenarios root")

            if indent == 2 and stripped.startswith("- "):
                key, value = parse_key_value(stripped[2:])
                if key != "skill":
                    raise ValueError(f"line {lineno}: scenario entries must start with '- skill:'")
                current = {"skill": value, "positive": [], "negative": []}
                scenarios.append(current)
                current_list = None
                current_entry = None
                continue

            if current is None:
                raise ValueError(f"line {lineno}: scenario detail before '- skill:'")

            if indent == 4:
                if stripped not in {"positive:", "negative:"}:
                    raise ValueError(f"line {lineno}: expected 'positive:' or 'negative:'")
                current_list = stripped[:-1]
                current_entry = None
                continue

            if current_list is None:
                raise ValueError(f"line {lineno}: utterance before positive/negative block")

            if indent == 6 and stripped.startswith("- "):
                key, value = parse_key_value(stripped[2:])
                if key != "user_utterance":
                    raise ValueError(f"line {lineno}: list entries must start with '- user_utterance:'")
                current_entry = {"user_utterance": value}
                current[current_list].append(current_entry)
                continue

            if indent == 8:
                if current_entry is None:
                    raise ValueError(f"line {lineno}: expected '- user_utterance:' before detail")
                key, value = parse_key_value(stripped)
                current_entry[key] = value
                continue

            raise ValueError(f"line {lineno}: unsupported indentation/shape")

    return {"scenarios": scenarios}


try:
    doc = parse_fixture(fixture_path)
except ValueError as exc:
    sys.stderr.write(f"run-trigger-diff: fixture parse error: {exc}\n")
    sys.exit(1)

if not isinstance(doc, dict) or "scenarios" not in doc:
    sys.stderr.write("run-trigger-diff: fixture must be a mapping with a 'scenarios' key\n")
    sys.exit(1)

scenarios = doc["scenarios"]
if not isinstance(scenarios, list) or not scenarios:
    sys.stderr.write("run-trigger-diff: 'scenarios' must be a non-empty list\n")
    sys.exit(1)

errors = []
seen_skills = set()

def skill_exists(name):
    return bool(name) and os.path.isfile(os.path.join(skills_dir, name, "SKILL.md"))

for idx, scen in enumerate(scenarios):
    if not isinstance(scen, dict):
        errors.append(f"scenario #{idx} is not a mapping")
        continue
    skill = scen.get("skill")
    if not isinstance(skill, str) or not skill.strip():
        errors.append(f"scenario #{idx} missing/blank 'skill'")
        continue
    seen_skills.add(skill)
    if not skill_exists(skill):
        errors.append(f"scenario '{skill}': SKILL.md not found under {skills_dir}/{skill}/SKILL.md")
    positives = scen.get("positive")
    negatives = scen.get("negative")
    if not isinstance(positives, list) or not positives:
        errors.append(f"scenario '{skill}': 'positive' must be a non-empty list")
    else:
        for j, entry in enumerate(positives):
            if not isinstance(entry, dict):
                errors.append(f"scenario '{skill}'.positive[{j}] not a mapping")
                continue
            utt = entry.get("user_utterance")
            inv = entry.get("expected_invocation")
            if not isinstance(utt, str) or not utt.strip():
                errors.append(f"scenario '{skill}'.positive[{j}] missing user_utterance")
            if not isinstance(inv, str) or not skill_exists(inv):
                errors.append(f"scenario '{skill}'.positive[{j}].expected_invocation '{inv}' does not resolve to a real skill")
    if not isinstance(negatives, list) or not negatives:
        errors.append(f"scenario '{skill}': 'negative' must be a non-empty list")
    else:
        for j, entry in enumerate(negatives):
            if not isinstance(entry, dict):
                errors.append(f"scenario '{skill}'.negative[{j}] not a mapping")
                continue
            utt = entry.get("user_utterance")
            inv = entry.get("expected_invocation_not")
            if not isinstance(utt, str) or not utt.strip():
                errors.append(f"scenario '{skill}'.negative[{j}] missing user_utterance")
            if not isinstance(inv, str) or not skill_exists(inv):
                errors.append(f"scenario '{skill}'.negative[{j}].expected_invocation_not '{inv}' does not resolve to a real skill")

REQUIRED = {
    "hspec-new-task", "hspec-grill", "hspec-research", "hspec-ui-research",
    "hspec-create-plan", "hspec-implement-plan", "hspec-audit",
    "hspec-update-ticket", "hspec-ship", "hspec-nuke", "hspec-open-ticket",
    "hspec-pr-comments-review", "web-research",
}
missing = REQUIRED - seen_skills
if missing:
    errors.append("fixture missing required skill coverage: " + ", ".join(sorted(missing)))

if errors:
    for e in errors:
        sys.stderr.write(f"run-trigger-diff: {e}\n")
    sys.exit(1)

print(f"run-trigger-diff: static OK ({len(scenarios)} scenarios, {len(seen_skills)} skills)")
PY
