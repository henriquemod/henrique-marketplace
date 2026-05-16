"""Helpers compartilhados para scripts hspec (Python).

Mantém a superfície mínima: localizar `.hspec/`, ler o estado da task ativa,
e morrer com mensagem em pt-BR. Vai crescer em tasks futuras.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any


def die(msg: str, code: int = 1) -> None:
    """Imprime `msg` no stderr (em pt-BR) e encerra com `code`."""
    print(f"Erro: {msg}", file=sys.stderr)
    sys.exit(code)


def find_hspec_root() -> Path:
    """Sobe a árvore a partir de `Path.cwd()` procurando um diretório `.hspec/`.

    Retorna o diretório pai que contém `.hspec/`. Se não encontrar até a raiz,
    chama `die()` com mensagem em pt-BR.
    """
    cur = Path.cwd().resolve()
    for candidate in [cur, *cur.parents]:
        if (candidate / ".hspec").is_dir():
            return candidate
    die(f"nenhum diretório .hspec/ encontrado a partir de {cur} subindo até a raiz", 4)
    # die() chama sys.exit; o return abaixo é só para satisfazer type-checkers.
    raise SystemExit(4)


def load_active_task_state() -> dict[str, Any]:
    """Lê `.hspec/state.json`, segue `active_task`, retorna `{slug, task_state}`.

    `task_state` é o dict cru de `.hspec/tasks/<slug>/state.json`. Erros em
    pt-BR via `die()` para active_task ausente ou arquivos faltando.
    """
    root = find_hspec_root()
    global_state_file = root / ".hspec" / "state.json"
    if not global_state_file.is_file():
        die(f"arquivo de estado global não encontrado: {global_state_file}", 5)

    try:
        global_state = json.loads(global_state_file.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        die(f"falha ao parsear {global_state_file}: {exc}", 5)

    slug = global_state.get("active_task")
    if not slug:
        die("nenhuma task ativa em .hspec/state.json (campo 'active_task' vazio)", 6)

    task_state_file = root / ".hspec" / "tasks" / slug / "state.json"
    if not task_state_file.is_file():
        die(f"state.json da task ativa não encontrado: {task_state_file}", 7)

    try:
        task_state = json.loads(task_state_file.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        die(f"falha ao parsear {task_state_file}: {exc}", 7)

    return {"slug": slug, "task_state": task_state}
