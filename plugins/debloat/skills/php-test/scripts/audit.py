#!/usr/bin/env python3
"""Static debloat audit of a PHPUnit suite. Run from the repo root (host side); scan.php runs in the app container.

    audit.py [branch | repo | <dir> | <file>] [--junit FILE...] [--out DIR] [--top N]

Writes OUT/inventory.json (every test method with its facts and findings) and prints the ranked
candidates. Findings are suspicions with a prior, never verdicts: the skill reads each one.
"""

import argparse
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

ROOT = os.environ.get("DEBLOAT_ROOT", "/var/www/html")
EXEC = shlex.split(os.environ.get(
    "DEBLOAT_EXEC", os.environ.get("PX_COVER_EXEC", "docker compose exec -T -u sail -e XDEBUG_MODE=off laravel.test")))
STATE = Path("storage/coverage/debloat")  # px-torre-core ignores storage/coverage

# Share of methods labelled low value in the px-torre-core sample of 2026-09-29 (bloat catalog,
# section 7), with the number labelled. Ranking only; n is small, so a finding is a lead, not a verdict.
PRIOR = {
    "never_run": (1.0, None), "skipped": (1.0, None), "zero_assert": (0.5, None),
    "mock_only": (0.67, 6), "true_true": (0.5, 2), "authz_status_only": (0.57, 7),
    "framework_structure": (0.4, 5), "status_only_err": (0.33, 9),
    "cross_file_template": (0.5, None), "within_file_clone": (0.11, 18),
}
# What to do with each finding. Wording matters: the skill quotes it in the report.
ACTION = {
    "never_run": "wire into a suite or delete: PHPUnit never loads it",
    "skipped": "fix or delete: it always skips",
    "zero_assert": "strengthen or delete: it asserts nothing",
    "true_true": "strengthen or delete: assertTrue(true) proves only that no exception was thrown",
    "mock_only": "review: asserts only collaborator calls; keep if the call is the contract",
    "authz_status_only": "fold into one route-table authorization test, unless it guards ownership (IDOR)",
    "framework_structure": "review: tests the framework, a registry, reflection or an enum list",
    "status_only_err": "strengthen: assert the state that must not change, not only the status",
    "cross_file_template": "replace the cluster with one data-driven test over the registry or route table",
    "within_file_clone": "merge into a data provider; saves code, not runtime, unless cases are dropped",
    "slow": "shrink the fixture: one of the slowest tests",
}
OWNERSHIP = re.compile(r"own|another|other_|foreign|tenant|idor|alheio|outr[oa]", re.I)
STATUS_ASSERTS = re.compile(r"^assert(Status|Ok|Successful|Created|NoContent|Accepted|Unauthorized|Forbidden|NotFound|"
                            r"Unprocessable|BadRequest|Redirect\w*|ServerError|Conflict|Gone|PaymentRequired|TooManyRequests)$")
AUTHZ_ASSERTS = {"assertUnauthorized", "assertForbidden"}
ERROR_ASSERTS = {"assertNotFound", "assertUnprocessable", "assertBadRequest", "assertConflict", "assertGone"}
EXCLUDED = "(excluded)"
MIN_CLONE_TOKENS = 20
SLOW_SECONDS = 1.0


def method_id(test_id: str) -> str:
    return re.split(r"#| with data set ", test_id, maxsplit=1)[0].strip()


def scope_files(arg: str) -> tuple[list[str], dict[str, list[tuple[int, int]]] | None]:
    """Test files in scope, and for `branch` the added line ranges per file."""
    if arg in ("", "branch"):
        base = git("merge-base", "HEAD", "origin/main").strip()
        changed = [f for f in git("diff", "--name-only", "--diff-filter=AM", base, "--", "tests").split()
                   if f.endswith(".php")]
        new = [f for f in git("ls-files", "--others", "--exclude-standard", "tests").split() if f.endswith(".php")]
        ranges = {f: added_ranges(git("diff", "-U0", base, "--", f)) for f in changed}
        ranges.update({f: [(1, 10**9)] for f in new})
        return changed + new, ranges
    if arg == "repo":
        return sorted(str(p) for p in Path("tests").rglob("*.php")), None
    path = Path(arg)
    if path.is_dir():
        return sorted(str(p) for p in path.rglob("*.php")), None
    if path.is_file():
        return [str(path)], None
    sys.exit(f"scope '{arg}' is not branch, repo, a directory or a file")


def git(*args: str) -> str:
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def added_ranges(diff: str) -> list[tuple[int, int]]:
    return [(int(a), int(a) + int(n or 1) - 1) for a, n in re.findall(r"^@@ -\S+ \+(\d+)(?:,(\d+))? @@", diff, re.M)
            if n != "0"]


def suite_of(phpunit_xml: str):
    """Returns file -> testsuite name, EXCLUDED when a suite excludes it on purpose, or None when nothing loads it."""
    suites = []
    for s in ET.fromstring(phpunit_xml).iter("testsuite"):
        dirs = [(norm(d.text), d.get("suffix", "Test.php")) for d in s.findall("directory")]
        files = {norm(f.text) for f in s.findall("file")}
        excludes = [norm(e.text) for e in s.findall("exclude")]
        suites.append((s.get("name"), dirs, files, excludes))

    def find(path: str):
        excluded = False
        for name, dirs, files, excludes in suites:
            if any(path == e or path.startswith(e + "/") for e in excludes):
                excluded = True
                continue
            if path in files or any(path.startswith(d + "/") and path.endswith(suffix) for d, suffix in dirs):
                return name
        return EXCLUDED if excluded else None
    return find


def norm(p: str) -> str:
    return (p or "").strip().removeprefix("./").rstrip("/")


def parse_junit(xml: str) -> dict[str, dict]:
    """Per test method: summed seconds over its data sets, and how many ran, skipped, asserted."""
    out: dict[str, dict] = {}
    for case in ET.fromstring(xml).iter("testcase"):
        m = out.setdefault(method_id(f"{case.get('class')}::{case.get('name')}"),
                           {"time": 0.0, "runs": 0, "skipped": 0, "assertions": 0})
        m["time"] += float(case.get("time") or 0)
        m["runs"] += 1
        m["skipped"] += case.find("skipped") is not None
        m["assertions"] += int(case.get("assertions") or 0)
    return out


def patterns(r: dict) -> list[str]:
    """Shape findings for one method, from scan.php facts. Most specific first."""
    found = []
    if r["suite"] is None:
        found.append("never_run")
    if r["skips"] or (r.get("junit") and r["junit"]["skipped"] == r["junit"]["runs"]):
        found.append("skipped")
    asserts, expect = r["asserts"], r["expectations"]
    asserted = asserts or expect or r["expect_exception"] or r["delegates"] or r["no_assert_ok"]
    counted = r.get("junit") and r["junit"]["assertions"]  # PHPUnit's own count beats the static guess
    if not asserted and not r["skips"] and not counted:
        found.append("zero_assert")
    if r["true_true"]:
        found.append("true_true")
    if expect and not asserts and not r["expect_exception"] and not r["delegates"]:
        found.append("mock_only")
    status = {a for a in asserts if STATUS_ASSERTS.match(a)}
    if asserts and all(STATUS_ASSERTS.match(a) for a in asserts) and not expect:
        codes = set(r["status"])
        if codes and codes <= {401, 403} and status <= AUTHZ_ASSERTS | {"assertStatus"} or not codes and status <= AUTHZ_ASSERTS:
            found.append("authz_status_only")
        elif codes and min(codes) >= 400 or status & ERROR_ASSERTS:
            found.append("status_only_err")
    if r["route_registry"] or r["eloquent_struct"] or r["reflection"] \
            or (r["sut_is_enum"] and r["ntok"] < 45 and len(asserts) <= 2 and not r["http"] and not r["mocks"]):
        found.append("framework_structure")
    return found


def clusters(rows: list[dict]) -> None:
    """Marks every method beyond the first in a group of identical structure (literals abstracted)."""
    # ponytail: exact structural match only; the catalog's fuzzy pass (Jaccard >= 0.9 on 4-token shingles)
    # put ~3.8k methods in fuzzy clusters; add it when merge proposals need near-clones too.
    groups = defaultdict(list)
    for r in rows:
        if r["ntok"] >= MIN_CLONE_TOKENS:
            groups[r["struct"]].append(r)
    for members in (g for g in groups.values() if len(g) > 1):
        files = {m["file"] for m in members}
        kind = "cross_file_template" if len(files) >= 3 else "within_file_clone"
        for i, m in enumerate(members):
            m["cluster"] = {"id": members[0]["struct"][:12], "size": len(members), "files": len(files), "first": i == 0,
                            "with": f"{members[0]['file']}:{members[0]['line']}"}
            if i:
                m["findings"].append(kind)


def db_free_files(rows: list[dict]) -> list[dict]:
    """Files on Tests\\TestCase whose tests and setUp never touch the database or HTTP: each test pays the
    database setUp for nothing. A lead for the file, not for its methods."""
    by_file = defaultdict(list)
    for r in rows:
        by_file[r["file"]].append(r)
    return [{"file": f, "methods": len(ms), "seconds": round(sum(m["junit"]["time"] for m in ms if m.get("junit")), 2)}
            for f, ms in by_file.items()
            if ms[0]["extends"] == "Tests\\TestCase" and not any(m["db"] or m["setup_db"] for m in ms)]


def rank(rows: list[dict]) -> list[dict]:
    """Leads ordered by priority of review: prior that the method is low value times its seconds per run."""
    leads = []
    for r in rows:
        value = [f for f in r["findings"] if f in PRIOR]  # slow is a cost lever, listed apart
        if not value:
            continue
        seconds = r["junit"]["time"] if r.get("junit") else None
        prior = max(PRIOR[f][0] for f in value)
        if {"authz_status_only", "status_only_err"} & set(value) and OWNERSHIP.search(r["method"]):
            r["hint"] = "the name suggests an ownership (IDOR) check: likely keep"
            prior /= 2
        r["priority"] = round(prior * (seconds if seconds is not None else 0.13), 4)  # 0.13 s: the suite's median test
        leads.append(r)
    return sorted(leads, key=lambda r: (-r["priority"], r.get("file", ""), r.get("line", 0)))


def run_scan(files: list[str]) -> list[dict]:
    STATE.mkdir(parents=True, exist_ok=True)
    helper = STATE / "scan.php"
    shutil.copy(Path(__file__).with_name("scan.php"), helper)
    got = subprocess.run(EXEC + ["php", f"{ROOT}/{helper}"], input="\n".join(files), capture_output=True, text=True)
    if got.returncode:
        sys.exit(f"scan.php failed (is the app container up? set DEBLOAT_EXEC): {got.stderr.strip()[-1500:]}")
    if got.stderr.strip():
        print(got.stderr.strip(), file=sys.stderr)
    return json.loads(got.stdout)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("scope", nargs="?", default="branch")
    ap.add_argument("--junit", nargs="*", default=[], help="JUnit reports with per-test time (nightly or a scoped run)")
    ap.add_argument("--out", help="output directory, default storage/coverage/debloat/<scope>")
    ap.add_argument("--top", type=int, default=40)
    a = ap.parse_args()
    if not Path("phpunit.xml").exists():
        sys.exit("run from the repo root, where phpunit.xml is")

    files, added = scope_files(a.scope)
    if not files:
        sys.exit(f"no test files in scope '{a.scope}'")
    rows = run_scan(files)
    if added is not None:
        rows = [r for r in rows if any(s <= r["end"] and r["line"] <= e for s, e in added.get(r["file"], []))]

    find_suite = suite_of(Path("phpunit.xml").read_text())
    times = {}
    for j in a.junit:
        times.update(parse_junit(Path(j).read_text()))
    for r in rows:
        r.pop("struct_tokens", None)  # php-speed's near-copy input; it would bloat a repo-wide inventory
        r["suite"] = find_suite(r["file"])
        r["junit"] = times.get(f"{r['class']}::{r['method']}")
        r["findings"] = patterns(r) + (["slow"] if r["junit"] and r["junit"]["time"] >= SLOW_SECONDS else [])
    clusters(rows)
    leads = rank(rows)

    out = Path(a.out or STATE / re.sub(r"[^\w.-]+", "_", a.scope or "branch"))
    out.mkdir(parents=True, exist_ok=True)
    (out / "inventory.json").write_text(json.dumps(rows, indent=1, ensure_ascii=False))
    timed = [r for r in rows if r.get("junit")]
    summary = {
        "scope": a.scope, "files": len(files), "methods": len(rows),
        "executions": sum(r["cases"] or 1 for r in rows),
        "timed": f"{len(timed)} of {len(rows)} methods have a JUnit time",
        "seconds": round(sum(r["junit"]["time"] for r in timed), 1),
        "by_finding": {f: n for f in ACTION if (n := sum(f in r["findings"] for r in rows))},
        "slowest": [{"test": f"{r['file']}:{r['line']}::{r['method']}", "seconds": round(r["junit"]["time"], 2)}
                    for r in sorted((r for r in rows if "slow" in r["findings"]), key=lambda r: -r["junit"]["time"])[:15]],
        "db_free_files": db_free_files(rows),
        "inventory": str(out / "inventory.json"),
        "top": [{"test": f"{r['file']}:{r['line']}::{r['method']}", "suite": r["suite"], "findings": r["findings"],
                 "priority": r["priority"], "seconds": r["junit"]["time"] if r.get("junit") else None,
                 "cases": r["cases"],
                 "cluster": r.get("cluster"), "actions": [ACTION[f] for f in r["findings"]],
                 **({"hint": r["hint"]} if "hint" in r else {})} for r in leads[:a.top]],
    }
    print(json.dumps(summary, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
