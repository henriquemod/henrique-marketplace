"""Proofs for speed.py. Every test runs the command as a subprocess in a throwaway git repo. The app container is a
stub script (DEBLOAT_EXEC) that answers the probe, PHPUnit timing and coverage runs and the scan from a scenario
file, and px-cover's check.py is a stub too (DEBLOAT_PX_COVER), so no container is needed."""

import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import speed

SKILL_DIR = Path(__file__).resolve().parents[1]
PLUGIN = SKILL_DIR.parents[1]

STUB_EXEC = r'''
import json, os, subprocess, sys, xml.etree.ElementTree as ET
from pathlib import Path
from xml.sax.saxutils import quoteattr
root, args = os.environ["DEBLOAT_ROOT"], sys.argv[1:]
scenario = json.loads(Path(os.environ["STUB_SCENARIO"]).read_text())
log = Path(os.environ["STUB_LOG"])
def host(p): return p[len(root) + 1:] if p.startswith(root + "/") else p
def arg(prefix): return next(a.split("=", 1)[1] for a in args if a.startswith(prefix))
def record(entry):
    with log.open("a") as f: f.write(json.dumps(entry) + "\n")
def calls(kind): return [json.loads(l) for l in log.read_text().splitlines() if json.loads(l)["kind"] == kind] if log.exists() else []
if (Path(os.environ["STUB_SCENARIO"]).parent / "down").exists():
    sys.stderr.write("Error response from daemon: container px-app is not running\n"); sys.exit(1)
if args[:2] == ["php", "-r"]:
    print(1); sys.exit(0)
if any(a.endswith("scan.php") for a in args):
    rows = []
    for f in [l.strip() for l in sys.stdin if l.strip()]:
        if "/r-side/" in f:
            real = f.split("/r-side/", 1)[1]
            found = scenario.get("old_scan", {}).get(real, scenario["scan"].get(real, []))
        else:
            found = scenario["scan"].get(f, [])
        rows += [{**r, "file": f} for r in found]
    print(json.dumps(rows)); sys.exit(0)
if "vendor/bin/phpunit" in args:
    conf = host(args[args.index("-c") + 1])
    files = [host(e.text) for e in ET.parse(conf).getroot().iter("file")]
    if any(a.startswith("--coverage-clover=") for a in args):
        record({"kind": "cover", "files": files, "args": args})
        lines = scenario.get("boot" if any("BootProbe" in f for f in files) else "covered", {})
        body = "".join(f'<file name="{root}/{f}">' + "".join(f'<line num="{n}" type="stmt" count="1"/>' for n in ns) + "</file>"
                       for f, ns in lines.items())
        Path(host(arg("--coverage-clover="))).write_text(f"<coverage><project>{body}</project></coverage>")
        sys.exit(0)
    contents = {f: Path(f).read_text() for f in files}
    at_head = all(subprocess.run(["git", "show", f"HEAD:{f}"], capture_output=True, text=True).stdout == contents[f] for f in files)
    side = "before" if at_head else "after"
    runs = scenario.get("before_junit", scenario["junit"][:3]) if at_head else scenario.get("after_junit", scenario["junit"][-3:])
    n = sum(c.get("side") == side for c in calls("junit"))
    record({"kind": "junit", "side": side, "files": files, "args": args, "contents": contents})
    if scenario.get("down_side") == side:
        (Path(os.environ["STUB_SCENARIO"]).parent / "down").write_text("")
        sys.exit(1)
    cases = runs[n % len(runs)]
    body = ""
    for f, cls, name, time, ok in cases:
        if f in files:
            body += f'<testcase name={quoteattr(name)} class="{cls}" file="{root}/{f}" time="{time}">' + {True: "", "error": "<error>boom</error>"}.get(ok, "<failure>boom</failure>") + "</testcase>"
    Path(host(arg("--log-junit="))).write_text(f'<testsuites><testsuite name="all">{body}</testsuite></testsuites>')
    sys.exit(0)
sys.exit(f"stub exec: unexpected {args}")
'''

STUB_CHECK = r'''
import json, os, sys
from pathlib import Path
args = sys.argv[1:]
out = Path(args[args.index("--out") + 1])
without = args[args.index("--without") + 1:] if "--without" in args else []
files = args[1:args.index("--out")]
side = "r" if any("/r-side/" in f for f in files) else "n"
with Path(os.environ["STUB_LOG"]).open("a") as f:
    f.write(json.dumps({"kind": "check", "side": side, "sources": args[0], "files": files, "without": without, "args": args,
                        "lines": json.loads(Path(args[args.index("--mutation-lines") + 1]).read_text()) if "--mutation-lines" in args else None,
                        "timeout": args[args.index("--mutation-timeout") + 1] if "--mutation-timeout" in args else None,
                        "contents": {p: Path(p).read_text() for p in files}}) + "\n")
spec = json.loads(Path(os.environ["STUB_SCENARIO"]).read_text()).get("check", {}).get(side, {})
out.mkdir(parents=True, exist_ok=True)
(out / "result.json").write_text(json.dumps(spec.get("result", {"mutants": {"killed": {}}, "methods": {"Tests\\Kept::test_k": {}}})))
default_kill = {"mutator": {"mutatorName": "Plus", "originalFilePath": "ROOT/app/A.php", "originalStartLine": 3},
                "diff": "-3\n+3", "processOutput": ""}
log = json.dumps(spec.get("log", {"killed": [default_kill], "errored": [], "timeouted": []}))
(out / "infection.json").write_text(log.replace("ROOT/", os.environ["DEBLOAT_ROOT"] + "/"))
print(spec.get("progress", ""), file=sys.stderr, flush=True)
'''

X = "tests/Unit/XTest.php"
XC = "Tests\\Unit\\XTest"
BASE = [10.0, 10.4, 10.2]
FASTER = [9.8, 9.9, 9.95]


def t(file, method):
    return f"{file}::{method}"


def row(method, line, file=X, cls=XC, **facts):
    tokens = [f"{method}-{i}" for i in range(12)]
    return {"class": cls, "method": method, "file": file, "line": line, "end": line + 3, "extends": "Tests\\TestCase",
            "traits": [], "setup_hash": "s1", "observer_trait": True, "setup_props": [], "reads_props": [], "db": True,
            "http": 1, "sleeps": False, "assert_calls": [], "entry_points": [], "provider_keys": None,
            "struct_tokens": tokens, **facts}


def asserting(text, on="this", message=True):
    return {"name": re.match(r"\$\w+->(\w+)", text)[1], "on": on, "message": message, "text": text}


def mutant(line, file="app/A.php", mutator="Plus", diff=None, killer=""):
    return {"mutator": {"mutatorName": mutator, "originalFilePath": f"ROOT/{file}", "originalStartLine": line},
            "diff": diff or f"-{line}\n+{line}", "processOutput": killer}


class SpeedCase(unittest.TestCase):
    def setUp(self):
        tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, tmp, True)
        self.tmp, self.repo = tmp, tmp / "repo"
        self.repo.mkdir()
        (tmp / "exec.py").write_text(STUB_EXEC)
        (tmp / "pxcover").mkdir()
        (tmp / "pxcover" / "check.py").write_text(STUB_CHECK)
        self.write("phpunit.xml", '<phpunit><testsuites>'
                   '<testsuite name="Unit"><directory suffix="Test.php">./tests/Unit</directory></testsuite>'
                   '<testsuite name="Feature"><directory suffix="Test.php">./tests/Feature</directory></testsuite>'
                   '</testsuites></phpunit>')
        self.write(".gitignore", "storage/coverage/\n")
        self.write(X, "".join(f"line {i}\n" for i in range(1, 21)))
        self.write("app/A.php", "<?php\n")
        self.git("init", "-q", "-b", "main")
        for k, v in (("user.name", "t"), ("user.email", "t@t"), ("commit.gpgsign", "false")):
            self.git("config", k, v)
        self.commit_all("init")
        subprocess.run(["git", "init", "-q", "--bare", str(tmp / "origin.git")], check=True, capture_output=True)
        self.git("remote", "add", "origin", str(tmp / "origin.git"))
        self.git("push", "-q", "origin", "main")
        self.scenario = {"scan": {X: [row("test_a", 5), row("test_b", 10), row("test_c", 15)]},
                         "junit": self.timing(*BASE), "covered": {"app/A.php": [3]}, "boot": {}}

    # ---- helpers -----------------------------------------------------------------------------------------

    def write(self, path, text):
        p = self.repo / path
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text)

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, check=True, capture_output=True, text=True).stdout

    def commit_all(self, msg):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", msg)

    def timing(self, *totals, file=X, cls=XC, names=("test_a", "test_b", "test_c"), fail=(), error=()):
        """One run per total; the total is split evenly over the cases. `fail` and `error` list (run index, name)."""
        return [[[file, cls, n, round(total / len(names), 6), "error" if (i, n) in error else (i, n) not in fail]
                 for n in names] for i, total in enumerate(totals)]

    def speed(self, *args):
        (self.tmp / "scenario.json").write_text(json.dumps(self.scenario))
        return subprocess.run([sys.executable, speed.__file__, *args], cwd=self.repo, capture_output=True, text=True,
                              env={**os.environ, "DEBLOAT_EXEC": f"{sys.executable} {self.tmp / 'exec.py'}",
                                   "DEBLOAT_ROOT": str(self.repo), "DEBLOAT_PX_COVER": str(self.tmp / "pxcover"),
                                   "PX_COVER_EXEC": "unused", "STUB_SCENARIO": str(self.tmp / "scenario.json"),
                                   "STUB_LOG": str(self.tmp / "calls.log")})

    def ok(self, *args):
        got = self.speed(*args)
        self.assertEqual(got.returncode, 0, got.stdout + got.stderr)
        return got

    def start(self, scope=X):
        self.scenario["before_junit"] = self.scenario["junit"][:3]
        return self.ok("start", scope).stdout.split("\n")[-3]

    def record(self, slug="x-test"):
        return json.loads((self.repo / "storage/coverage/debloat/speed" / slug / "run.json").read_text())

    def edit_record(self, fn, slug="x-test"):
        path = self.repo / "storage/coverage/debloat/speed" / slug / "run.json"
        rec = json.loads(path.read_text())
        fn(rec)
        path.write_text(json.dumps(rec))

    def propose(self, *candidates, slug="x-test"):
        (self.tmp / "candidates.json").write_text(json.dumps({"candidates": list(candidates)}))
        return self.speed("propose", slug, str(self.tmp / "candidates.json"))

    def next_candidate(self, slug="x-test"):
        out = self.ok("next", slug).stdout.strip()
        return None if out == "none" else json.loads(out)

    def calls(self, kind):
        log = self.tmp / "calls.log"
        return [json.loads(line) for line in log.read_text().splitlines() if json.loads(line)["kind"] == kind] if log.exists() else []

    def candidate(self, cid, slug="x-test"):
        return next(c for c in self.record(slug)["candidates"] if c["id"] == cid)

    def apply(self, after=FASTER, rows=None, extra=None, before=None):
        """The squeezer's edit: the target changes, the scan sees `rows`, and the gate's runs time `after`."""
        self.scenario["old_scan"] = {X: self.scenario["scan"][X]}
        self.scenario["before_junit"] = self.timing(*(before if before is not None else self.record()["current"]["files"][X]["totals"]))
        if rows is not None:
            self.scenario["scan"] = {**self.scenario["scan"], X: rows}
        self.scenario["junit"] = self.scenario["junit"] + (self.timing(*after) if after else [])
        self.write(X, (self.repo / X).read_text() + "// squeezed\n")
        for path, text in (extra or {}).items():
            self.write(path, text)

    def gate(self, cid, slug="x-test"):
        got = self.ok("gate", slug, cid)
        return self.candidate(cid, slug), got.stdout

    def push_down(self, method="test_a", replacement=None):
        return {"lever": "push_down", "tests": [t(X, method)], "replacements": [t(X, replacement or method)]}

    def status(self):
        return self.git("status", "--porcelain")


# ---- a squeezed file on a local branch ---------------------------------------------------------------------

class StartTest(SpeedCase):
    def test_start_creates_kebab_branch_from_head(self):
        head = self.git("rev-parse", "HEAD").strip()
        self.start()
        self.assertEqual(self.git("branch", "--show-current").strip(), "debloat/speed-x-test")
        self.assertEqual(self.git("rev-parse", "debloat/speed-x-test").strip(), head)
        self.assertEqual(self.record()["start_sha"], head)

    def test_dirty_tree_exits_3_and_creates_no_branch(self):
        self.write(X, "changed\n")
        got = self.speed("start", X)
        self.assertEqual(got.returncode, 3)
        self.assertIn(X, got.stderr)
        self.assertEqual(self.git("branch", "--list", "debloat/*"), "")

    def test_existing_branch_resumes_with_untried_candidates(self):
        self.scenario["scan"][X] = [row(m, 5 * i, sleeps=True) for i, m in enumerate(("test_a", "test_b", "test_c"), 1)]
        self.start()

        def outcomes(rec):
            rec["candidates"][0].update(status="accepted", commit="abc", numbers={})
            rec["candidates"][1].update(status="rejected", reason="red", numbers={})
        self.edit_record(outcomes)
        self.git("switch", "-q", "main")

        self.start()

        self.assertEqual(self.git("branch", "--show-current").strip(), "debloat/speed-x-test")
        self.assertEqual(self.next_candidate()["id"], "c03")

    def test_baseline_records_median_of_three_runs_and_file_counts(self):
        names = ("test_a", 'test_b with data set "one"', 'test_b with data set "two"')
        self.scenario["junit"] = [[[X, XC, n, time, True] for n, time in zip(names, times)]
                                  for times in ((0.3, 1, 1), (0.1, 1, 1), (0.2, 1, 1))]
        self.start()

        runs = self.calls("junit")
        self.assertEqual(len(runs), 3)
        for run in runs:
            self.assertTrue(any(a.startswith("--log-junit=") for a in run["args"]))
        base = self.record()["baseline"]
        self.assertEqual(base["cases"][f"{XC}::test_a"]["median"], 0.2)
        self.assertEqual({k: base["files"][X][k] for k in ("cases", "methods", "lines")}, {"cases": 3, "methods": 2, "lines": 20})

    def test_red_baseline_exits_4_and_edits_nothing(self):
        head = self.git("rev-parse", "HEAD").strip()
        self.scenario["junit"] = self.timing(*BASE, fail={(0, "test_b"), (1, "test_b"), (2, "test_b")})
        got = self.speed("start", X)
        self.assertEqual(got.returncode, 4)
        self.assertIn(f"{XC}::test_b", got.stderr)
        self.assertEqual(self.status(), "")
        self.assertEqual(self.git("rev-parse", "HEAD").strip(), head)
        self.assertEqual(self.git("log", "--oneline", f"{head}..", "--branches=debloat/*"), "")

    def test_an_erroring_case_in_the_baseline_counts_as_red(self):
        self.scenario["junit"] = self.timing(*BASE, error={(2, "test_a")})
        got = self.speed("start", X)
        self.assertEqual(got.returncode, 4)
        self.assertIn(f"{XC}::test_a", got.stderr)

    def test_one_red_run_of_three_counts_as_red(self):
        self.scenario["junit"] = self.timing(*BASE, fail={(1, "test_c")})
        got = self.speed("start", X)
        self.assertEqual(got.returncode, 4)
        self.assertIn(f"{XC}::test_c", got.stderr)


class PathGateTest(SpeedCase):
    def test_path_gate_rejects_every_path_outside_tests(self):
        outside = ["app/X.php", "tests/TestCase.php", "tests/Traits/T.php", "tests/Helper.php", "phpunit.xml",
                   "composer.json", ".github/workflows/x.yml"]
        for p in outside:
            if not (self.repo / p).exists():
                self.write(p, "original\n")
        self.commit_all("shared files")
        self.start()
        for i, p in enumerate(outside):
            with self.subTest(path=p):
                self.propose(self.push_down(f"test_{i}"))
                self.apply(after=None)
                self.write(p, (self.repo / p).read_text() + "touched\n")
                c, _ = self.gate(f"c{i + 1:02d}")
                self.assertEqual((c["status"], c["reason"]), ("rejected", "outside_tests"))
                self.assertIn(p, c["numbers"]["paths"])
                self.assertEqual(self.status(), "")

    def test_path_gate_passes_the_target_and_a_new_test_file(self):
        self.start()
        self.propose(self.push_down())
        self.apply(extra={"tests/Unit/NewTest.php": "<?php\n"})
        c, _ = self.gate("c01")
        self.assertNotEqual(c.get("reason"), "outside_tests")
        self.assertEqual(c["status"], "accepted")


class OrderTest(SpeedCase):
    def test_candidates_are_tried_in_lever_order(self):
        self.start()
        shuffled = ["merge", "sleep", "fixture", "observers", "push_down", "move", "fold", "delete"]
        self.edit_record(lambda rec: rec["candidates"].extend(
            {"id": f"c{i + 1:02d}", "source": "squeezer", "status": None, "lever": lv, "tests": [t(X, f"test_{lv}")]}
            for i, lv in enumerate(shuffled)))

        tried = []
        while (c := self.next_candidate()) is not None:
            tried.append(c["lever"])
            open_speed = [x for x in self.record()["candidates"] if x["status"] is None and x["lever"] != "merge"]
            if c["lever"] == "merge":
                self.assertEqual(open_speed, [])
            self.edit_record(lambda rec: next(x for x in rec["candidates"] if x["id"] == c["id"]).update(
                status="rejected", reason="red", numbers={}))

        self.assertEqual(tried, ["delete", "fold", "move", "push_down", "observers", "fixture", "sleep", "merge"])


class ScanCandidatesTest(SpeedCase):
    def test_scan_does_not_move_a_test_with_database_setup(self):
        self.scenario["scan"][X] = [row("test_a", 5, db=False, http=0, setup_db=True)]

        self.start()

        self.assertEqual(self.record()["candidates"], [])

    def test_scan_facts_yield_observers_fixture_move_and_sleep_candidates(self):
        other, oc = "tests/Unit/OtherTest.php", "Tests\\Unit\\OtherTest"
        self.write(other, "x\n")
        self.commit_all("other")
        setup = {"setup_props": ["company", "user"], "observer_trait": False}
        self.scenario["scan"] = {
            X: [row("test_a", 5, reads_props=["user"], **setup),
                row("test_b", 10, reads_props=["user"], db=False, http=0, **setup),
                row("test_c", 15, reads_props=["company", "user"], sleeps=True, **setup)],
            other: [row("test_x", 5, file=other, cls=oc, setup_props=["company"], reads_props=["company"]),
                    row("test_y", 10, file=other, cls=oc, setup_props=["company"])],
        }
        self.start("tests/Unit")

        found = [(c["lever"], c["tests"], c.get("props")) for c in self.record("unit")["candidates"]]
        everyone = [t(X, m) for m in ("test_a", "test_b", "test_c")]
        self.assertEqual(sorted(found, key=str), sorted([
            ("observers", everyone, None),
            ("fixture", everyone, ["company"]),
            ("move", [t(X, "test_b")], None),
            ("sleep", [t(X, "test_c")], None),
        ], key=str))


class ProposeTest(SpeedCase):
    def test_candidate_file_schema_refuses_unknown_lever_and_missing_fields(self):
        self.scenario["scan"][X][0]["assert_calls"] = [asserting("$this->assertTrue($ok)", message=False)]
        self.start()
        for bad, reason in (({"lever": "teleport", "tests": [t(X, "test_a")]}, "unknown lever"),
                            ({"lever": "fold"}, "no tests to remove or change"),
                            ({"lever": "delete", "tests": []}, "no tests to remove or change"),
                            ({"lever": "delete", "tests": [t(X, "test_a")], "destinations": []}, "a delete lists `destinations`"),
                            ({"lever": "delete", "tests": [t(X, "test_a")],
                              "destinations": [{"assertion": "$this->assertTrue($ok)", "destination": f"{X}:11"}]},
                             "a delete lists `destinations`")):
            with self.subTest(reason=reason, candidate=bad):
                got = self.propose(self.push_down("test_b"), bad)
                self.assertNotEqual(got.returncode, 0)
                self.assertIn(reason, got.stderr)
                self.assertEqual(self.record()["candidates"], [])

        got = self.propose({"lever": "delete", "tests": [t(X, "test_a")], "destinations": [
                               {"assertion": "$this->assertTrue($ok)", "destination": t(X, "test_b")}]},
                           {"lever": "fold", "tests": [t(X, "test_a"), t(X, "test_b")], "replacements": [t(X, "test_ab")]},
                           self.push_down("test_c"))
        self.assertEqual(got.returncode, 0, got.stderr)
        self.assertEqual([c["lever"] for c in self.record()["candidates"]], ["delete", "fold", "push_down"])


class GateTest(SpeedCase):
    def test_gate_times_current_head_instead_of_the_stored_baseline(self):
        self.scenario["junit"] = self.timing(2.80, 2.66, 2.74)
        self.start()
        head_text = (self.repo / X).read_text()
        self.propose(self.push_down())
        self.apply(before=[3.34, 3.32, 3.34], after=[3.13, 3.14, 3.11])
        candidate_text = (self.repo / X).read_text()

        c, _ = self.gate("c01")

        self.assertEqual(c["status"], "accepted", c)
        self.assertEqual((c["numbers"]["before"], c["numbers"]["after"]), (3.34, 3.13))
        measured = self.calls("junit")[3:]
        self.assertEqual([x["side"] for x in measured], ["before", "after", "after", "before", "before", "after"])
        self.assertEqual([x["contents"] for x in measured], [{X: head_text}, {X: candidate_text}, {X: candidate_text},
                                                           {X: head_text}, {X: head_text}, {X: candidate_text}])

    def test_gate_rejects_a_slowdown_hidden_by_the_stored_baseline(self):
        self.start()
        self.propose(self.push_down())
        self.apply(before=[9.0, 9.1, 9.2], after=[9.5, 9.6, 9.7])

        c, _ = self.gate("c01")

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "not_faster"))
        self.assertEqual(c["numbers"]["paired_savings"], [-0.5, -0.5, -0.5])

    def test_a_consistent_small_saving_passes_despite_the_file_spread(self):
        self.start()
        self.propose(self.push_down())
        self.apply(before=[10.81, 10.29, 10.55], after=[10.66, 10.14, 10.40])

        c, _ = self.gate("c01")

        self.assertEqual(c["status"], "accepted", c)
        self.assertEqual(c["numbers"]["paired_savings"], [0.15, 0.15, 0.15])

    def test_no_edit_is_reported_without_running_tests(self):
        self.start()
        self.propose(self.push_down())

        c, _ = self.gate("c01")

        self.assertEqual((c["status"], c["reason"]), ("rejected", "no_change"))
        self.assertEqual(len(self.calls("junit")), 3)

    def test_a_red_fresh_head_rejects_the_candidate(self):
        self.start()
        self.propose(self.push_down())
        self.apply()
        self.scenario["before_junit"] = self.timing(*BASE, fail={(1, "test_c")})

        c, _ = self.gate("c01")

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "red"))
        self.assertEqual(c["numbers"]["failing"], [f"{XC}::test_c"])
        self.assertEqual(self.status(), "")

    def test_a_container_loss_during_head_timing_restores_the_edit(self):
        self.start()
        head = self.git("rev-parse", "HEAD").strip()
        self.propose(self.push_down())
        self.apply(extra={"tests/Unit/NewTest.php": "<?php\n"})
        self.scenario["down_side"] = "before"

        got = self.speed("gate", "x-test", "c01")

        self.assertEqual(got.returncode, 5, got.stdout + got.stderr)
        self.assertEqual(self.status(), "")
        self.assertEqual(self.git("rev-parse", "HEAD").strip(), head)
        self.assertIsNone(self.candidate("c01")["status"])

    def test_any_failing_case_rejects_red(self):
        self.start()
        self.propose(self.push_down())
        self.apply(after=None)
        self.scenario["junit"] += self.timing(*FASTER, fail={(1, "test_c")})
        c, _ = self.gate("c01")
        self.assertEqual((c["status"], c["reason"]), ("rejected", "red"))
        self.assertEqual(c["numbers"]["failing"], [f"{XC}::test_c"])

    def test_an_erroring_case_rejects_red(self):
        self.start()
        self.propose(self.push_down())
        self.apply(after=None)
        self.scenario["junit"] += self.timing(*FASTER, error={(0, "test_b")})
        c, _ = self.gate("c01")
        self.assertEqual((c["status"], c["reason"], c["numbers"]["failing"]), ("rejected", "red", [f"{XC}::test_b"]))

    def lost_case(self, n_kills, n_errored=()):
        self.scenario["boot"] = {"app/A.php": [9]}
        m1, m2, m5 = mutant(3), mutant(4), mutant(9)
        self.scenario["check"] = {"r": {"log": {"killed": [m1, m5], "errored": [m2]}},
                                  "n": {"log": {"killed": list(n_kills), "errored": list(n_errored)}}}
        self.start()
        self.propose(self.push_down())
        self.apply()
        return self.gate("c01")[0]

    def test_lost_kill_is_r_kills_minus_n_kills(self):
        c = self.lost_case([mutant(3)])
        self.assertEqual((c["status"], c["reason"]), ("rejected", "lost_kill"))
        self.assertEqual(c["numbers"]["mutation"]["lost"], [{"file": "app/A.php", "mutator": "Plus", "line": 4}])

    def test_mutants_on_one_line_match_on_mutator_and_diff(self):
        kept = mutant(4, diff="d1")
        self.scenario["check"] = {"r": {"log": {"killed": [kept, mutant(4, mutator="Minus", diff="d1"), mutant(4, diff="d2")]}},
                                  "n": {"log": {"killed": [kept]}}}
        self.start()
        self.propose(self.push_down())
        self.apply()
        c, _ = self.gate("c01")
        self.assertEqual(c["numbers"]["mutation"]["lost"], [{"file": "app/A.php", "mutator": "Minus", "line": 4},
                                                            {"file": "app/A.php", "mutator": "Plus", "line": 4}])

    def test_no_lost_kill_when_replacements_kill_more(self):
        c = self.lost_case([mutant(3), mutant(5)], n_errored=[mutant(4)])
        self.assertEqual(c["status"], "accepted")
        self.assertEqual(c["numbers"]["mutation"]["lost"], [])

    def rejected_mutation(self, check, boot=None):
        self.scenario["check"] = check
        self.scenario["boot"] = boot or {}
        self.scenario["covered"] = {"app/A.php": [3, 9]}
        self.start()
        head = self.git("rev-parse", "HEAD").strip()
        self.propose(self.push_down())
        self.apply()
        c, output = self.gate("c01")
        self.assertEqual((c["status"], c.get("reason")), ("rejected", "mutation_inconclusive"))
        self.assertEqual(self.git("rev-parse", "HEAD").strip(), head)
        self.assertEqual(self.status(), "")
        self.assertNotIn("lost kills: none", output)
        return c

    def test_zero_removed_kills_rejects_without_running_replacements(self):
        c = self.rejected_mutation({"r": {"log": {"killed": []}}, "n": {"log": {"killed": []}}})
        self.assertEqual(c["numbers"]["why"], "removed side: the removed or changed tests kill no mutant outside boot lines")
        self.assertEqual([x["side"] for x in self.calls("check")], ["r"])

    def test_boot_only_removed_kills_rejects_without_running_replacements(self):
        self.rejected_mutation({"r": {"log": {"killed": [mutant(9)]}}}, {"app/A.php": [9]})
        self.assertEqual([x["side"] for x in self.calls("check")], ["r"])

    def test_an_execution_error_alone_is_not_removed_kill_evidence(self):
        self.rejected_mutation({"r": {"log": {"killed": [], "errored": [mutant(3)]}}})
        self.assertEqual([x["side"] for x in self.calls("check")], ["r"])

    def test_failed_removed_side_stops_before_replacements(self):
        c = self.rejected_mutation({"r": {"result": {"mutants": {"error": "Infection failed"}}}})
        self.assertEqual(c["numbers"]["why"], "removed side: Infection error")
        self.assertEqual([x["side"] for x in self.calls("check")], ["r"])

    def test_partial_skipped_mutations_reject_even_when_some_were_killed(self):
        c = self.rejected_mutation({"r": {"log": {"killed": [mutant(3)], "stats": {"skippedCount": 2}}}})
        self.assertEqual(c["numbers"]["why"], "removed side: 2 mutants skipped for exceeding the configured time")

    def test_zero_replacement_kills_loses_real_removed_kills(self):
        self.scenario["check"] = {"r": {"log": {"killed": [mutant(3)]}}, "n": {"log": {"killed": []}}}
        self.start()
        self.propose(self.push_down())
        self.apply()
        c, _ = self.gate("c01")
        self.assertEqual((c["status"], c.get("reason")), ("rejected", "lost_kill"))
        self.assertEqual(c["numbers"]["mutation"]["lost"], [{"file": "app/A.php", "mutator": "Plus", "line": 3}])

    def test_runner_progress_reaches_the_gate_stderr(self):
        self.scenario["check"] = {"r": {"progress": "Infection running: 15s elapsed"}}
        self.start()
        self.propose(self.push_down())
        self.apply()
        got = self.ok("gate", "x-test", "c01")
        self.assertIn("Infection running: 15s elapsed", got.stderr)

    def test_a_mutant_in_another_file_does_not_stand_in_for_a_lost_one(self):
        c = self.lost_case([mutant(3), mutant(4, file="app/B.php")])
        self.assertEqual(c["numbers"]["mutation"]["lost"], [{"file": "app/A.php", "mutator": "Plus", "line": 4}])

    def test_requested_threads_reach_both_mutation_sides_while_timing_stays_serial(self):
        self.start()
        self.propose(self.push_down())
        self.apply()
        self.ok("gate", "x-test", "c01", "--threads", "4")

        self.assertEqual([call["args"][call["args"].index("--threads") + 1] for call in self.calls("check")], ["4", "4"])
        self.assertEqual(self.candidate("c01")["numbers"]["mutation"]["threads"], 4)
        self.assertFalse(any("--threads" in call["args"] for call in self.calls("junit")))

    def test_mutation_threads_default_to_one_on_both_sides(self):
        self.start()
        self.propose(self.push_down())
        self.apply()
        self.gate("c01")

        self.assertEqual([call["args"][call["args"].index("--threads") + 1] for call in self.calls("check")], ["1", "1"])

    def test_invalid_threads_leave_the_candidate_and_working_tree_untouched(self):
        self.start()
        self.propose(self.push_down())
        self.apply()
        status = self.status()
        got = self.speed("gate", "x-test", "c01", "--threads", "-1")

        self.assertEqual(got.returncode, 2)
        self.assertIn("--threads must be positive", got.stderr)
        self.assertEqual(self.status(), status)
        self.assertIsNone(self.candidate("c01")["status"])

    def test_r_side_uses_old_file_and_n_side_current_file(self):
        self.scenario["scan"][X][0]["assert_calls"] = [asserting("$this->assertSame(1, $a)", message=False)]
        self.start()
        head_text = (self.repo / X).read_text()
        self.propose({"lever": "delete", "tests": [t(X, "test_a")],
                      "destinations": [{"assertion": "$this->assertSame(1, $a)", "destination": t(X, "test_c")}]})
        self.apply(rows=[row("test_b", 10), row("test_c", 15)])
        c, _ = self.gate("c01")

        self.assertEqual(c["status"], "accepted", c)
        r, n = (next(x for x in self.calls("check") if x["side"] == s) for s in ("r", "n"))
        [r_file] = r["files"]
        self.assertTrue(r_file.endswith(f"r-side/{X}"))
        self.assertEqual(r["contents"][r_file], head_text)
        self.assertEqual(sorted(r["without"]), [f"{XC}::test_b", f"{XC}::test_c"])
        self.assertEqual(n["files"], [X])
        self.assertEqual(n["without"], [f"{XC}::test_b"])

    def test_setup_trait_or_base_change_puts_every_method_in_r(self):
        for i, change in enumerate(({"setup_hash": "s2"}, {"traits": ["Tests\\Traits\\DisableModelObserver"]},
                                    {"extends": "PHPUnit\\Framework\\TestCase"})):
            with self.subTest(change=change):
                if i == 0:
                    self.start()
                self.scenario["scan"][X] = [row(m, 5 * j) for j, m in enumerate(("test_a", "test_b", "test_c"), 1)]
                self.propose({"lever": "sleep", "tests": [t(X, f"test_{'abc'[i]}")]})
                self.apply(after=[x - i for x in FASTER], rows=[row(m, 5 * j, **change) for j, m in enumerate(("test_a", "test_b", "test_c"), 1)])
                before = len(self.calls("check"))
                c, _ = self.gate(f"c{i + 1:02d}")
                self.assertEqual(c["status"], "accepted", c)
                for call in self.calls("check")[before:]:
                    self.assertEqual(call["without"], [], call["side"])

    def test_mutated_sources_are_app_files_r_covers(self):
        self.scenario["covered"] = {"app/A.php": [1, 2], "app/B.php": [5], "app/C.php": [9], "vendor/x/Y.php": [1]}
        self.scenario["boot"] = {"app/C.php": [9], "app/B.php": [4]}
        self.start()
        self.propose(self.push_down())
        self.apply()
        self.gate("c01")
        self.assertEqual({c["side"]: c["sources"] for c in self.calls("check")}, {"r": "app/A.php,app/B.php", "n": "app/A.php,app/B.php"})

    def test_both_sides_mutate_the_same_non_boot_lines_even_when_a_file_has_boot_lines(self):
        self.scenario["covered"] = {"app/A.php": [3, 9], "app/B.php": [3, 5]}
        self.scenario["boot"] = {"app/A.php": [9], "app/B.php": [3]}
        self.start()
        self.propose(self.push_down())
        self.apply()

        c, _ = self.gate("c01")

        self.assertEqual(c["status"], "accepted")
        self.assertEqual(c["numbers"]["mutation"]["lines"], {"app/A.php": [3], "app/B.php": [5]})
        self.assertEqual([(s["side"], s["lines"], s["timeout"]) for s in self.calls("check")],
                         [("r", {"app/A.php": [3], "app/B.php": [5]}, "300"),
                          ("n", {"app/A.php": [3], "app/B.php": [5]}, "300")])

    def test_a_wall_time_limit_rejects_partial_kill_evidence_and_restores_the_candidate(self):
        self.start()
        head = self.git("rev-parse", "HEAD").strip()
        self.propose(self.push_down())
        self.apply()
        self.scenario["check"] = {"r": {"result": {"mutants": {
            "error": "Infection exceeded 300s wall-time limit", "wall_time_limit_seconds": 300}}}}

        c, _ = self.gate("c01")

        self.assertEqual((c["status"], c["reason"]), ("rejected", "mutation_inconclusive"))
        self.assertEqual(c["numbers"]["why"], "removed side: Infection exceeded 300s wall-time limit (1 lines in 1 source files)")
        self.assertEqual([x["side"] for x in self.calls("check")], ["r"])
        self.assertEqual(self.git("rev-parse", "HEAD").strip(), head)
        self.assertEqual(self.status(), "")

    def test_inconclusive_mutation_rejects_each_cause(self):
        causes = {
            "Infection error": {"r": {"result": {"mutants": {"error": "PHP Fatal"}, "methods": {"Tests\\K::test_k": {}}}}},
            "timeout": {"n": {"log": {"killed": [], "timeouted": [mutant(3)]}}},
            "zero test cases": {"r": {"result": {"mutants": {"killed": {}}, "methods": {f"{XC}::test_a": {}, f"{XC}::test_b": {}}}}},
            "left-out credited": {"n": {"log": {"killed": [mutant(3, killer="There was 1 failure:\n\n1) Tests\\Unit\\XTest::test_b\nboom")]}}},
        }
        named = {"Infection error": "removed side: Infection error", "timeout": "replacement side: 1 mutants timed out",
                 "zero test cases": "removed side: zero test cases ran",
                 "left-out credited": "replacement side: left-out tests credited with a kill"}
        self.scenario["scan"][X].append(row("test_d", 20))
        self.start()
        for i, (cause, check) in enumerate(causes.items()):
            with self.subTest(cause=cause):
                self.scenario["check"] = check
                self.propose(self.push_down(f"test_{'abcd'[i]}"))
                self.apply()
                c, _ = self.gate(f"c{i + 1:02d}")
                self.assertEqual((c["status"], c["reason"]), ("rejected", "mutation_inconclusive"))
                self.assertTrue(c["numbers"]["why"].startswith(named[cause]), c["numbers"]["why"])

    def test_speed_change_rejects_an_inconsistent_paired_saving(self):
        self.start()
        self.propose(self.push_down())
        self.apply(before=BASE, after=[9.8, 10.5, 10.0])

        c, _ = self.gate("c01")

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "not_faster"))
        self.assertEqual(c["numbers"]["paired_savings"], [0.2, -0.1, 0.2, 0.2, -0.1])

    def test_one_lost_pair_of_three_is_decided_by_two_more_pairs(self):
        for name, after, savings, status in (
                ("both extra pairs win", [9.8, 11.0, 10.0, 9.9, 10.1], [0.4, -0.8, 0.2, 0.3, 0.1], "accepted"),
                ("one extra pair loses", [9.8, 11.0, 10.0, 9.9, 10.4], [0.4, -0.8, 0.2, 0.3, -0.2], "rejected")):
            with self.subTest(name):
                self.setUp()
                self.start()
                self.propose(self.push_down())
                self.apply(before=[10.2, 10.2, 10.2], after=None)
                self.scenario["after_junit"] = self.timing(*after)

                c, _ = self.gate("c01")

                self.assertEqual(c["numbers"]["paired_savings"], savings)
                self.assertEqual(c["status"], status, c)
                self.assertEqual(len(self.calls("junit")), 3 + 10)

    def test_two_lost_pairs_of_three_reject_without_more_runs(self):
        self.start()
        self.propose(self.push_down())
        self.apply(before=BASE, after=[9.8, 10.5, 10.3])

        c, _ = self.gate("c01")

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "not_faster"))
        self.assertEqual(c["numbers"]["paired_savings"], [0.2, -0.1, -0.1])
        self.assertEqual(len(self.calls("junit")), 3 + 6)

    def test_accepted_candidate_commits_with_lever_tests_and_seconds(self):
        old = [row("test_a", 5, entry_points=["GET /a"], assert_calls=[asserting("$r->assertOk()", on="other", message=None)]),
               row("test_b", 10, entry_points=["GET /a"], assert_calls=[asserting("$r->assertOk()", on="other", message=None),
                                                                        asserting("$this->assertSame(1, $x)", message=False)]),
               row("test_c", 15)]
        self.scenario["scan"][X] = old
        self.start()
        self.propose({"lever": "fold", "tests": [t(X, "test_a"), t(X, "test_b")], "replacements": [t(X, "test_ab")]})
        self.apply(rows=[row("test_ab", 5, entry_points=["GET /a"],
                             assert_calls=[asserting("$r->assertOk()", on="other", message=None),
                                           asserting("$this->assertSame(1, $x, 'one')")]), row("test_c", 15)])
        c, _ = self.gate("c01")

        self.assertEqual(c["status"], "accepted", c)
        self.assertEqual(self.git("branch", "--show-current").strip(), "debloat/speed-x-test")
        self.assertEqual(self.git("log", "-1", "--format=%s").strip(), "test(debloat): fold test_a,test_b 10.2s -> 9.9s")
        self.assertEqual(self.git("show", "--name-only", "--format=", "HEAD").split(), [X])

    def test_a_move_commits_both_files(self):
        self.start()
        new = "tests/Unit/XMovedTest.php"
        self.propose({"lever": "move", "tests": [t(X, "test_a")], "replacements": [t(new, "test_a")]})
        self.scenario["scan"][new] = [row("test_a", 3, file=new, cls="Tests\\Unit\\XMovedTest")]
        self.apply(rows=[row("test_b", 10), row("test_c", 15)], extra={new: "<?php\n"})
        c, _ = self.gate("c01")
        self.assertEqual(c["status"], "accepted", c)
        self.assertEqual(sorted(self.git("show", "--name-only", "--format=", "HEAD").split()), [new, X])

    def test_paired_timing_includes_a_deleted_file_before_and_a_new_file_after(self):
        self.start()
        new = "tests/Unit/XMovedTest.php"
        self.propose({"lever": "move", "tests": [t(X, "test_a")], "replacements": [t(new, "test_a")]})
        self.scenario["scan"][new] = [row("test_a", 3, file=new, cls="Tests\\Unit\\XMovedTest")]
        self.apply(extra={new: "<?php\n"})
        (self.repo / X).unlink()
        self.scenario["junit"] = self.timing(*FASTER, file=new, cls="Tests\\Unit\\XMovedTest", names=("test_a",))

        c, _ = self.gate("c01")

        self.assertEqual(c["status"], "accepted", c)
        self.assertEqual(c["numbers"]["before_totals"], BASE)
        self.assertEqual(c["numbers"]["after_totals"], FASTER)
        self.assertEqual(self.git("show", "--name-status", "--format=", "HEAD").splitlines(), [f"A\t{new}", f"D\t{X}"])

    def test_rejected_candidate_restores_files_and_records_reason(self):
        self.start()
        head = self.git("rev-parse", "HEAD").strip()
        self.propose(self.push_down())
        self.apply(after=[10.1, 10.2, 10.3], extra={"tests/Unit/NewTest.php": "<?php\n"})
        c, _ = self.gate("c01")

        self.assertEqual(self.status(), "")
        self.assertEqual(self.git("rev-parse", "HEAD").strip(), head)
        self.assertEqual((c["status"], c["reason"]), ("rejected", "not_faster"))
        self.assertEqual((c["numbers"]["before"], c["numbers"]["after"]), (10.2, 10.2))

    def test_rejection_does_not_end_the_run(self):
        self.start()
        for i, after in enumerate(([10.3, 10.3, 10.3], FASTER, [9.9, 9.9, 9.9])):
            self.propose(self.push_down(f"test_{'abc'[i]}"))
            self.apply(after=after)
            self.gate(f"c{i + 1:02d}")
        self.assertEqual([c["status"] for c in self.record()["candidates"]], ["rejected", "accepted", "rejected"])
        self.assertIsNone(self.next_candidate())

    def test_run_never_pushes_or_commits_elsewhere(self):
        remote = lambda: subprocess.run(["git", "ls-remote", str(self.tmp / "origin.git")], capture_output=True, text=True).stdout  # noqa: E731
        before, main = remote(), self.git("rev-parse", "main").strip()
        self.start()
        self.propose(self.push_down())
        self.apply()
        self.gate("c01")
        self.assertEqual(remote(), before)
        self.assertEqual(self.git("rev-parse", "main").strip(), main)
        self.assertEqual(self.git("rev-list", "--count", f"{main}..debloat/speed-x-test").strip(), "1")
        self.assertEqual(self.git("branch", "--format=%(refname:short)").split(), ["debloat/speed-x-test", "main"])

    def test_move_to_another_testsuite_is_rejected(self):
        a = "tests/Feature/A/XTest.php"
        self.write(a, "x\n")
        self.commit_all("feature test")
        self.scenario["scan"] = {a: [row("test_a", 5, file=a, cls="Tests\\Feature\\A\\XTest")]}
        self.scenario["junit"] = self.timing(*BASE, file=a, cls="Tests\\Feature\\A\\XTest", names=("test_a",))
        self.start(a)
        for i, (dest, rejected) in enumerate((("tests/Unit/XTest2Test.php", True), ("tests/Feature/B/YTest.php", False))):
            with self.subTest(dest=dest):
                self.propose({"lever": "move", "tests": [t(a, "test_a")], "replacements": [t(dest, "test_a")]})
                self.write(a, "x\n// moved\n")
                self.write(dest, "<?php\n")
                self.scenario["old_scan"] = {a: self.scenario["scan"][a]}
                self.scenario["scan"][dest] = [row("test_a", 2, file=dest, cls="Tests\\Y")]
                self.scenario["junit"] += self.timing(*FASTER, file=dest, cls="Tests\\Y", names=("test_a",))
                c, _ = self.gate(f"c{i + 1:02d}")
                self.assertEqual(c.get("reason") == "suite_changed", rejected, c)

    def test_unreachable_container_exits_5_without_an_outcome(self):
        self.start()
        self.propose(self.push_down())
        self.apply()
        (self.tmp / "down").write_text("")
        got = self.speed("gate", "x-test", "c01")
        self.assertEqual(got.returncode, 5)
        self.assertIn("app container not reachable", got.stderr)
        self.assertEqual(self.status(), "")
        self.assertIsNone(self.candidate("c01")["status"])
        (self.tmp / "down").unlink()
        self.start()
        self.assertEqual(self.next_candidate()["id"], "c01")

    def test_second_command_on_a_locked_run_exits_6(self):
        self.start()
        fd = os.open(self.repo / "storage/coverage/debloat/speed.lock", os.O_CREAT | os.O_RDWR)
        self.addCleanup(os.close, fd)
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        got = self.speed("next", "x-test")
        self.assertEqual(got.returncode, 6)
        self.assertIn("speed busy", got.stderr)

    def test_gate_prints_one_line_per_candidate(self):
        self.start()
        self.propose(self.push_down("test_a"), self.push_down("test_b"))
        self.apply()
        _, accepted = self.gate("c01")
        self.apply(after=[10.0, 10.0, 10.0])
        _, rejected = self.gate("c02")

        first = accepted.index("mutating 1 source files: app/A.php")
        second = accepted.index("mutating 1 source files for the replacements")
        self.assertLess(first, second)
        self.assertLess(second, accepted.index("c01 push_down: accepted"))
        self.assertIn("c01 push_down: accepted, median 10.20 s -> 9.90 s", accepted)
        self.assertIn("c02 push_down: rejected (not_faster), median 9.90 s -> 10.00 s", rejected)


# ---- fold under a written exception ------------------------------------------------------------------------

class FoldTest(SpeedCase):
    def test_fold_shares_a_response_assertion_across_different_request_chains(self):
        first = {"name": "assertStatus", "on": "other", "message": None, "signature": "assertStatus(422)",
                 "text": "$this->authGet($this->endpoint . '?filter[phase]=nope')->assertStatus(422)"}
        second = {**first, "text": "$this->authGet($this->endpoint . '?filter[status]=999')->assertStatus(422)"}

        c = self.fold([row("test_a", 5, assert_calls=[first]), row("test_b", 10, assert_calls=[second])],
                      row("test_ab", 5, assert_calls=[first, second]))

        self.assertEqual(c["status"], "accepted", c)

    def test_fold_keeps_each_distinct_chained_request_assertion(self):
        first = {"name": "assertStatus", "on": "other", "message": None, "signature": "assertStatus(422)",
                 "text": "$this->authGet($this->endpoint . '?filter[phase]=nope')->assertStatus(422)"}
        second = {**first, "text": "$this->authGet($this->endpoint . '?filter[status]=999')->assertStatus(422)"}

        c = self.fold([row("test_a", 5, assert_calls=[first]), row("test_b", 10, assert_calls=[second])],
                      row("test_ab", 5, assert_calls=[first]))

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "fold_lost_assertion"))

    def test_fold_does_not_share_response_assertions_with_different_arguments(self):
        first = {"name": "assertStatus", "on": "other", "message": None, "signature": "assertStatus(422)",
                 "text": "$this->getJson('/api/a')->assertStatus(422)"}
        second = {**first, "signature": "assertStatus(404)", "text": "$this->getJson('/api/a')->assertStatus(404)"}

        got = self.propose_fold([row("test_a", 5, assert_calls=[first]), row("test_b", 10, assert_calls=[second])])

        self.assertIn("`$this->getJson('/api/a')->assertStatus(404)` takes no message", got.stderr)

    def test_fold_preserves_whitespace_inside_response_assertion_arguments(self):
        first = {"name": "assertSee", "on": "other", "message": None, "signature": "assertSee('a  b')",
                 "text": "$response->assertSee('a  b')"}
        second = {**first, "signature": "assertSee('a b')", "text": "$response->assertSee('a b')"}

        got = self.propose_fold([row("test_a", 5, assert_calls=[first]), row("test_b", 10, assert_calls=[second])])

        self.assertIn("`$response->assertSee('a  b')` takes no message", got.stderr)

    def test_propose_refuses_a_fold_with_a_database_assertion_only_one_original_makes(self):
        has = {"name": "assertDatabaseHas", "on": "this", "message": None, "signature": "assertDatabaseHas('freights', $row)",
               "text": "$this->assertDatabaseHas('freights', $row)"}
        same = asserting("$this->assertSame(1, $x)", message=False)
        for name, b_calls, refused in (("in one original", [same], True), ("in every original", [same, has], False)):
            with self.subTest(name):
                self.setUp()
                got = self.propose_fold([row("test_a", 5, assert_calls=[same, has]), row("test_b", 10, assert_calls=b_calls)])
                self.assertEqual(got.returncode != 0, refused, got.stderr)
                self.assertEqual("assertDatabaseHas('freights', $row)` takes no message" in got.stderr, refused, got.stderr)
                self.assertEqual(len(self.record()["candidates"]), 0 if refused else 1)

    def propose_fold(self, originals):
        self.scenario["scan"][X] = originals + [row("test_c", 15)]
        self.start()
        return self.propose({"lever": "fold", "tests": [t(X, "test_a"), t(X, "test_b")], "replacements": [t(X, "test_ab")]})

    def test_fold_still_rejects_an_unresolved_route(self):
        shared = [asserting("$r->assertOk()", on="other", message=None)]

        c = self.fold([row("test_a", 5, entry_points=["GET ?"], assert_calls=shared),
                       row("test_b", 10, entry_points=["GET ?"], assert_calls=shared)],
                      row("test_ab", 5, assert_calls=shared))

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "fold_mixed_entry"))

    def fold(self, originals, folded):
        self.scenario["scan"][X] = originals + [row("test_c", 15)]
        self.start()
        self.propose({"lever": "fold", "tests": [t(X, "test_a"), t(X, "test_b")], "replacements": [t(X, "test_ab")]})
        self.apply(rows=[folded, row("test_c", 15)])
        return self.gate("c01")[0]

    def test_fold_with_different_entry_points_is_rejected(self):
        ok = [asserting("$r->assertOk()", on="other", message=None)]
        for name, a, b, rejected in (("two routes", ["GET /a"], ["GET /b"], True),
                                     ("route and method", ["GET /a"], ["Freight::total"], True),
                                     ("one route, two query strings", ["GET /a"], ["GET /a"], False)):
            with self.subTest(name):
                self.setUp()
                c = self.fold([row("test_a", 5, entry_points=a, assert_calls=ok), row("test_b", 10, entry_points=b, assert_calls=ok)],
                              row("test_ab", 5, entry_points=a, assert_calls=ok))
                self.assertEqual(c.get("reason") == "fold_mixed_entry", rejected, c)

    def test_fold_assert_without_message_is_rejected(self):
        same = asserting("$this->assertSame(1, $x)", message=False)

        c = self.fold([row("test_a", 5, assert_calls=[same]), row("test_b", 10, assert_calls=[])],
                      row("test_ab", 5, assert_calls=[same]))

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "fold_unlabelled"))

    def test_fold_rejects_a_kept_test_whose_assertion_changed_beyond_a_message(self):
        kept = {**asserting("$this->assertSame(3, $taxAfterRefund)", message=False), "bare": "assertSame(3, $taxAfterRefund)"}
        labelled = {**asserting("$this->assertSame(1, $x, 'a')"), "bare": "assertSame(1, $x)"}
        for name, now, reason in (
                ("a variable renamed", {**asserting("$this->assertSame(3, $taxPercent)", message=False),
                                        "bare": "assertSame(3, $taxPercent)"}, "carrier_changed"),
                ("a message added", {**asserting("$this->assertSame(3, $taxAfterRefund, 'tax')"),
                                     "bare": "assertSame(3, $taxAfterRefund)"}, None)):
            with self.subTest(name):
                self.setUp()
                self.scenario["scan"][X] = [row("test_a", 5, assert_calls=[asserting("$this->assertSame(1, $x)", message=False)]),
                                            row("test_b", 10), row("test_c", 15, assert_calls=[kept])]
                self.start()
                self.propose({"lever": "fold", "tests": [t(X, "test_a"), t(X, "test_b")], "replacements": [t(X, "test_ab")]})
                self.apply(rows=[row("test_ab", 5, assert_calls=[labelled]), row("test_c", 15, assert_calls=[now])])
                c, _ = self.gate("c01")
                self.assertEqual(c.get("reason"), reason, c)

    def test_fold_with_fewer_assertions_is_rejected(self):
        same = asserting("$r->assertOk()", on="other", message=None)
        originals = [row("test_a", 5, assert_calls=[same, asserting("$this->assertSame(1, $x)", message=False)]),
                     row("test_b", 10, assert_calls=[same, asserting("$this->assertSame(2, $y)", message=False)])]
        labelled = [asserting("$this->assertSame(1, $x, 'a')"), asserting("$this->assertSame(2, $y, 'b')")]
        for calls, rejected in ((labelled, True), (labelled + [asserting("$this->assertTrue($ok, 'ok')")], False)):
            with self.subTest(count=len(calls)):
                self.setUp()
                c = self.fold(originals, row("test_ab", 5, assert_calls=calls))
                self.assertEqual(c.get("reason") == "fold_lost_assertion", rejected, c)


class VerifierTest(SpeedCase):
    def accepted_run(self):
        self.start()
        self.propose(self.push_down("test_a"), {"lever": "fold", "tests": [t(X, "test_b"), t(X, "test_c")]})
        self.edit_record(lambda rec: [c.update(status="accepted", commit="a" * 40,
                                               numbers={"before": 10.2, "after": 9.9}) for c in rec["candidates"]])

    def verifier(self, *rows):
        (self.tmp / "verifier.json").write_text(json.dumps({"results": list(rows)}))
        return self.speed("record-verifier", "x-test", str(self.tmp / "verifier.json"))

    def test_verifier_file_needs_a_row_per_accepted_change_and_a_quote_on_fold_disagree(self):
        self.accepted_run()
        got = self.verifier({"candidate": "c01", "outcome": "agree", "reason": "XTest.php:5 still asserts it"})
        self.assertNotEqual(got.returncode, 0)
        self.assertIn("c02", got.stderr)

        got = self.verifier({"candidate": "c01", "outcome": "agree", "reason": "r"},
                            {"candidate": "c02", "outcome": "disagree", "reason": "an assertion is gone", "quote": ""})
        self.assertNotEqual(got.returncode, 0)
        self.assertIn("quotes no missing assertion", got.stderr)

        got = self.verifier({"candidate": "c01", "outcome": "agree", "reason": "r"},
                            {"candidate": "c02", "outcome": "disagree", "reason": "gone", "quote": "$r->assertOk()"})
        self.assertEqual(got.returncode, 0, got.stderr)


class DocsTest(unittest.TestCase):
    def test_verifier_agent_quotes_a_missing_fold_assertion(self):
        text = (PLUGIN / "agents" / "speed-verifier.md").read_text()
        self.assertRegex(text, r"(?i)every assertion of the original tests")
        self.assertRegex(text, r"(?i)missing[^.]*`disagree`[^.]*quot")

    def test_reference_states_the_fold_exception_with_its_conditions(self):
        text = (SKILL_DIR / "references" / "levers.md").read_text()
        paragraphs = [p for p in text.split("\n\n") if "rule 5" in p and "engineer:test-principles" in p]
        self.assertEqual(len(paragraphs), 1)
        for condition in ("same route or public method", "exist together in one database state",
                          "failure message on every assertion", "no lost kill"):
            self.assertIn(condition, paragraphs[0])

    def test_verdicts_says_a_folded_test_is_not_a_rule_5_finding(self):
        text = (PLUGIN / "skills" / "php-test" / "references" / "verdicts.md").read_text()
        self.assertTrue([p for p in text.split("\n\n") if re.search(r"(?i)folded test", p) and "not a rule-5 finding" in p])

    def test_skill_dispatches_a_fresh_verifier_not_the_squeezer(self):
        text = (SKILL_DIR / "SKILL.md").read_text()
        self.assertRegex(text, r"`debloat:speed-verifier`[^\n]*fresh")
        self.assertRegex(text, r"(?i)once every candidate has an outcome")
        self.assertRegex(text, r"never the `debloat:squeezer`")

    def test_package_json_runs_php_speed_tests(self):
        script = json.loads((PLUGIN.parents[1] / "package.json").read_text())["scripts"]["test:debloat"]
        self.assertIn("plugins/debloat/skills/php-test/scripts", script)
        self.assertIn("plugins/debloat/skills/php-speed/scripts", script)


# ---- fewer lines and tests after speed ---------------------------------------------------------------------

class MergeTest(SpeedCase):
    def two_near_copy_groups(self):
        def tokens(prefix, n):
            return [f"{prefix}{i}" for i in range(n)]
        self.scenario["scan"][X] = [row("test_a", 5, struct_tokens=tokens("a", 23)), row("test_b", 10, struct_tokens=tokens("a", 19)),
                                    row("test_c", 15, struct_tokens=tokens("c", 30)), row("test_d", 16, struct_tokens=tokens("c", 30))]

    def test_near_copy_groups_at_jaccard_point_eight(self):
        self.scenario["scan"][X] = [row("test_a", 5, struct_tokens=[f"a{i}" for i in range(23)]),
                                    row("test_b", 10, struct_tokens=[f"a{i}" for i in range(19)]),   # 16 of 20 shingles: 0.8
                                    row("test_c", 15, struct_tokens=[f"c{i}" for i in range(103)]),
                                    row("test_d", 16, struct_tokens=[f"c{i}" for i in range(82)]),   # 79 of 100: 0.79
                                    row("test_e", 17, struct_tokens=["$V", "=", "S", ";", "N"]),
                                    row("test_f", 18, struct_tokens=["$V", "=", "S", ";", "N"])]
        self.scenario["junit"] = self.timing(*BASE, names=("test_a",))
        self.start()
        merges = [c["tests"] for c in self.record()["candidates"] if c["lever"] == "merge"]
        self.assertEqual(sorted(merges), [[t(X, "test_a"), t(X, "test_b")], [t(X, "test_e"), t(X, "test_f")]])

    def merge(self, after, lines=10, keys=True, before=None):
        self.two_near_copy_groups()
        self.start()
        c = next(c for c in self.record()["candidates"] if c["lever"] == "merge")
        self.apply(after=after, rows=[row("test_a", 5, provider_keys=keys), row("test_c", 15), row("test_d", 16)], before=before)
        self.write(X, "".join(f"line {i}\n" for i in range(lines)))
        return self.gate(c["id"])[0]

    def test_merge_accepts_a_faster_change_when_head_has_slowed_since_start(self):
        c = self.merge([10.9, 11.0, 10.8], before=[11.1, 11.3, 11.2])

        self.assertEqual(c["status"], "accepted", c)
        self.assertEqual((c["numbers"]["before"], c["numbers"]["after"]), (11.2, 10.9))

    def test_merge_rejects_a_slowdown_hidden_by_an_old_slower_baseline(self):
        c = self.merge([9.5, 9.6, 9.7], before=[9.0, 9.1, 9.2])

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "slower"))

    def test_merge_without_fewer_lines_is_rejected(self):
        for lines in (20, 21):
            with self.subTest(lines=lines):
                self.setUp()
                c = self.merge(FASTER, lines=lines)
                self.assertEqual((c["status"], c.get("reason")), ("rejected", "no_line_saving"))

    def test_merge_may_not_be_slower_than_highest_before_run(self):
        for after, reason in (([10.5, 10.5, 10.5], "slower"), ([10.3, 10.3, 10.3], None)):
            with self.subTest(after=after):
                self.setUp()
                c = self.merge(after)
                self.assertEqual(c.get("reason"), reason, c)

    def test_provider_case_without_string_key_is_rejected(self):
        c = self.merge(FASTER, keys=False)
        self.assertEqual((c["status"], c.get("reason")), ("rejected", "provider_unnamed"))

    def deleting(self):
        self.scenario["scan"][X][0]["assert_calls"] = [asserting("$this->assertSame(1, $a)", message=False),
                                                       asserting("$r->assertOk()", on="other", message=None)]
        self.start()
        return [{"assertion": "$this->assertSame(1, $a)", "destination": t(X, "test_b")},
                {"assertion": "$r->assertOk()", "destination": t(X, "test_c")}]

    def test_propose_refuses_a_delete_whose_destinations_do_not_match_head(self):
        both = self.deleting()
        for name, dests, error in (
                ("an assertion described, not copied", [{**both[0], "assertion": "assertSame(1, $a) after the refund"}, both[1]],
                 "`assertSame(1, $a) after the refund` is not the text of an assertion the deleted tests make"),
                ("a method that does not exist", [both[0], {**both[1], "destination": t(X, "test_gone")}],
                 f"{X}::test_gone is not a test method that stays"),
                ("the deleted test as its own carrier", [both[0], {**both[1], "destination": t(X, "test_a")}],
                 f"{X}::test_a is not a test method that stays"),
                ("one assertion has no destination", both[:1], "`$r->assertOk()` has no destination")):
            with self.subTest(name):
                got = self.propose({"lever": "delete", "tests": [t(X, "test_a")], "destinations": dests})
                self.assertNotEqual(got.returncode, 0)
                self.assertIn(error, got.stderr)
                self.assertEqual(self.record()["candidates"], [])

    def test_delete_destinations_survive_lines_moving_up(self):
        both = self.deleting()
        self.propose({"lever": "delete", "tests": [t(X, "test_a")], "destinations": both})
        self.apply(rows=[row("test_b", 5), row("test_c", 10)])  # every method moved up by test_a's length

        c, _ = self.gate("c01")

        self.assertEqual(c["status"], "accepted", c)
        self.assertEqual(c["kept_destinations"], both)
        self.assertEqual(next(x for x in self.calls("check") if x["side"] == "n")["without"], [])

    def test_delete_is_rejected_when_the_edit_removes_a_destination(self):
        both = self.deleting()
        self.propose({"lever": "delete", "tests": [t(X, "test_a")], "destinations": both})
        self.apply(rows=[row("test_b", 5)])

        c, _ = self.gate("c01")

        self.assertEqual((c["status"], c.get("reason")), ("rejected", "no_destination"))
        self.assertIn(f"{X}::test_c is not a test method that stays", c["numbers"]["why"])


class CloseTest(SpeedCase):
    def observers_run(self):
        self.scenario["scan"][X] = [row(m, line, observer_trait=False) for m, line in (("test_a", 5), ("test_b", 10), ("test_c", 15))]
        self.start()
        self.assertEqual([c["lever"] for c in self.record()["candidates"]], ["observers"])

    def test_next_supersedes_a_scan_candidate_an_accepted_change_made_moot(self):
        for name, extends, status in (("class moved off the database base", "Tests\\TestCaseWithoutDB", "superseded"),
                                      ("class still on it", "Tests\\TestCase", None)):
            with self.subTest(name):
                self.setUp()
                self.observers_run()
                self.edit_record(lambda rec: rec["current"].update(sha="0123456789abcdef"))
                self.scenario["scan"][X] = [{**r, "extends": extends} for r in self.scenario["scan"][X]]

                got = self.next_candidate()

                self.assertEqual(got is None, status == "superseded", got)
                self.assertEqual(self.candidate("c01")["status"], status)

    def test_withdraw_closes_a_candidate_restores_the_tree_and_reports_the_reason(self):
        self.start()
        self.propose(self.push_down())
        self.apply()

        got = self.ok("withdraw", "x-test", "c01", "--reason", "replaced by c02, which names its carrier")

        self.assertIn("c01 push_down: withdrawn", got.stdout)
        self.assertEqual(self.status(), "")
        self.assertEqual((self.candidate("c01")["status"], self.candidate("c01")["reason"]),
                         ("withdrawn", "replaced by c02, which names its carrier"))
        self.assertIsNone(self.next_candidate())
        self.assertNotEqual(self.speed("withdraw", "x-test", "c01", "--reason", "again").returncode, 0)
        self.ok("report", "x-test")
        report = (self.repo / "storage/coverage/debloat/speed/x-test/report.md").read_text()
        self.assertIn("## Withdrawn\n\n- push_down `test_a`: withdrawn, replaced by c02, which names its carrier", report)


# ---- other scope forms -------------------------------------------------------------------------------------

class ScopeTest(SpeedCase):
    def test_method_scope_offers_only_candidates_touching_it(self):
        self.scenario["scan"][X] = [row("test_a", 5, sleeps=True, observer_trait=False),
                                    row("test_b", 10, sleeps=True, observer_trait=False), row("test_c", 15, observer_trait=False)]
        self.start(f"{X}::test_b")
        slug = "x-test-test-b"
        self.propose(self.push_down("test_c"), slug=slug)
        offered = []
        while (c := self.next_candidate(slug)) is not None:
            offered.append(c["tests"])
            self.edit_record(lambda rec: next(x for x in rec["candidates"] if x["id"] == c["id"]).update(status="rejected"), slug)
        self.assertEqual(len(offered), 2)
        for tests in offered:
            self.assertIn(t(X, "test_b"), tests)

    def test_directory_scope_uses_one_branch_and_one_file_at_a_time(self):
        a, b = "tests/Unit/Group/ATest.php", "tests/Unit/Group/BTest.php"
        for f in (b, a):
            self.write(f, "x\n")
        self.commit_all("group")
        self.scenario["scan"] = {a: [row("test_a", 3, file=a, cls="A", sleeps=True)],
                                 b: [row("test_b", 3, file=b, cls="B", sleeps=True)]}
        self.scenario["junit"] = [[[a, "A", "test_a", 5.0, True], [b, "B", "test_b", 5.0, True]]]
        self.start("tests/Unit/Group")

        self.assertEqual(self.git("branch", "--show-current").strip(), "debloat/speed-group")
        rec = self.record("group")
        self.assertEqual(rec["files"], [a, b])
        first = self.next_candidate("group")
        self.assertEqual(first["tests"], [t(a, "test_a")])
        self.edit_record(lambda r: r["candidates"][[c["id"] for c in r["candidates"]].index(first["id"])].update(status="rejected"), "group")
        second = self.next_candidate("group")
        self.assertEqual(second["tests"], [t(b, "test_b")])

        self.scenario["old_scan"] = dict(self.scenario["scan"])
        self.scenario["junit"] += [[[b, "B", "test_b", 4.0, True]]] * 3
        self.write(b, "x\n// squeezed\n")
        before = len(self.calls("junit"))
        self.gate(second["id"], slug="group")
        for call in self.calls("junit")[before:]:
            self.assertEqual(call["files"], [b])

    def test_branch_scope_limits_candidates_to_changed_methods(self):
        self.write(X, "".join(f"line {i}\n" for i in range(1, 9)))
        self.commit_all("main test")
        self.git("push", "-q", "origin", "main")
        self.git("switch", "-q", "-c", "feat/x")
        self.write(X, "".join(f"line {i}\n" for i in range(1, 15)))
        self.commit_all("add test_b")
        self.scenario["scan"][X] = [row("test_a", 3, sleeps=True), row("test_b", 10, sleeps=True)]
        self.start("branch")

        self.assertEqual(self.git("branch", "--show-current").strip(), "debloat/speed-feat-x")
        self.propose(self.push_down("test_a"), self.push_down("test_b"), slug="feat-x")
        offered = [c["tests"] for c in self.record("feat-x")["candidates"]]
        self.assertEqual(offered, [[t(X, "test_b")], [t(X, "test_b")]])

    def test_unknown_scope_exits_2_and_prints_four_forms(self):
        for scope in ("nonsense", "repo", ""):
            with self.subTest(scope=scope):
                got = self.speed("start", scope)
                self.assertEqual(got.returncode, 2)
                for form in ("<file>", "<file>::<method>", "<dir>", "branch"):
                    self.assertIn(form, got.stderr)


# ---- report ------------------------------------------------------------------------------------------------

def stats(seconds, cases, methods, lines, fastest=0.1):
    return {"totals": [seconds] * 3, "cases": cases, "methods": methods, "lines": lines, "fastest": fastest}


class ReportTest(SpeedCase):
    def run_with(self, candidates, verifier=None, after=None):
        self.start()

        def fill(rec):
            rec["baseline"]["files"] = {X: stats(25.5, 141, 141, 5048)}
            rec["current"]["files"] = {X: after or stats(20.1, 120, 120, 4310, fastest=0.09)}
            rec["candidates"] = candidates
            rec["verifier"] = verifier
        self.edit_record(fill)

    def report(self):
        self.ok("report", "x-test")
        return (self.repo / "storage/coverage/debloat/speed/x-test/report.md").read_text()

    def accepted(self, cid="c01", lever="fold"):
        return {"id": cid, "lever": lever, "tests": [t(X, "test_a"), t(X, "test_b")], "status": "accepted", "commit": "abcdef1234567890",
                "numbers": {"before": 10.2, "after": 9.9, "mutation": {"killed_r": 12, "killed_n": 13, "lost": []}}}

    def rejected(self):
        return {"id": "c02", "lever": "move", "tests": [t(X, "test_c")], "status": "rejected", "reason": "lost_kill",
                "numbers": {"before": 9.9, "after": 9.5, "mutation": {"killed_r": 4, "killed_n": 3,
                                                                       "lost": [{"file": "app/A.php", "mutator": "Plus", "line": 7}]}}}

    def agree(self, cid="c01"):
        return {cid: {"candidate": cid, "outcome": "agree", "reason": "XTest.php:5 keeps it"}}

    def test_report_refuses_without_a_complete_verifier_file(self):
        self.run_with([self.accepted(), self.accepted("c03", "delete")], verifier=self.agree())
        got = self.speed("report", "x-test")
        self.assertNotEqual(got.returncode, 0)
        self.assertIn("c03", got.stderr)
        self.assertNotIn("c01 ", got.stderr)

    def test_report_refuses_without_a_verifier_file(self):
        self.run_with([self.accepted()], verifier=None)
        got = self.speed("report", "x-test")
        self.assertNotEqual(got.returncode, 0)
        self.assertIn("c01", got.stderr)
        self.assertFalse((self.repo / "storage/coverage/debloat/speed/x-test/report.md").exists())

    def test_report_sums_the_runs_every_file_has_after_a_five_pair_gate(self):
        five = {**stats(10.0, 60, 60, 2000), "totals": [10.0, 10.2, 9.8, 10.1, 9.9]}
        self.run_with([])
        self.edit_record(lambda rec: rec["current"].update(files={X: five, "tests/Unit/YTest.php": stats(5.0, 30, 30, 1000)}))

        self.assertIn("- Median seconds: 25.5 -> 15.0", self.report())

    def test_report_header_has_before_and_after_totals(self):
        self.run_with([])
        text = self.report()
        for pair in ("25.5 -> 20.1", "141 -> 120", "5048 -> 4310"):
            self.assertIn(pair, text)
        self.assertEqual(text.count("141 -> 120"), 2)

    def test_report_lists_each_accepted_change_with_numbers(self):
        self.run_with([self.accepted()], verifier=self.agree())
        line = next(x for x in self.section(self.report(), "Accepted").splitlines() if x.startswith("- "))
        for part in ("fold", "abcdef1234", "10.20 s -> 9.90 s", "removed or changed tests 12", "replacements 13", "lost 0"):
            self.assertIn(part, line)

    def test_report_lists_each_rejected_candidate_with_its_gate(self):
        self.run_with([self.rejected()])
        line = next(x for x in self.section(self.report(), "Rejected").splitlines() if x.startswith("- "))
        for part in ("move", "lost_kill", "9.90 s", "9.50 s", "Plus app/A.php:7"):
            self.assertIn(part, line)

    def test_rejected_inconclusive_mutation_names_its_cause(self):
        inconclusive = {"id": "c04", "lever": "fold", "tests": [t(X, "test_a")], "status": "rejected",
                        "reason": "mutation_inconclusive", "numbers": {"before": 10.2, "after": 9.9,
                                                                       "why": "replacement side: 1 mutants timed out"}}
        self.run_with([inconclusive])
        line = next(x for x in self.section(self.report(), "Rejected").splitlines() if x.startswith("- "))
        self.assertIn("mutation_inconclusive", line)
        self.assertIn("replacement side: 1 mutants timed out", line)

    def test_disputed_change_is_listed_and_not_reverted(self):
        self.run_with([self.accepted()], verifier={"c01": {"candidate": "c01", "outcome": "disagree", "reason": "gone",
                                                          "quote": "$r->assertOk()"}})
        head = self.git("rev-parse", "HEAD").strip()
        disputed = self.section(self.report(), "Disputed")
        self.assertIn("abcdef1234", disputed)
        self.assertIn("$r->assertOk()", disputed)
        self.assertEqual(self.git("rev-parse", "HEAD").strip(), head)

    def test_report_states_the_floor_share(self):
        self.run_with([])
        [floor] = [x for x in self.report().splitlines() if x.startswith("Floor")]
        for part in ("0.09 s", "120 test cases", "10.8 s of 20.1 s", "53.7%", "no test edit removes this cost"):
            self.assertIn(part, floor)

    def test_report_labels_local_times_and_prints_no_ci_time(self):
        self.run_with([self.accepted(), self.rejected()], verifier=self.agree())
        text = self.report()
        self.assertIn("measured locally in the app container", text)
        for line in text.splitlines():
            self.assertFalse(re.search(r"\bCI\b", line) and re.search(r"\d\s*s\b", line), line)

    def test_report_with_no_candidate_says_no_lever_found(self):
        self.run_with([])
        text = self.report()
        self.assertIn("no lever found", text)
        self.assertIn("Floor", text)

    def test_report_ends_with_branch_and_diff_command(self):
        self.run_with([])
        start = self.record()["start_sha"]
        self.assertEqual(self.report().splitlines()[-2:], ["debloat/speed-x-test", f"git diff {start}..debloat/speed-x-test"])

    @staticmethod
    def section(text, name):
        return re.search(rf"^## {name}$(.*?)(?=^## |\Z)", text, re.M | re.S).group(1)


if __name__ == "__main__":
    unittest.main()
