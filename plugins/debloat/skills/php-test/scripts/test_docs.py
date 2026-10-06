"""Proofs for the claims the docs make: the ranking's name, the measured costs, and the citations."""

import contextlib
import io
import json
import os
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import audit
from test_ledger import LedgerCase

PHP_TEST = Path(__file__).resolve().parents[1]
SKILL = (PHP_TEST / "SKILL.md").read_text()
VERDICTS = (PHP_TEST / "references" / "verdicts.md").read_text()
README = (PHP_TEST.parents[1] / "README.md").read_text()


def lines_with(text: str, needle: str) -> list[str]:
    return [line for line in text.splitlines() if re.search(needle, line)]


def scanned(name: str, line: int) -> dict:
    """What scan.php gives for one method that never runs: enough for audit.py to rank it."""
    return {"class": "Tests\\XTest", "method": name, "file": "tests/XTest.php", "line": line, "end": line + 3, "cases": 1,
            "extends": "PHPUnit\\Framework\\TestCase", "db": False, "setup_db": False, "struct": name, "exact": name,
            "ntok": 10, "skips": False, "asserts": ["assertSame"], "expectations": 0, "expect_exception": False,
            "delegates": False, "no_assert_ok": False, "true_true": 0, "status": [], "route_registry": False,
            "eloquent_struct": False, "reflection": False, "sut_is_enum": False, "http": 0, "mocks": 0}


class RankingNameTest(LedgerCase):
    def audit_summary(self) -> dict:
        (self.tmp / "phpunit.xml").write_text("<phpunit><testsuites/></phpunit>")  # no suite loads the files: never_run
        out, cwd = io.StringIO(), os.getcwd()
        self.addCleanup(os.chdir, cwd)
        os.chdir(self.tmp)
        with mock.patch.object(sys, "argv", ["audit.py", "repo", "--out", str(self.tmp / "out")]), \
                mock.patch.object(audit, "scope_files", return_value=(["tests/XTest.php"], None)), \
                mock.patch.object(audit, "run_scan", return_value=[scanned("test_a", 5), scanned("test_b", 20)]), \
                contextlib.redirect_stdout(out):
            audit.main()
        return json.loads(out.getvalue())

    def test_ranking_value_is_named_priority(self):
        leads = self.audit_summary()["top"]
        self.assertEqual(len(leads), 2)
        for lead in leads:
            self.assertIn("priority", lead)
            self.assertNotIn("score", lead)

        self.assertEqual(self.run_ledger("start", "repo").returncode, 0)
        run_id = sorted(p.name for p in (self.state / "runs").iterdir())[0]
        self.assertEqual(self.run_ledger("report", run_id).returncode, 0)
        docs = {"report.md": (self.state / "runs" / run_id / "report.md").read_text(), "SKILL.md": SKILL, "README.md": README}
        for name, text in docs.items():
            with self.subTest(doc=name):
                self.assertRegex(text, r"`priority`")
                self.assertNotRegex(text.replace("mutation score", ""), r"(?i)\bscore\b")
        self.assertNotIn("low score", README)


class DocClaimsTest(unittest.TestCase):
    def test_docs_state_measured_setup_cost(self):
        self.assertIn("1–2 ms", VERDICTS)
        self.assertIn("32 of those 57 ms", VERDICTS)
        self.assertNotIn("35 ms", VERDICTS)

    def test_docs_state_no_detector_hit_rate(self):
        for name, text in {"SKILL.md": SKILL, "README.md": README}.items():
            with self.subTest(doc=name):
                self.assertNotIn("45%", text)
                self.assertNotIn("10%", text)
                for sentence in re.split(r"(?<=[.!?:])\s+|\n", text):
                    if re.search(r"(?i)flagged|finding", sentence):
                        self.assertNotRegex(sentence, r"\d%", sentence)

    def test_every_fse14_citation_carries_issta18(self):
        for name, text in {"SKILL.md": SKILL, "README.md": README, "verdicts.md": VERDICTS}.items():
            cited = lines_with(text, r"FSE 2014")
            self.assertTrue(cited, f"{name} no longer cites Shi et al. FSE 2014: the proof would pass for nothing")
            for line in cited:
                with self.subTest(doc=name):
                    self.assertIn("ISSTA 2018", line)
                    self.assertIn("52.2%", line)

    def test_skill_does_not_claim_mutation_reduction_keeps_detection(self):
        self.assertNotRegex(SKILL, r"(?i)keeps?\s+(the\s+)?fault[- ]detection|lost none|preserves?\s+(the\s+)?fault")
        comparison = [line for line in SKILL.splitlines() if re.search(r"(?i)coverage", line) and re.search(r"(?i)mutant", line)]
        self.assertTrue(comparison)
        for line in comparison:
            self.assertIn("52.2%", line)

    def test_chen_is_described_as_troubleshooting_tests(self):
        cited = lines_with(VERDICTS, r"2602\.07900")
        self.assertEqual(len(cited), 1)
        self.assertIn("troubleshooting", cited[0])
        self.assertNotRegex(cited[0], r"(?i)more agent tests|did not change outcomes")


if __name__ == "__main__":
    unittest.main()
