import unittest

import check

CLOVER = """<?xml version="1.0"?>
<coverage><project>
  <file name="/var/www/html/app/Other.php"><line num="3" type="stmt" count="9"/></file>
  <file name="/var/www/html/app/PHP8/Helpers/Phone.php">
    <line num="10" type="method" count="1"/>
    <line num="11" type="stmt" count="1"/>
    <line num="12" type="stmt" count="0"/>
  </file>
</project></coverage>"""

COVERAGE_XML = """<?xml version="1.0"?>
<phpunit xmlns="https://schema.phpunit.de/coverage/1.0"><file name="Phone.php"><coverage>
  <line nr="11">
    <covered by="Tests\\Unit\\PhoneTest::test_a#first"/>
    <covered by="Tests\\Unit\\PhoneTest::test_a#second"/>
    <covered by="Tests\\Unit\\PhoneTest::test_b"/>
  </line>
  <line nr="14"><covered by="Tests\\Unit\\PhoneTest::test_b"/></line>
</coverage></file></phpunit>"""

JUNIT = """<?xml version="1.0"?>
<testsuites><testsuite name="s">
  <testcase name="test_a with data set &quot;first&quot;" class="Tests\\Unit\\PhoneTest"/>
  <testcase name="test_a with data set &quot;second&quot;" class="Tests\\Unit\\PhoneTest"><skipped/></testcase>
  <testcase name="test_b" class="Tests\\Unit\\PhoneTest"><failure>expected 55 got 47</failure></testcase>
  <testcase name="test_c" class="Tests\\Unit\\PhoneTest"><skipped/></testcase>
</testsuite></testsuites>"""


def killed(output, line=11, diff="-a\n+b"):
    return {"mutator": {"mutatorName": "Plus", "originalStartLine": line}, "diff": diff, "processOutput": output}


class ParsingTest(unittest.TestCase):
    def test_clover_reads_only_the_target_file_with_the_container_root_stripped(self):
        self.assertEqual(check.parse_clover(CLOVER, "app/PHP8/Helpers/Phone.php"), ([11, 12], [11]))

    def test_coverage_xml_folds_data_sets_into_their_method(self):
        self.assertEqual(check.parse_coverage_xml(COVERAGE_XML), {
            "Tests\\Unit\\PhoneTest::test_a": {11},
            "Tests\\Unit\\PhoneTest::test_b": {11, 14},
        })

    def test_junit_marks_a_method_skipped_only_when_every_data_set_was_skipped(self):
        res = check.parse_junit(JUNIT)
        self.assertEqual((res["Tests\\Unit\\PhoneTest::test_a"]["passed"], res["Tests\\Unit\\PhoneTest::test_a"]["skipped"]), (True, False))
        self.assertTrue(res["Tests\\Unit\\PhoneTest::test_c"]["skipped"])

    def test_junit_fails_the_method_and_keeps_the_message(self):
        b = check.parse_junit(JUNIT)["Tests\\Unit\\PhoneTest::test_b"]
        self.assertEqual((b["passed"], b["failure"]), (False, "expected 55 got 47"))


class KillAttributionTest(unittest.TestCase):
    def test_credits_the_first_failing_test(self):
        out = "F.\n\nThere was 1 failure:\n\n1) Tests\\Unit\\PhoneTest::test_b with data set \"x\"\nFailed asserting"
        [by] = check.summarize_infection({"killed": [killed(out)]})["killed"].values()
        self.assertEqual(by, "Tests\\Unit\\PhoneTest::test_b")

    def test_ignores_the_numbered_list_of_skipped_tests(self):
        out = "S\n\nThere was 1 skipped test:\n\n1) Tests\\Unit\\PhoneTest::test_c\nskip\n\nOK"
        [by] = check.summarize_infection({"killed": [killed(out)]})["killed"].values()
        self.assertIsNone(by)


class VerdictTest(unittest.TestCase):
    def test_counts_only_lines_and_kills_the_baseline_did_not_have(self):
        old, new = killed("", line=11, diff="old"), killed("", line=14, diff="new")
        baseline = {"lines": {"covered": [11]}, "mutants": {"killed": {check.mutant_key(old): "Tests\\X::test_old"}}}
        infection = {"killed": {check.mutant_key(old): "Tests\\X::test_b", check.mutant_key(new): "Tests\\X::test_b"}}
        junit = {"Tests\\X::test_b": {"passed": True, "skipped": False, "failure": None}}

        v = check.verdict("app/P.php", [], junit, {"Tests\\X::test_b": {11, 14}}, ([11, 14, 15], [11, 14]), infection, baseline)

        m = v["methods"]["Tests\\X::test_b"]
        self.assertEqual((m["new_lines"], m["kills"], m["new_kills"]), ([14], 2, 1))
        self.assertEqual(v["lines"]["uncovered"], [15])
        self.assertEqual(m["status"], "accepted")

    def test_open_mutants_leave_out_what_the_baseline_already_kills(self):
        old, new = killed("", line=11, diff="old"), killed("", line=14, diff="new")
        baseline = {"mutants": {"killed": {check.mutant_key(old): "Tests\\X::test_old"}}}
        infection = {"killed": {}, "escaped": [{"key": check.mutant_key(old)}],
                     "uncovered": [{"key": check.mutant_key(new)}]}

        v = check.verdict("app/P.php", [], {}, {}, ([], []), infection, baseline)

        self.assertEqual([e["key"] for e in v["open_mutants"]], [check.mutant_key(new)])

    def test_rejects_a_passing_test_that_only_kills_what_the_baseline_already_kills(self):
        old = killed("", diff="old")
        baseline = {"mutants": {"killed": {check.mutant_key(old): "Tests\\X::test_old"}}}
        infection = {"killed": {check.mutant_key(old): "Tests\\X::test_b"}}
        junit = {"Tests\\X::test_b": {"passed": True, "skipped": False, "failure": None}}

        v = check.verdict("app/P.php", [], junit, {"Tests\\X::test_b": {11}}, ([11], [11]), infection, baseline)

        self.assertEqual(v["methods"]["Tests\\X::test_b"]["status"], "no_new_kills")


class DropFailingTest(unittest.TestCase):
    def test_removes_every_data_set_of_a_failing_method_and_keeps_the_rest(self):
        lines = check.parse_coverage_xml(check.drop_failing(COVERAGE_XML, {"Tests\\Unit\\PhoneTest::test_a"}))
        self.assertEqual(lines, {"Tests\\Unit\\PhoneTest::test_b": {11, 14}})

    def test_removes_only_the_named_data_set_when_the_id_carries_one(self):
        lines = check.parse_coverage_xml(check.drop_failing(COVERAGE_XML, {"Tests\\Unit\\PhoneTest::test_a#first"}))
        self.assertEqual(lines["Tests\\Unit\\PhoneTest::test_a"], {11})
        self.assertNotIn("test_a#first", check.drop_failing(COVERAGE_XML, {"Tests\\Unit\\PhoneTest::test_a#first"}))


class ConventionsTest(unittest.TestCase):
    def test_flags_a_missing_trait_and_camel_case_names(self):
        text = "<?php\nuse Tests\\Traits\\DisableModelObserver;\nclass T {\n    public function testCamel(): void {}\n    public function test_ok(): void {}\n}"
        self.assertEqual(check.conventions("T.php", text), [
            "T.php: class does not use Tests\\Traits\\DisableModelObserver",
            "T.php: testCamel is not test_snake_case",
        ])

    def test_accepts_the_trait_used_inside_the_class(self):
        text = "<?php\nclass T {\n    use DisableModelObserver;\n    public function test_ok(): void {}\n}"
        self.assertEqual(check.conventions("T.php", text), [])


class SeveralSourcesTest(unittest.TestCase):
    """check.py's first argument may be a comma list; the container commands are faked, the files are real."""

    def setUp(self):
        import os
        import shutil
        import tempfile
        from pathlib import Path
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp, True)
        cwd = os.getcwd()
        self.addCleanup(os.chdir, cwd)
        os.chdir(self.tmp)
        for f in ("app/A.php", "app/Sub/B.php", "tests/XTest.php"):
            Path(f).parent.mkdir(parents=True, exist_ok=True)
            Path(f).write_text("<?php\nuse DisableModelObserver;\nclass X { public function test_a(): void {} }\n")
        Path("phpunit.xml").write_text("<phpunit><testsuites/><source/></phpunit>")

    def fake_run(self, calls):
        import json as _json
        from pathlib import Path
        from types import SimpleNamespace

        def run(cmd):
            calls.append(cmd)
            if "vendor/bin/phpunit" in cmd:
                out = Path(next(c for c in cmd if c.startswith("--log-junit=")).split("=", 1)[1].removeprefix("/var/www/html/")).parent
                (out / "coverage-xml").mkdir(parents=True, exist_ok=True)
                (out / "junit.xml").write_text('<testsuites><testcase name="test_a" class="X"/></testsuites>')
                (out / "coverage-xml" / "Sub").mkdir(exist_ok=True)
                for name in ("A.php.xml", "Sub/B.php.xml"):
                    (out / "coverage-xml" / name).write_text(COVERAGE_XML)
                (out / "clover.xml").write_text(CLOVER)
            if any(c.startswith("--configuration=") for c in cmd):
                conf = next(c for c in cmd if c.startswith("--configuration=")).split("=", 1)[1].removeprefix("/var/www/html/")
                (Path(conf).parent / "infection.json").write_text(_json.dumps({"killed": [], "stats": {"msi": 0}}))
            return SimpleNamespace(returncode=0, stdout="", stderr="")
        return run

    def test_comma_list_sources_reach_phpunit_and_infection(self):
        import contextlib
        import io
        import json as _json
        import sys
        import xml.etree.ElementTree as ET
        from pathlib import Path
        from unittest import mock
        calls = []
        argv = ["check.py", "app/A.php,app/Sub/B.php", "tests/XTest.php", "--out", "out"]
        with mock.patch.object(check, "run", self.fake_run(calls)), mock.patch.object(sys, "argv", argv), \
                mock.patch.object(check, "ensure_infection", return_value="/var/www/html/infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()):
            check.main()

        files = [f.text for f in ET.parse("out/phpunit.xml").getroot().findall("source/include/file")]
        self.assertEqual(files, ["/var/www/html/app/A.php", "/var/www/html/app/Sub/B.php"])
        dirs = _json.loads(Path("out/infection.json5").read_text())["source"]["directories"]
        self.assertEqual(dirs, ["/var/www/html/app", "/var/www/html/app/Sub"])
        [infection] = [c for c in calls if any(x.startswith("--configuration=") for x in c)]
        self.assertIn("--filter=app/A.php,app/Sub/B.php", infection)

    def test_one_source_reaches_phpunit_and_infection_as_before(self):
        import contextlib
        import io
        import json as _json
        import sys
        import xml.etree.ElementTree as ET
        from pathlib import Path
        from unittest import mock
        calls = []
        with mock.patch.object(check, "run", self.fake_run(calls)), \
                mock.patch.object(sys, "argv", ["check.py", "app/A.php", "tests/XTest.php", "--out", "out"]), \
                mock.patch.object(check, "ensure_infection", return_value="/var/www/html/infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()):
            check.main()

        files = [f.text for f in ET.parse("out/phpunit.xml").getroot().findall("source/include/file")]
        self.assertEqual(files, ["/var/www/html/app/A.php"])
        self.assertEqual(_json.loads(Path("out/infection.json5").read_text())["source"]["directories"], ["/var/www/html/app"])
        [infection] = [c for c in calls if any(x.startswith("--configuration=") for x in c)]
        self.assertIn("--filter=app/A.php", infection)
        result = _json.loads(Path("out/result.json").read_text())
        self.assertEqual((result["source"], list(result["methods"])), ("app/A.php", ["X::test_a"]))

    def test_without_drops_the_left_out_test_from_every_sources_coverage_file(self):
        import contextlib
        import io
        import sys
        from pathlib import Path
        from unittest import mock
        argv = ["check.py", "app/A.php,app/Sub/B.php", "tests/XTest.php", "--out", "out",
                "--without", "Tests\\Unit\\PhoneTest::test_b"]
        with mock.patch.object(check, "run", self.fake_run([])), mock.patch.object(sys, "argv", argv), \
                mock.patch.object(check, "ensure_infection", return_value="/var/www/html/infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()):
            check.main()

        for name in ("A.php.xml", "Sub/B.php.xml"):
            with self.subTest(file=name):
                self.assertNotIn("PhoneTest::test_b", Path("out/coverage-xml", name).read_text())


if __name__ == "__main__":
    unittest.main()
