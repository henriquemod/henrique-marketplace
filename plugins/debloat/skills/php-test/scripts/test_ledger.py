"""Proofs for ledger.py. Every test runs the command as a subprocess in a throwaway git repo, with audit.py and
redundancy.py replaced by stubs through DEBLOAT_SCRIPTS, so no container is needed."""

import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from datetime import date
from pathlib import Path

import ledger

STUB_AUDIT = '''
import json, os, sys, time
from pathlib import Path
if os.environ.get("STUB_MARK"):
    Path(os.environ["STUB_MARK"]).write_text("up")
deadline = time.time() + 20
while os.environ.get("STUB_GATE") and not Path(os.environ["STUB_GATE"]).exists() and time.time() < deadline:
    time.sleep(0.05)
out = Path(sys.argv[sys.argv.index("--out") + 1])
out.mkdir(parents=True, exist_ok=True)
rows = json.loads(Path(os.environ["STUB_INVENTORY"]).read_text())
(out / "inventory.json").write_text(json.dumps(rows))
print(json.dumps({"scope": sys.argv[1], "methods": len(rows), "db_free_files": [], "top": []}))
if os.environ.get("STUB_EXIT"):
    sys.stderr.write("app container is down\\n")
    sys.exit(int(os.environ["STUB_EXIT"]))
'''

STUB_REDUNDANCY = '''
import json, os, sys
source = sys.argv[2]
lost = ["m7"] if "Lossy" in source else []
print(json.dumps({"source": source, "without": sys.argv[sys.argv.index("--without") + 1:], "lost": lost,
                  "msi": [80.0, 70.0 if lost else 80.0], "inconclusive": None}))
if os.environ.get("STUB_RED_FAIL_ON") and os.environ["STUB_RED_FAIL_ON"] in source:
    sys.stderr.write("Infection did not run\\n")
    sys.exit(1)
'''

ALPHA, BETA = "Tests\\Unit\\AlphaTest", "Tests\\Unit\\BetaTest"
PLUGIN_JSON = Path(__file__).resolve().parents[3] / ".claude-plugin" / "plugin.json"
TIMED = {"time": 0.4, "runs": 1, "skipped": 0, "assertions": 1}


def method(cls, name, file, line, priority=None, body="b", setup="s", junit=None):
    row = {"class": cls, "method": name, "file": file, "line": line, "end": line + 5, "findings": ["zero_assert"],
           "exact": body, "setup_hash": setup, "junit": junit, "cluster": None}
    return {**row, "priority": priority} if priority is not None else row


def base_inventory():
    a, b = "tests/Unit/AlphaTest.php", "tests/Unit/BetaTest.php"
    return [method(ALPHA, "test_a", a, 10, 0.9, "a1", "s1", TIMED),
            method(ALPHA, "test_b", a, 30, 0.5, "b1", "s1", TIMED),
            method(BETA, "test_c", b, 8, 0.7, "c1", "t1"),
            method(BETA, "test_ok", b, 40, None, "o1", "t1", TIMED)]


class LedgerCase(unittest.TestCase):
    def setUp(self):
        tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, tmp, True)
        self.tmp, self.repo, self.stubs = tmp, tmp / "repo", tmp / "stubs"
        self.repo.mkdir()
        self.stubs.mkdir()
        (self.stubs / "audit.py").write_text(STUB_AUDIT)
        (self.stubs / "redundancy.py").write_text(STUB_REDUNDANCY)
        (self.repo / "phpunit.xml").write_text("<phpunit><testsuites/></phpunit>")
        (self.repo / "README").write_text("fixture")
        for args in (["init", "-q"], ["add", "."], ["-c", "user.name=t", "-c", "user.email=t@t", "-c", "commit.gpgsign=false",
                                                   "commit", "-q", "-m", "init"]):
            subprocess.run(["git", *args], cwd=self.repo, check=True, capture_output=True)
        self.state = self.repo / "storage/coverage/debloat"
        self.set_inventory(base_inventory())

    def set_inventory(self, rows):
        (self.tmp / "inventory.json").write_text(json.dumps(rows))

    def run_ledger(self, *args, **env):
        return subprocess.run([sys.executable, ledger.__file__, *args], cwd=self.repo, capture_output=True, text=True,
                              env={**os.environ, "DEBLOAT_SCRIPTS": str(self.stubs),
                                   "STUB_INVENTORY": str(self.tmp / "inventory.json"), **env})

    def start(self, *args, **env):
        got = self.run_ledger("start", *args, **env)
        self.assertEqual(got.returncode, 0, got.stderr)
        return got.stdout.split()[0]

    def ledger_json(self):
        return json.loads((self.state / "ledger.json").read_text())["tests"]

    def edit_ledger(self, fn):
        """Seeds state a later command would have written. Deleting the hash is the way to accept an edit."""
        path = self.state / "ledger.json"
        data = json.loads(path.read_text())
        fn(data["tests"])
        path.write_text(json.dumps(data))
        (self.state / "ledger.sha1").unlink(missing_ok=True)

    def snapshot(self):
        return {p.name: p.read_bytes() for p in self.state.glob("ledger.*") if p.suffix != ".lock"}

    def manifest(self, run_id):
        return json.loads((self.state / "runs" / run_id / "manifest.json").read_text())


def section(text, name):
    return re.search(rf"^## {re.escape(name)}$(.*?)(?=^## |\Z)", text, re.M | re.S).group(1)


class StartTest(LedgerCase):
    def test_start_writes_manifest_with_provenance(self):
        """The run records where it came from: sha, dirty flag, config hash, scope, plugin, CI inputs, coverage."""
        sources = ["--junit-source", "/ci/a.xml", "111", "success", "--junit-source", "/ci/b.xml", "222", "failure"]
        run_id = self.start("repo", *sources)
        m = self.manifest(run_id)
        head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=self.repo, capture_output=True, text=True).stdout.strip()
        self.assertEqual(m["git_sha"], head)
        self.assertIs(m["dirty"], False)
        self.assertEqual(m["phpunit_sha1"], hashlib.sha1((self.repo / "phpunit.xml").read_bytes()).hexdigest())
        self.assertEqual(m["scope"], "repo")
        self.assertEqual(m["plugin_version"], json.loads(PLUGIN_JSON.read_text())["version"])
        self.assertEqual(m["junit_sources"], [{"path": "/ci/a.xml", "ci_run_id": "111", "conclusion": "success"},
                                              {"path": "/ci/b.xml", "ci_run_id": "222", "conclusion": "failure"}])
        self.assertEqual((m["methods_timed"], m["methods_in_scope"]), (3, 4))

        self.assertIs(self.manifest(self.start("repo"))["dirty"], False)  # the run's own storage is not a change
        (self.repo / "README").write_text("edited after the commit")
        self.assertIs(self.manifest(self.start("repo"))["dirty"], True)

    def test_start_accepts_four_scope_forms_and_refuses_the_rest(self):
        (self.repo / "tests").mkdir()
        (self.repo / "tests/ATest.php").write_text("<?php")
        for scope in ("branch", "repo", "tests", "tests/ATest.php"):
            with self.subTest(scope=scope):
                self.assertEqual(self.run_ledger("start", scope).returncode, 0)
        shutil.rmtree(self.state)
        for scope in ("free text about the suite", "tests/Missing", ""):
            with self.subTest(scope=scope):
                got = self.run_ledger("start", scope)
                self.assertEqual(got.returncode, 2)
                for form in ("branch", "repo", "directory", "file"):
                    self.assertIn(form, got.stderr)
                self.assertFalse(self.state.exists())

    def test_start_prints_only_run_id_and_paths(self):
        got = self.run_ledger("start", "repo", "--batch", "2")
        self.assertEqual(got.returncode, 0, got.stderr)
        lines = got.stdout.splitlines()
        run = self.state / "runs" / lines[0]
        batch_files = sorted((run / "batches").glob("*.json"))
        self.assertEqual(len(batch_files), 2)
        self.assertEqual(lines[1:], [str(Path("storage/coverage/debloat/runs") / lines[0] / name)
                                     for name in ["manifest.json", "summary.json"]]
                         + [str(Path("storage/coverage/debloat/runs") / lines[0] / "batches" / f.name) for f in batch_files])
        self.assertTrue(all((self.repo / p).exists() for p in lines[1:]))

    def test_new_lead_enters_ledger_open_with_body_hash(self):
        self.start("repo")
        tests = self.ledger_json()
        self.assertEqual(set(tests), {f"{ALPHA}::test_a", f"{ALPHA}::test_b", f"{BETA}::test_c"})
        row = tests[f"{ALPHA}::test_a"]
        self.assertEqual(row["status"], "open")
        self.assertEqual((row["hash"]["body"], row["hash"]["setup"]), ("a1", "s1"))
        self.assertEqual(json.loads((self.state / "ledger.json").read_text())["version"], 1)

    def test_changed_body_or_setup_reopens_row_and_keeps_old_verdict(self):
        self.start("repo")
        a, b, c = f"{ALPHA}::test_a", f"{ALPHA}::test_b", f"{BETA}::test_c"

        def judged(tests):
            for k in (a, b, c):
                tests[k].update(status="kept", verdict="keep")
        self.edit_ledger(judged)
        inv = base_inventory()
        inv[0]["exact"] = "a2"        # the method body changed
        inv[1]["setup_hash"] = "s2"   # only the class's setUp changed
        self.set_inventory(inv)
        self.start("repo")
        tests = self.ledger_json()
        for k in (a, b):
            with self.subTest(test=k):
                self.assertEqual(tests[k]["status"], "open")
                last = tests[k]["history"][-1]
                self.assertEqual((last["note"], last["verdict"], last["from"], last["to"]), ("body changed", "keep", "kept", "open"))
        self.assertEqual((tests[a]["hash"]["body"], tests[b]["hash"]["setup"]), ("a2", "s2"))
        self.assertEqual(tests[c]["status"], "kept")  # nothing changed: stays judged

    def test_start_selects_open_leads_by_priority_within_limit(self):
        self.start("repo")
        self.edit_ledger(lambda tests: tests[f"{ALPHA}::test_a"].update(status="kept"))
        run_id = self.start("repo", "--limit", "2", "--batch", "1")
        self.assertEqual(self.manifest(run_id)["selected"], [f"{BETA}::test_c", f"{ALPHA}::test_b"])
        batches = [json.loads(p.read_text()) for p in sorted((self.state / "runs" / run_id / "batches").glob("*.json"))]
        self.assertEqual([[x["test"] for x in b["leads"]] for b in batches], [[f"{BETA}::test_c"], [f"{ALPHA}::test_b"]])
        self.assertIn(f"{ALPHA}::test_a", [x["test"] for x in batches[1]["inventory"]])

    def test_start_twice_writes_identical_batches(self):
        tied = [method(ALPHA, f"test_t{n}", f"tests/Unit/{f}Test.php", n, 0.5) for f, n in (("Zed", 5), ("Aaa", 30), ("Aaa", 7))]
        self.set_inventory(base_inventory() + tied)
        first, second = self.start("repo", "--batch", "2"), self.start("repo", "--batch", "2")
        names = lambda run_id: sorted(p.name for p in (self.state / "runs" / run_id / "batches").glob("*.json"))  # noqa: E731
        self.assertEqual(names(first), names(second))
        self.assertGreater(len(names(first)), 1)
        for name in names(first):
            with self.subTest(batch=name):
                self.assertEqual((self.state / "runs" / first / "batches" / name).read_bytes(),
                                 (self.state / "runs" / second / "batches" / name).read_bytes())


class LedgerGuardTest(LedgerCase):
    def test_history_is_append_only(self):
        self.start("repo")
        key = f"{ALPHA}::test_a"
        created = self.ledger_json()[key]["history"]
        self.assertEqual(len(created), 1)
        self.assertEqual((created[0]["from"], created[0]["to"], created[0]["command"]), (None, "open", "start"))
        self.assertRegex(created[0]["date"], r"^\d{4}-\d{2}-\d{2}$")

        earlier = [{"from": "open", "to": "proposed", "command": "record", "date": "2026-01-02", "odd": [1, {"x": None}]},
                   {"from": "proposed", "to": "kept", "command": "decide", "date": "2026-01-03"}]
        self.edit_ledger(lambda tests: tests[key].update(status="kept", history=earlier))
        inv = base_inventory()
        inv[0]["exact"] = "changed"
        self.set_inventory(inv)
        self.start("repo")
        history = self.ledger_json()[key]["history"]
        self.assertEqual(len(history), 3)
        self.assertEqual([json.dumps(e, sort_keys=True) for e in history[:2]], [json.dumps(e, sort_keys=True) for e in earlier])
        self.assertEqual((history[2]["from"], history[2]["to"], history[2]["command"]), ("kept", "open", "start"))
        self.assertRegex(history[2]["date"], r"^\d{4}-\d{2}-\d{2}$")

    def test_second_command_on_a_locked_ledger_exits_busy(self):
        self.start("repo")
        before = self.snapshot()
        mark, gate = self.tmp / "mark", self.tmp / "gate"
        first = subprocess.Popen([sys.executable, ledger.__file__, "start", "repo"], cwd=self.repo, stdout=subprocess.PIPE,
                                 stderr=subprocess.PIPE, text=True,
                                 env={**os.environ, "DEBLOAT_SCRIPTS": str(self.stubs), "STUB_MARK": str(mark),
                                      "STUB_GATE": str(gate), "STUB_INVENTORY": str(self.tmp / "inventory.json")})
        self.addCleanup(first.kill)
        deadline = time.time() + 10
        while not mark.exists() and time.time() < deadline:
            time.sleep(0.05)
        self.assertTrue(mark.exists(), "the first command never reached audit.py")

        got = self.run_ledger("start", "repo")
        self.assertEqual(got.returncode, 1)
        self.assertIn("ledger busy", got.stderr)
        self.assertEqual(self.snapshot(), before)

        gate.write_text("go")
        _, first_err = first.communicate(timeout=20)
        self.assertEqual(first.returncode, 0, first_err)


class DependencyFailureTest(LedgerCase):
    def test_failed_audit_leaves_ledger_unchanged(self):
        self.start("repo")
        before = self.snapshot()
        inv = base_inventory() + [method(BETA, "test_new", "tests/Unit/BetaTest.php", 60, 0.8)]
        self.set_inventory(inv)
        got = self.run_ledger("start", "repo", STUB_EXIT="3")
        self.assertNotEqual(got.returncode, 0)
        self.assertEqual(self.snapshot(), before)

    def test_failed_leave_out_leaves_ledger_unchanged(self):
        run_id = self.start("repo")
        a, c = f"{ALPHA}::test_a", f"{BETA}::test_c"

        def need_evidence(tests):
            tests[a].update(status="needs_evidence", source="app/Models/Freight.php")
            tests[c].update(status="needs_evidence", source="app/Models/Driver.php")
        self.edit_ledger(need_evidence)
        self.run_ledger("report", run_id)  # accepts the seeded edit and writes its hash
        before = self.snapshot()
        got = self.run_ledger("evidence", run_id, STUB_RED_FAIL_ON="Driver")  # the second source fails after the first passed
        self.assertNotEqual(got.returncode, 0)
        self.assertEqual(self.snapshot(), before)

    def test_evidence_writes_lost_and_msi_and_proposes_clean_rows(self):
        run_id = self.start("repo")
        a, c = f"{ALPHA}::test_a", f"{BETA}::test_c"

        def need_evidence(tests):
            tests[a].update(status="needs_evidence", source="app/Models/Freight.php")
            tests[c].update(status="needs_evidence", source="app/Models/LossyDriver.php")
        self.edit_ledger(need_evidence)
        got = self.run_ledger("evidence", run_id)
        self.assertEqual(got.returncode, 0, got.stderr)
        tests = self.ledger_json()
        self.assertEqual(tests[a]["status"], "proposed")
        self.assertEqual(tests[a]["evidence"], {"lost": [], "inconclusive": None, "msi": [80.0, 80.0]})
        self.assertEqual(tests[c]["status"], "needs_evidence")
        self.assertEqual(tests[c]["evidence"], {"lost": ["m7"], "inconclusive": None, "msi": [80.0, 70.0]})
        self.assertEqual(tests[a]["history"][-1]["to"], "proposed")


class ReportTest(LedgerCase):
    def report(self, run_id):
        got = self.run_ledger("report", run_id)
        self.assertEqual(got.returncode, 0, got.stderr)
        return (self.state / "runs" / run_id / "report.md").read_text()

    def test_report_has_count_header_and_fixed_sections(self):
        statuses = [("kept", 1), ("proposed", 2), ("needs_evidence", 3), ("verified", 4), ("disputed", 5),
                    ("accepted", 6), ("open", 7)]
        order = [s for s, n in statuses for _ in range(n)]
        path = "tests/Unit/ManyTest.php"
        inv = [method(ALPHA, f"test_{i:02d}", path, 10 + i, 0.9 - i / 100) for i in range(len(order))]
        inv += [method(ALPHA, "test_fine_1", path, 900), method(ALPHA, "test_fine_2", path, 910)]
        self.set_inventory(inv)
        run_id = self.start("repo")
        self.edit_ledger(lambda tests: [tests[f"{ALPHA}::test_{i:02d}"].update(status=s) for i, s in enumerate(order)])
        text = self.report(run_id)

        header = text.splitlines()[0]
        counts = {k: int(v) for k, v in (p.rsplit(": ", 1) for p in header.split(", "))}
        self.assertEqual(counts, {"methods": 30, "leads": 28, "reviewed": 21, "kept": 1, "proposed": 2, "needs evidence": 3,
                                  "verified": 4, "disputed": 5, "unreviewed": 7})
        self.assertEqual(re.findall(r"^## (.+)$", text, re.M),
                         ["Proposals", "Templates and database-free files", "Kept on purpose", "Disputed", "Not settled"])

    def test_unreviewed_lead_is_listed_under_not_settled(self):
        run_id = self.start("repo")
        kept = f"{ALPHA}::test_a"
        self.edit_ledger(lambda tests: tests[kept].update(status="kept"))
        text = self.report(run_id)
        settled = section(text, "Not settled")
        for k in (f"{ALPHA}::test_b", f"{BETA}::test_c"):
            line = next(line for line in settled.splitlines() if k in line)
            self.assertIn("unreviewed", line)
        self.assertNotIn(kept, settled)
        self.assertIn(kept, section(text, "Kept on purpose"))

    def test_report_prints_timed_share_and_junit_runs(self):
        run_id = self.start("repo", "--junit-source", "/ci/a.xml", "111", "success",
                            "--junit-source", "/ci/b.xml", "222", "failure")
        m = self.manifest(run_id)
        lines = self.report(run_id).splitlines()
        self.assertIn(f"{m['methods_timed']} of {m['methods_in_scope']} methods timed", lines)
        self.assertEqual((m["methods_timed"], m["methods_in_scope"]), (3, 4))
        for source in m["junit_sources"]:
            line = next(line for line in lines if source["ci_run_id"] in line)
            self.assertIn(source["conclusion"], line)
        self.assertNotIn("failure", next(line for line in lines if "111" in line))


STUB_LEAVE_OUT = """
import json, os, sys
source = sys.argv[2]
with open(os.environ["STUB_LOG"], "a") as log:
    log.write(json.dumps(sys.argv[1:]) + "\\n")
lost = ["m7"] if "Lossy" in source else []
print(json.dumps({"source": source, "lost": lost, "msi": [80.0, 70.0 if lost else 80.0],
                  "inconclusive": "a left-out test ran again" if "Shaky" in source else None}))
"""
ALPHA_FILE = "tests/Unit/AlphaTest.php"


def verdict(test, name, **fields):
    return {"test": test, "verdict": name, "why": f"why {test}", **fields}


def keep(*tests):
    return [verdict(t, "keep") for t in tests]


def leads_in_one_file(*names):
    return [method(ALPHA, n, ALPHA_FILE, 10 + 10 * i, round(0.9 - i / 100, 2)) for i, n in enumerate(names)]


def lead_id(name):
    return f"{ALPHA}::{name}"


class RecordCase(LedgerCase):
    def write_verdicts(self, run_id, rows, batch=1):
        folder = self.state / "runs" / run_id / "verdicts"
        folder.mkdir(exist_ok=True)
        path = folder / f"batch-{batch:02d}.json"
        path.write_text(json.dumps({"batch": batch, "verdicts": rows}))
        return path

    def record(self, run_id, rows, batch=1):
        return self.run_ledger("record", run_id, str(self.write_verdicts(run_id, rows, batch)))

    def recorded(self, run_id, rows):
        got = self.record(run_id, rows)
        self.assertEqual(got.returncode, 0, got.stderr)
        return self.ledger_json()

    def refused(self, run_id, rows, *named):
        before = self.snapshot()
        got = self.record(run_id, rows)
        self.assertEqual(got.returncode, 1, got.stdout)
        for text in named:
            self.assertIn(text, got.stderr)
        self.assertEqual(self.snapshot(), before)

    def write_results(self, run_id, results, name="verifier.json"):
        path = self.state / "runs" / run_id / name
        path.write_text(json.dumps({"results": results}))
        return path

    def fresh_lead(self):
        """One open lead, `test_a`, in a ledger of its own."""
        shutil.rmtree(self.state, ignore_errors=True)
        self.set_inventory(leads_in_one_file("test_a"))
        return self.start("repo")

    def evidence_stub(self):
        (self.stubs / "redundancy.py").write_text(STUB_LEAVE_OUT)
        return self.tmp / "leave-out.log"

    def leave_outs(self, run_id, log):
        got = self.run_ledger("evidence", run_id, STUB_LOG=str(log))
        self.assertEqual(got.returncode, 0, got.stderr)
        return [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []


class SelectionTest(LedgerCase):
    def test_selection_takes_top_open_leads_in_file_batches(self):
        def lead_rows(prefix, count, top):
            cls, file = f"Tests\\Unit\\{prefix}Test", f"tests/Unit/{prefix}Test.php"
            return [method(cls, f"test_{prefix}_{i}", file, 10 + 10 * i, round(top - i * 0.001, 4)) for i in range(count)]
        low, big = lead_rows("Low", 10, 0.1), lead_rows("Big", 18, 0.95)
        mid = lead_rows("One", 8, 0.8) + lead_rows("Two", 8, 0.7) + lead_rows("Three", 6, 0.6)
        self.set_inventory(low + big + mid)  # the lowest priorities come first in file order
        run_id = self.start("repo")

        batches = [json.loads(p.read_text()) for p in sorted((self.state / "runs" / run_id / "batches").glob("*.json"))]
        placed = [[x["test"] for x in b["leads"]] for b in batches]
        expected = {f"{r['class']}::{r['method']}" for r in big + mid}
        self.assertEqual(len(expected), 40)
        self.assertEqual({t for b in placed for t in b}, expected)
        self.assertEqual(sum(map(len, placed)), 40)
        self.assertEqual(set(self.manifest(run_id)["selected"]), expected)
        for group in placed:
            files = {t.split("::")[0] for t in group}
            if "Tests\\Unit\\BigTest" in files:
                self.assertEqual((files, len(group)), ({"Tests\\Unit\\BigTest"}, 18))
            else:
                self.assertLessEqual(len(group), 15)
        for prefix in ("Big", "One", "Two", "Three"):
            holding = [g for g in placed if any(t.startswith(f"Tests\\Unit\\{prefix}Test::") for t in g)]
            self.assertEqual(len(holding), 1, f"{prefix}'s leads were split across batches")


class RecordGateTest(RecordCase):
    def test_record_refuses_batch_missing_a_lead(self):
        run_id = self.start("repo")
        rows = keep(lead_id("test_a"), lead_id("test_b"))  # test_c of the same batch has no verdict
        self.refused(run_id, rows, f"{BETA}::test_c")

    def test_record_refuses_unknown_verdict(self):
        run_id = self.start("repo")
        everything = [lead_id("test_a"), lead_id("test_b"), f"{BETA}::test_c"]
        rows = keep(*everything[:2]) + [verdict(everything[2], "remove")]
        self.refused(run_id, rows, "remove")

    def test_keep_verdict_sets_kept(self):
        run_id = self.start("repo")
        tests = self.recorded(run_id, keep(lead_id("test_a"), lead_id("test_b"), f"{BETA}::test_c"))
        for t in tests.values():
            self.assertEqual(t["status"], "kept")
            self.assertEqual(t["verdict"], "keep")
            self.assertEqual((t["history"][-1]["from"], t["history"][-1]["to"]), ("open", "kept"))

    def test_verdicts_without_evidence_need_are_proposed(self):
        names = ["test_move", "test_strengthen", "test_cheapen", "test_replace", "test_delete", "test_merge"]
        self.set_inventory(leads_in_one_file(*names))
        run_id = self.start("repo")
        obsolete = [{"obligation": "o", "destination": "obsolete: the feature is gone"}]
        rows = [verdict(lead_id("test_move"), "move"),
                verdict(lead_id("test_strengthen"), "strengthen"),
                verdict(lead_id("test_cheapen"), "cheapen", lever="fixture", helper="createFreight"),
                verdict(lead_id("test_replace"), "replace", replacement={"registry": "routes", "property": "gate", "cluster": "ab12"}),
                verdict(lead_id("test_delete"), "delete", reason="vacuous", obligations=obsolete),
                verdict(lead_id("test_merge"), "merge", obligations=obsolete)]
        tests = self.recorded(run_id, rows)
        for name in names:
            with self.subTest(verdict=name):
                self.assertEqual(tests[lead_id(name)]["status"], "proposed")

    def test_delete_and_merge_destinations(self):
        (self.repo / "tests/Unit").mkdir(parents=True)
        (self.repo / "tests/Unit/Dest.php").write_text("one\ntwo\nthree\n")
        accepted = ["tests/Unit/Dest.php:3", "tests/Unit/Dest.php:1", "obsolete: the feature is gone", "vacuous: asserts nothing"]
        refused = {"empty": "", "missing file": "tests/Unit/Nope.php:1", "line past the end": "tests/Unit/Dest.php:4",
                   "line zero": "tests/Unit/Dest.php:0", "no line": "tests/Unit/Dest.php", "obsolete without reason": "obsolete:",
                   "vacuous without reason": "vacuous:  "}
        for name in ("delete", "merge"):
            for dest in accepted:
                with self.subTest(verdict=name, accepted=dest):
                    run_id = self.fresh_lead()
                    tests = self.recorded(run_id, [verdict(lead_id("test_a"), name, obligations=[{"obligation": "o", "destination": dest}])])
                    self.assertEqual(tests[lead_id("test_a")]["status"], "proposed")
            for label, dest in refused.items():
                with self.subTest(verdict=name, refused=label):
                    run_id = self.fresh_lead()
                    self.refused(run_id, [verdict(lead_id("test_a"), name, obligations=[{"obligation": "o", "destination": dest}])])
            for label, obligations in {"key missing": None, "empty list": []}.items():
                with self.subTest(verdict=name, refused=f"no obligation, {label}"):
                    run_id = self.fresh_lead()
                    fields = {} if obligations is None else {"obligations": obligations}
                    self.refused(run_id, [verdict(lead_id("test_a"), name, **fields)])
            with self.subTest(verdict=name, refused="one good destination does not cover a bad one"):
                run_id = self.fresh_lead()
                both = [{"obligation": "o", "destination": accepted[0]}, {"obligation": "p", "destination": "tests/Unit/Nope.php:1"}]
                self.refused(run_id, [verdict(lead_id("test_a"), name, obligations=both)])

    def test_record_refuses_replace_without_registry_property_cluster(self):
        whole = {"registry": "routes", "property": "gate", "cluster": "ab12cd34ef56"}
        broken = {"no replacement": None, "empty replacement": {}, "no registry": {**whole, "registry": ""},
                  "no property": {k: v for k, v in whole.items() if k != "property"},
                  "no cluster": {k: v for k, v in whole.items() if k != "cluster"}}
        for label, replacement in broken.items():
            with self.subTest(case=label):
                run_id = self.fresh_lead()
                fields = {} if replacement is None else {"replacement": replacement}
                self.refused(run_id, [verdict(lead_id("test_a"), "replace", **fields)])
        run_id = self.fresh_lead()
        tests = self.recorded(run_id, [verdict(lead_id("test_a"), "replace", replacement=whole)])
        self.assertEqual(tests[lead_id("test_a")]["replacement"], whole)

    def test_cheapen_levers(self):
        for lever, fields in {"fixture": {"helper": "createFreight"}, "observers": {}}.items():
            with self.subTest(accepted=lever):
                run_id = self.fresh_lead()
                tests = self.recorded(run_id, [verdict(lead_id("test_a"), "cheapen", lever=lever, **fields)])
                self.assertEqual((tests[lead_id("test_a")]["status"], tests[lead_id("test_a")]["lever"]), ("proposed", lever))
        for label, fields in {"other lever": {"lever": "mocks"}, "no lever": {},
                              "fixture without helper": {"lever": "fixture"}}.items():
            with self.subTest(refused=label):
                run_id = self.fresh_lead()
                self.refused(run_id, [verdict(lead_id("test_a"), "cheapen", **fields)])

    def test_duplicate_delete_and_dropping_merge_need_evidence(self):
        (self.repo / "tests").mkdir()
        (self.repo / "tests/Dest.php").write_text("x\n")
        self.set_inventory(leads_in_one_file("test_del", "test_merge"))
        run_id = self.start("repo")
        there = [{"obligation": "o", "destination": "tests/Dest.php:1"}]
        tests = self.recorded(run_id, [
            verdict(lead_id("test_del"), "delete", reason="duplicate", source="app/Models/Freight.php", obligations=there),
            verdict(lead_id("test_merge"), "merge", drops=["case 2"], source="app/Models/Driver.php", obligations=there)])
        self.assertEqual((tests[lead_id("test_del")]["status"], tests[lead_id("test_del")]["source"]), ("needs_evidence", "app/Models/Freight.php"))
        self.assertEqual((tests[lead_id("test_merge")]["status"], tests[lead_id("test_merge")]["source"]), ("needs_evidence", "app/Models/Driver.php"))

    def test_evidence_rows_without_source_are_refused(self):
        (self.repo / "tests").mkdir()
        (self.repo / "tests/Dest.php").write_text("x\n")
        there = [{"obligation": "o", "destination": "tests/Dest.php:1"}]
        cases = {"duplicate delete": verdict(lead_id("test_a"), "delete", reason="duplicate", obligations=there),
                 "duplicate delete, blank source": verdict(lead_id("test_a"), "delete", reason="duplicate", source=" ", obligations=there),
                 "dropping merge": verdict(lead_id("test_a"), "merge", drops=["case 2"], obligations=there)}
        for label, row in cases.items():
            with self.subTest(case=label):
                self.refused(self.fresh_lead(), [row])

    def test_reviewer_may_judge_unselected_methods_in_batch_files(self):
        self.set_inventory(base_inventory() + [method(ALPHA, "test_fine", "tests/Unit/AlphaTest.php", 50, None, "f1", "s1")])
        run_id = self.start("repo", "--limit", "1")  # selects test_a alone: the batch holds AlphaTest.php
        selected, unselected_lead, not_a_lead, outside = lead_id("test_a"), lead_id("test_b"), lead_id("test_fine"), f"{BETA}::test_c"
        self.assertEqual(self.manifest(run_id)["selected"], [selected])
        self.refused(run_id, keep(selected, outside), outside)  # BetaTest.php is in no batch file
        self.refused(run_id, keep(selected) + keep("Tests\\Unit\\NobodyTest::test_x"), "NobodyTest::test_x")

        tests = self.recorded(run_id, keep(selected) + [verdict(unselected_lead, "strengthen"), verdict(not_a_lead, "keep")])
        self.assertEqual((tests[selected]["origin"], tests[selected]["status"]), ("audit", "kept"))
        self.assertEqual((tests[unselected_lead]["origin"], tests[unselected_lead]["status"]), ("reviewer", "proposed"))
        self.assertEqual((tests[not_a_lead]["origin"], tests[not_a_lead]["status"]), ("reviewer", "kept"))
        self.assertEqual(tests[not_a_lead]["hash"], {"body": "f1", "setup": "s1"})
        self.start("repo", "--limit", "1")  # a later run reads the reviewer-made row without reopening it
        self.assertEqual(self.ledger_json()[not_a_lead]["status"], "kept")

    def test_record_reads_a_directory_and_refuses_rows_already_judged(self):
        run_id = self.start("repo", "--batch", "2")
        self.write_verdicts(run_id, keep(lead_id("test_a"), lead_id("test_b")), batch=1)
        self.write_verdicts(run_id, keep(f"{BETA}::test_c"), batch=2)
        got = self.run_ledger("record", run_id, str(self.state / "runs" / run_id / "verdicts"))
        self.assertEqual(got.returncode, 0, got.stderr)
        self.assertEqual({t["status"] for t in self.ledger_json().values()}, {"kept"})
        before = self.snapshot()
        again = self.run_ledger("record", run_id, str(self.state / "runs" / run_id / "verdicts"))
        self.assertEqual(again.returncode, 1)
        self.assertIn("already kept", again.stderr)
        self.assertEqual(self.snapshot(), before)


class EvidenceFlowTest(RecordCase):
    def need_evidence(self, run_id, sources):
        """Records a duplicate delete for each test, measured on the source given for it."""
        (self.repo / "tests").mkdir(exist_ok=True)
        (self.repo / "tests/Dest.php").write_text("x\n")
        there = [{"obligation": "o", "destination": "tests/Dest.php:1"}]
        self.recorded(run_id, [verdict(lead_id(n), "delete", reason="duplicate", source=src, obligations=there)
                               for n, src in sources.items()])

    def test_evidence_runs_one_leave_out_per_source(self):
        log = self.evidence_stub()
        self.set_inventory(leads_in_one_file("test_a", "test_b", "test_c"))
        run_id = self.start("repo")
        self.need_evidence(run_id, {"test_a": "app/Freight.php", "test_b": "app/Freight.php", "test_c": "app/Driver.php"})

        calls = self.leave_outs(run_id, log)
        self.assertEqual(len(calls), 2)
        by_source = {c[1]: sorted(c[c.index("--without") + 1:]) for c in calls}
        self.assertEqual(by_source, {"app/Freight.php": [lead_id("test_a"), lead_id("test_b")], "app/Driver.php": [lead_id("test_c")]})
        for name in ("test_a", "test_b", "test_c"):
            evidence = self.ledger_json()[lead_id(name)]["evidence"]
            self.assertEqual(evidence, {"lost": [], "inconclusive": None, "msi": [80.0, 80.0]})

    def test_lost_or_inconclusive_keeps_rows_needing_evidence(self):
        log = self.evidence_stub()
        self.set_inventory(leads_in_one_file("test_a", "test_b"))
        run_id = self.start("repo")
        self.need_evidence(run_id, {"test_a": "app/LossyFreight.php", "test_b": "app/ShakyDriver.php"})
        self.leave_outs(run_id, log)

        tests = self.ledger_json()
        self.assertEqual((tests[lead_id("test_a")]["status"], tests[lead_id("test_a")]["evidence"]["lost"]), ("needs_evidence", ["m7"]))
        self.assertEqual((tests[lead_id("test_b")]["status"], tests[lead_id("test_b")]["evidence"]["inconclusive"]),
                         ("needs_evidence", "a left-out test ran again"))
        self.assertEqual(self.run_ledger("report", run_id).returncode, 0)
        settled = section((self.state / "runs" / run_id / "report.md").read_text(), "Not settled")
        self.assertIn("m7", next(line for line in settled.splitlines() if lead_id("test_a") in line))
        self.assertIn(lead_id("test_b"), settled)

    def test_clean_leave_out_proposes_rows(self):
        log = self.evidence_stub()
        self.set_inventory(leads_in_one_file("test_a", "test_b"))
        run_id = self.start("repo")
        self.need_evidence(run_id, {"test_a": "app/Freight.php", "test_b": "app/LossyDriver.php"})
        self.leave_outs(run_id, log)

        tests = self.ledger_json()
        self.assertEqual(tests[lead_id("test_a")]["status"], "proposed")
        self.assertEqual((tests[lead_id("test_a")]["history"][-1]["from"], tests[lead_id("test_a")]["history"][-1]["command"]),
                         ("needs_evidence", "evidence"))
        self.assertEqual(tests[lead_id("test_b")]["status"], "needs_evidence")  # a lossy neighbour does not hold it back

    def test_verifier_input_omits_reviewer_why(self):
        log = self.evidence_stub()
        self.set_inventory(leads_in_one_file("test_a", "test_b", "test_c"))
        run_id = self.start("repo")
        (self.repo / "tests").mkdir()
        (self.repo / "tests/Dest.php").write_text("x\n")
        there = [{"obligation": "asserts 200", "destination": "tests/Dest.php:1", "why": "SECRET-OBLIGATION-WHY"}]
        self.recorded(run_id, [
            verdict(lead_id("test_a"), "delete", reason="duplicate", source="app/Freight.php", obligations=there, why="SECRET-WHY-a"),
            verdict(lead_id("test_b"), "strengthen", why="SECRET-WHY-b"),
            verdict(lead_id("test_c"), "keep", why="SECRET-WHY-c")])
        path = self.state / "runs" / run_id / "verifier-input.json"

        rows = json.loads(path.read_text())
        self.assertEqual([r["test"] for r in rows], [lead_id("test_b")])  # only the proposed row; test_a still needs evidence
        self.assertEqual(rows[0]["verdict"], "strengthen")
        path.unlink()
        self.leave_outs(run_id, log)

        rows = {r["test"]: r for r in json.loads(path.read_text())}
        self.assertEqual(set(rows), {lead_id("test_a"), lead_id("test_b")})
        self.assertEqual(rows[lead_id("test_a")]["evidence"], {"lost": [], "inconclusive": None, "msi": [80.0, 80.0]})
        self.assertEqual(rows[lead_id("test_a")]["obligations"], [{"obligation": "asserts 200", "destination": "tests/Dest.php:1"}])
        for row in rows.values():
            self.assertNotIn("why", row)
        self.assertNotIn("SECRET", path.read_text())


class VerifierTest(RecordCase):
    def test_verifier_agree_verifies_and_disagree_disputes(self):
        self.set_inventory(leads_in_one_file("test_a", "test_b", "test_c"))
        run_id = self.start("repo")
        self.recorded(run_id, [verdict(lead_id(n), "strengthen") for n in ("test_a", "test_b", "test_c")])
        self.write_results(run_id, [
            {"test": lead_id("test_a"), "outcome": "agree", "reason": "the 200 check is the whole oracle"},
            {"test": lead_id("test_b"), "outcome": "disagree", "reason": "it also pins the ownership 404"}])
        got = self.run_ledger("record", "--verifier", run_id)
        self.assertEqual(got.returncode, 0, got.stderr)

        tests = self.ledger_json()
        self.assertEqual((tests[lead_id("test_a")]["status"], tests[lead_id("test_a")]["verifier"]["reason"]),
                         ("verified", "the 200 check is the whole oracle"))
        self.assertEqual((tests[lead_id("test_b")]["status"], tests[lead_id("test_b")]["verifier"]["reason"]),
                         ("disputed", "it also pins the ownership 404"))
        self.assertEqual(tests[lead_id("test_c")]["status"], "proposed")
        self.assertEqual(self.run_ledger("report", run_id).returncode, 0)
        disputed = section((self.state / "runs" / run_id / "report.md").read_text(), "Disputed")
        self.assertIn("it also pins the ownership 404", disputed)

    def test_verifier_result_for_non_proposed_row_is_refused(self):
        statuses = ["open", "kept", "needs_evidence", "verified", "disputed", "accepted", "rejected"]
        self.set_inventory(leads_in_one_file(*[f"test_{s}" for s in statuses], "test_proposed"))
        run_id = self.start("repo")

        def seed(tests):
            for s in statuses:
                tests[lead_id(f"test_{s}")]["status"] = s
            tests[lead_id("test_proposed")]["status"] = "proposed"
        self.edit_ledger(seed)
        self.run_ledger("report", run_id)  # accepts the seeded edit and writes its hash
        before = self.snapshot()
        for s in statuses:
            with self.subTest(status=s):
                path = self.write_results(run_id, [{"test": lead_id(f"test_{s}"), "outcome": "agree", "reason": "r"}])
                got = self.run_ledger("record", "--verifier", run_id, str(path))
                self.assertEqual(got.returncode, 1)
                self.assertEqual(self.snapshot(), before)
        with self.subTest(status="a valid result next to a refused one"):
            path = self.write_results(run_id, [{"test": lead_id("test_proposed"), "outcome": "agree", "reason": "r"},
                                               {"test": lead_id("test_kept"), "outcome": "agree", "reason": "r"}])
            self.assertEqual(self.run_ledger("record", "--verifier", run_id, str(path)).returncode, 1)
            self.assertEqual(self.snapshot(), before)


class DecideTest(RecordCase):
    def seeded(self, **statuses):
        """Leads named test_<status> in the given statuses, in a ledger that accepts the seeding."""
        self.set_inventory(leads_in_one_file(*[f"test_{n}" for n in statuses]))
        run_id = self.start("repo")
        self.edit_ledger(lambda tests: [tests[lead_id(f"test_{n}")].update(status=s) for n, s in statuses.items()])
        self.run_ledger("report", run_id)  # accepts the seeded edit and writes its hash
        return run_id

    def test_decide_records_accept_or_reject_with_note_and_date(self):
        self.seeded(a="verified", b="verified", c="disputed", d="disputed")
        today = date.today().isoformat()
        cases = [("test_a", "accept", "accepted"), ("test_b", "reject", "rejected"),
                 ("test_c", "accept", "accepted"), ("test_d", "reject", "rejected")]
        for name, action, status in cases:
            with self.subTest(test=name, action=action):
                got = self.run_ledger("decide", lead_id(name), action, f"note for {name}")
                self.assertEqual(got.returncode, 0, got.stderr)
                row = self.ledger_json()[lead_id(name)]
                self.assertEqual(row["status"], status)
                self.assertEqual((row["decision"]["note"], row["decision"]["date"]), (f"note for {name}", today))
                last = row["history"][-1]
                self.assertEqual((last["to"], last["command"], last["date"]), (status, "decide", today))

    def test_decide_refuses_rows_not_verified_or_disputed(self):
        statuses = ["open", "kept", "proposed", "needs_evidence", "accepted", "rejected"]
        self.seeded(**{s: s for s in statuses})
        before = self.snapshot()
        for status in statuses:
            for action in ("accept", "reject"):
                with self.subTest(status=status, action=action):
                    got = self.run_ledger("decide", lead_id(f"test_{status}"), action, "a note")
                    self.assertEqual(got.returncode, 1)
                    self.assertIn(status, got.stderr)
                    self.assertEqual(self.snapshot(), before)
        with self.subTest(case="a test that is not in the ledger"):
            self.assertEqual(self.run_ledger("decide", lead_id("test_nobody"), "accept", "a note").returncode, 1)
            self.assertEqual(self.snapshot(), before)

    def test_new_verdict_after_a_body_change_drops_the_old_decision(self):
        self.seeded(a="disputed")
        self.run_ledger("decide", lead_id("test_a"), "reject", "keep it for now")
        inv = leads_in_one_file("test_a")
        inv[0]["exact"] = "changed"
        self.set_inventory(inv)
        run_id = self.start("repo")
        self.assertEqual(self.ledger_json()[lead_id("test_a")]["status"], "open")
        tests = self.recorded(run_id, keep(lead_id("test_a")))
        self.assertNotIn("decision", tests[lead_id("test_a")])


class CheapenReportTest(RecordCase):
    def test_cheapen_saving_is_marked_estimate_with_source(self):
        self.set_inventory(leads_in_one_file("test_obs", "test_fix", "test_other", "test_str"))
        run_id = self.start("repo")
        self.recorded(run_id, [verdict(lead_id("test_obs"), "cheapen", lever="observers"),
                               verdict(lead_id("test_fix"), "cheapen", lever="fixture", helper="createFreight"),
                               verdict(lead_id("test_other"), "cheapen", lever="fixture", helper="createDriver"),
                               verdict(lead_id("test_str"), "strengthen")])
        self.assertEqual(self.run_ledger("report", run_id).returncode, 0)
        proposals = section((self.state / "runs" / run_id / "report.md").read_text(), "Proposals")
        for name in ("test_obs", "test_fix"):
            with self.subTest(test=name):
                line = next(line for line in proposals.splitlines() if lead_id(name) in line)
                self.assertIn("estimate", line)
                self.assertIn("suite time anatomy 2026-09-29", line)
        other = next(line for line in proposals.splitlines() if lead_id("test_other") in line)
        self.assertIn("not measured for createDriver", other)
        self.assertNotIn("createFreight", other)
        self.assertNotIn("estimate", next(line for line in proposals.splitlines() if lead_id("test_str") in line))

    def test_batch_files_carry_the_scan_cost_facts(self):
        facts = {"creates": ["createDriver"], "setup_creates": ["createFreight"], "observer_trait": False}
        self.set_inventory([{**row, **facts} for row in leads_in_one_file("test_a")])
        batch = json.loads(next((self.state / "runs" / self.start("repo") / "batches").glob("*.json")).read_text())
        for entry in (batch["leads"][0], batch["inventory"][0]):
            self.assertEqual({k: entry[k] for k in facts}, facts)


if __name__ == "__main__":
    unittest.main()


class HandEditTest(RecordCase):
    def runs(self):
        return sorted(p.name for p in (self.state / "runs").iterdir())

    def test_hand_edited_ledger_is_refused(self):
        self.set_inventory(base_inventory() + [method(ALPHA, "test_d", ALPHA_FILE, 50, 0.4)])
        self.start("repo", "--batch", "2")  # Alpha's leads share batch 1, test_c is batch 2 alone
        digest = self.state / "ledger.sha1"
        ledger_bytes = (self.state / "ledger.json").read_bytes()
        self.assertEqual(digest.read_text().strip(), hashlib.sha1(ledger_bytes).hexdigest())

        b, c, d = lead_id("test_b"), f"{BETA}::test_c", lead_id("test_d")
        self.edit_ledger(lambda tests: [tests[b].update(status="proposed"), tests[d].update(status="verified")])
        self.run_ledger("report", self.runs()[0])  # accepts the seeded edit and writes its hash

        hand_edit = json.loads((self.state / "ledger.json").read_bytes())
        hand_edit["tests"][f"{ALPHA}::test_a"]["status"] = "kept"
        (self.state / "ledger.json").write_text(json.dumps(hand_edit, indent=1, sort_keys=True))
        hand_edit_bytes = (self.state / "ledger.json").read_bytes()
        edited = self.snapshot()
        runs = self.runs()
        reviewer = self.write_verdicts(runs[0], keep(c), batch=2)  # c is open and alone in its batch
        verifier = self.write_results(runs[0], [{"test": b, "outcome": "agree", "reason": "r"}])  # b is proposed
        for args in (("start", "repo"), ("report", runs[0]), ("evidence", runs[0]), ("record", runs[0], str(reviewer)),
                     ("record", "--verifier", runs[0], str(verifier)), ("decide", d, "accept", "a note")):  # d is verified, and the hand edit touches only test_a
            with self.subTest(command=args[0] + (" --verifier" if "--verifier" in args else "")):
                got = self.run_ledger(*args)
                self.assertEqual(got.returncode, 1)
                self.assertIn("ledger.json", got.stderr)
                self.assertEqual(self.snapshot(), edited)
                self.assertEqual(sorted(p.name for p in (self.state / "runs").iterdir()), runs)

        digest.unlink()
        self.assertEqual(self.run_ledger("report", runs[0]).returncode, 0)
        self.assertEqual(digest.read_text().strip(), hashlib.sha1(hand_edit_bytes).hexdigest())
        digest.unlink()
        self.start("repo")
        self.assertEqual(digest.read_text().strip(), hashlib.sha1((self.state / "ledger.json").read_bytes()).hexdigest())
        self.assertEqual(self.ledger_json()[f"{ALPHA}::test_a"]["status"], "kept")
