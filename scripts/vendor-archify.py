#!/usr/bin/env python3
"""Vendor the Archify skill from tt-a1i/archify into plugins/utils/skills/archify."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PLUGIN_DIR = ROOT / "plugins" / "utils"
SKILLS_DIR = PLUGIN_DIR / "skills"
SKILL_NAME = "archify"
DEST_DIR = SKILLS_DIR / SKILL_NAME
MANIFEST_PATH = PLUGIN_DIR / "vendored.json"
PLUGIN_MANIFEST = PLUGIN_DIR / ".claude-plugin" / "plugin.json"
CURSOR_PLUGIN_MANIFEST = PLUGIN_DIR / ".cursor-plugin" / "plugin.json"
MARKETPLACE_MANIFEST = ROOT / ".claude-plugin" / "marketplace.json"

UPSTREAM_REPO = "https://github.com/tt-a1i/archify"
UPSTREAM_GIT = f"{UPSTREAM_REPO}.git"
UPSTREAM_SUBDIR = "archify"
LATEST_RELEASE_API = "https://api.github.com/repos/tt-a1i/archify/releases/latest"

SEMVER = re.compile(r"\d+\.\d+\.\d+")
TAG_SEMVER = re.compile(r"^v(\d+)\.(\d+)\.(\d+)$")
REQUIRED_FILES = (
    "SKILL.md",
    "skill-release.json",
    "bin/archify.mjs",
    "LICENSE",
    "LICENSE-MIT",
    "NOTICE",
    "THIRD_PARTY_NOTICES.md",
)


def die(msg: str, code: int = 1) -> None:
    print(f"error: {msg}", file=sys.stderr)
    raise SystemExit(code)


def run_git(*args: str, cwd: Path | None = None) -> str:
    proc = subprocess.run(
        ["git", *args],
        cwd=str(cwd) if cwd else None,
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        die(f"git {' '.join(args)} failed: {detail}")
    return proc.stdout


def resolve_tag_commit(tag: str) -> str:
    """Resolve an upstream git tag (lightweight or annotated) to its commit SHA."""
    out = run_git("ls-remote", "--tags", UPSTREAM_GIT, f"refs/tags/{tag}", f"refs/tags/{tag}^{{}}")
    direct = None
    peeled = None
    for line in out.splitlines():
        if not line.strip():
            continue
        sha, ref = line.split("\t", 1)
        if ref == f"refs/tags/{tag}^{{}}":
            peeled = sha
        elif ref == f"refs/tags/{tag}":
            direct = sha
    commit = peeled or direct
    if not commit:
        die(f"tag {tag!r} not found in {UPSTREAM_REPO}")
    return commit


def fetch_latest_tag() -> str:
    """Fetch the latest stable release tag from GitHub Releases, falling back to git tags."""
    req = urllib.request.Request(
        LATEST_RELEASE_API,
        headers={"Accept": "application/vnd.github+json", "User-Agent": "henrique-marketplace-vendor"},
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = json.load(resp)
            tag = data.get("tag_name")
            if isinstance(tag, str) and tag.strip():
                return tag.strip()
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
        pass

    out = run_git("ls-remote", "--tags", UPSTREAM_GIT)
    versions: list[tuple[tuple[int, int, int], str]] = []
    for line in out.splitlines():
        if not line.strip() or line.endswith("^{}"):
            continue
        _, ref = line.split("\t", 1)
        name = ref.removeprefix("refs/tags/")
        match = TAG_SEMVER.fullmatch(name)
        if match:
            versions.append((tuple(int(part) for part in match.groups()), name))
    if not versions:
        die(f"could not determine latest release tag from {UPSTREAM_REPO}")
    versions.sort()
    return versions[-1][1]


def compute_tree_hash(directory: Path) -> str | None:
    """Deterministic SHA-256 over every file in the vendored directory."""
    if not directory.is_dir():
        return None
    digest = hashlib.sha256()
    files = sorted(
        (p.relative_to(directory).as_posix(), p)
        for p in directory.rglob("*")
        if p.is_file()
    )
    for rel, path in files:
        digest.update(rel.encode("utf-8"))
        digest.update(b"\0")
        digest.update(path.read_bytes())
        digest.update(b"\0")
    return digest.hexdigest()


def parse_skill_frontmatter_field(skill_md: Path, key: str) -> str | None:
    text = skill_md.read_text(encoding="utf-8", errors="replace")
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return None
    for line in lines[1:]:
        if line.strip() == "---":
            break
        stripped = line.strip()
        if stripped.startswith(f"{key}:"):
            val = stripped.split(":", 1)[1].strip()
            if len(val) >= 2 and val[0] == val[-1] and val[0] in ("'", '"'):
                val = val[1:-1]
            return val or None
    return None


def load_manifest() -> dict:
    if not MANIFEST_PATH.exists():
        return {
            "source": UPSTREAM_REPO,
            "skills": {},
        }
    return json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))


def save_manifest(manifest: dict) -> None:
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def bump_plugin_patch() -> str:
    """Bump plugins/utils plugin.json PATCH version (and sync .cursor-plugin/plugin.json)."""
    plugin = json.loads(PLUGIN_MANIFEST.read_text(encoding="utf-8"))
    raw = str(plugin.get("version", ""))
    if not SEMVER.fullmatch(raw):
        die(f"plugin.json version {raw!r} is not MAJOR.MINOR.PATCH — fix it, then retry")
    major, minor, patch = (int(part) for part in raw.split("."))
    plugin["version"] = f"{major}.{minor}.{patch + 1}"
    PLUGIN_MANIFEST.write_text(json.dumps(plugin, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    if CURSOR_PLUGIN_MANIFEST.exists():
        cursor_plugin = json.loads(CURSOR_PLUGIN_MANIFEST.read_text(encoding="utf-8"))
        cursor_plugin["version"] = plugin["version"]
        CURSOR_PLUGIN_MANIFEST.write_text(
            json.dumps(cursor_plugin, indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
    return plugin["version"]


def vendor_tag(tag: str, *, force: bool, no_bump: bool) -> None:
    manifest = load_manifest()
    commit = resolve_tag_commit(tag)
    current = manifest.get("skills", {}).get(SKILL_NAME)
    before_hash = compute_tree_hash(DEST_DIR)

    if (
        not force
        and current
        and current.get("tag") == tag
        and current.get("commit") == commit
        and before_hash == current.get("contentHash")
        and (DEST_DIR / "SKILL.md").exists()
    ):
        print(f"{SKILL_NAME}: up to date ({tag} @ {commit[:12]})")
        print("plugin.json: version unchanged (no vendored content changed)")
        return

    with tempfile.TemporaryDirectory(prefix="vendor-archify-") as tmp:
        clone_dir = Path(tmp) / "repo"
        run_git("clone", "--depth", "1", "--branch", tag, UPSTREAM_GIT, str(clone_dir))
        cloned_head = run_git("rev-parse", "HEAD", cwd=clone_dir).strip()
        if cloned_head != commit:
            die(f"cloned HEAD {cloned_head} did not match resolved tag commit {commit}")

        src_dir = clone_dir / UPSTREAM_SUBDIR
        if not src_dir.is_dir():
            die(f"upstream tag {tag} is missing {UPSTREAM_SUBDIR}/ directory")

        missing = [rel for rel in REQUIRED_FILES if not (src_dir / rel).is_file()]
        if missing:
            die(f"upstream {UPSTREAM_SUBDIR}/ is missing required files: {', '.join(missing)}")

        release_meta = json.loads((src_dir / "skill-release.json").read_text(encoding="utf-8"))
        version = str(release_meta.get("version") or tag.lstrip("v"))

        if DEST_DIR.exists():
            shutil.rmtree(DEST_DIR)
        DEST_DIR.parent.mkdir(parents=True, exist_ok=True)
        shutil.copytree(src_dir, DEST_DIR, symlinks=False)

    after_hash = compute_tree_hash(DEST_DIR)
    assert after_hash is not None

    license_id = parse_skill_frontmatter_field(DEST_DIR / "SKILL.md", "license") or "Apache-2.0"
    author = parse_skill_frontmatter_field(DEST_DIR / "SKILL.md", "author") or "tt-a1i"

    manifest["source"] = UPSTREAM_REPO
    manifest.setdefault("skills", {})[SKILL_NAME] = {
        "tag": tag,
        "version": version,
        "commit": commit,
        "contentHash": after_hash,
        "path": UPSTREAM_SUBDIR,
        "author": author,
        "license": license_id,
        "vendoredAt": date.today().isoformat(),
    }
    save_manifest(manifest)

    print(f"{SKILL_NAME}: vendored {tag} (v{version}, commit {commit[:12]}, hash {after_hash[:12]}…)")
    changed = before_hash != after_hash
    if changed and not no_bump:
        print(f"plugin.json: version → {bump_plugin_patch()} (vendored content changed)")
    elif changed and no_bump:
        print("plugin.json: version bump skipped (--no-bump)")
    else:
        print("plugin.json: version unchanged (no vendored content changed)")


def manifest_problems(manifest: dict) -> list[str]:
    problems: list[str] = []
    plugin = json.loads(PLUGIN_MANIFEST.read_text(encoding="utf-8"))
    raw = plugin.get("version")
    if not SEMVER.fullmatch(str(raw or "")):
        problems.append(
            f"plugins/utils/.claude-plugin/plugin.json version {raw!r} is missing or not MAJOR.MINOR.PATCH"
        )
    if CURSOR_PLUGIN_MANIFEST.exists():
        cursor_plugin = json.loads(CURSOR_PLUGIN_MANIFEST.read_text(encoding="utf-8"))
        if cursor_plugin.get("version") != raw:
            problems.append(
                f"version drift between .claude-plugin/plugin.json ({raw}) "
                f"and .cursor-plugin/plugin.json ({cursor_plugin.get('version')}) — run npm run sync-cursor"
            )
    skills = plugin.get("skills")
    skill_list = skills if isinstance(skills, list) else ([skills] if skills else [])
    if "./skills" not in skill_list:
        problems.append(
            f"plugins/utils/.claude-plugin/plugin.json skills {skills!r} does not include './skills'"
        )

    entries = json.loads(MARKETPLACE_MANIFEST.read_text(encoding="utf-8")).get("plugins", [])
    entry = next((p for p in entries if p.get("name") == "utils"), None)
    if entry is None:
        problems.append("marketplace.json has no 'utils' entry")
    elif "version" in entry:
        problems.append(
            f"marketplace.json also pins utils at {entry['version']!r} — plugin.json wins, so drop it"
        )

    meta = manifest.get("skills", {}).get(SKILL_NAME)
    if not meta:
        problems.append(f"{MANIFEST_PATH.relative_to(ROOT)} has no '{SKILL_NAME}' entry")
        return problems

    for rel in REQUIRED_FILES:
        if not (DEST_DIR / rel).is_file():
            problems.append(f"vendored tree missing required file: {rel}")

    release_path = DEST_DIR / "skill-release.json"
    if release_path.is_file():
        release_version = json.loads(release_path.read_text(encoding="utf-8")).get("version")
        if release_version != meta.get("version"):
            problems.append(
                f"skill-release.json version ({release_version!r}) != vendored.json version ({meta.get('version')!r})"
            )

    on_disk = compute_tree_hash(DEST_DIR)
    if on_disk != meta.get("contentHash"):
        problems.append(
            f"{SKILL_NAME}: vendored tree does not match its pin — hand-edited? "
            f"re-run: python3 scripts/vendor-archify.py update {meta.get('tag', '')} --force"
        )
    return problems


def cmd_update(args: argparse.Namespace) -> None:
    tag = args.tag or fetch_latest_tag()
    vendor_tag(tag, force=args.force, no_bump=args.no_bump)


def cmd_status(args: argparse.Namespace) -> None:
    manifest = load_manifest()
    meta = manifest.get("skills", {}).get(SKILL_NAME)
    if not meta:
        print("no vendored archify entry")
        raise SystemExit(1)

    plugin_version = json.loads(PLUGIN_MANIFEST.read_text(encoding="utf-8")).get("version", "?")
    print(f"plugin utils: {plugin_version}")

    if args.offline:
        print(
            f"{SKILL_NAME}: local {meta.get('tag')} (v{meta.get('version')}, commit {meta.get('commit', '?')[:12]}) [offline]"
        )
    else:
        latest = fetch_latest_tag()
        same = meta.get("tag") == latest
        mark = "ok" if same else "UPDATE AVAILABLE"
        print(
            f"{SKILL_NAME}: local {meta.get('tag')} (v{meta.get('version')}, commit {meta.get('commit', '?')[:12]}) "
            f"→ upstream {latest} [{mark}]"
        )

    problems = manifest_problems(manifest)
    if problems:
        print()
        for problem in problems:
            print(f"error: {problem}", file=sys.stderr)
        raise SystemExit(1)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Vendor Archify from tt-a1i/archify into plugins/utils/skills/archify",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    upd_p = sub.add_parser("update", help="vendor a specific tag (or latest release tag)")
    upd_p.add_argument("tag", nargs="?", help="upstream git tag, e.g. v3.3.5 (default: latest release)")
    upd_p.add_argument("--force", action="store_true", help="re-copy even if tag and hash already match")
    upd_p.add_argument("--no-bump", action="store_true", help="do not auto-bump plugin.json patch version")
    upd_p.set_defaults(func=cmd_update)

    st_p = sub.add_parser("status", help="compare local pin to upstream and verify tree integrity")
    st_p.add_argument("--offline", action="store_true", help="skip checking GitHub for newer release tags")
    st_p.set_defaults(func=cmd_status)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
