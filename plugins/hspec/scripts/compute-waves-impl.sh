#!/usr/bin/env python3
"""hspec plan waves — calcula ondas (waves) de execução paralela via Kahn.

Lê o JSON canônico emitido por `hspec plan extract` (stdin por padrão) e produz
o agrupamento de tasks em ondas respeitando `depends_on`. Determinístico:
dentro de cada onda, ids ficam ordenados alfabeticamente.

Uso:
  hspec plan waves < canonical.json
  hspec plan waves --from-plan path/to/PLAN.md
  hspec plan waves --format text < canonical.json
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

_LIB = Path(__file__).resolve().parent / "lib"
sys.path.insert(0, str(_LIB))

try:
    from hspec_common import die  # type: ignore[import-not-found]
except ImportError:
    def die(msg: str, code: int = 1) -> None:  # type: ignore[misc]
        print(f"Erro: {msg}", file=sys.stderr)
        sys.exit(code)


def load_input(from_plan: str | None) -> dict:
    if from_plan:
        extract = Path(__file__).resolve().parent / "extract-plan-impl.sh"
        if not extract.is_file():
            die(f"backend de extração do plano não encontrado em {extract}", 2)
        try:
            proc = subprocess.run(
                [str(extract), from_plan],
                capture_output=True,
                text=True,
                check=False,
            )
        except OSError as exc:
            die(f"falha ao invocar hspec plan extract: {exc}", 2)
        if proc.returncode != 0:
            if proc.stderr:
                sys.stderr.write(proc.stderr)
            sys.exit(proc.returncode or 2)
        raw = proc.stdout
    else:
        raw = sys.stdin.read()
    if not raw.strip():
        die("entrada vazia: esperado JSON canônico em stdin (ou use --from-plan)", 2)
    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        die(f"JSON inválido na entrada: {exc}", 2)
    if not isinstance(data, dict) or "tasks" not in data or not isinstance(data["tasks"], list):
        die("entrada não tem a forma canônica esperada: {'plan': {...}, 'tasks': [...]}", 2)
    return data


def compute_waves(tasks: list[dict]) -> list[list[str]]:
    task_by_id: dict[str, dict] = {}
    for t in tasks:
        tid = t.get("id")
        if not tid:
            die("task sem campo 'id' na entrada", 2)
        if tid in task_by_id:
            die(f"id duplicado na entrada: {tid}", 2)
        task_by_id[tid] = t

    in_degree: dict[str, int] = {tid: 0 for tid in task_by_id}
    dependents: dict[str, list[str]] = {tid: [] for tid in task_by_id}

    for tid, t in task_by_id.items():
        deps = t.get("depends_on") or []
        for dep in deps:
            if dep not in task_by_id:
                die(
                    f"referência inválida em depends_on da task {tid}: id '{dep}' não existe",
                    16,
                )
            in_degree[tid] += 1
            dependents[dep].append(tid)

    waves: list[list[str]] = []
    remaining = dict(in_degree)
    while remaining:
        ready = sorted([tid for tid, deg in remaining.items() if deg == 0])
        if not ready:
            cycle_ids = sorted(remaining.keys())
            die(
                f"ciclo detectado em depends_on; tasks envolvidas: {', '.join(cycle_ids)}",
                17,
            )
        waves.append(ready)
        for tid in ready:
            for child in dependents[tid]:
                if child in remaining:
                    remaining[child] -= 1
            del remaining[tid]
    return waves


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="hspec plan waves",
        description="Calcula ondas (Kahn) a partir do JSON canônico de hspec plan extract.",
    )
    parser.add_argument("--from-plan", dest="from_plan", default=None,
                        help="Invoca hspec plan extract sobre o path indicado e usa seu stdout.")
    parser.add_argument("--format", dest="fmt", choices=("json", "text"), default="json",
                        help="Formato de saída (default: json).")
    args = parser.parse_args(argv)

    data = load_input(args.from_plan)
    waves = compute_waves(data["tasks"])

    if args.fmt == "text":
        for i, wave in enumerate(waves, start=1):
            print(f"Wave {i}: {', '.join(wave)}")
        return 0

    total_tasks = sum(len(w) for w in waves)
    out = {"waves": waves, "total_tasks": total_tasks, "total_waves": len(waves)}
    json.dump(out, sys.stdout, ensure_ascii=False, indent=2)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
