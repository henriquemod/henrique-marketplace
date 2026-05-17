"""Helpers puros de paths do vault para o hook PreToolUse de archive.

Expõe duas funções determinísticas:

- ``detect_owner_repo(cwd)``: infere ``(owner, repo)`` a partir do
  ``origin`` git no diretório informado, com fallback estável
  ``("local", basename(toplevel|cwd))``.
- ``vault_task_dst(vault_root, owner, repo, slug)``: monta o destino
  canônico ``<vault_root>/<owner>/<repo>/tasks/<slug>``.

Side-effects: apenas ``subprocess.run`` para invocar ``git``. Sem
dependências externas (somente stdlib).
"""

from __future__ import annotations

import os
import re
import subprocess
from typing import Tuple


_SSH_RE = re.compile(r"^git@github\.com:([^/]+)/(.+?)(?:\.git)?/?$")
_HTTPS_RE = re.compile(r"^https?://github\.com/([^/]+)/(.+?)(?:\.git)?/?$")


def _run_git(cwd: str, *args: str) -> str:
    """Executa git capturando stdout; lança em erro/ausência de git."""
    result = subprocess.run(
        ("git", "-C", cwd, *args),
        capture_output=True,
        text=True,
        check=True,
    )
    return result.stdout.strip()


def _git_toplevel(cwd: str) -> str:
    """Retorna o toplevel do repo em ``cwd`` ou string vazia em falha."""
    try:
        return _run_git(cwd, "rev-parse", "--show-toplevel")
    except (subprocess.CalledProcessError, FileNotFoundError, OSError):
        return ""


def detect_owner_repo(cwd: str) -> Tuple[str, str]:
    """Detecta ``(owner, repo)`` do remoto ``origin`` em ``cwd``.

    Suporta SSH (``git@github.com:OWNER/REPO(.git)?``) e HTTPS
    (``https://github.com/OWNER/REPO(.git)?``). Em qualquer falha
    (sem git, sem remoto, parse fail) cai no fallback
    ``("local", basename(toplevel))``; se nem o toplevel existir,
    usa ``basename(cwd)``.
    """
    try:
        url = _run_git(cwd, "remote", "get-url", "origin")
    except (subprocess.CalledProcessError, FileNotFoundError, OSError):
        url = ""

    if url:
        for pattern in (_SSH_RE, _HTTPS_RE):
            match = pattern.match(url)
            if match:
                owner, repo = match.group(1), match.group(2)
                # remove trailing slashes/.git remanescentes por segurança
                repo = repo.rstrip("/")
                if repo.endswith(".git"):
                    repo = repo[: -len(".git")]
                return owner, repo

    toplevel = _git_toplevel(cwd)
    if toplevel:
        return "local", os.path.basename(toplevel.rstrip("/"))
    return "local", os.path.basename(cwd.rstrip("/"))


def vault_task_dst(vault_root: str, owner: str, repo: str, slug: str) -> str:
    """Monta o caminho canônico da task dentro do vault."""
    return os.path.join(vault_root, owner, repo, "tasks", slug)
