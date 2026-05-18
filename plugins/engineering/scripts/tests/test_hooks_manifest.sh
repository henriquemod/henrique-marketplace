#!/usr/bin/env bash
# Validate engineering plugin hook manifests do not point at missing commands.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
PLUGIN_ROOT="$REPO_ROOT/plugins/engineering"
HOOKS_JSON="$PLUGIN_ROOT/hooks/hooks.json"
PLUGIN_JSON="$PLUGIN_ROOT/.claude-plugin/plugin.json"

fail() { echo "FAIL: $1" >&2; exit 1; }

[[ -f "$HOOKS_JSON" ]] || fail "hooks manifest missing: $HOOKS_JSON"
[[ -f "$PLUGIN_JSON" ]] || fail "plugin manifest missing: $PLUGIN_JSON"

python3 - "$PLUGIN_ROOT" "$HOOKS_JSON" "$PLUGIN_JSON" <<'PY'
import json
import os
import sys

plugin_root, hooks_json, plugin_json = sys.argv[1:4]

with open(hooks_json, encoding="utf-8") as fh:
    hooks_doc = json.load(fh)
with open(plugin_json, encoding="utf-8") as fh:
    plugin_doc = json.load(fh)

manifest_ref = plugin_doc.get("hooks")
if manifest_ref:
    expected = os.path.abspath(os.path.join(plugin_root, manifest_ref))
    if expected != os.path.abspath(hooks_json):
        raise SystemExit(f"plugin.json hooks points at {manifest_ref}, expected hooks/hooks.json")

commands: list[str] = []

def visit(node):
    if isinstance(node, dict):
        if node.get("type") == "command" and isinstance(node.get("command"), str):
            commands.append(node["command"])
        for value in node.values():
            visit(value)
    elif isinstance(node, list):
        for item in node:
            visit(item)

visit(hooks_doc)

for command in commands:
    expanded = command.replace("${CLAUDE_PLUGIN_ROOT}", plugin_root)
    first = expanded.strip().split()[0].strip('"\'')
    if first.startswith("$"):
        continue
    if first.startswith("./"):
        first = os.path.join(plugin_root, first)
    if first.startswith("/") and not os.path.exists(first):
        raise SystemExit(f"hook command points at missing executable: {command}")

print("PASS")
PY

if grep -R "archive_transpile.py" "$PLUGIN_ROOT/hooks" >/dev/null 2>&1; then
  fail "removed archive_transpile.py hook is still referenced under plugins/engineering/hooks"
fi

echo "PASS"
