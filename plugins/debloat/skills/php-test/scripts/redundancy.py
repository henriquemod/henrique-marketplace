#!/usr/bin/env python3
"""Dynamic evidence for debloat's php-test audit. Run from the repo root (host side).

    redundancy.py subsume <source.php> <test.php>... [--run DIR]
        Runs PHPUnit with per-test coverage of the source (no mutation), then lists the test cases whose
        covered lines are a subset of another passing case's. A shortlist for leave-out, never a verdict:
        same lines, different oracle.

    redundancy.py leave-out <source.php> <test.php>... --without ID... [--run DIR]
        Runs check.py with every test, then with the given tests kept away from every mutant, and prints
        the mutants only they kill. Only mutants of <source> count: a test can still be the only guard of
        another class it exercises. Infection credits only the first failing test, so a per-test kill count
        cannot show this; leaving the tests out can. One Infection run each, about a minute for a small class.
"""

import argparse
import hashlib
import json
import re
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

COV_NS = "{https://schema.phpunit.de/coverage/1.0}"
KILLER = re.compile(r'There w(?:as|ere) \d+ (?:failure|error)s?:\s+\d+\) ([\w\\]+::\w+)(?: with data set (?:"((?:[^"\\]|\\.)*)"|(#\d+)))?')
STATE = Path("storage/coverage/debloat")


def px_cover_scripts() -> Path:
    """check.py ships with px-cover, a dependency of this plugin. Installed plugins sit side by side in
    the plugin cache (<cache>/<marketplace>/<plugin>/<version>/); the dev checkout keeps px/px-cover."""
    here = Path(__file__).resolve()
    patterns = [(here.parents[5], "px-cover/*/skills/px-cover/scripts/check.py"),
                (here.parents[4], "px/px-cover/skills/px-cover/scripts/check.py")]
    found = [p for root, pat in patterns for p in root.glob(pat)]
    if not found:
        sys.exit("px-cover's check.py not found: install the px-cover plugin")
    newest = max(found, key=lambda p: [int(n) for n in re.findall(r"\d+", p.parents[3].name)])
    return newest.parent


def infection_version(scripts: Path) -> str:
    """The Infection release px-cover's check.py downloads: a new one can change which mutants exist."""
    return re.search(r'^INFECTION_VERSION = "([^"]+)"', (scripts / "check.py").read_text(), re.M)[1]


def cache_stamp(source: str, tests: list[str], infection: str, root: Path = Path(".")) -> dict:
    """What the cached full run depends on, by content: an mtime changes on a checkout, a hash does not."""
    def digest(path) -> str | None:
        return hashlib.sha1(Path(path).read_bytes()).hexdigest() if Path(path).is_file() else None
    return {"infection": infection,
            "files": {str(f): digest(f) for f in [source, *tests, root / "phpunit.xml", root / "composer.lock"]}}


def case_lines(xml: str) -> dict[str, set[int]]:
    """Per test case (data set kept), the source lines it covers."""
    out: dict[str, set[int]] = {}
    for line in ET.fromstring(xml).iter(f"{COV_NS}line"):
        for c in line.iter(f"{COV_NS}covered"):
            out.setdefault(c.get("by"), set()).add(int(line.get("nr")))
    return out


def subsumed(lines: dict[str, set[int]], failing: set[str]) -> dict[str, list[str]]:
    """Case -> the other passing cases that cover every line it covers. Equal sets list each other."""
    ok = {t: s for t, s in lines.items() if t.split("#")[0] not in failing}
    return {t: sorted(u for u, other in ok.items() if u != t and s <= other)
            for t, s in ok.items() if any(u != t and s <= other for u, other in ok.items())}


def killers(infection_log: dict) -> set[str]:
    """The first failing test of every killed mutant, with its data set: Class::method or Class::method#name."""
    out = set()
    for e in infection_log.get("killed", []):
        if m := KILLER.search(e.get("processOutput", "")):
            name, numbered = m.group(2), m.group(3)
            out.add(m.group(1) + (f"#{name}" if name is not None else numbered or ""))
    return out


def lost_kills(full: dict, without: dict, without_log: dict, left_out: list[str]) -> dict:
    """Mutants the full run kills and the leave-out run does not, plus whether the leave-out held."""
    killed_full, killed_without = full["mutants"]["killed"], without["mutants"]["killed"]
    leaked = sorted(k for k in killers(without_log) if k in left_out or k.split("#")[0] in left_out)
    return {
        "lost": sorted(set(killed_full) - set(killed_without)),
        "msi": [full["mutants"]["msi"], without["mutants"]["msi"]],
        # Infection drops data-set keys, or the whole filter, once it passes ~30k characters; then a
        # left-out test runs again and can still kill. A credited left-out test means the run proves nothing.
        "inconclusive": f"left-out tests still killed mutants: {leaked}" if leaked else None,
    }


def check(scripts: Path, source: str, tests: list[str], out: Path, without: list[str], mutation=True) -> dict:
    cmd = [sys.executable, str(scripts / "check.py"), source, *tests, "--out", str(out)]
    if without:
        cmd += ["--without", *without]
    if not mutation:
        cmd.append("--no-mutation")
    got = subprocess.run(cmd, capture_output=True, text=True)
    result = out / "result.json"
    if got.returncode or not result.exists():
        sys.exit(f"check.py failed: {(got.stdout + got.stderr)[-2000:]}")
    data = json.loads(result.read_text())
    if mutation and (not data.get("mutants") or "error" in data["mutants"]):
        sys.exit(f"Infection did not run: {(data.get('mutants') or {}).get('error', '')[-1500:]}")
    return data


def main() -> None:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("subsume")
    s.add_argument("source")
    s.add_argument("tests", nargs="+")
    s.add_argument("--run", help="default storage/coverage/debloat/subsume/<Source>")
    lo = sub.add_parser("leave-out")
    lo.add_argument("source")
    lo.add_argument("tests", nargs="+")
    lo.add_argument("--without", nargs="+", required=True, metavar="CLASS::METHOD[#DATASET]")
    lo.add_argument("--run", help="default storage/coverage/debloat/leave-out/<Source>")
    a = ap.parse_args()

    scripts = px_cover_scripts()
    if a.cmd == "subsume":
        run = Path(a.run or STATE / "subsume" / Path(a.source).stem)
        result = check(scripts, a.source, a.tests, run, [], mutation=False)
        failing = {m for m, r in result["methods"].items() if not r["passed"]}
        cov = next(run.glob("coverage-xml/*.php.xml"))
        print(json.dumps(subsumed(case_lines(cov.read_text()), failing), indent=1, ensure_ascii=False))
        return

    run = Path(a.run or STATE / "leave-out" / Path(a.source).stem)
    full_dir = run / "full"
    stamp = cache_stamp(a.source, a.tests, infection_version(scripts))
    cached = full_dir / "stamp.json"
    if cached.exists() and json.loads(cached.read_text()) == stamp:
        full = json.loads((full_dir / "result.json").read_text())
    else:
        full = check(scripts, a.source, a.tests, full_dir, [])
        cached.write_text(json.dumps(stamp))
    slug = re.sub(r"\W+", "_", "-".join(t.split("::")[-1] for t in a.without))[:80]
    out = run / f"without-{slug}"
    without = check(scripts, a.source, a.tests, out, a.without)
    log = json.loads((out / "infection.json").read_text())
    print(json.dumps({"source": a.source, "without": a.without, **lost_kills(full, without, log, a.without)},
                     indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
