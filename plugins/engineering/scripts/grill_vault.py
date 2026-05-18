#!/usr/bin/env python3
"""grill_vault.py — canal único de mutações granulares do Obsidian vault para o hspec.

Este script é o ponto de entrada CLI para operações granulares de leitura e escrita
sobre o vault Obsidian que espelha o conteúdo do hspec, conforme as decisões da fase
de grill:

- D5 (Layout do vault): o vault segue `<vault_root>/<owner>/<repo>/` contendo
  `CONTEXT.md` (termos de contexto), `adr/<id>.md` (Architecture Decision Records),
  e `tasks/<slug>/` (snapshots de tasks arquivadas).
- D6 (Env-aware dual-write): mutações são aplicadas tanto no repo quanto no vault
  quando o ambiente expõe `SPEC_OBSIDIAN_VAULT` (nome canônico da env consumida em
  `_resolve_vault_root`, ver linha ~118), preservando paridade entre as duas fontes;
  quando o vault não está configurado, o script degrada para operação somente-repo
  sem falhar.
- D7 (Single Python script com subcomandos): em vez de múltiplos shell scripts
  específicos por operação, toda a superfície granular vive aqui como subcomandos
  `argparse`, facilitando descoberta (`--help` global) e teste.
- D8 (Vault-first reads): leituras priorizam o vault quando disponível (mais
  recente, editável), com fallback para o repo; isso mantém o vault como source of
  truth quando o autor está editando notas localmente no Obsidian.

"""

from __future__ import annotations

import argparse
import json
import os
import glob
import re
import subprocess
import sys
from typing import Any


# ---------------------------------------------------------------------------
# Pure helpers — owner/repo detection and path layout (D5, D6)
# ---------------------------------------------------------------------------

_SSH_REMOTE_RE = re.compile(r"^git@github\.com:([^/]+)/(.+?)(?:\.git)?$")
_HTTPS_REMOTE_RE = re.compile(r"^https://github\.com/([^/]+)/(.+?)(?:\.git)?$")


def detect_owner_repo(cwd: str) -> tuple[str, str]:
    """Detect (owner, repo) from `git -C <cwd> remote get-url origin`.

    Supports SSH (`git@github.com:OWNER/REPO(.git)?`) and HTTPS
    (`https://github.com/OWNER/REPO(.git)?`) remotes. Falls back to
    `("local", basename(git_toplevel))` when origin exists but does not match,
    and to `("local", basename(cwd))` when git is unavailable.
    """
    try:
        remote = subprocess.run(
            ["git", "-C", cwd, "remote", "get-url", "origin"],
            capture_output=True,
            text=True,
            check=True,
        ).stdout.strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        remote = ""

    if remote:
        for pattern in (_SSH_REMOTE_RE, _HTTPS_REMOTE_RE):
            m = pattern.match(remote)
            if m:
                return m.group(1), m.group(2)

    try:
        toplevel = subprocess.run(
            ["git", "-C", cwd, "rev-parse", "--show-toplevel"],
            capture_output=True,
            text=True,
            check=True,
        ).stdout.strip()
        if toplevel:
            return ("local", os.path.basename(toplevel))
    except (subprocess.CalledProcessError, FileNotFoundError):
        pass

    return ("local", os.path.basename(os.path.abspath(cwd)))


def vault_context_path(vault_root: str, owner: str, repo: str) -> str:
    """Return `<vault_root>/<owner>/<repo>/CONTEXT.md`."""
    return os.path.join(vault_root, owner, repo, "CONTEXT.md")


def local_context_path(repo_root: str) -> str:
    """Return `<repo_root>/CONTEXT.md`."""
    return os.path.join(repo_root, "CONTEXT.md")


def local_adr_path(repo_root: str, adr_id: str) -> str:
    """Return `<repo_root>/docs/adr/<adr_id>.md`."""
    return os.path.join(repo_root, "docs", "adr", f"{adr_id}.md")


def repo_root() -> str:
    """Return git toplevel via `git rev-parse --show-toplevel`, fallback cwd."""
    try:
        toplevel = subprocess.run(
            ["git", "rev-parse", "--show-toplevel"],
            capture_output=True,
            text=True,
            check=True,
        ).stdout.strip()
        if toplevel:
            return toplevel
    except (subprocess.CalledProcessError, FileNotFoundError):
        pass
    return os.getcwd()


def vault_enabled() -> str | None:
    """Return resolved vault root if `SPEC_OBSIDIAN_VAULT` env is set AND points
    to an existing directory; otherwise return None.
    """
    root = os.environ.get("SPEC_OBSIDIAN_VAULT")
    if root and os.path.isdir(root):
        return root
    return None


# CONTEXT-FORMAT.md entries optionally include an `_Avoid_: alias1, alias2` line
# under the definition; the writer here does NOT synthesize that line — callers
# pass the full body verbatim (including any `_Avoid_:` line they want preserved).
_CONTEXT_HEADER_RE = re.compile(r"^\*\*[^*]+\*\*:\s*$")
_LANGUAGE_HEADER = "## Language"
_MINIMAL_CONTEXT = "# Context\n\n## Language\n\n"


def _read_body(args: argparse.Namespace) -> str:
    if args.body is not None:
        return args.body
    with open(args.body_file, "r", encoding="utf-8") as fh:
        return fh.read()


def _normalize_body(body: str) -> str:
    """Strip trailing whitespace/newlines; entry block always ends with single \n."""
    return body.rstrip("\n").rstrip() + "\n"


def _upsert_context_entry(path: str, term: str, body: str) -> None:
    """Idempotent upsert of `**term**:` entry in a CONTEXT.md-formatted file.

    Creates the file with a minimal header if it does not exist. Replaces any
    existing entry whose header is exactly `**term**:`; otherwise appends to the
    `## Language` section (creating that section if absent).
    """
    if os.path.exists(path):
        with open(path, "r", encoding="utf-8") as fh:
            content = fh.read()
    else:
        content = _MINIMAL_CONTEXT

    lines = content.split("\n")
    # Drop trailing empty string from split when content ends with \n.
    trailing_nl = content.endswith("\n")
    if trailing_nl and lines and lines[-1] == "":
        lines.pop()

    header_line = f"**{term}**:"
    body_norm = _normalize_body(body)
    entry_lines = [header_line] + body_norm.rstrip("\n").split("\n")

    # Find existing entry
    start = None
    for i, line in enumerate(lines):
        if line == header_line:
            start = i
            break

    if start is not None:
        # Find end: scan forward to next `**...**:` header or EOF; back up over
        # the blank line(s) preceding that next header so we replace exactly the
        # entry block (header + body, trailing blanks become part of separator).
        end = len(lines)
        for j in range(start + 1, len(lines)):
            if _CONTEXT_HEADER_RE.match(lines[j] + ""):
                # Strip preceding blank lines
                k = j
                while k > start + 1 and lines[k - 1] == "":
                    k -= 1
                end = k
                break
        else:
            # EOF — strip trailing blanks at end of file from replacement range
            k = len(lines)
            while k > start + 1 and lines[k - 1] == "":
                k -= 1
            end = k
        new_lines = lines[:start] + entry_lines + lines[end:]
    else:
        # Append under ## Language
        try:
            lang_idx = lines.index(_LANGUAGE_HEADER)
        except ValueError:
            # Section absent — append section + entry at EOF
            if lines and lines[-1] != "":
                lines.append("")
            lines.append(_LANGUAGE_HEADER)
            lines.append("")
            lines.extend(entry_lines)
            new_lines = lines
        else:
            # Find end of Language section: next `## ` header or EOF
            section_end = len(lines)
            for j in range(lang_idx + 1, len(lines)):
                if lines[j].startswith("## "):
                    section_end = j
                    break
            # Back up over trailing blank lines inside the section
            insert_at = section_end
            while insert_at > lang_idx + 1 and lines[insert_at - 1] == "":
                insert_at -= 1
            # Need a blank line before new entry if there is preceding content
            block: list[str] = []
            if insert_at > lang_idx + 1 and lines[insert_at - 1] != "":
                block.append("")
            elif insert_at == lang_idx + 1:
                # Right after header — ensure blank line between header and entry
                block.append("")
            block.extend(entry_lines)
            # Ensure a blank line between new entry and next section if any
            if section_end < len(lines):
                block.append("")
            new_lines = lines[:insert_at] + block + lines[insert_at:]

    out = "\n".join(new_lines) + "\n"
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(out)


def _read_context_entry(path: str, term: str) -> str | None:
    """Return body of entry for `term` from CONTEXT.md at path, or None."""
    if not os.path.exists(path):
        return None
    with open(path, "r", encoding="utf-8") as fh:
        content = fh.read()
    lines = content.split("\n")
    header_line = f"**{term}**:"
    try:
        start = lines.index(header_line)
    except ValueError:
        return None
    end = len(lines)
    for j in range(start + 1, len(lines)):
        if _CONTEXT_HEADER_RE.match(lines[j]):
            k = j
            while k > start + 1 and lines[k - 1] == "":
                k -= 1
            end = k
            break
    else:
        k = len(lines)
        while k > start + 1 and lines[k - 1] == "":
            k -= 1
        end = k
    body_lines = lines[start + 1 : end]
    return "\n".join(body_lines).rstrip("\n") + "\n" if body_lines else ""


def handle_context_set(args: argparse.Namespace) -> int:
    body = _read_body(args)
    root = repo_root()
    local_path = local_context_path(root)
    os.makedirs(os.path.dirname(local_path) or ".", exist_ok=True)
    _upsert_context_entry(local_path, args.term, body)

    vault_root = vault_enabled()
    if vault_root is not None:
        owner, repo = detect_owner_repo(root)
        dst = vault_context_path(vault_root, owner, repo)
        try:
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            _upsert_context_entry(dst, args.term, body)
        except Exception as err:  # noqa: BLE001
            sys.stderr.write(
                f"[hspec] falha ao espelhar CONTEXT.md no vault: {err} — "
                "escrita local preservada.\n"
            )
    return 0


def handle_context_get(args: argparse.Namespace) -> int:
    term = args.term
    root = repo_root()
    vault_root = vault_enabled()

    if vault_root is not None:
        owner, repo = detect_owner_repo(root)
        vpath = vault_context_path(vault_root, owner, repo)
        body = _read_context_entry(vpath, term) if os.path.exists(vpath) else None
        if body is not None:
            sys.stdout.write(body)
            return 0
        sys.stderr.write(
            f"[hspec] entrada '{term}' não encontrada no vault — "
            "caindo para CONTEXT.md local.\n"
        )
    else:
        sys.stderr.write(
            "[hspec] SPEC_OBSIDIAN_VAULT não setado — lendo CONTEXT.md local.\n"
        )

    local_body = _read_context_entry(local_context_path(root), term)
    if local_body is not None:
        sys.stdout.write(local_body)
        return 0
    sys.stderr.write(f"[hspec] entrada '{term}' não encontrada.\n")
    return 1


def _context_read_path(root: str) -> str | None:
    vault_root = vault_enabled()
    if vault_root is not None:
        owner, repo = detect_owner_repo(root)
        vpath = vault_context_path(vault_root, owner, repo)
        if os.path.exists(vpath):
            return vpath
    lpath = local_context_path(root)
    if os.path.exists(lpath):
        return lpath
    return None


def handle_context_dump(_args: argparse.Namespace) -> int:
    """Dump the whole CONTEXT.md corpus, vault-first with local fallback.

    Missing context is not an error: planning/audit callers treat context as
    optional and need an empty stream rather than a false blocker.
    """
    root = repo_root()
    path = _context_read_path(root)
    if path is None:
        return 0
    with open(path, "r", encoding="utf-8") as fh:
        sys.stdout.write(fh.read())
    return 0


_ADR_SLUG_NONALNUM_RE = re.compile(r"[^a-z0-9]+")
_ADR_SECTION_RE = re.compile(
    r"^## (Status|Context|Decision|Consequences)\s*$", re.MULTILINE
)
_ADR_FILE_RE = re.compile(r"^([0-9]+)-(.+)\.md$")


def _slugify_title(title: str) -> str:
    """Lowercase, replace runs of non-[a-z0-9]+ with `-`, strip leading/trailing `-`."""
    return _ADR_SLUG_NONALNUM_RE.sub("-", title.lower()).strip("-")


def _local_adr_dir(root: str) -> str:
    return os.path.join(root, "docs", "adr")


def _vault_adr_dir(vault_root: str, owner: str, repo: str) -> str:
    return os.path.join(vault_root, owner, repo, "adr")


def _find_adr_file(directory: str, adr_id: str) -> str | None:
    """Glob `<directory>/<adr_id>-*.md` and return the first match (sorted)."""
    matches = sorted(glob.glob(os.path.join(directory, f"{adr_id}-*.md")))
    return matches[0] if matches else None


def _adr_read_dir(root: str) -> str | None:
    vault_root = vault_enabled()
    if vault_root is not None:
        owner, repo = detect_owner_repo(root)
        vault_dir = _vault_adr_dir(vault_root, owner, repo)
        if os.path.isdir(vault_dir) and glob.glob(os.path.join(vault_dir, "*.md")):
            return vault_dir
    local_dir = _local_adr_dir(root)
    if os.path.isdir(local_dir):
        return local_dir
    return None


def _read_adr_title(path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8") as fh:
            for line in fh:
                if line.startswith("# "):
                    return line[2:].strip()
    except OSError:
        pass
    return os.path.splitext(os.path.basename(path))[0]


def _list_adr_records(directory: str | None) -> list[dict[str, str]]:
    if directory is None:
        return []
    records: list[dict[str, str]] = []
    for path in sorted(glob.glob(os.path.join(directory, "*.md"))):
        name = os.path.basename(path)
        match = _ADR_FILE_RE.match(name)
        if not match:
            continue
        records.append(
            {
                "id": match.group(1),
                "title": _read_adr_title(path),
                "path": path,
            }
        )
    return sorted(records, key=lambda r: (r["id"], r["path"]))


def _extract_section(content: str, section: str) -> str | None:
    """Return the section block (header `## <section>` exclusive of header line,
    body until next `## ` or EOF). Returns None if section is absent.
    """
    pattern = re.compile(
        rf"^## {re.escape(section)}\s*$", re.MULTILINE
    )
    m = pattern.search(content)
    if m is None:
        return None
    body_start = m.end()
    # Skip newline after header
    if body_start < len(content) and content[body_start] == "\n":
        body_start += 1
    # Find next `## ` header
    next_re = re.compile(r"^## ", re.MULTILINE)
    n = next_re.search(content, body_start)
    body_end = n.start() if n else len(content)
    return content[body_start:body_end]


def _replace_or_append_section(content: str, section: str, body: str) -> str:
    """Replace `## <section>` block with normalized content; append if absent."""
    body_norm = body.rstrip("\n")
    new_block = f"## {section}\n\n{body_norm}\n"

    pattern = re.compile(
        rf"^## {re.escape(section)}\s*$", re.MULTILINE
    )
    m = pattern.search(content)
    if m is None:
        # Append. Ensure content ends with exactly one newline before separator.
        prefix = content
        if not prefix.endswith("\n"):
            prefix += "\n"
        return prefix + "\n" + new_block

    start = m.start()
    body_end_search_start = m.end()
    next_re = re.compile(r"^## ", re.MULTILINE)
    n = next_re.search(content, body_end_search_start)
    end = n.start() if n else len(content)
    return content[:start] + new_block + content[end:]


def handle_adr_new(args: argparse.Namespace) -> int:
    title = args.title
    adr_id = args.id
    slug = _slugify_title(title)
    filename = f"{adr_id}-{slug}.md"

    body = ""
    if args.body is not None or args.body_file is not None:
        body = _read_body(args)

    root = repo_root()
    local_dir = _local_adr_dir(root)
    local_path = os.path.join(local_dir, filename)

    if os.path.exists(local_path):
        sys.stderr.write(f"[hspec] ADR já existe: {local_path}\n")
        return 1

    body_text = body.rstrip("\n")
    if body_text:
        content = f"# {title}\n\n{body_text}\n"
    else:
        content = f"# {title}\n\n\n"

    os.makedirs(local_dir, exist_ok=True)
    with open(local_path, "w", encoding="utf-8") as fh:
        fh.write(content)

    vault_root = vault_enabled()
    if vault_root is not None:
        owner, repo = detect_owner_repo(root)
        vault_dir = _vault_adr_dir(vault_root, owner, repo)
        vault_path = os.path.join(vault_dir, filename)
        try:
            os.makedirs(vault_dir, exist_ok=True)
            with open(vault_path, "w", encoding="utf-8") as fh:
                fh.write(content)
        except Exception as err:  # noqa: BLE001
            sys.stderr.write(
                f"[hspec] falha ao espelhar ADR no vault: {err} — "
                "escrita local preservada.\n"
            )
    return 0


def handle_adr_get(args: argparse.Namespace) -> int:
    adr_id = args.id
    section = args.section
    root = repo_root()
    vault_root = vault_enabled()

    found_path: str | None = None
    if vault_root is not None:
        owner, repo = detect_owner_repo(root)
        vault_dir = _vault_adr_dir(vault_root, owner, repo)
        found_path = _find_adr_file(vault_dir, adr_id)
        if found_path is None:
            sys.stderr.write(
                f"[hspec] ADR '{adr_id}' não encontrado no vault — "
                "caindo para docs/adr local.\n"
            )
    else:
        sys.stderr.write(
            "[hspec] SPEC_OBSIDIAN_VAULT não setado — lendo docs/adr local.\n"
        )

    if found_path is None:
        found_path = _find_adr_file(_local_adr_dir(root), adr_id)

    if found_path is None:
        sys.stderr.write(f"[hspec] ADR '{adr_id}' não encontrado.\n")
        return 1

    with open(found_path, "r", encoding="utf-8") as fh:
        content = fh.read()

    if section is None:
        sys.stdout.write(content)
        return 0

    body = _extract_section(content, section)
    if body is None:
        sys.stderr.write(
            f"[hspec] seção '{section}' não encontrada em {found_path}.\n"
        )
        return 1
    sys.stdout.write(body)
    return 0


def handle_adr_set_section(args: argparse.Namespace) -> int:
    section = args.section
    if section not in ADR_SECTIONS:
        sys.stderr.write(
            f"[hspec] seção inválida: '{section}'. "
            f"Use uma de: {', '.join(ADR_SECTIONS)}.\n"
        )
        return 2

    adr_id = args.id
    root = repo_root()
    local_dir = _local_adr_dir(root)
    local_path = _find_adr_file(local_dir, adr_id)
    if local_path is None:
        sys.stderr.write(
            f"[hspec] ADR '{adr_id}' não existe localmente — use `adr new`.\n"
        )
        return 1

    body = _read_body(args)

    with open(local_path, "r", encoding="utf-8") as fh:
        content = fh.read()

    new_content = _replace_or_append_section(content, section, body)

    if new_content != content:
        with open(local_path, "w", encoding="utf-8") as fh:
            fh.write(new_content)

    vault_root = vault_enabled()
    if vault_root is not None:
        owner, repo = detect_owner_repo(root)
        vault_dir = _vault_adr_dir(vault_root, owner, repo)
        vault_path = os.path.join(vault_dir, os.path.basename(local_path))
        try:
            os.makedirs(vault_dir, exist_ok=True)
            with open(vault_path, "w", encoding="utf-8") as fh:
                fh.write(new_content)
        except Exception as err:  # noqa: BLE001
            sys.stderr.write(
                f"[hspec] falha ao espelhar ADR no vault: {err} — "
                "escrita local preservada.\n"
            )
    return 0


def handle_adr_list(args: argparse.Namespace) -> int:
    records = _list_adr_records(_adr_read_dir(repo_root()))
    if args.format == "json":
        json.dump(records, sys.stdout, ensure_ascii=False, indent=2)
        sys.stdout.write("\n")
    else:
        for record in records:
            sys.stdout.write(f"{record['id']}\t{record['title']}\t{record['path']}\n")
    return 0


def handle_adr_dump_all(_args: argparse.Namespace) -> int:
    records = _list_adr_records(_adr_read_dir(repo_root()))
    first = True
    for record in records:
        if not first:
            sys.stdout.write("\n---\n\n")
        first = False
        sys.stdout.write(
            f"<!-- ADR {record['id']}: {record['title']} ({record['path']}) -->\n\n"
        )
        with open(record["path"], "r", encoding="utf-8") as fh:
            content = fh.read()
        sys.stdout.write(content)
        if content and not content.endswith("\n"):
            sys.stdout.write("\n")
    return 0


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
        metavar="{get,set,dump}",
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

    ctx_dump = context_sub.add_parser(
        "dump",
        help="Dump the entire CONTEXT.md corpus (vault-first, local fallback).",
        description="Print full CONTEXT.md content; missing context exits 0 with empty stdout.",
    )
    ctx_dump.set_defaults(func=handle_context_dump)

    # adr ---------------------------------------------------------------------
    adr_parser = subparsers.add_parser(
        "adr",
        help="Create or edit Architecture Decision Records (adr/<id>.md).",
        description="Operations on ADR files under adr/<id>.md in the vault and repo.",
    )
    adr_sub = adr_parser.add_subparsers(
        dest="action",
        metavar="{new,get,set-section,list,dump-all}",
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

    adr_list = adr_sub.add_parser(
        "list",
        help="List ADR files (vault-first, local fallback).",
        description="List ADR ids, titles, and source paths sorted by id.",
    )
    adr_list.add_argument(
        "--format",
        choices=("text", "json"),
        default="text",
        help="Output format (default: text).",
    )
    adr_list.set_defaults(func=handle_adr_list)

    adr_dump_all = adr_sub.add_parser(
        "dump-all",
        help="Dump all ADR files sorted by id (vault-first, local fallback).",
        description="Concatenate all ADR files for planning/audit context loading.",
    )
    adr_dump_all.set_defaults(func=handle_adr_dump_all)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
