#!/usr/bin/env python3
"""php-speed: squeeze a PHPUnit target for time, then for lines, one gated commit at a time. Run from the target
repo's root (host side); PHPUnit, the scan and Infection run in the app container.

    speed.py start <file | file::method | dir | branch>
        Times the target 3 times, creates or resumes the local branch debloat/speed-<slug>, scans the target and
        writes the candidates the scan alone can propose. Prints the slug and the run record path.
    speed.py propose <slug> <file.json>   adds the squeezer's candidates; any invalid one refuses the whole file
    speed.py next <slug>                  prints the next candidate with no outcome, as JSON, or `none`
    speed.py gate <slug> <id>             gates the working tree's change for that candidate: commit or restore
    speed.py withdraw <slug> <id> --reason "..."   closes a candidate with no outcome, restoring the working tree
    speed.py record-verifier <slug> <file.json>   takes the verifier's agree/disagree per accepted change
    speed.py report <slug>                writes report.md

Exit codes: 0 done, 1 refused input, 2 unknown scope, 3 dirty tree, 4 red baseline, 5 container unreachable,
6 another speed.py command holds the lock.

Squeezer file: {"candidates": [{"lever", "tests": ["path::method"], "replacements": [...], "destinations":
[{"assertion": "<assert_calls[].text>", "destination": "path::method"}], "why"}]}. Verifier file: {"results":
[{"candidate", "outcome": "agree"|"disagree", "reason", "quote"}]}.
"""

import argparse
import fcntl
import hashlib
import json
import os
import re
import shlex
import shutil
import statistics
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

PHP_TEST = Path(__file__).resolve().parents[1].parent / "php-test" / "scripts"
sys.path.insert(0, str(PHP_TEST))
import audit  # noqa: E402
import redundancy  # noqa: E402

ROOT = os.environ.get("DEBLOAT_ROOT", "/var/www/html")
EXEC = shlex.split(os.environ.get(
    "DEBLOAT_EXEC", os.environ.get("PX_COVER_EXEC", "docker compose exec -T -u sail -e XDEBUG_MODE=off laravel.test")))
STATE = Path("storage/coverage/debloat")
SPEED, LOCK = STATE / "speed", STATE / "speed.lock"
FORMS = "<file>, <file>::<method>, <dir>, branch"
SPEED_LEVERS = ("delete", "fold", "move", "push_down", "observers", "fixture", "sleep")
LEVERS = (*SPEED_LEVERS, "merge")
UNREACHABLE = "app container not reachable: start Sail (vendor/bin/sail up -d) or set DEBLOAT_EXEC"
NEAR_COPY = 0.8
DB_BASE = "Tests\\TestCase"
MUTATION_SECONDS = 300


# ---- plumbing ------------------------------------------------------------------------------------------------

def git(*args: str, check: bool = True) -> str:
    got = subprocess.run(["git", *args], capture_output=True, text=True)
    if check and got.returncode:
        sys.exit(f"git {' '.join(args[:2])} failed: {got.stderr.strip()}")
    return got.stdout


def locked(fn):
    def wrapper(a):
        STATE.mkdir(parents=True, exist_ok=True)
        fd = os.open(LOCK, os.O_CREAT | os.O_RDWR)
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)  # released by the OS when the process dies
        except BlockingIOError:
            print("speed busy: another speed.py command is running", file=sys.stderr)
            sys.exit(6)
        try:
            fn(a)
        finally:
            os.close(fd)
    return wrapper


def lost_text(lost: list[dict]) -> str:
    return "; ".join(f"{x['mutator']} {x['file']}:{x['line']}" for x in lost)


def run_dir(slug: str) -> Path:
    return SPEED / slug


def load(slug: str) -> dict:
    path = run_dir(slug) / "run.json"
    if not path.exists():
        sys.exit(f"no run {slug} under {SPEED}")
    return json.loads(path.read_text())


def save(rec: dict) -> None:
    path = run_dir(rec["slug"]) / "run.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(rec, indent=1, ensure_ascii=False))
    os.replace(tmp, path)


def kebab(name: str) -> str:
    name = re.sub(r"(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])", "-", name)
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def container(path) -> str:
    return f"{ROOT}/{path}"


def host(path: str) -> str:
    return path[len(ROOT) + 1:] if path.startswith(ROOT + "/") else path


def reachable() -> bool:
    return subprocess.run(EXEC + ["php", "-r", "echo 1;"], capture_output=True, text=True).returncode == 0


def method_of(test: str) -> str:
    return test.split("::", 1)[1]


def file_of(test: str) -> str:
    return test.split("::", 1)[0]


# ---- PHPUnit runs --------------------------------------------------------------------------------------------

def phpunit_config(out: Path, files: list[str], source_dir: bool = False) -> Path:
    """The repo's phpunit.xml with absolute paths and `files` as the only suite. With source_dir, app/ is the
    coverage source."""
    tree = ET.parse("phpunit.xml")
    r = tree.getroot()
    r.set("bootstrap", container("vendor/autoload.php"))
    r.set("cacheDirectory", container(".phpunit.cache"))
    for tag in ("testsuites", "source", "coverage"):
        for el in r.findall(tag):
            r.remove(el)
    suite = ET.SubElement(ET.SubElement(r, "testsuites"), "testsuite", name="debloat-speed")
    for f in files:
        ET.SubElement(suite, "file").text = container(f)
    if source_dir:
        ET.SubElement(ET.SubElement(ET.SubElement(r, "source"), "include"), "directory", suffix=".php").text = container("app")
    out.mkdir(parents=True, exist_ok=True)
    conf = out / ("phpunit-cover.xml" if source_dir else "phpunit-time.xml")
    tree.write(conf)
    return conf


def parse_junit(xml: str) -> list[dict]:
    """Every test case: id (Class::method with data set), its method id, host file, seconds and whether it passed."""
    cases = []
    for suite in ET.fromstring(xml).iter("testsuite"):
        for case in suite.findall("testcase"):
            cid = f"{case.get('class')}::{case.get('name')}"
            cases.append({"id": cid, "method": audit.method_id(cid), "file": host(case.get("file") or suite.get("file") or ""),
                          "time": float(case.get("time") or 0),
                          "ok": case.find("failure") is None and case.find("error") is None})
    return cases


def timed_runs(rec: dict, files: list[str], label: str, count: int = 3) -> list[list[dict]] | None:
    """None means an unreachable runner; absent JUnit counts as red."""
    if not files:
        return [[] for _ in range(count)]
    out = run_dir(rec["slug"]) / "junit"
    conf = phpunit_config(out, files)
    runs = []
    for i in range(count):
        junit = out / f"{label}-{i + 1}.xml"
        junit.unlink(missing_ok=True)
        got = subprocess.run(EXEC + ["php", "-d", "xdebug.mode=off", "vendor/bin/phpunit", "-c", container(conf),
                                     f"--log-junit={container(junit)}"], capture_output=True, text=True)
        if not junit.exists():
            if not reachable():
                return None
            runs.append([{"id": f"{f}::(did not run)", "method": "", "file": f, "time": 0.0, "ok": False,
                          "output": (got.stdout + got.stderr)[-1500:]} for f in files])
            continue
        runs.append(parse_junit(junit.read_text()))
    return runs


def paired_runs(rec: dict, paths: list[tuple[str, str]], old_copy: dict[str, str], touched: list[str], label: str,
                pairs=range(3)):
    """Use real paths so __DIR__ and sibling includes match HEAD."""
    candidate = {p: Path(p).read_bytes() if Path(p).exists() else None for _, p in paths}
    head = {p: Path(old_copy[p]).read_bytes() if p in old_copy else None for p in candidate}
    runs = {"before": [], "after": []}

    def write(contents):
        for p, content in contents.items():
            if content is None:
                Path(p).unlink(missing_ok=True)
            else:
                Path(p).write_bytes(content)

    try:
        for i in pairs:
            for side in (("before", "after") if i % 2 == 0 else ("after", "before")):
                write(head if side == "before" else candidate)
                files = sorted(old_copy) if side == "before" else touched
                measured = timed_runs(rec, files, f"{label}-{side}-{i + 1}", count=1)
                if measured is None:
                    return None
                runs[side].extend(measured)
    finally:
        write(candidate)
    return runs["before"], runs["after"]


def file_stats(runs: list[list[dict]], files: list[str]) -> dict:
    """Per file: the total seconds of each run, test cases, test methods, lines and the fastest case's median."""
    stats = {}
    for f in files:
        per_run = [[c for c in run if c["file"] == f] for run in runs]
        medians = {}
        for run in per_run:
            for c in run:
                medians.setdefault(c["id"], []).append(c["time"])
        stats[f] = {"totals": [round(sum(c["time"] for c in run), 4) for run in per_run],
                    "cases": len(per_run[0]) if per_run else 0,
                    "methods": len({c["method"] for c in per_run[0]}) if per_run else 0,
                    "lines": len(Path(f).read_text().splitlines()) if Path(f).exists() else 0,
                    "fastest": min((statistics.median(t) for t in medians.values()), default=0.0)}
    return stats


def red_cases(runs: list[list[dict]]) -> list[str]:
    return sorted({c["id"] for run in runs for c in run if not c["ok"]})


def sum_totals(stats: dict, files) -> list[float]:
    runs = min((len(stats[f]["totals"]) for f in files if f in stats), default=3)  # a 5-pair gate leaves one file with 5
    return [round(sum(stats[f]["totals"][i] for f in files if f in stats and stats[f]["totals"]), 4) for i in range(runs)]


# ---- scope and candidates ------------------------------------------------------------------------------------

def parse_scope(scope: str):
    """(kind, files, method, slug) or None for a scope that is none of the four forms."""
    if scope == "branch":
        current = git("branch", "--show-current").strip()
        name = current.removeprefix("debloat/speed-")
        return "branch", None, None, kebab(name.replace("/", "-"))
    if "::" in scope:
        f, m = scope.split("::", 1)
        if Path(f).is_file() and m:
            return "method", [f], m, f"{kebab(Path(f).stem)}-{kebab(m)}"
        return None
    p = Path(scope) if scope else None
    if p and p.is_dir():
        return "dir", sorted(str(x) for x in p.rglob("*Test.php")), None, kebab(p.name)
    if p and p.is_file() and p.suffix == ".php":
        return "file", [scope], None, kebab(p.stem)
    return None


def branch_scope() -> tuple[list[str], set[str]]:
    """The test files the branch adds or changes, and the path::method of every method whose lines it touches."""
    files, ranges = audit.scope_files("branch")
    return files, ranges


def scan(files: list[str]) -> list[dict]:
    return audit.run_scan(files) if files else []


def tid(r: dict) -> str:
    return f"{r['file']}::{r['method']}"


def shingles(tokens: list[str]) -> set:
    return {tuple(tokens[i:i + 4]) for i in range(max(len(tokens) - 3, 0))}


def jaccard(a: list[str], b: list[str]) -> float:
    sa, sb = shingles(a), shingles(b)
    return len(sa & sb) / len(sa | sb) if sa | sb else 0.0


def near_copies(rows: list[dict]) -> list[list[dict]]:
    """Groups of one file's methods whose bodies reach Jaccard >= 0.8 on 4-token shingles, literals abstracted.
    Single linkage."""
    groups = []
    by_file: dict[str, list[dict]] = {}
    for r in rows:
        by_file.setdefault(r["file"], []).append(r)
    for members in by_file.values():
        parent = list(range(len(members)))

        def root(i):
            while parent[i] != i:
                i = parent[i]
            return i
        for i in range(len(members)):
            for j in range(i + 1, len(members)):
                if jaccard(members[i].get("struct_tokens", []), members[j].get("struct_tokens", [])) >= NEAR_COPY:
                    parent[root(j)] = root(i)
        found: dict[int, list[dict]] = {}
        for i, m in enumerate(members):
            found.setdefault(root(i), []).append(m)
        groups += [g for g in found.values() if len(g) > 1]
    return groups


def scan_candidates(rows: list[dict]) -> list[dict]:
    """What the scan alone proposes: observers off, fixture trims, moves of database-free tests, sleeps, merges."""
    out = []
    by_class: dict[str, list[dict]] = {}
    for r in rows:
        by_class.setdefault(r["class"], []).append(r)
    for cls, ms in by_class.items():
        everyone = [tid(m) for m in ms]
        first = ms[0]
        if first["extends"] == DB_BASE and not first.get("observer_trait"):
            out.append({"lever": "observers", "tests": everyone, "replacements": everyone,
                        "why": f"{cls} runs with model observers on"})
        idle = [p for p in first.get("setup_props", [])
                if sum(p not in m.get("reads_props", []) for m in ms) > len(ms) / 2]
        if idle:
            out.append({"lever": "fixture", "tests": everyone, "replacements": everyone, "props": idle,
                        "why": f"setUp builds {', '.join(idle)}, which most tests of {cls} never read"})
        if first["extends"] == DB_BASE:
            free = [tid(m) for m in ms if not m.get("db") and not m.get("http") and not m.get("setup_db")]
            if free:  # ponytail: one move per class, so one Infection pair; split per test if a group keeps failing
                out.append({"lever": "move", "tests": free, "why": "no database or HTTP call in a database test class"})
        out += [{"lever": "sleep", "tests": [tid(m)], "replacements": [tid(m)], "why": "calls sleep or usleep"}
                for m in ms if m.get("sleeps")]
    for g in near_copies(rows):
        out.append({"lever": "merge", "tests": [tid(m) for m in g], "why": "near-copies: Jaccard >= 0.8"})
    return out


def order(rec: dict) -> list[dict]:
    """Speed levers file by file in lever order, then merges file by file."""
    files = rec["files"]

    def key(c):
        f = file_of(c["tests"][0])
        return (c["lever"] == "merge", files.index(f) if f in files else len(files), LEVERS.index(c["lever"]), c["id"])
    return sorted(rec["candidates"], key=key)


def in_scope(rec: dict, c: dict) -> bool:
    if rec["kind"] == "method":
        return any(method_of(t) == rec["method"] for t in c["tests"])
    if rec["kind"] == "branch":
        return all(t in rec["changed"] for t in c["tests"])
    return True


def add_candidates(rec: dict, found: list[dict], source: str) -> int:
    def same(c):
        return json.dumps([c.get(k) for k in ("lever", "tests", "replacements", "destinations", "props")], sort_keys=True)
    seen = {same(c) for c in rec["candidates"]}
    added = 0
    for c in found:
        if same(c) in seen or not in_scope(rec, c):
            continue
        seen.add(same(c))
        rec["candidates"].append({"id": f"c{len(rec['candidates']) + 1:02d}", "source": source, "status": None, **c})
        added += 1
    return added


# ---- start ---------------------------------------------------------------------------------------------------

def cmd_start(a) -> None:
    parsed = parse_scope(a.scope)
    if parsed is None:
        print(f"scope '{a.scope}' is not one of: {FORMS}", file=sys.stderr)
        sys.exit(2)
    if not Path("phpunit.xml").exists():
        sys.exit("run from the repo root, where phpunit.xml is")
    locked(lambda _: start(a, parsed))(a)


def start(a, parsed) -> None:
    kind, files, method, slug = parsed
    branch = f"debloat/speed-{slug}"
    dirty = git("status", "--porcelain", "--untracked-files=no", "--", ".", ":(exclude)storage/coverage").splitlines()
    if dirty:
        print("the working tree has uncommitted changes; commit or stash them first:", file=sys.stderr)
        print("\n".join(line[3:] for line in dirty), file=sys.stderr)
        sys.exit(3)
    record = run_dir(slug) / "run.json"
    if git("branch", "--list", branch).strip():
        git("switch", "-q", branch)
        if record.exists():
            rec = load(slug)
            todo = sum(c["status"] is None for c in rec["candidates"])
            print(f"resumed {branch}: {todo} of {len(rec['candidates'])} candidates have no outcome")
            print(slug)
            print(record)
            return
    changed = None
    if kind == "branch":
        files, ranges = branch_scope()
    if not files:
        sys.exit(f"no test files in scope '{a.scope}'")
    if not reachable():
        print(UNREACHABLE, file=sys.stderr)
        sys.exit(5)
    rec = {"slug": slug, "scope": a.scope, "kind": kind, "method": method, "branch": branch, "files": files,
           "candidates": [], "verifier": None}
    runs = timed_runs(rec, files, "baseline")
    if runs is None:
        print(UNREACHABLE, file=sys.stderr)
        sys.exit(5)
    red = red_cases(runs)
    if red:
        print("the baseline is red; fix these before squeezing:", file=sys.stderr)
        print("\n".join(red), file=sys.stderr)
        sys.exit(4)
    rows = scan(files)
    if kind == "branch":
        changed = [tid(r) for r in rows if any(s <= r["end"] and r["line"] <= e for s, e in ranges.get(r["file"], []))]
    stats = file_stats(runs, files)
    medians: dict[str, list[float]] = {}
    for run in runs:
        for c in run:
            medians.setdefault(c["id"], []).append(c["time"])
    start_sha = git("rev-parse", "HEAD").strip()
    if not git("branch", "--list", branch).strip():
        git("switch", "-q", "-c", branch)
    rec.update(start_sha=start_sha, changed=changed,
               baseline={"files": stats, "cases": {k: {"times": v, "median": statistics.median(v)} for k, v in medians.items()}},
               current={"files": stats, "sha": start_sha})
    added = add_candidates(rec, scan_candidates(rows), "scan")
    save(rec)
    (run_dir(slug) / "scan.json").write_text(json.dumps(rows, ensure_ascii=False))
    total = statistics.median(sum_totals(stats, files))
    print(f"{branch}: {len(files)} files, {sum(s['cases'] for s in stats.values())} test cases, median {total:.2f} s; "
          f"{added} candidates from the scan")
    print(slug)
    print(record)


# ---- propose and next ----------------------------------------------------------------------------------------

def candidate_errors(c) -> list[str]:
    if not isinstance(c, dict):
        return ["a candidate is not an object"]
    errors = []
    if c.get("lever") not in LEVERS:
        errors.append(f"unknown lever {c.get('lever')!r}: one of {', '.join(LEVERS)}")
    tests = c.get("tests")
    if not isinstance(tests, list) or not tests or not all(isinstance(t, str) and "::" in t for t in tests):
        errors.append("no tests to remove or change: `tests` lists path::method ids")
    for field in ("replacements",):
        if field in c and not all(isinstance(t, str) and "::" in t for t in c[field] or []):
            errors.append(f"`{field}` lists path::method ids")
    dests = c.get("destinations")
    if c.get("lever") == "delete" and not (isinstance(dests, list) and dests and all(
            isinstance(d, dict) and isinstance(d.get("assertion"), str) and "::" in str(d.get("destination")) for d in dests)):
        errors.append('a delete lists `destinations`: {"assertion": <assert_calls[].text>, "destination": "path::method"} '
                      "per deleted assertion")
    return errors


def live_errors(found: list[dict]) -> list[str]:
    """Delete and fold checks against a fresh scan: scan.json is the start tree, and every accepted change since has
    moved methods and lines."""
    named = [c for c in found if c["lever"] in ("delete", "fold")]
    if named and not reachable():
        print(UNREACHABLE, file=sys.stderr)
        sys.exit(5)
    files = {file_of(x) for c in named for x in c["tests"] + [d["destination"] for d in c.get("destinations") or []]}
    rows = by_tid(scan(sorted(f for f in files if Path(f).is_file())))
    errors = []
    for i, c in enumerate(found):
        if c["lever"] not in ("delete", "fold"):
            continue
        missing = [x for x in c["tests"] if x not in rows]
        found_errors = ([f"no test method {x} at HEAD" for x in missing] if missing
                        else destination_errors(c, rows, rows) if c["lever"] == "delete" else
                        [f"`{x}` takes no message and not every original makes it, so the fold cannot label it"
                         for x in unlabellable(c, rows)])
        errors += [f"candidate {i + 1}: {e}" for e in found_errors]
    return errors


@locked
def cmd_propose(a) -> None:
    rec = load(a.slug)
    try:
        found = json.loads(Path(a.file).read_text()).get("candidates")
    except (OSError, ValueError, AttributeError) as e:
        sys.exit(f"propose refused: {a.file} is not a candidates file ({e})")
    if not isinstance(found, list):
        sys.exit("propose refused: `candidates` must be a list")
    errors = [f"candidate {i + 1}: {e}" for i, c in enumerate(found) for e in candidate_errors(c)]
    errors = errors or live_errors(found)
    if errors:
        sys.exit("propose refused, nothing added:\n" + "\n".join(f"- {e}" for e in errors))
    keep = ("lever", "tests", "replacements", "destinations", "why", "props")
    added = add_candidates(rec, [{k: c[k] for k in keep if k in c} for c in found], "squeezer")
    save(rec)
    print(f"{added} candidates added, {len(found) - added} already listed or outside the scope")


def moot(rec: dict, c: dict) -> bool:
    """A scan candidate the scan no longer finds, because an accepted change since start removed its reason."""
    if c["source"] != "scan" or rec["current"]["sha"] == rec["start_sha"]:
        return False
    if not reachable():
        print(UNREACHABLE, file=sys.stderr)
        sys.exit(5)
    fresh = scan_candidates(scan(sorted({file_of(t) for t in c["tests"] if Path(file_of(t)).is_file()})))
    return not any(f["lever"] == c["lever"] and set(f["tests"]) & set(c["tests"]) for f in fresh)


@locked
def cmd_next(a) -> None:
    rec = load(a.slug)
    todo = None
    for c in order(rec):
        if c["status"] is not None:
            continue
        if not moot(rec, c):
            todo = c
            break
        c.update(status="superseded", reason=f"the scan no longer finds it at {rec['current']['sha'][:10]}")
        print(f"{c['id']} {c['lever']}: superseded", file=sys.stderr)
    save(rec)
    print(json.dumps(todo, ensure_ascii=False) if todo else "none")


@locked
def cmd_withdraw(a) -> None:
    rec = load(a.slug)
    c = next((x for x in rec["candidates"] if x["id"] == a.id), None)
    if c is None:
        sys.exit(f"no candidate {a.id} in run {a.slug}")
    if c["status"] is not None:
        sys.exit(f"candidate {a.id} is already {c['status']}")
    if not a.reason.strip():
        sys.exit("withdraw needs a --reason the report can show")
    paths = changes()
    restore(paths)
    c.update(status="withdrawn", reason=a.reason.strip())
    save(rec)
    restored = f"; restored {', '.join(p for _, p in paths)}" if paths else ""
    print(f"{c['id']} {c['lever']}: withdrawn ({c['reason']}){restored}")


# ---- gate ----------------------------------------------------------------------------------------------------

def changes() -> list[tuple[str, str]]:
    """(status, path) of every change against HEAD, untracked files included, run state excluded."""
    out = []
    for line in git("status", "--porcelain", "--untracked-files=all", "--", ".", ":(exclude)storage/coverage").splitlines():
        code, path = line[:2], line[3:]
        if " -> " in path:
            old, path = path.split(" -> ")
            out.append(("D", old))
        out.append((code.strip() or "M", path.strip('"')))
    return out


def restore(paths: list[tuple[str, str]]) -> None:
    tracked = [p for s, p in paths if s != "??"]
    if tracked:
        git("reset", "-q", "HEAD", "--", *tracked)
        git("checkout", "-q", "HEAD", "--", *tracked)
    for s, p in paths:
        if s == "??":
            Path(p).unlink(missing_ok=True)


def outside(rec: dict, paths: list[tuple[str, str]]) -> list[str]:
    """Paths the skill may not write: anything but the target's test files and new *Test.php files under tests/."""
    return [p for s, p in paths
            if not (p in rec["files"] or s == "??" and p.startswith("tests/") and p.endswith("Test.php"))]


def suite_change(rec: dict, c: dict, paths: list[tuple[str, str]]) -> list[str]:
    find = audit.suite_of(Path("phpunit.xml").read_text())
    home = {find(file_of(t)) for t in c["tests"]}
    return [p for _, p in paths if p.endswith(".php") and find(p) not in home]


def by_tid(rows: list[dict]) -> dict[str, dict]:
    return {tid(r): r for r in rows}


def norm(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def assertion_key(call: dict) -> str:
    if call["message"] is None and "signature" in call:
        return call["signature"]
    return norm(call["text"])


def fold_error(c: dict, old: dict[str, dict], new: dict[str, dict]) -> str | None:
    originals = [old[t] for t in c["tests"] if t in old]
    folded = [new[t] for t in c.get("replacements", []) if t in new]
    entries = {frozenset(o.get("entry_points", [])) for o in originals}
    if len(entries) > 1 or any(e.endswith(" ?") for o in originals for e in o.get("entry_points", [])):
        return "fold_mixed_entry"
    assertions = [{assertion_key(x) for x in o.get("assert_calls", [])} for o in originals]
    distinct = {norm(x["text"]) for o in originals for x in o.get("assert_calls", [])}
    for f in folded:
        for call in f.get("assert_calls", []):
            labelled = call["on"] == "this" and call["message"] is True
            shared = call["message"] is None and all(assertion_key(call) in a for a in assertions)
            if not labelled and not shared:
                return "fold_unlabelled"
    if sum(len(f.get("assert_calls", [])) for f in folded) < len(distinct):
        return "fold_lost_assertion"
    return None


def unlabellable(c: dict, rows: dict[str, dict]) -> list[str]:
    """Calls with no message parameter that only some of the fold's originals make: fold_unlabelled, whatever the edit."""
    originals = [rows[t] for t in c["tests"] if t in rows]
    keys = [{assertion_key(x) for x in o.get("assert_calls", [])} for o in originals]
    return sorted({x["text"] for o in originals for x in o.get("assert_calls", [])
                   if x["message"] is None and not all(assertion_key(x) in k for k in keys)})


def destination_errors(c: dict, old: dict[str, dict], new: dict[str, dict]) -> list[str]:
    """Each assertion of the deleted tests, by its exact text, names a test method that stays."""
    dests = [d for d in c.get("destinations") or [] if isinstance(d, dict)]
    deleted = {norm(x["text"]) for t in c["tests"] if t in old for x in old[t].get("assert_calls", [])}
    errors = [] if dests else ["no destinations"]
    for d in dests:
        if norm(d.get("assertion", "")) not in deleted:
            errors.append(f"`{d.get('assertion')}` is not the text of an assertion the deleted tests make")
        if d.get("destination") not in new or d.get("destination") in c["tests"]:
            errors.append(f"{d.get('destination')} is not a test method that stays")
    covered = {norm(d.get("assertion", "")) for d in dests}
    return errors + [f"`{x}` has no destination" for x in sorted(deleted - covered)]


def dest_tests(c: dict, new: dict[str, dict]) -> list[str]:
    return sorted({d["destination"] for d in c.get("destinations") or [] if isinstance(d, dict) and d.get("destination") in new})


def changed_carriers(c: dict, old: dict[str, dict], new: dict[str, dict]) -> list[str]:
    """Tests a delete or fold keeps whose assertions changed beyond gaining a message."""
    def bare(t, rows):
        return [x.get("bare", norm(x["text"])) for x in rows[t].get("assert_calls", [])]
    kept = (set(old) & set(new)) - set(c["tests"]) - set(c.get("replacements", []))
    return sorted(t for t in kept if bare(t, old) != bare(t, new))


def class_wide(old_rows: list[dict], new_rows: list[dict]) -> set[str]:
    """Classes whose setUp body, trait list or base class the change touches."""
    def shape(rows):
        return {r["class"]: (r.get("setup_hash"), tuple(r.get("traits", [])), r.get("extends")) for r in rows}
    before, after = shape(old_rows), shape(new_rows)
    return {cls for cls in before if cls in after and before[cls] != after[cls]}


def clover_lines(xml: str) -> dict[str, set[int]]:
    out = {}
    for f in ET.fromstring(xml).iter("file"):
        lines = {int(ln.get("num")) for ln in f.iter("line") if ln.get("type") == "stmt" and int(ln.get("count")) > 0}
        if lines:
            out[host(f.get("name", ""))] = lines
    return out


def covered(rec: dict, files: list[str], methods: list[str], label: str) -> dict[str, set[int]] | None:
    out = run_dir(rec["slug"]) / label
    conf = phpunit_config(out, files, source_dir=True)
    clover = out / "clover.xml"
    clover.unlink(missing_ok=True)
    cmd = ["php", "-d", "xdebug.mode=off", "-d", "pcov.enabled=1", "-d", f"pcov.directory={ROOT}/app", "vendor/bin/phpunit",
           "-c", container(conf), f"--coverage-clover={container(clover)}"]
    if methods:
        cmd.append(f"--filter=/::(?:{'|'.join(map(re.escape, methods))})\\b/")
    subprocess.run(EXEC + cmd, capture_output=True, text=True)
    return clover_lines(clover.read_text()) if clover.exists() else None


def boot_lines(rec: dict, base: str) -> dict[str, set[int]]:
    """The app/ lines an empty test on `base` covers: Laravel's boot, which every test of that base pays for."""
    if not base:
        return {}
    name = hashlib.sha1(base.encode()).hexdigest()[:10]
    cache = run_dir(rec["slug"]) / f"boot-{name}.json"
    if cache.exists():
        return {f: set(ls) for f, ls in json.loads(cache.read_text()).items()}
    probe = run_dir(rec["slug"]) / f"boot-{name}" / "BootProbeTest.php"
    probe.parent.mkdir(parents=True, exist_ok=True)
    probe.write_text("<?php\nnamespace DebloatSpeedProbe;\n\n"
                     f"class BootProbeTest extends \\{base.lstrip(chr(92))}\n{{\n"
                     "    public function test_boot(): void\n    {\n        $this->assertTrue(true);\n    }\n}\n")
    found = covered(rec, [str(probe)], [], f"boot-{name}") or {}
    cache.write_text(json.dumps({f: sorted(ls) for f, ls in found.items()}))
    return found


def mutation_lines(r_lines: dict[str, set[int]], boot: dict[str, set[int]]) -> dict[str, list[int]]:
    return {f: sorted(ls - boot.get(f, set())) for f, ls in sorted(r_lines.items())
            if f.startswith("app/") and ls - boot.get(f, set())}


def kill_set(log: dict) -> dict[tuple, dict]:
    out = {}
    for e in log.get("killed", []) + log.get("errored", []):
        m = e["mutator"]
        out[(host(m["originalFilePath"]), m["mutatorName"], m["originalStartLine"],
             hashlib.sha1(e["diff"].encode()).hexdigest()[:10])] = m
    return out


def inconclusive(result: dict | None, log: dict | None, without: list[str]) -> str | None:
    if result and (result.get("mutants") or {}).get("wall_time_limit_seconds"):
        return result["mutants"]["error"]
    if result is None or log is None or "error" in (result.get("mutants") or {"error": 1}):
        return "Infection error"
    if log.get("timeouted"):
        return f"{len(log['timeouted'])} mutants timed out"
    skipped = log.get("stats", {}).get("skippedCount", 0)
    if skipped:
        return f"{skipped} mutants skipped for exceeding the configured time"
    ran = [m for m, res in result.get("methods", {}).items()
           if m not in without and res.get("passed", True) and not res.get("skipped", False)]
    if not ran:
        return "zero test cases ran"
    leaked = [k for k in redundancy.killers(log) if k.split("#")[0] in without]
    if leaked:
        return f"left-out tests credited with a kill: {leaked}"
    return None


def px_cover() -> Path:
    return Path(os.environ["DEBLOAT_PX_COVER"]) if os.environ.get("DEBLOAT_PX_COVER") else redundancy.px_cover_scripts()


def check_side(rec, sources: str, files: list[str], keep: set[str], fqcn: dict[str, str], label: str, lines: Path, threads=1):
    """One check.py run, keeping only the `keep` tests near the mutants. Returns (result, raw infection log)."""
    out = run_dir(rec["slug"]) / "mutation" / label
    shutil.rmtree(out, ignore_errors=True)
    without = sorted(fqcn[t] for t in fqcn if file_of(t) in files and t not in keep)
    cmd = [sys.executable, str(px_cover() / "check.py"), sources, *files, "--out", str(out),
           "--covered-only", "--progress", "--mutation-lines", str(lines),
           "--mutation-timeout", str(MUTATION_SECONDS), "--threads", str(threads),
           "--only", *sorted(fqcn[t] for t in keep)]
    if without:
        cmd += ["--without", *without]
    env = {**os.environ, "PX_COVER_EXEC": os.environ.get("PX_COVER_EXEC", shlex.join(EXEC)), "PX_COVER_ROOT": ROOT}
    subprocess.run(cmd, stdout=subprocess.PIPE, text=True, env=env)
    result = json.loads((out / "result.json").read_text()) if (out / "result.json").exists() else None
    log = json.loads((out / "infection.json").read_text()) if (out / "infection.json").exists() else None
    return result, log, without


def mutation_gate(rec: dict, c: dict, old_rows, new_rows, old_copy: dict[str, str], dests: list[str], threads=1) -> dict:
    """R: the removed or changed tests in their old form. N: their replacements plus named destinations."""
    r = set(c["tests"])
    n = set(c.get("replacements", [])) | set(dests)
    wide = class_wide(old_rows, new_rows)
    r |= {tid(x) for x in old_rows if x["class"] in wide}
    n |= {tid(x) for x in new_rows if x["class"] in wide}
    old_by, new_by = by_tid(old_rows), by_tid(new_rows)
    # The R side runs the old copy of each file; ids map back to the real path so they match the candidate's.
    r_files = sorted({old_copy[file_of(t)] for t in r if file_of(t) in old_copy})
    r_fqcn = {f"{old_copy[file_of(t)]}::{method_of(t)}": f"{x['class']}::{x['method']}" for t, x in old_by.items()
              if file_of(t) in old_copy}
    r_keep = {f"{old_copy[file_of(t)]}::{method_of(t)}" for t in r if file_of(t) in old_copy}
    n_files = sorted({file_of(t) for t in n})
    n_fqcn = {t: f"{x['class']}::{x['method']}" for t, x in new_by.items()}

    r_lines = covered(rec, r_files, sorted({method_of(t) for t in r}), "cover-r") or {}
    boot: dict[str, set[int]] = {}
    for base in {old_by[t]["extends"] for t in r if t in old_by}:
        for f, ls in boot_lines(rec, base).items():
            boot.setdefault(f, set()).update(ls)
    lines = mutation_lines(r_lines, boot)
    sources = list(lines)
    numbers = {"sources": sources, "lines": lines, "timeout_seconds": MUTATION_SECONDS,
               "threads": threads, "r": len(r), "n": len(n)}
    if not sources:
        return {**numbers, "reason": "mutation_inconclusive", "why": "the removed or changed tests cover no app/ line"}
    line_file = run_dir(rec["slug"]) / "mutation-lines.json"
    line_file.write_text(json.dumps(lines))
    scope = f"{sum(map(len, lines.values()))} lines in {len(sources)} source files"
    print(f"mutating {len(sources)} source files: {', '.join(sources)} ({scope}; at most {MUTATION_SECONDS}s per side)", flush=True)
    r_result, r_log, r_without = check_side(rec, ",".join(sources), r_files, r_keep, r_fqcn, "r", line_file, threads)
    why = inconclusive(r_result, r_log, r_without)
    if why:
        detail = f" ({scope})" if ((r_result or {}).get("mutants") or {}).get("wall_time_limit_seconds") else ""
        return {**numbers, "reason": "mutation_inconclusive", "why": f"removed side: {why}{detail}"}
    r_kills = kill_set(r_log)
    useful_kills = [k for k in kill_set({"killed": r_log.get("killed", [])}) if k[2] not in boot.get(k[0], set())]
    numbers["killed_r"] = len(r_kills)
    if not useful_kills:
        return {**numbers, "reason": "mutation_inconclusive",
                "why": "removed side: the removed or changed tests kill no mutant outside boot lines"}
    print(f"mutating {len(sources)} source files for the replacements ({scope})", flush=True)
    n_result, n_log, n_without = check_side(rec, ",".join(sources), n_files, n, n_fqcn, "n", line_file, threads)
    why = inconclusive(n_result, n_log, n_without)
    if why:
        detail = f" ({scope})" if ((n_result or {}).get("mutants") or {}).get("wall_time_limit_seconds") else ""
        return {**numbers, "reason": "mutation_inconclusive", "why": f"replacement side: {why}{detail}"}
    n_kills = kill_set(n_log)
    lost = [{"file": k[0], "mutator": k[1], "line": k[2]} for k in sorted(set(r_kills) - set(n_kills))
            if k[2] not in boot.get(k[0], set())]
    numbers.update(killed_r=len(r_kills), killed_n=len(n_kills), lost=lost)
    return {**numbers, "reason": "lost_kill"} if lost else numbers


@locked
def cmd_gate(a) -> None:
    rec = load(a.slug)
    c = next((x for x in rec["candidates"] if x["id"] == a.id), None)
    if c is None:
        sys.exit(f"no candidate {a.id} in run {a.slug}")
    if c["status"] is not None:
        sys.exit(f"candidate {a.id} is already {c['status']}")
    paths = changes()
    if not reachable():
        restore(paths)
        print(UNREACHABLE, file=sys.stderr)
        sys.exit(5)
    outcome = gate(rec, c, paths, a.threads)
    if outcome is None:  # the container went away mid-gate
        restore(paths)
        print(UNREACHABLE, file=sys.stderr)
        sys.exit(5)
    reason = outcome.pop("reason", None)
    if reason:
        restore(paths)
        c.update(status="rejected", reason=reason, numbers=outcome)
    else:
        files = sorted({p for _, p in paths})
        git("add", "-A", "--", *files)
        tests = ",".join(method_of(t) for t in c["tests"])
        msg = f"test(debloat): {c['lever']} {tests} {outcome['before']:.1f}s -> {outcome['after']:.1f}s"
        git("commit", "-q", "-m", msg)
        sha = git("rev-parse", "HEAD").strip()
        stats = outcome.pop("stats")
        rec["current"]["files"].update(stats)
        rec["current"]["sha"] = sha
        c.update(status="accepted", commit=sha, numbers=outcome)
        if c["lever"] == "delete":
            c["kept_destinations"] = c.get("destinations")
    save(rec)
    before, after = (c["numbers"].get(k) for k in ("before", "after"))
    secs = f", median {before:.2f} s -> {after:.2f} s" if before is not None and after is not None else ""
    print(f"{c['id']} {c['lever']}: {c['status']}{' (' + c['reason'] + ')' if c.get('reason') else ''}{secs}")


def gate(rec: dict, c: dict, paths: list[tuple[str, str]], threads=1) -> dict | None:
    if not paths:
        return {"reason": "no_change", "why": "the candidate changed no file"}
    bad = outside(rec, paths)
    if bad:
        return {"reason": "outside_tests", "paths": bad}
    moved = suite_change(rec, c, paths)
    if moved:
        return {"reason": "suite_changed", "paths": moved}

    touched = sorted({p for _, p in paths if Path(p).exists()})
    old_copy = {}
    side = run_dir(rec["slug"]) / "r-side"
    shutil.rmtree(side, ignore_errors=True)
    for s, p in paths:
        if s != "??":
            copy = side / p
            copy.parent.mkdir(parents=True, exist_ok=True)
            copy.write_text(git("show", f"HEAD:{p}"))
            old_copy[p] = str(copy)
    real = {cp: p for p, cp in old_copy.items()}
    old_rows = [{**x, "file": real[x["file"]]} for x in scan(list(old_copy.values()))]
    dest_files = sorted({file_of(str(d.get("destination"))) for d in c.get("destinations") or [] if isinstance(d, dict)
                         and Path(file_of(str(d.get("destination")))).is_file()})
    new_rows = scan(sorted(set(touched) | set(dest_files)))
    old, new = by_tid(old_rows), by_tid(new_rows)
    if "replacements" not in c:  # a scan candidate: what the squeezer kept in place, plus the methods it added
        c["replacements"] = [x for x in c["tests"] if x in new] + [x for x in new if x not in old and file_of(x) in touched]

    if c["lever"] == "fold":
        why = fold_error(c, old, new)
        if why:
            return {"reason": why}
    if c["lever"] == "merge" and not all(new[t].get("provider_keys") is True for t in c.get("replacements", []) if t in new):
        return {"reason": "provider_unnamed"}
    if c["lever"] == "delete":
        errors = destination_errors(c, old, new)
        if errors:
            return {"reason": "no_destination", "why": "; ".join(errors)}
    if c["lever"] in ("delete", "fold"):
        changed = changed_carriers(c, old, new)
        if changed:
            return {"reason": "carrier_changed", "why": f"assertions changed beyond a message in {', '.join(changed)}"}

    gone = sorted({p for _, p in paths} - set(touched))
    before_runs, runs = [], []
    for pairs in (range(3), range(3, 5)):
        paired = paired_runs(rec, paths, old_copy, touched, c["id"], pairs)
        if paired is None:
            return None
        before_runs, runs = before_runs + paired[0], runs + paired[1]
        red = red_cases(before_runs + runs)
        if red:
            return {"reason": "red", "failing": red}
        stats = file_stats(runs, touched)
        stats.update({f: {"totals": [0.0] * len(runs), "cases": 0, "methods": 0, "lines": 0, "fastest": 0.0} for f in gone})
        before_totals = sum_totals(file_stats(before_runs, sorted(old_copy)), sorted(old_copy))
        after_totals = sum_totals(stats, [*touched, *gone])
        savings = [round(before - after, 4) for before, after in zip(before_totals, after_totals)]
        # ponytail: one lost pair of three may be load, so two more pairs decide; a fixed count, not a sequential test
        if c["lever"] == "merge" or sum(s > 0 for s in savings) != 2:
            break
    numbers = {"before": statistics.median(before_totals), "after": statistics.median(after_totals),
               "before_totals": before_totals, "after_totals": after_totals, "paired_savings": savings}
    if c["lever"] == "merge":
        lines_before = sum(len(Path(cp).read_text().splitlines()) for cp in old_copy.values())
        lines_after = sum(stats[f]["lines"] for f in touched)
        numbers.update(lines_before=lines_before, lines_after=lines_after)
        if lines_after >= lines_before:
            return {**numbers, "reason": "no_line_saving"}
        if numbers["after"] > max(before_totals):
            return {**numbers, "reason": "slower"}
    elif sum(saving <= 0 for saving in savings) > (len(savings) == 5):  # every pair of 3, or 4 of 5
        return {**numbers, "reason": "not_faster"}

    if not reachable():
        return None
    mutation = mutation_gate(rec, c, old_rows, new_rows, old_copy, dest_tests(c, new), threads)
    reason = mutation.pop("reason", None)
    if "why" in mutation:
        numbers["why"] = mutation.pop("why")
    numbers["mutation"] = mutation
    if reason:
        if mutation.get("lost"):
            print(f"lost kills: {lost_text(mutation['lost'])}")
        return {**numbers, "reason": reason}
    print("lost kills: none")
    return {**numbers, "stats": stats}


# ---- verifier and report -------------------------------------------------------------------------------------

def verifier_gaps(rec: dict, results) -> list[str]:
    rows = {r.get("candidate"): r for r in results if isinstance(r, dict)} if isinstance(results, list) else {}
    gaps = []
    for c in rec["candidates"]:
        if c["status"] != "accepted":
            continue
        r = rows.get(c["id"])
        if r is None or r.get("outcome") not in ("agree", "disagree") or not str(r.get("reason", "")).strip():
            gaps.append(f"{c['id']} ({c['lever']} {','.join(method_of(t) for t in c['tests'])}) has no verifier row "
                        "with an outcome and a reason")
        elif c["lever"] == "fold" and r["outcome"] == "disagree" and not str(r.get("quote", "")).strip():
            gaps.append(f"{c['id']} is a fold the verifier disagreed with, and the row quotes no missing assertion")
    return gaps


@locked
def cmd_record_verifier(a) -> None:
    rec = load(a.slug)
    try:
        results = json.loads(Path(a.file).read_text()).get("results")
    except (OSError, ValueError, AttributeError) as e:
        sys.exit(f"record-verifier refused: {a.file} is not a verifier file ({e})")
    gaps = verifier_gaps(rec, results)
    if gaps:
        sys.exit("record-verifier refused:\n" + "\n".join(f"- {g}" for g in gaps))
    rec["verifier"] = {r["candidate"]: r for r in results if isinstance(r, dict) and r.get("candidate")}
    save(rec)
    print(f"verifier recorded: {len(rec['verifier'])} rows")


def totals(stats: dict) -> dict:
    files = list(stats)
    return {"seconds": statistics.median(sum_totals(stats, files)) if files else 0.0,
            "cases": sum(s["cases"] for s in stats.values()), "methods": sum(s["methods"] for s in stats.values()),
            "lines": sum(s["lines"] for s in stats.values()),
            "fastest": min((s["fastest"] for s in stats.values() if s["cases"]), default=0.0)}


def render(rec: dict) -> str:
    before, after = totals(rec["baseline"]["files"]), totals(rec["current"]["files"])
    out = [f"# php-speed: {rec['scope']}", "",
           "Every time here is measured locally in the app container, as the median of 3 runs.", "",
           f"- Median seconds: {before['seconds']:.1f} -> {after['seconds']:.1f}",
           f"- Test cases: {before['cases']} -> {after['cases']}",
           f"- Test methods: {before['methods']} -> {after['methods']}",
           f"- Lines: {before['lines']} -> {after['lines']}", ""]
    floor = after["fastest"] * after["cases"]
    share = floor / after["seconds"] * 100 if after["seconds"] else 0.0
    out += [f"Floor: the fastest test case takes {after['fastest']:.2f} s, times {after['cases']} test cases, is "
            f"{floor:.1f} s of {after['seconds']:.1f} s ({share:.1f}%). That is per-test boot and database setup, "
            "and no test edit removes this cost.", ""]
    if not rec["candidates"]:
        out += ["Nothing changed: no lever found by the scan or the squeezer.", ""]
    accepted = [c for c in rec["candidates"] if c["status"] == "accepted"]
    rejected = [c for c in rec["candidates"] if c["status"] == "rejected"]
    verifier = rec.get("verifier") or {}

    def tests(c):
        return ", ".join(f"`{method_of(t)}`" for t in c["tests"])

    def mutation(n):
        m = n.get("mutation") or {}
        if "killed_r" not in m:
            return ""
        return f"; mutants killed by the removed or changed tests {m['killed_r']}, by the replacements {m['killed_n']}, lost {len(m['lost'])}"
    out += ["## Accepted", ""]
    out += [f"- {c['lever']} {tests(c)}, commit {c['commit'][:10]}: {c['numbers']['before']:.2f} s -> "
            f"{c['numbers']['after']:.2f} s{mutation(c['numbers'])}" for c in accepted] or ["None."]
    out += ["", "## Rejected", ""]
    for c in rejected:
        n = c["numbers"]
        bits = [f"{k} {n[k]:.2f} s" for k in ("before", "after") if isinstance(n.get(k), (int, float))]
        bits += [f"lines {n['lines_before']} -> {n['lines_after']}"] if "lines_before" in n else []
        bits += [f"lost {lost_text(n['mutation']['lost'])}"] if (n.get("mutation") or {}).get("lost") else []
        bits += [str(n[k]) for k in ("why", "paths", "failing") if n.get(k)]
        out.append(f"- {c['lever']} {tests(c)}: {c['reason']}" + (f" ({', '.join(bits)})" if bits else ""))
    if not rejected:
        out.append("None.")
    out += ["", "## Withdrawn", ""]
    out += [f"- {c['lever']} {tests(c)}: {c['status']}, {c['reason']}" for c in rec["candidates"]
            if c["status"] in ("withdrawn", "superseded")] or ["None."]
    out += ["", "## Disputed", ""]
    disputed = [c for c in accepted if verifier.get(c["id"], {}).get("outcome") == "disagree"]
    out += [f"- {c['lever']} {tests(c)}, commit {c['commit'][:10]}: {verifier[c['id']]['reason']}"
            + (f" Missing: `{verifier[c['id']]['quote']}`" if verifier[c['id']].get("quote") else "") for c in disputed] or ["None."]
    out += ["", "## Review", "", rec["branch"], f"git diff {rec['start_sha']}..{rec['branch']}"]
    return "\n".join(out) + "\n"


@locked
def cmd_report(a) -> None:
    rec = load(a.slug)
    if any(c["status"] == "accepted" for c in rec["candidates"]):
        gaps = verifier_gaps(rec, list((rec.get("verifier") or {}).values()))
        if gaps:
            sys.exit("report refused: dispatch debloat:speed-verifier first.\n" + "\n".join(f"- {g}" for g in gaps))
    path = run_dir(a.slug) / "report.md"
    path.write_text(render(rec))
    print(path)


def main() -> None:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("start").add_argument("scope")
    for name in ("propose", "record-verifier"):
        p = sub.add_parser(name)
        p.add_argument("slug")
        p.add_argument("file")
    for name in ("next", "report"):
        sub.add_parser(name).add_argument("slug")
    for name in ("gate", "withdraw"):
        g = sub.add_parser(name)
        g.add_argument("slug")
        g.add_argument("id")
    sub.choices["withdraw"].add_argument("--reason", required=True)
    sub.choices["gate"].add_argument("--threads", type=int, default=1,
                                   help="Infection workers with one Laravel test database each (default: 1)")
    a = ap.parse_args()
    if a.cmd == "gate" and a.threads <= 0:
        ap.error("--threads must be positive")
    {"start": cmd_start, "propose": cmd_propose, "next": cmd_next, "gate": cmd_gate, "withdraw": cmd_withdraw,
     "record-verifier": cmd_record_verifier, "report": cmd_report}[a.cmd](a)


if __name__ == "__main__":
    main()
