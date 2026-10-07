#!/usr/bin/env python3
"""Run PHPUnit, coverage, Infection and Pint for one source file, or several, and print one JSON verdict.

Run from the px-torre-core root (host side). Every PHP command runs inside the app container.

    check.py <source.php>[,<source.php>...] <test.php>... [--baseline FILE] [--out DIR] [--threads N] [--no-mutation] [--without ID...]

With several sources, Infection mutates all of them; `lines` and each method's `new_lines` describe the first one.
"""

import argparse
import codecs
import hashlib
import json
import math
import os
import re
import select
import shlex
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = os.environ.get("PX_COVER_ROOT", "/var/www/html")
EXEC = shlex.split(os.environ.get(
    "PX_COVER_EXEC", "docker compose exec -T -u sail -e XDEBUG_MODE=off laravel.test"))
INFECTION_VERSION = "0.35.6"
STATE = Path("storage/coverage/px-cover")  # gitignored by the repo, mounted in the container
COV_NS = "{https://schema.phpunit.de/coverage/1.0}"
KILLER = re.compile(r"There w(?:as|ere) \d+ (?:failure|error)s?:\s+\d+\) ([\w\\]+::\w+)")
SNAKE = re.compile(r"^test_[a-z0-9_]+$")
HEARTBEAT_SECONDS = 15


def container_path(host_rel: str) -> str:
    return f"{ROOT}/{host_rel}"


def host_path(path: str) -> str:
    return path[len(ROOT) + 1:] if path.startswith(ROOT + "/") else path


def method_id(test_id: str) -> str:
    """'Tests\\X::test_a#data set' or 'Tests\\X::test_a with data set "x"' -> 'Tests\\X::test_a'."""
    return re.split(r"#| with data set ", test_id, maxsplit=1)[0].strip()


def parse_clover(xml: str, source: str) -> tuple[list[int], list[int]]:
    """(executable lines, covered lines) of `source` (host-relative path)."""
    for f in ET.fromstring(xml).iter("file"):
        if host_path(f.get("name", "")) == source:
            stmts = [ln for ln in f.iter("line") if ln.get("type") == "stmt"]
            return (sorted(int(ln.get("num")) for ln in stmts),
                    sorted(int(ln.get("num")) for ln in stmts if int(ln.get("count")) > 0))
    return [], []


def parse_coverage_xml(xml: str) -> dict[str, set[int]]:
    """Per test method, the lines it covers, from PHPUnit's XML coverage file of the source."""
    per_method: dict[str, set[int]] = {}
    for line in ET.fromstring(xml).iter(f"{COV_NS}line"):
        for c in line.iter(f"{COV_NS}covered"):
            per_method.setdefault(method_id(c.get("by")), set()).add(int(line.get("nr")))
    return per_method


def parse_junit(xml: str) -> dict[str, dict]:
    """Per test method: passed (every data set passed) and the first failure message."""
    methods: dict[str, dict] = {}
    for case in ET.fromstring(xml).iter("testcase"):
        mid = method_id(f"{case.get('class')}::{case.get('name')}")
        m = methods.setdefault(mid, {"passed": True, "skipped": True, "failure": None})
        bad = case.find("failure") if case.find("failure") is not None else case.find("error")
        if bad is not None:
            m["passed"] = False
            m["failure"] = m["failure"] or (bad.text or bad.get("message") or "")[:1500]
        if case.find("skipped") is None:
            m["skipped"] = False
    return methods


def mutant_key(entry: dict) -> str:
    mut = entry["mutator"]
    digest = hashlib.sha1(entry["diff"].encode()).hexdigest()[:10]
    return f"{mut['mutatorName']}:{mut['originalStartLine']}:{digest}"


def summarize_infection(log: dict) -> dict:
    killed = {}
    for e in log.get("killed", []):
        hit = KILLER.search(e.get("processOutput", ""))
        killed[mutant_key(e)] = method_id(hit.group(1)) if hit else None
    def brief(e):
        return {"key": mutant_key(e), "line": e["mutator"]["originalStartLine"],
                "mutator": e["mutator"]["mutatorName"], "diff": e["diff"]}
    return {
        "killed": killed,
        "escaped": [brief(e) for e in log.get("escaped", []) + log.get("timeouted", [])],
        "uncovered": [brief(e) for e in log.get("uncovered", [])],
        "msi": log.get("stats", {}).get("msi"),
    }


def drop_failing(xml: str, failing: set[str]) -> str:
    """Remove tests from the coverage file so Infection never runs them against a mutant: failing tests,
    and the ones a leave-one-out run sets aside. An id with `#` names one data set, without it the whole method."""
    ET.register_namespace("", COV_NS[1:-1])
    tree = ET.fromstring(xml)
    for line in tree.iter(f"{COV_NS}line"):
        for c in list(line):
            if c.get("by") in failing or method_id(c.get("by", "")) in failing:
                line.remove(c)
    return ET.tostring(tree, encoding="unicode", xml_declaration=True)


def restrict_coverage(directory: Path, allowed: dict[str, list[int]]) -> None:
    ET.register_namespace("", COV_NS[1:-1])
    project = ET.parse(directory / "index.xml").getroot().find(f"{COV_NS}project")
    if project is None or not project.get("source"):
        raise ValueError("coverage index has no project source")
    for entry in project.iter(f"{COV_NS}file"):
        href = entry.get("href")
        if not href:
            raise ValueError("coverage index file has no href")
        source = host_path(str(Path(project.get("source")) / href.removesuffix(".xml")))
        selected = set(allowed.get(source, []))
        path = directory / href
        tree = ET.parse(path)
        for coverage in tree.iter(f"{COV_NS}coverage"):
            for line in list(coverage):
                if int(line.get("nr")) not in selected:
                    coverage.remove(line)
        # Infection's method ranges can mark pruned code as covered.
        for method in tree.iter(f"{COV_NS}method"):
            if not any(int(method.get("start")) <= n <= int(method.get("end")) for n in selected):
                method.set("coverage", "0")
        tree.write(path, xml_declaration=True)


def conventions(test_file: str, text: str) -> list[str]:
    problems = []
    if not re.search(r"^\s+use\s+[\\\w]*DisableModelObserver\s*;", text, re.M):
        problems.append(f"{test_file}: class does not use Tests\\Traits\\DisableModelObserver")
    for name in re.findall(r"function\s+(test\w*)\s*\(", text):
        if not SNAKE.match(name):
            problems.append(f"{test_file}: {name} is not test_snake_case")
    return problems


def status(m: dict, scored: bool) -> str:
    """A test stays only if it kills a mutant the baseline tests let survive: it is proven to fail
    against broken code, and it catches something the suite did not."""
    if not m["passed"]:
        return "failing"
    if m["skipped"]:
        return "skipped"
    if not scored:
        return "unscored"
    return "accepted" if m["new_kills"] else "no_new_kills"


def verdict(source, tests, junit, per_method_lines, clover, infection, baseline) -> dict:
    executable, covered = clover
    base_lines = set(baseline.get("lines", {}).get("covered", []))
    base_kills = {k for k, v in baseline.get("mutants", {}).get("killed", {}).items()}
    kills = (infection or {}).get("killed", {})
    methods = {}
    for mid, res in junit.items():
        lines = per_method_lines.get(mid, set())
        own = [k for k, by in kills.items() if by == mid]
        m = {**res, "new_lines": sorted(lines - base_lines), "kills": len(own),
             "new_kills": len([k for k in own if k not in base_kills])}
        m["status"] = status(m, scored=bool(infection) and "error" not in infection)
        methods[mid] = m
    return {
        "source": source, "tests": tests,
        "lines": {"executable": executable, "covered": covered,
                  "uncovered": sorted(set(executable) - set(covered) - base_lines)},
        "methods": methods,
        "mutants": infection,
        "open_mutants": [e for e in (infection or {}).get("escaped", []) + (infection or {}).get("uncovered", [])
                         if e["key"] not in base_kills],
    }


def run(cmd: list[str], progress: bool = False) -> subprocess.CompletedProcess:
    if not progress:
        return subprocess.run(EXEC + cmd, capture_output=True, text=True)
    started = time.monotonic()
    print("Infection running: 0s elapsed", file=sys.stderr, flush=True)
    chunks = []
    decoder = codecs.getincrementaldecoder("utf-8")(errors="replace")
    with subprocess.Popen(EXEC + cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT) as process:
        next_heartbeat = started + HEARTBEAT_SECONDS
        while True:
            ready, _, _ = select.select([process.stdout], [], [], max(0, next_heartbeat - time.monotonic()))
            if ready:
                data = os.read(process.stdout.fileno(), 65536)
                chunk = decoder.decode(data, final=not data)
                chunks.append(chunk)
                print(chunk, end="", file=sys.stderr, flush=True)
                if not data:
                    break
            now = time.monotonic()
            if now >= next_heartbeat:
                print(f"\nInfection running: {now - started:.0f}s elapsed", file=sys.stderr, flush=True)
                next_heartbeat = now + HEARTBEAT_SECONDS
        return subprocess.CompletedProcess(EXEC + cmd, process.wait(), "".join(chunks), "")


def write_phpunit_config(out: Path, sources: list[str], tests: list[str]) -> None:
    """The repo's phpunit.xml with absolute paths, our tests as the only suite, our sources as the only sources."""
    tree = ET.parse("phpunit.xml")
    r = tree.getroot()
    r.set("bootstrap", container_path("vendor/autoload.php"))
    r.set("cacheDirectory", container_path(".phpunit.cache"))
    for tag in ("testsuites", "source"):
        for el in r.findall(tag):
            r.remove(el)
    suite = ET.SubElement(ET.SubElement(r, "testsuites"), "testsuite", name="px-cover")
    for t in tests:
        ET.SubElement(suite, "file").text = container_path(t)
    include = ET.SubElement(ET.SubElement(r, "source"), "include")
    for s in sources:
        ET.SubElement(include, "file").text = container_path(s)
    tree.write(out / "phpunit.xml")


def ensure_infection() -> str:
    phar = STATE / f"infection-{INFECTION_VERSION}.phar"
    if not phar.exists():
        url = f"https://github.com/infection/infection/releases/download/{INFECTION_VERSION}/infection.phar"
        # --create-dirs: a caller with its own --out (debloat) never creates STATE
        got = run(["curl", "-sSfL", "--create-dirs", "-o", container_path(str(phar)), url])
        if got.returncode:
            sys.exit(f"could not download Infection: {got.stderr.strip()}")
    return container_path(str(phar))


def prepare_parallel_databases(out: Path, threads: int) -> str | None:
    """Use TestCase setup so the repo's migrations and seeders stay authoritative."""
    scripts = Path(__file__).resolve().parent
    probe = out / "ParallelDatabaseProbeTest.php"
    probe.write_text((scripts / "ParallelDatabaseProbeTest.php").read_text())
    tree = ET.parse(out / "phpunit.xml")
    root = tree.getroot()
    root.remove(root.find("testsuites"))
    suite = ET.SubElement(ET.SubElement(root, "testsuites"), "testsuite", name="parallel-database")
    ET.SubElement(suite, "file").text = container_path(str(probe))
    php = root.find("php")
    if php is None:
        php = ET.SubElement(root, "php")
    for entry in list(php):
        if entry.get("name") in ("LARAVEL_PARALLEL_TESTING", "TEST_TOKEN"):
            php.remove(entry)
    ET.SubElement(php, "server", name="LARAVEL_PARALLEL_TESTING", value="1", force="true")
    token = ET.SubElement(php, "server", name="TEST_TOKEN", value="1", force="true")
    config = out / "parallel-phpunit.xml"
    for n in range(1, threads + 1):
        token.set("value", str(n))
        tree.write(config)
        print(f"Preparing Infection database {n}/{threads}", file=sys.stderr, flush=True)
        prepared = run(["php", "vendor/bin/phpunit", "-c", container_path(str(config)), "--do-not-cache-result"])
        if prepared.returncode:
            return f"parallel database {n} preparation failed: {(prepared.stdout + prepared.stderr)[-3000:]}"

    tree = ET.parse(out / "phpunit.xml")
    root = tree.getroot()
    bootstrap = out / "parallel-bootstrap.php"
    autoload = root.get("bootstrap").replace("\\", "\\\\").replace("'", "\\'")
    bootstrap.write_text(f"<?php\nrequire '{autoload}';\n"
                         "// Each worker database was migrated and seeded before Infection started.\n"
                         "Illuminate\\Foundation\\Testing\\RefreshDatabaseState::$migrated = true;\n")
    root.set("bootstrap", container_path(str(bootstrap)))
    php = root.find("php")
    if php is None:
        php = ET.SubElement(root, "php")
    for entry in list(php):
        if entry.get("name") in ("LARAVEL_PARALLEL_TESTING", "TEST_TOKEN"):
            php.remove(entry)
    ET.SubElement(php, "server", name="LARAVEL_PARALLEL_TESTING", value="1", force="true")
    tree.write(out / "phpunit.xml")
    return None


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("source", help="one path, or a comma list passed as is to Infection's --filter")
    ap.add_argument("tests", nargs="+")
    ap.add_argument("--baseline", help="a previous check.py result for the same source")
    ap.add_argument("--out", help="run directory under storage/coverage/px-cover/")
    ap.add_argument("--threads", type=int, default=1,
                    help="Infection workers; values above 1 prepare an isolated Laravel database per worker")
    ap.add_argument("--no-mutation", action="store_true")
    ap.add_argument("--only", nargs="+", default=[], metavar="CLASS::METHOD",
                    help="collect coverage only for these methods, including every data set")
    ap.add_argument("--covered-only", action="store_true", help="do not generate uncovered mutants")
    ap.add_argument("--progress", action="store_true", help="stream Infection progress and a heartbeat to stderr")
    ap.add_argument("--mutation-lines", metavar="JSON", help="mutate only covered lines in this source-to-lines map")
    ap.add_argument("--mutation-timeout", type=int, metavar="SECONDS",
                    help="cap Infection wall time with GNU timeout inside the app container")
    ap.add_argument("--without", nargs="*", default=[], metavar="CLASS::METHOD[#DATASET]",
                    help="keep these tests away from every mutant, to see which kills only they make")
    a = ap.parse_args()
    if a.threads <= 0:
        ap.error("--threads must be positive")
    if a.mutation_timeout is not None and a.mutation_timeout <= 0:
        ap.error("--mutation-timeout must be positive")
    allowed = json.loads(Path(a.mutation_lines).read_text()) if a.mutation_lines else None

    sources = a.source.split(",")
    if not Path("phpunit.xml").exists() or not all(Path(s).exists() for s in sources):
        sys.exit("run from the px-torre-core root, with a source path relative to it")
    if run(["php", "-r", "echo 1;"]).returncode:
        sys.exit("app container not reachable: start Sail (vendor/bin/sail up -d) or set PX_COVER_EXEC")

    out = Path(a.out or STATE / Path(sources[0]).stem)
    out.mkdir(parents=True, exist_ok=True)
    co = container_path(str(out))
    baseline = json.loads(Path(a.baseline).read_text()) if a.baseline else {}

    write_phpunit_config(out, sources, a.tests)
    unit_cmd = ["php", "-d", "pcov.enabled=1", "-d", f"pcov.directory={ROOT}/app", "vendor/bin/phpunit",
                "-c", f"{co}/phpunit.xml", f"--coverage-xml={co}/coverage-xml",
                f"--log-junit={co}/junit.xml", f"--coverage-clover={co}/clover.xml"]
    if a.only:
        unit_cmd.append("--filter=/^(?:" + "|".join(map(re.escape, a.only)) + ")(?:$| with data set |#)/")
    unit = run(unit_cmd)
    if not (out / "junit.xml").exists():
        print(json.dumps({"source": a.source, "tests": a.tests, "error": "phpunit did not run",
                          "output": (unit.stdout + unit.stderr)[-3000:]}, indent=1))
        sys.exit(1)

    junit = parse_junit((out / "junit.xml").read_text())
    cov_files = sorted((out / "coverage-xml").rglob("*.php.xml"))  # nested when sources sit in different folders
    first = next((f for f in cov_files if f.name == f"{Path(sources[0]).name}.xml"), cov_files[0])
    per_method_lines = parse_coverage_xml(first.read_text())
    clover = parse_clover((out / "clover.xml").read_text(), sources[0])

    infection = None
    if not a.no_mutation:
        failing = {m for m, r in junit.items() if not r["passed"]} | set(a.without)
        for f in cov_files if failing else []:
            f.write_text(drop_failing(f.read_text(), failing))
        if allowed is not None:
            restrict_coverage(out / "coverage-xml", allowed)
        (out / "infection.json5").write_text(json.dumps({
            "source": {"directories": sorted({container_path(str(Path(s).parent)) for s in sources})},
            # Infection checks class-level JUnit times against this limit,
            # even with --only-covering-test-cases.
            "timeout": max(10, math.ceil(2 * sum(float(c.get("time", "0"))
                                                 for c in ET.parse(out / "junit.xml").iter("testcase")) + 5)),
            "phpUnit": {"configDir": co},
            "tmpDir": f"{co}/tmp",
            "logs": {"json": f"{co}/infection.json"},
            "mutators": {"@default": True},
        }, indent=1))
        (out / "infection.json").unlink(missing_ok=True)
        mut_cmd = ["php", ensure_infection(), f"--configuration={co}/infection.json5", f"--coverage={co}",
                   "--skip-initial-tests", f"--filter={a.source}", "--only-covering-test-cases",
                   f"--threads={a.threads}", "--force-progress" if a.progress else "--no-progress", "--no-interaction"]
        if a.covered_only or allowed is not None:
            mut_cmd.append("--max-timeouts=0")
        else:
            mut_cmd.append("--with-uncovered")
        if a.mutation_timeout is not None:
            mut_cmd = ["timeout", "--signal=TERM", "--kill-after=5s", f"{a.mutation_timeout}s", *mut_cmd]
        preparation_error = prepare_parallel_databases(out, a.threads) if a.threads > 1 else None
        if a.threads > 1:
            mut_cmd = ["env", "LARAVEL_PARALLEL_TESTING=1", *mut_cmd]
        mut = run(mut_cmd, progress=a.progress) if preparation_error is None else None
        if preparation_error:
            infection = {"error": preparation_error}
        elif a.mutation_timeout is not None and mut.returncode in (124, 137):
            infection = {"error": f"Infection exceeded {a.mutation_timeout}s wall-time limit",
                         "wall_time_limit_seconds": a.mutation_timeout}
        elif (out / "infection.json").exists():
            infection = summarize_infection(json.loads((out / "infection.json").read_text()))
        else:
            infection = {"error": (mut.stdout + mut.stderr)[-3000:]}

    result = verdict(a.source, a.tests, junit, per_method_lines, clover, infection, baseline)
    lint = run(["vendor/bin/pint", "--test", *a.tests])
    result["lint"] = {"ok": lint.returncode == 0, "output": "" if lint.returncode == 0 else lint.stdout[-1500:]}
    result["conventions"] = [p for t in a.tests for p in conventions(t, Path(t).read_text())]
    (out / "result.json").write_text(json.dumps(result, indent=1))
    print(json.dumps(result, indent=1))


if __name__ == "__main__":
    main()
