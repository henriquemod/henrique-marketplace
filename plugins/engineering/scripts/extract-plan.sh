#!/usr/bin/env python3
"""extract-plan.sh — parseia plan.md (YAML frontmatter + blocos <task>) em JSON canônico.

Schema-alvo definido em phases/01-scripts-core/plan.md (seções "Schema-alvo do plan.md"
e "Schema-alvo do JSON"). Mensagens de erro em pt-BR via stderr; exit non-zero.

Uso:
  extract-plan.sh <path-to-plan.md>           # emite JSON em stdout
  extract-plan.sh --validate-only <path>      # parse sem stdout; exit 0 se ok
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

# Permite importar hspec_common da pasta lib/ irmã.
_LIB = Path(__file__).resolve().parent / "lib"
sys.path.insert(0, str(_LIB))

try:
    from hspec_common import die  # type: ignore[import-not-found]
except ImportError:
    def die(msg: str, code: int = 1) -> None:  # type: ignore[misc]
        print(f"Erro: {msg}", file=sys.stderr)
        sys.exit(code)


# --- Frontmatter -------------------------------------------------------------

_FRONTMATTER_RE = re.compile(
    r"\A---\s*\n(.*?)\n---\s*\n(.*)\Z",
    re.DOTALL,
)


def split_frontmatter(text: str) -> tuple[str, str]:
    m = _FRONTMATTER_RE.match(text)
    if not m:
        die("frontmatter ausente ou malformado (esperado delimitadores '---' no topo do arquivo)", 2)
    return m.group(1), m.group(2)


def parse_frontmatter(raw: str) -> dict:
    try:
        import yaml  # type: ignore[import-untyped]
    except ImportError:
        die("Dependência ausente: PyYAML. Instale com 'pip install pyyaml'.", 3)
    try:
        data = yaml.safe_load(raw)  # type: ignore[union-attr]
    except Exception as exc:  # noqa: BLE001
        die(f"frontmatter contém YAML inválido: {exc}", 2)
    if not isinstance(data, dict):
        die("frontmatter deve ser um mapping YAML (chave: valor)", 2)
    return data


# --- Tasks -------------------------------------------------------------------

_TASK_BLOCK_RE = re.compile(
    r"<task\b[^>]*>.*?</task>",
    re.DOTALL,
)

_BULLET_RE = re.compile(r"^\s*-\s+(.+?)\s*$", re.MULTILINE)

_ID_RE = re.compile(r"^T-\d{2,}$")

_REQUIRED_CHILDREN = ("name", "description", "files_to_touch", "depends_on", "verification_criteria")


def extract_bullets(text: str) -> list[str]:
    if text is None:
        return []
    return [m.group(1).strip() for m in _BULLET_RE.finditer(text) if m.group(1).strip()]


def parse_task_block(block: str) -> dict:
    try:
        elem = ET.fromstring(block)
    except ET.ParseError as exc:
        die(f"bloco <task> com XML inválido: {exc}", 2)

    task_id = elem.attrib.get("id", "").strip()
    if not task_id:
        die("atributo 'id' ausente em bloco <task>", 2)
    if not _ID_RE.match(task_id):
        die(f"id '{task_id}' inválido (esperado formato T-NN)", 2)

    children = {child.tag: child for child in elem}
    for required in _REQUIRED_CHILDREN:
        if required not in children:
            die(f"campo '<{required}>' ausente na task {task_id}", 2)

    name = (children["name"].text or "").strip()
    if not name:
        die(f"campo '<name>' vazio na task {task_id}", 2)

    description = (children["description"].text or "").strip()

    files_text = children["files_to_touch"].text or ""
    files = extract_bullets(files_text)

    depends_raw = (children["depends_on"].text or "").strip()
    depends_on = [d.strip() for d in depends_raw.split(",") if d.strip()] if depends_raw else []

    verif_text = children["verification_criteria"].text or ""
    verification_criteria = extract_bullets(verif_text)

    notes_elem = children.get("notes")
    notes = (notes_elem.text or "").strip() if notes_elem is not None else ""

    return {
        "id": task_id,
        "name": name,
        "description": description,
        "files_to_touch": files,
        "depends_on": depends_on,
        "verification_criteria": verification_criteria,
        "notes": notes,
    }


def parse_tasks(body: str) -> list[dict]:
    blocks = _TASK_BLOCK_RE.findall(body)
    if not blocks:
        die("nenhum bloco <task>...</task> encontrado no corpo do plan.md", 2)
    return [parse_task_block(b) for b in blocks]


# --- CLI ---------------------------------------------------------------------

def build_output(plan_path: Path) -> dict:
    try:
        text = plan_path.read_text(encoding="utf-8")
    except OSError as exc:
        die(f"falha ao ler {plan_path}: {exc}", 2)

    fm_raw, body = split_frontmatter(text)
    plan_meta = parse_frontmatter(fm_raw)
    tasks = parse_tasks(body)
    return {"plan": plan_meta, "tasks": tasks}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="extract-plan.sh",
        description="Parseia plan.md (YAML frontmatter + <task> blocks) em JSON canônico.",
    )
    parser.add_argument("path", help="Caminho para o plan.md")
    parser.add_argument(
        "--validate-only",
        action="store_true",
        help="Apenas valida; não emite JSON em stdout.",
    )
    args = parser.parse_args(argv)

    plan_path = Path(args.path)
    if not plan_path.is_file():
        die(f"arquivo não encontrado: {plan_path}", 2)

    output = build_output(plan_path)

    if args.validate_only:
        return 0

    json.dump(output, sys.stdout, ensure_ascii=False, indent=2, default=str)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
