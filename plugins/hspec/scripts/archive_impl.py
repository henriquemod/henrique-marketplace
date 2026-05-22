#!/usr/bin/env python3
"""archive_impl.py — `hspec archive task` subcommand.

Vault-first archive of an hspec task. Pipeline (default):

    1. Validate SRC = .hspec/tasks/<slug>.
    2. Resolve SPEC_OBSIDIAN_VAULT (hard error unless --local).
    3. Pre-check collisions on BOTH sides (vault + local archived/);
       resolve per --force / --suffix=ts. Without either, exit non-zero.
    4. Filtered copytree SRC -> vault destination (deny-list).
    5. Filtered copytree SRC -> .hspec/tasks/archived/<slug>/ (deny-list).
    6. rm -rf SRC.
    7. Clear active_task in .hspec/state.json (only if slug matches).
    8. Unless --no-commit, exec `hspec commit run --stage archive`.

--local skips vault validation/copy/rollback entirely.

Rollback: any populated destination created in steps 4-5 is rmtree'd if a
later step fails BEFORE step 6 (the SRC removal). After SRC is gone, no
rollback is attempted; failures surface with explicit guidance.

All script-emitted messages are en-US (decision #15). Skill boundaries
translate to pt-BR when surfacing to users.
"""

from __future__ import annotations

import argparse
import datetime as _dt
import fnmatch
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Iterable, List, Optional, Tuple

_SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(_SCRIPT_DIR))

from lib import vault_paths  # type: ignore  # noqa: E402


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


def _err(msg: str, code: int = 1):
    sys.stderr.write(f"Error: {msg}\n")
    sys.exit(code)


def _find_hspec_root(start: Path) -> Optional[Path]:
    cur = start.resolve()
    while True:
        if (cur / ".hspec").is_dir():
            return cur
        if cur.parent == cur:
            return None
        cur = cur.parent


def _read_active_task(state_file: Path) -> str:
    try:
        with state_file.open("r", encoding="utf-8") as fh:
            data = json.load(fh)
    except (OSError, json.JSONDecodeError):
        return ""
    active = data.get("active_task") if isinstance(data, dict) else None
    return active if isinstance(active, str) else ""


def _clear_active_task(state_file: Path) -> None:
    with state_file.open("r", encoding="utf-8") as fh:
        data = json.load(fh)
    data["active_task"] = None
    tmp = state_file.with_suffix(state_file.suffix + ".tmp")
    with tmp.open("w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2)
        fh.write("\n")
    os.replace(tmp, state_file)


def _suffix_candidate(base_dir: Path, slug: str) -> Path:
    ts = _dt.datetime.utcnow().strftime("%Y%m%dT%H%M%SZ")
    cand = base_dir / f"{slug}-{ts}"
    if not cand.exists():
        return cand
    i = 2
    while True:
        attempt = base_dir / f"{slug}-{ts}-{i}"
        if not attempt.exists():
            return attempt
        i += 1


def _resolve_collision(
    dst: Path,
    slug: str,
    side: str,
    mode: str,
) -> Tuple[Path, bool]:
    """Return (final_dst, requires_force_delete).

    mode: 'abort' | 'force' | 'suffix'
    """
    if not dst.exists():
        return dst, False
    if mode == "abort":
        _err(
            f"destination collision on {side}: {dst} already exists. "
            "Re-run with --force to overwrite or --suffix=ts to append a "
            "UTC timestamp.",
            12,
        )
    if mode == "suffix":
        return _suffix_candidate(dst.parent, slug), False
    if mode == "force":
        return dst, True
    _err(f"internal: unknown collision mode {mode!r}", 2)
    return dst, False  # unreachable


def _copytree_filtered(src: Path, dst: Path) -> None:
    shutil.copytree(
        src,
        dst,
        dirs_exist_ok=False,
        ignore=_deny_list_ignore(),
    )


def _rmtree_safe(path: Path) -> None:
    if path.exists():
        shutil.rmtree(path, ignore_errors=True)


def _rel(root: Path, path: Path) -> str:
    return os.path.relpath(path, root)


def _has_tracked_paths(root: Path, rel_path: str) -> bool:
    try:
        proc = subprocess.run(
            ["git", "ls-files", "--", rel_path],
            cwd=str(root),
            check=False,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        )
    except FileNotFoundError:
        _err("git binary not found; cannot stage archive commit.", 30)
        return False
    return proc.returncode == 0 and bool(proc.stdout.strip())


def _exec_hspec_commit_archive(root: Path, slug: str, src: Path, local_dst: Path) -> int:
    """exec `hspec commit run --stage archive --slug <slug>`.

    The archive SDK owns the standalone terminal commit. It stages only the
    scoped archive paths it just touched, then delegates validation/message
    formatting to `hspec commit run`. Callers needing custom staging/body can
    pass --no-commit and invoke hspec commit run themselves.
    """
    src_rel = _rel(root, src)
    stage_paths = [
        ".hspec/state.json",
        _rel(root, local_dst),
    ]
    if _has_tracked_paths(root, src_rel):
        stage_paths.append(src_rel)
    try:
        subprocess.check_call(["git", "add", "-A", "--", *stage_paths], cwd=str(root))
    except (subprocess.CalledProcessError, FileNotFoundError) as exc:
        _err(f"failed to stage archive paths before commit: {exc}", 30)

    cmd = [
        "hspec",
        "commit",
        "run",
        "--stage",
        "archive",
        "--subject",
        "chore(archive): archive completed task",
        "--body",
        "- Preserves the completed task history and frees the active hspec slot.",
        "--slug",
        slug,
    ]
    try:
        return subprocess.call(cmd, cwd=str(root))
    except FileNotFoundError:
        _err("hspec binary not found on PATH; cannot run terminal commit.", 30)
        return 30


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="hspec archive task",
        description="Archive an hspec task (vault-first) into the Obsidian "
        "vault and into .hspec/tasks/archived/<slug>/.",
    )
    p.add_argument(
        "slug",
        nargs="?",
        default=None,
        help="task slug to archive (defaults to active_task in state.json).",
    )
    p.add_argument(
        "--local",
        action="store_true",
        help="skip the vault step entirely; archive only into "
        ".hspec/tasks/archived/<slug>/.",
    )
    group = p.add_mutually_exclusive_group()
    group.add_argument(
        "--force",
        action="store_true",
        help="overwrite colliding destination(s).",
    )
    group.add_argument(
        "--suffix",
        choices=["ts"],
        help="append a UTC timestamp to colliding destination(s).",
    )
    p.add_argument(
        "--no-commit",
        action="store_true",
        help="skip the terminal `hspec commit run --stage archive` call; "
        "leave the working tree dirty for the caller to commit.",
    )
    return p


def main(argv: Optional[List[str]] = None) -> int:
    args = build_parser().parse_args(argv)

    cwd = Path.cwd()
    root = _find_hspec_root(cwd)
    if root is None:
        _err(
            "no .hspec/ directory found from current working directory "
            f"({cwd}).",
            4,
        )
        return 4
    assert root is not None

    state_file = root / ".hspec" / "state.json"
    active_task = _read_active_task(state_file)

    slug = args.slug or active_task
    if not slug:
        _err(
            "no slug provided and active_task is empty in "
            ".hspec/state.json.",
            6,
        )
        return 6

    src = root / ".hspec" / "tasks" / slug
    if not src.is_dir():
        _err(f"task not found: .hspec/tasks/{slug}/.", 1)
        return 1

    mode = "force" if args.force else ("suffix" if args.suffix == "ts" else "abort")

    vault_root = os.environ.get("SPEC_OBSIDIAN_VAULT", "").strip()
    vault_enabled = not args.local
    vault_dst: Optional[Path] = None
    vault_force_delete = False

    if vault_enabled:
        if not vault_root:
            _err(
                "SPEC_OBSIDIAN_VAULT is not set and --local was not passed; "
                "refusing to archive without a vault destination. Re-run "
                "with --local to skip the vault, or export "
                "SPEC_OBSIDIAN_VAULT to point at your Obsidian vault.",
                7,
            )
            return 7
        if not Path(vault_root).is_dir():
            _err(
                f"SPEC_OBSIDIAN_VAULT points at {vault_root} but the path "
                "is not a directory.",
                8,
            )
            return 8
        owner, repo = vault_paths.detect_owner_repo(str(root))
        vault_dst = Path(vault_paths.vault_task_dst(vault_root, owner, repo, slug))
        vault_dst.parent.mkdir(parents=True, exist_ok=True)
        vault_dst, vault_force_delete = _resolve_collision(
            vault_dst, slug, "vault", mode
        )

    archived_dir = root / ".hspec" / "tasks" / "archived"
    archived_dir.mkdir(parents=True, exist_ok=True)
    local_dst = archived_dir / slug
    local_dst, local_force_delete = _resolve_collision(
        local_dst, slug, "local", mode
    )

    populated: List[Path] = []

    try:
        if vault_enabled:
            assert vault_dst is not None
            if vault_force_delete:
                _rmtree_safe(vault_dst)
            _copytree_filtered(src, vault_dst)
            populated.append(vault_dst)

        if local_force_delete:
            _rmtree_safe(local_dst)
        _copytree_filtered(src, local_dst)
        populated.append(local_dst)

    except Exception as exc:
        for path in populated:
            _rmtree_safe(path)
        _err(
            f"copy failed before SRC removal: {exc}. Rolled back populated "
            "destinations; SRC is intact.",
            9,
        )
        return 9

    # Past this point SRC removal and state.json mutation are NOT rolled
    # back (decision #4): failures surface with explicit guidance.
    try:
        shutil.rmtree(src)
    except Exception as exc:
        _err(
            f"failed to remove SRC {src} after destinations were populated: "
            f"{exc}. Manual cleanup required; destinations at "
            f"{populated} are intact.",
            10,
        )
        return 10

    if active_task == slug:
        try:
            _clear_active_task(state_file)
        except Exception as exc:
            _err(
                "destinations populated and SRC removed, but failed to "
                f"clear active_task in {state_file}: {exc}. Edit the file "
                "manually to set active_task to null.",
                11,
            )
            return 11

    if args.no_commit:
        return 0

    return _exec_hspec_commit_archive(root, slug, src, local_dst)


if __name__ == "__main__":
    sys.exit(main())
