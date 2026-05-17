#!/usr/bin/env python3
"""grill_vault.py — canal único de mutações granulares do Obsidian vault para o hspec.

Este script é o ponto de entrada CLI para operações granulares de leitura e escrita
sobre o vault Obsidian que espelha o conteúdo do hspec, conforme as decisões da fase
de grill:

- D5 (Layout do vault): o vault segue `<vault_root>/<owner>/<repo>/` contendo
  `CONTEXT.md` (termos de contexto), `adr/<id>.md` (Architecture Decision Records),
  e `tasks/<slug>/` (snapshots de tasks arquivadas).
- D6 (Env-aware dual-write): mutações são aplicadas tanto no repo quanto no vault
  quando o ambiente expõe `HSPEC_VAULT_ROOT` (ou equivalente), preservando paridade
  entre as duas fontes; quando o vault não está configurado, o script degrada para
  operação somente-repo sem falhar.
- D7 (Single Python script com subcomandos): em vez de múltiplos shell scripts
  específicos por operação, toda a superfície granular vive aqui como subcomandos
  `argparse`, facilitando descoberta (`--help` global) e teste.
- D8 (Vault-first reads): leituras priorizam o vault quando disponível (mais
  recente, editável), com fallback para o repo; isso mantém o vault como source of
  truth quando o autor está editando notas localmente no Obsidian.

Este arquivo entrega apenas o esqueleto argparse (P2-T-01). Os handlers são stubs
que ecoam o subcomando e os argumentos parseados; a implementação real dos
comportamentos D6/D8 é entregue em P2-T-02 (context), P2-T-03 (adr new/get) e
P2-T-04 (adr set-section).
"""

from __future__ import annotations

import argparse
import json
import sys
from typing import Any


# ---------------------------------------------------------------------------
# Stub handlers
# ---------------------------------------------------------------------------

def _emit_stub(subcommand: str, args: argparse.Namespace) -> int:
    """Print the subcommand label and parsed args dict; return exit code 0.

    Real behavior (D6 dual-write, D8 vault-first reads) lands in P2-T-02/03/04.
    """
    payload: dict[str, Any] = {
        "subcommand": subcommand,
        "args": {k: v for k, v in vars(args).items() if k != "func"},
    }
    print(json.dumps(payload, ensure_ascii=False, sort_keys=True))
    return 0


def handle_context_get(args: argparse.Namespace) -> int:
    return _emit_stub("context get", args)


def handle_context_set(args: argparse.Namespace) -> int:
    return _emit_stub("context set", args)


def handle_adr_new(args: argparse.Namespace) -> int:
    return _emit_stub("adr new", args)


def handle_adr_get(args: argparse.Namespace) -> int:
    return _emit_stub("adr get", args)


def handle_adr_set_section(args: argparse.Namespace) -> int:
    return _emit_stub("adr set-section", args)


# ---------------------------------------------------------------------------
# Argument parser construction
# ---------------------------------------------------------------------------

ADR_SECTIONS = ("Status", "Context", "Decision", "Consequences")


def _add_body_group(parser: argparse.ArgumentParser, *, required: bool) -> None:
    """Add a mutually-exclusive --body / --body-file group."""
    group = parser.add_mutually_exclusive_group(required=required)
    group.add_argument("--body", help="Body content provided inline as text.")
    group.add_argument(
        "--body-file",
        help="Path to a file whose contents are used as the body.",
    )


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="grill_vault.py",
        description=(
            "Canal único de mutações granulares do Obsidian vault hspec "
            "(D5 layout, D6 dual-write, D7 single-script subcommands, "
            "D8 vault-first reads)."
        ),
    )
    subparsers = parser.add_subparsers(
        dest="command",
        metavar="{context,adr}",
        title="subcommands",
        required=True,
    )

    # context -----------------------------------------------------------------
    context_parser = subparsers.add_parser(
        "context",
        help="Read or write CONTEXT.md term entries.",
        description="Operations on CONTEXT.md term entries in the vault and repo.",
    )
    context_sub = context_parser.add_subparsers(
        dest="action",
        metavar="{get,set}",
        title="context actions",
        required=True,
    )

    ctx_get = context_sub.add_parser(
        "get",
        help="Read a context term entry (vault-first, D8).",
        description="Read the body of a CONTEXT.md term entry.",
    )
    ctx_get.add_argument("--term", required=True, help="Term name to fetch.")
    ctx_get.set_defaults(func=handle_context_get)

    ctx_set = context_sub.add_parser(
        "set",
        help="Upsert a context term entry (dual-write, D6).",
        description="Create or update a CONTEXT.md term entry.",
    )
    ctx_set.add_argument("--term", required=True, help="Term name to upsert.")
    _add_body_group(ctx_set, required=True)
    ctx_set.set_defaults(func=handle_context_set)

    # adr ---------------------------------------------------------------------
    adr_parser = subparsers.add_parser(
        "adr",
        help="Create or edit Architecture Decision Records (adr/<id>.md).",
        description="Operations on ADR files under adr/<id>.md in the vault and repo.",
    )
    adr_sub = adr_parser.add_subparsers(
        dest="action",
        metavar="{new,get,set-section}",
        title="adr actions",
        required=True,
    )

    adr_new = adr_sub.add_parser(
        "new",
        help="Create a new ADR file (dual-write, D6).",
        description="Create a new ADR with the canonical four-section scaffold.",
    )
    adr_new.add_argument("--id", required=True, help="ADR identifier (e.g. 0007).")
    adr_new.add_argument("--title", required=True, help="ADR title.")
    _add_body_group(adr_new, required=False)
    adr_new.set_defaults(func=handle_adr_new)

    adr_get = adr_sub.add_parser(
        "get",
        help="Read an ADR or one of its sections (vault-first, D8).",
        description="Read an ADR file, optionally restricted to a single section.",
    )
    adr_get.add_argument("--id", required=True, help="ADR identifier to fetch.")
    adr_get.add_argument(
        "--section",
        choices=ADR_SECTIONS,
        help="Restrict output to a single canonical section.",
    )
    adr_get.set_defaults(func=handle_adr_get)

    adr_set_section = adr_sub.add_parser(
        "set-section",
        help="Replace the body of a single ADR section (dual-write, D6).",
        description="Replace the body of one canonical ADR section.",
    )
    adr_set_section.add_argument("--id", required=True, help="ADR identifier.")
    adr_set_section.add_argument(
        "--section",
        required=True,
        choices=ADR_SECTIONS,
        help="Canonical section name to overwrite.",
    )
    _add_body_group(adr_set_section, required=True)
    adr_set_section.set_defaults(func=handle_adr_set_section)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
