#!/usr/bin/env python3
"""Vendor skills from tech-leads-club/agent-skills into plugins/tlc."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import sys
import urllib.error
import urllib.request
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PLUGIN_DIR = ROOT / "plugins" / "tlc"
SKILLS_DIR = PLUGIN_DIR / "skills"
MANIFEST_PATH = PLUGIN_DIR / "vendored.json"
PLUGIN_MANIFEST = PLUGIN_DIR / ".claude-plugin" / "plugin.json"
CURSOR_PLUGIN_MANIFEST = PLUGIN_DIR / ".cursor-plugin" / "plugin.json"
MARKETPLACE_MANIFEST = ROOT / ".claude-plugin" / "marketplace.json"
DEFAULT_REGISTRY = (
    "https://raw.githubusercontent.com/tech-leads-club/agent-skills/main/"
    "packages/skills-catalog/skills-registry.json"
)
RAW_BASE = (
    "https://raw.githubusercontent.com/tech-leads-club/agent-skills/main/"
    "packages/skills-catalog/skills"
)
SEMVER = re.compile(r"\d+\.\d+\.\d+")


def die(msg: str, code: int = 1) -> None:
    print(f"error: {msg}", file=sys.stderr)
    raise SystemExit(code)


def fetch_json(url: str) -> dict:
    try:
        with urllib.request.urlopen(url) as resp:
            return json.load(resp)
    except urllib.error.URLError as exc:
        die(f"failed to fetch {url}: {exc}")


def fetch_bytes(url: str) -> bytes:
    try:
        with urllib.request.urlopen(url) as resp:
            return resp.read()
    except urllib.error.URLError as exc:
        die(f"failed to fetch {url}: {exc}")


def compute_content_hash(files: dict[str, bytes]) -> str:
    digest = hashlib.sha256()
    for path in sorted(files):
        digest.update(path.encode())
        digest.update(files[path])
    return digest.hexdigest()


def load_manifest() -> dict:
    if not MANIFEST_PATH.exists():
        return {
            "source": "https://github.com/tech-leads-club/agent-skills",
            "registryUrl": DEFAULT_REGISTRY,
            "skills": {},
        }
    return json.loads(MANIFEST_PATH.read_text())


def save_manifest(manifest: dict) -> None:
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")


def find_skill(registry: dict, name: str) -> dict:
    for skill in registry.get("skills", []):
        if skill.get("name") == name:
            return skill
    die(f"skill '{name}' not found in TLC registry")


def download_skill(skill: dict) -> dict[str, bytes]:
    files: dict[str, bytes] = {}
    for rel in skill["files"]:
        url = f"{RAW_BASE}/{skill['path']}/{rel}"
        files[rel] = fetch_bytes(url)
    computed = compute_content_hash(files)
    expected = skill["contentHash"]
    if computed != expected:
        die(
            f"checksum mismatch for '{skill['name']}': "
            f"expected {expected}, got {computed}"
        )
    return files


def skill_dir(entry: dict, name: str) -> Path:
    """Upstream lays its catalog out as '(category)/skill'. Mirror that here without
    the parens, so the vendored tree reads like the tree it was copied from. Registry
    entries and vendored.json entries both carry 'path', so this works on either."""
    return SKILLS_DIR / entry["path"].split("/")[0].strip("()") / name


def write_skill(dest: Path, files: dict[str, bytes]) -> Path:
    if dest.exists():
        shutil.rmtree(dest)
    for rel, content in files.items():
        path = dest / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)
    return dest


def license_from_skill_md(content: bytes) -> str | None:
    text = content.decode("utf-8", errors="replace")
    for line in text.splitlines():
        if line.startswith("license:"):
            return line.split(":", 1)[1].strip() or None
        if line.strip() == "---" and text.index(line) > 0:
            break
    return None


def bump_plugin_patch() -> str:
    """plugin.json's version is the cache key Claude Code uses to decide whether an
    update is available. Vendored content that changes without a bump never reaches
    another machine, so this is automatic rather than something to remember. The
    MAJOR and MINOR digits stay yours — bump those by hand for wrapper changes."""
    plugin = json.loads(PLUGIN_MANIFEST.read_text())
    raw = str(plugin.get("version", ""))
    if not SEMVER.fullmatch(raw):
        die(f"plugin.json version {raw!r} is not MAJOR.MINOR.PATCH — fix it, then retry")
    major, minor, patch = (int(part) for part in raw.split("."))
    plugin["version"] = f"{major}.{minor}.{patch + 1}"
    # ensure_ascii=False: the description carries em dashes, and \u escaping the whole
    # file on every bump would bury the one-line version change in diff noise.
    PLUGIN_MANIFEST.write_text(
        json.dumps(plugin, indent=2, ensure_ascii=False) + "\n"
    )
    if CURSOR_PLUGIN_MANIFEST.exists():
        cursor_plugin = json.loads(CURSOR_PLUGIN_MANIFEST.read_text())
        cursor_plugin["version"] = plugin["version"]
        CURSOR_PLUGIN_MANIFEST.write_text(
            json.dumps(cursor_plugin, indent=2, ensure_ascii=False) + "\n"
        )
    return plugin["version"]


def vendor_one(
    name: str, registry: dict, manifest: dict, *, force: bool
) -> tuple[str, bool]:
    skill = find_skill(registry, name)
    dest = skill_dir(skill, name)
    current = manifest.get("skills", {}).get(name)
    if (
        current
        and current.get("contentHash") == skill["contentHash"]
        and (dest / "SKILL.md").exists()
        and not force
    ):
        return f"{name}: up to date ({skill.get('version', '?')})", False

    before = local_content_hash(dest)
    files = download_skill(skill)
    write_skill(dest, files)
    skill_md = files.get("SKILL.md", b"")
    manifest.setdefault("skills", {})[name] = {
        "version": skill.get("version", "unknown"),
        "contentHash": skill["contentHash"],
        "path": skill["path"],
        "author": skill.get("author", "unknown"),
        "license": license_from_skill_md(skill_md),
        "vendoredAt": date.today().isoformat(),
    }
    msg = f"{name}: vendored {skill.get('version', '?')} ({skill['contentHash'][:12]}…)"
    return msg, before != skill["contentHash"]


def declared_skill_paths(manifest: dict) -> list[str]:
    return sorted(
        {
            f"./skills/{meta['path'].split('/')[0].strip('()')}"
            for meta in manifest.get("skills", {}).values()
        }
    )


def sync_skill_paths(manifest: dict) -> bool:
    """Claude Code scans a declared skills path exactly one level deep, so a category
    directory only loads once plugin.json names it. Regenerate the list instead of
    trusting whoever vendors the first skill of a new category to remember."""
    plugin = json.loads(PLUGIN_MANIFEST.read_text())
    wanted = declared_skill_paths(manifest)
    if plugin.get("skills") == wanted:
        return False
    plugin["skills"] = wanted
    PLUGIN_MANIFEST.write_text(json.dumps(plugin, indent=2, ensure_ascii=False) + "\n")
    if CURSOR_PLUGIN_MANIFEST.exists():
        cursor_plugin = json.loads(CURSOR_PLUGIN_MANIFEST.read_text())
        cursor_plugin["skills"] = wanted
        CURSOR_PLUGIN_MANIFEST.write_text(
            json.dumps(cursor_plugin, indent=2, ensure_ascii=False) + "\n"
        )
    return True


def finish(manifest: dict, changed: bool) -> None:
    save_manifest(manifest)
    if sync_skill_paths(manifest):
        print("plugin.json: skills paths resynced (category set changed)")
        changed = True
    if changed:
        print(f"plugin.json: version → {bump_plugin_patch()} (vendored content changed)")
    else:
        print("plugin.json: version unchanged (no vendored content changed)")


def cmd_add(args: argparse.Namespace) -> None:
    manifest = load_manifest()
    registry = fetch_json(manifest.get("registryUrl", DEFAULT_REGISTRY))
    changed = False
    for name in args.skills:
        msg, did_change = vendor_one(name, registry, manifest, force=True)
        print(msg)
        changed = changed or did_change
    finish(manifest, changed)


def cmd_update(args: argparse.Namespace) -> None:
    manifest = load_manifest()
    names = args.skills or sorted(manifest.get("skills", {}))
    if not names:
        die("no vendored skills yet — run: vendor-tlc.py add <skill>")
    registry = fetch_json(manifest.get("registryUrl", DEFAULT_REGISTRY))
    changed = False
    for name in names:
        if name not in manifest.get("skills", {}) and not args.skills:
            continue
        msg, did_change = vendor_one(name, registry, manifest, force=False)
        print(msg)
        changed = changed or did_change
    finish(manifest, changed)


def local_content_hash(dest: Path) -> str | None:
    """Hash the vendored tree on disk, the same way download_skill hashes upstream."""
    if not dest.is_dir():
        return None
    files = {
        str(p.relative_to(dest)): p.read_bytes() for p in dest.rglob("*") if p.is_file()
    }
    return compute_content_hash(files)


def manifest_problems(manifest: dict) -> list[str]:
    """Everything that would silently stop a sync from reaching another machine."""
    problems = []
    plugin = json.loads(PLUGIN_MANIFEST.read_text())
    raw = plugin.get("version")
    if not SEMVER.fullmatch(str(raw or "")):
        problems.append(
            f"plugin.json version {raw!r} is missing or not MAJOR.MINOR.PATCH — "
            "vendor-tlc.py cannot bump it, so a sync would never reach other machines"
        )
    wanted = declared_skill_paths(manifest)
    if plugin.get("skills") != wanted:
        problems.append(
            f"plugin.json skills is {plugin.get('skills')!r}, expected {wanted!r} — "
            "Claude Code scans each entry one level deep, so an undeclared category "
            "loads none of its skills; re-run: vendor-tlc.py update"
        )

    expected = {skill_dir(meta, name) for name, meta in manifest.get("skills", {}).items()}
    strays = sorted(
        str(p.parent.relative_to(SKILLS_DIR))
        for p in SKILLS_DIR.rglob("SKILL.md")
        if p.parent not in expected
    )
    if strays:
        problems.append(
            f"unpinned skill directories under skills/: {', '.join(strays)} — "
            "left over from a rename or category move upstream; delete them"
        )

    entries = json.loads(MARKETPLACE_MANIFEST.read_text()).get("plugins", [])
    entry = next((p for p in entries if p.get("name") == "tlc"), None)
    if entry is None:
        problems.append("marketplace.json has no 'tlc' entry")
    elif "version" in entry:
        problems.append(
            f"marketplace.json also pins tlc at {entry['version']!r} — plugin.json "
            "wins, so this copy only goes stale; drop it"
        )
    return problems


def cmd_status(_: argparse.Namespace) -> None:
    manifest = load_manifest()
    local = manifest.get("skills", {})
    if not local:
        print("no vendored skills")
        return
    registry = fetch_json(manifest.get("registryUrl", DEFAULT_REGISTRY))
    upstream = {s["name"]: s for s in registry.get("skills", [])}
    plugin_version = json.loads(PLUGIN_MANIFEST.read_text()).get("version", "?")
    print(f"plugin tlc: {plugin_version}")
    tampered = []
    for name, meta in sorted(local.items()):
        on_disk = local_content_hash(skill_dir(meta, name))
        if on_disk != meta.get("contentHash"):
            tampered.append(name)
        category = meta["path"].split("/")[0].strip("()")
        remote = upstream.get(name)
        if remote is None:
            print(f"{category}/{name}: local {meta.get('version')} — missing upstream")
            continue
        same = meta.get("contentHash") == remote.get("contentHash")
        mark = "ok" if same else "UPDATE AVAILABLE"
        print(
            f"{category}/{name}: local {meta.get('version')} "
            f"→ upstream {remote.get('version') or 'unknown'} [{mark}]"
        )

    problems = [
        f"{name}: vendored tree does not match its pin — hand-edited? "
        f"re-run: vendor-tlc.py add {name}"
        for name in tampered
    ] + manifest_problems(manifest)
    if problems:
        print()
        for p in problems:
            print(f"error: {p}", file=sys.stderr)
        raise SystemExit(1)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Vendor TLC skills into plugins/tlc",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    add_p = sub.add_parser("add", help="download and pin a skill")
    add_p.add_argument("skills", nargs="+", help="skill name(s) from TLC registry")
    add_p.set_defaults(func=cmd_add)

    upd_p = sub.add_parser("update", help="refresh vendored skills when hash changes")
    upd_p.add_argument("skills", nargs="*", help="subset to update (default: all)")
    upd_p.set_defaults(func=cmd_update)

    st_p = sub.add_parser("status", help="compare local pins to upstream registry")
    st_p.set_defaults(func=cmd_status)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
