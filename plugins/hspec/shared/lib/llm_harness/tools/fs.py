"""Read-only filesystem tools for llm_harness.

Exposes three sandboxed tools — `read_file`, `list_dir`, `grep` — plus a
`make_tool_registry` factory that binds them to an allowlist root. All paths
are canonicalized with `os.path.realpath` and must remain inside the allowlist
root; symlink escapes are denied. Tools never open files for writing and never
spawn subprocesses.
"""

from __future__ import annotations

import os
import re
from typing import Callable


class ToolPermissionError(PermissionError):
    """Raised when a tool call targets a path outside the allowlist root."""


# ---------------------------------------------------------------------------
# Path guard
# ---------------------------------------------------------------------------

def _resolve_within(allowlist_root: str, path: str) -> str:
    """Canonicalize `path` and ensure it stays inside `allowlist_root`.

    Returns the canonical absolute path on success. Raises
    `ToolPermissionError` if the resolved target escapes the allowlist root
    (including via symlinks).
    """
    root_real = os.path.realpath(allowlist_root)
    if not os.path.isabs(path):
        candidate = os.path.join(root_real, path)
    else:
        candidate = path
    target_real = os.path.realpath(candidate)
    if target_real != root_real and not target_real.startswith(root_real + os.sep):
        raise ToolPermissionError(
            f"caminho fora do allowlist root: {path!r}"
        )
    return target_real


# ---------------------------------------------------------------------------
# Tool implementations
# ---------------------------------------------------------------------------

def _read_file(allowlist_root: str, path: str) -> dict:
    target = _resolve_within(allowlist_root, path)
    if not os.path.exists(target):
        return {"ok": False, "error": f"arquivo não encontrado: {path}"}
    if os.path.isdir(target):
        return {"ok": False, "error": f"caminho é um diretório: {path}"}
    try:
        with open(target, "r", encoding="utf-8") as fh:
            content = fh.read()
    except UnicodeDecodeError:
        return {"ok": False, "error": f"arquivo binário não suportado: {path}"}
    return {"ok": True, "path": path, "content": content}


def _list_dir(allowlist_root: str, path: str) -> dict:
    target = _resolve_within(allowlist_root, path)
    if not os.path.exists(target):
        return {"ok": False, "error": f"diretório não encontrado: {path}"}
    if not os.path.isdir(target):
        return {"ok": False, "error": f"caminho não é um diretório: {path}"}
    entries = []
    for name in sorted(os.listdir(target)):
        full = os.path.join(target, name)
        entries.append(
            {
                "name": name,
                "type": "dir" if os.path.isdir(full) else "file",
            }
        )
    return {"ok": True, "path": path, "entries": entries}


def _grep(
    allowlist_root: str,
    pattern: str,
    path: str,
    *,
    max_matches: int = 200,
) -> dict:
    target = _resolve_within(allowlist_root, path)
    if not os.path.exists(target):
        return {"ok": False, "error": f"caminho não encontrado: {path}"}
    try:
        regex = re.compile(pattern)
    except re.error as exc:
        return {"ok": False, "error": f"regex inválida: {exc}"}

    matches: list[dict] = []

    def _scan_file(file_path: str) -> bool:
        """Scan a single file. Returns False if max_matches reached."""
        rel = os.path.relpath(file_path, allowlist_root)
        try:
            with open(file_path, "r", encoding="utf-8") as fh:
                for lineno, line in enumerate(fh, start=1):
                    if regex.search(line):
                        matches.append(
                            {
                                "path": rel,
                                "line": lineno,
                                "text": line.rstrip("\n"),
                            }
                        )
                        if len(matches) >= max_matches:
                            return False
        except (UnicodeDecodeError, OSError):
            return True
        return True

    if os.path.isfile(target):
        _scan_file(target)
    else:
        stop = False
        for dirpath, dirnames, filenames in os.walk(target):
            dirnames.sort()
            for fname in sorted(filenames):
                fpath = os.path.join(dirpath, fname)
                # Guard against symlink escapes during walk.
                try:
                    _resolve_within(allowlist_root, fpath)
                except ToolPermissionError:
                    continue
                if not _scan_file(fpath):
                    stop = True
                    break
            if stop:
                break

    return {
        "ok": True,
        "pattern": pattern,
        "path": path,
        "matches": matches,
        "truncated": len(matches) >= max_matches,
    }


# ---------------------------------------------------------------------------
# Registry factory
# ---------------------------------------------------------------------------

_TOOL_BUILDERS: dict[str, Callable] = {
    "read_file": lambda root: (lambda path: _read_file(root, path)),
    "list_dir": lambda root: (lambda path: _list_dir(root, path)),
    "grep": lambda root: (
        lambda pattern, path, max_matches=200: _grep(
            root, pattern, path, max_matches=max_matches
        )
    ),
}


def make_tool_registry(
    allowlist_root: str, enabled: list[str]
) -> dict[str, Callable]:
    """Return a name->callable mapping for the requested read-only tools.

    `allowlist_root` is canonicalized once; every callable enforces that its
    target path stays inside that root. Unknown names in `enabled` raise
    `ValueError` so the caller fails fast.
    """
    root_real = os.path.realpath(allowlist_root)
    registry: dict[str, Callable] = {}
    for name in enabled:
        if name not in _TOOL_BUILDERS:
            raise ValueError(f"ferramenta desconhecida: {name!r}")
        registry[name] = _TOOL_BUILDERS[name](root_real)
    return registry


# ---------------------------------------------------------------------------
# OpenAI tool-calling JSON-Schema
# ---------------------------------------------------------------------------

TOOL_SCHEMAS: list[dict] = [
    {
        "type": "function",
        "function": {
            "name": "read_file",
            "description": (
                "Lê um arquivo de texto (UTF-8) dentro do allowlist root e "
                "retorna seu conteúdo. Read-only."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "path": {
                        "type": "string",
                        "description": (
                            "Caminho do arquivo, relativo ao allowlist root "
                            "ou absoluto dentro dele."
                        ),
                    }
                },
                "required": ["path"],
                "additionalProperties": False,
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "list_dir",
            "description": (
                "Lista entradas de um diretório dentro do allowlist root. "
                "Read-only."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "path": {
                        "type": "string",
                        "description": (
                            "Caminho do diretório, relativo ao allowlist "
                            "root ou absoluto dentro dele."
                        ),
                    }
                },
                "required": ["path"],
                "additionalProperties": False,
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "grep",
            "description": (
                "Procura ocorrências de uma regex Python em um arquivo ou "
                "diretório dentro do allowlist root. Read-only."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "pattern": {
                        "type": "string",
                        "description": "Expressão regular Python.",
                    },
                    "path": {
                        "type": "string",
                        "description": (
                            "Arquivo ou diretório para buscar, dentro do "
                            "allowlist root."
                        ),
                    },
                    "max_matches": {
                        "type": "integer",
                        "description": (
                            "Limite máximo de matches retornados (default 200)."
                        ),
                        "default": 200,
                        "minimum": 1,
                    },
                },
                "required": ["pattern", "path"],
                "additionalProperties": False,
            },
        },
    },
]


__all__ = [
    "ToolPermissionError",
    "make_tool_registry",
    "TOOL_SCHEMAS",
]
