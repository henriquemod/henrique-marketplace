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

    def test_hand_edited_ledger_is_refused(self):
        self.start("repo")
        digest = self.state / "ledger.sha1"
        ledger_bytes = (self.state / "ledger.json").read_bytes()
        self.assertEqual(digest.read_text().strip(), hashlib.sha1(ledger_bytes).hexdigest())

        hand_edit = json.loads(ledger_bytes)
        hand_edit["tests"][f"{ALPHA}::test_a"]["status"] = "kept"
        (self.state / "ledger.json").write_text(json.dumps(hand_edit, indent=1, sort_keys=True))
        hand_edit_bytes = (self.state / "ledger.json").read_bytes()
        edited = self.snapshot()
        runs = sorted(p.name for p in (self.state / "runs").iterdir())
        for args in (("start", "repo"), ("report", runs[0]), ("evidence", runs[0])):
            with self.subTest(command=args[0]):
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


if __name__ == "__main__":
    unittest.main()
