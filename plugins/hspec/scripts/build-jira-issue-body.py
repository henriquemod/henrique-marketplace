#!/usr/bin/env python3
"""Deriva corpo Jira (pt-BR, 4 seções) a partir de TASK.md de uma task hspec.

Uso:
    build-jira-issue-body.py --slug <SLUG>

Saída em stdout: markdown pt-BR com as seções
    ## Contexto
    ## Objetivo
    ## Escopo de investigação
    ## Critérios de aceite

Filtros: remove qualquer linha que mencione artefatos internos do hspec
(plan.md, FINDINGS.md, IMPLEMENTATION.md, etc.) — uma task Jira é
narrativa de investigação/intenção, não de implementação.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

# Insere o diretório lib/ no sys.path para importar hspec_common.
_LIB_DIR = Path(__file__).resolve().parent / "lib"
sys.path.insert(0, str(_LIB_DIR))

from hspec_common import find_hspec_root  # noqa: E402

FORBIDDEN = [
    "findings.md",
    "decisions.json",
    "grill",
    "plan.md",
    "implementation.md",
    "audit.md",
    "debriefing.md",
    ".hspec/",
    "plugins/",
]


def _stderr_json_die(code: str, msg: str) -> None:
    sys.stderr.write(json.dumps({"ok": False, "code": code, "msg": msg}) + "\n")
    sys.exit(1)


def _line_has_forbidden(line: str) -> bool:
    low = line.lower()
    return any(tok in low for tok in FORBIDDEN)


def _filter_lines(text: str) -> str:
    return "\n".join(ln for ln in text.splitlines() if not _line_has_forbidden(ln))


def _parse_sections(md: str) -> dict[str, str]:
    """Split markdown by top-level `## ` headings. Returns {heading: body}."""
    # Normalize line endings.
    md = md.replace("\r\n", "\n")
    # Find all `## ` headings at line start.
    parts = re.split(r"(?m)^##\s+(.+)$", md)
    # parts[0] is preamble; then alternating (heading, body).
    sections: dict[str, str] = {}
    for i in range(1, len(parts), 2):
        heading = parts[i].strip()
        body = parts[i + 1] if i + 1 < len(parts) else ""
        sections[heading] = body.strip("\n")
    return sections


def _extract_scope_criteria(scope_body: str) -> str:
    """From the `## Scope` body, prefer the `### In` sub-section bullets.

    Falls back to the whole body if no `### In` is found. Lines containing
    forbidden tokens are stripped at the end by the global filter — here we
    just try to surface the most useful slice.
    """
    # Try to find `### In` sub-section.
    m = re.search(r"(?ms)^###\s+In\s*\n(.*?)(?:^###\s+|\Z)", scope_body)
    if m:
        in_body = m.group(1).strip("\n")
        # Also pull a DoD sub-section if present (### DoD / ### Definition of Done).
        dod = re.search(
            r"(?ms)^###\s+(?:DoD|Definition of Done)\s*\n(.*?)(?:^###\s+|\Z)",
            scope_body,
        )
        if dod:
            return in_body.rstrip() + "\n\n" + dod.group(1).strip("\n")
        return in_body
    return scope_body


def main() -> int:
    ap = argparse.ArgumentParser(description="Build Jira issue body from hspec TASK.md")
    ap.add_argument("--slug", required=True, help="slug da task hspec")
    args = ap.parse_args()
    slug = args.slug

    try:
        root = find_hspec_root()
    except SystemExit:
        _stderr_json_die("NOT_FOUND", f"TASK.md não encontrado para slug {slug}")
        return 1

    task_md = root / ".hspec" / "tasks" / slug / "TASK.md"
    if not task_md.is_file():
        _stderr_json_die("NOT_FOUND", f"TASK.md não encontrado para slug {slug}")
        return 1

    try:
        raw = task_md.read_text(encoding="utf-8")
    except OSError:
        _stderr_json_die("NOT_FOUND", f"TASK.md não encontrado para slug {slug}")
        return 1

    sections = _parse_sections(raw)

    raw_intent = sections.get("Raw Intent", "").strip()
    goal = sections.get("Goal (agent interpretation)", "").strip()
    open_qs = sections.get("Open Questions (for grill)", "").strip()
    scope = sections.get("Scope", "").strip()
    criteria = _extract_scope_criteria(scope).strip()

    # Line-level filter: drop lines with forbidden substrings.
    raw_intent = _filter_lines(raw_intent).strip()
    goal = _filter_lines(goal).strip()
    open_qs = _filter_lines(open_qs).strip()
    criteria = _filter_lines(criteria).strip()

    out_parts = [
        "## Contexto",
        "",
        raw_intent,
        "",
        "## Objetivo",
        "",
        goal,
        "",
        "## Escopo de investigação",
        "",
        open_qs,
        "",
        "## Critérios de aceite",
        "",
        criteria,
        "",
    ]
    out = "\n".join(out_parts)

    # Post-filter safety check.
    low = out.lower()
    for tok in FORBIDDEN:
        if tok in low:
            _stderr_json_die("UNKNOWN", "filter falhou")
            return 1

    sys.stdout.write(out)
    if not out.endswith("\n"):
        sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
