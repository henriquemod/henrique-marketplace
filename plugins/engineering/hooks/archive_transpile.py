#!/usr/bin/env python3
"""Hook PreToolUse que transpila tasks arquivadas para o vault Obsidian.

Lê o payload JSON do PreToolUse via stdin e, se o `tool_name` for `Bash` e o
comando for um `mv`/`git mv` simples cujo destino final caia em
``.hspec/tasks/archived/``, copia a pasta-fonte para o vault Obsidian
configurado em ``SPEC_OBSIDIAN_VAULT`` antes do `mv` original ser executado.

Limitação consciente (módulo-level): pipelines e comandos encadeados
(``&&``, ``;``, ``|``) são ignorados pelo hook — apenas comandos únicos
``mv`` / ``git mv`` são considerados. Para esses casos, o arquivamento
local prossegue normalmente sem transpilação.

CRÍTICO: este hook DEVE sempre terminar com `exit 0`. Qualquer falha
durante a transpilação degrada para warn-and-proceed; o `mv` original
nunca é bloqueado.
"""

from __future__ import annotations

import fnmatch
import json
import os
import shlex
import shutil
import sys
from typing import Iterable, List


# Globs e nomes exatos que NUNCA devem ser copiados para o vault.
_DENY_EXACT_DIRS = {".commit-bodies", ".judge-cache"}
_DENY_GLOBS = (
    "PLAN-REVIEW-iter-*.md",
    "feasibility-verdict-*.json",
    "alignment-verdict-*.json",
    "*.tmp",
    "*.bak",
    "*~",
)


def _deny_list_ignore():
    """Ignore callable para ``shutil.copytree`` aplicando a deny-list."""

    def _ignore(_dirpath: str, names: Iterable[str]) -> List[str]:
        ignored: List[str] = []
        for name in names:
            if name in _DENY_EXACT_DIRS:
                ignored.append(name)
                continue
            for pattern in _DENY_GLOBS:
                if fnmatch.fnmatch(name, pattern):
                    ignored.append(name)
                    break
        return ignored

    return _ignore


def _read_payload() -> dict:
    try:
        raw = sys.stdin.read()
    except Exception:
        return {}
    if not raw:
        return {}
    try:
        data = json.loads(raw)
    except Exception:
        return {}
    return data if isinstance(data, dict) else {}


def _extract_mv_src_dst(command: str):
    """Retorna ``(src, dst)`` se o comando for um único ``mv``/``git mv``
    cujo destino final contém ``.hspec/tasks/archived/``; caso contrário
    ``None`` (passthrough).
    """
    # Pipelines/chaining → passthrough
    for sep in ("&&", "||", ";", "|"):
        if sep in command:
            return None

    try:
        tokens = shlex.split(command)
    except ValueError:
        return None
    if not tokens:
        return None

    # Identifica `mv` ou `git mv`
    if tokens[0] == "mv":
        rest = tokens[1:]
    elif len(tokens) >= 2 and tokens[0] == "git" and tokens[1] == "mv":
        rest = tokens[2:]
    else:
        return None

    # Respeita `--` separator: tudo após `--` é posicional
    positional: List[str] = []
    seen_dashdash = False
    for tok in rest:
        if not seen_dashdash and tok == "--":
            seen_dashdash = True
            continue
        if not seen_dashdash and tok.startswith("-") and tok != "-":
            # flag → ignora
            continue
        positional.append(tok)

    if len(positional) < 2:
        return None

    dst = positional[-1]
    src = positional[-2]

    if ".hspec/tasks/archived/" not in dst:
        return None

    return src, dst


def main() -> None:
    payload = _read_payload()

    if payload.get("tool_name") != "Bash":
        sys.exit(0)

    tool_input = payload.get("tool_input") or {}
    command = tool_input.get("command")
    if not isinstance(command, str) or not command.strip():
        sys.exit(0)

    extracted = _extract_mv_src_dst(command)
    if extracted is None:
        sys.exit(0)

    src_raw, dst_raw = extracted

    cwd = payload.get("cwd") or os.getcwd()
    src = src_raw if os.path.isabs(src_raw) else os.path.join(cwd, src_raw)

    slug = os.path.basename(dst_raw.rstrip("/"))

    vault_root = os.environ.get("SPEC_OBSIDIAN_VAULT")
    if not vault_root:
        sys.stderr.write(
            "[hspec] SPEC_OBSIDIAN_VAULT não setado — "
            "transpilação para vault pulada; arquivamento local prossegue.\n"
        )
        sys.exit(0)

    if not os.path.isdir(vault_root):
        sys.stderr.write(
            f"[hspec] vault inacessível em {vault_root} — transpilação pulada.\n"
        )
        sys.exit(0)

    try:
        # Import tardio para que erros de import caiam no warn-and-proceed.
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import _vault_paths  # type: ignore

        owner, repo = _vault_paths.detect_owner_repo(cwd)
        dst = _vault_paths.vault_task_dst(vault_root, owner, repo, slug)

        os.makedirs(os.path.dirname(dst), exist_ok=True)
        if os.path.exists(dst):
            shutil.rmtree(dst)
        shutil.copytree(
            src,
            dst,
            dirs_exist_ok=False,
            ignore=_deny_list_ignore(),
        )
    except Exception as err:  # warn-and-proceed
        sys.stderr.write(
            f"[hspec] falha ao transpilar {slug} para vault: {err} — "
            "arquivamento local prossegue.\n"
        )
        sys.exit(0)

    sys.stderr.write(f"[hspec] task {slug} transpilada para {dst}\n")
    sys.exit(0)


if __name__ == "__main__":
    main()
