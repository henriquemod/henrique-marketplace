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


class MutationLinesTest(unittest.TestCase):
    def test_nested_files_with_the_same_name_keep_only_their_own_selected_lines(self):
        import tempfile
        from pathlib import Path
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "Sub").mkdir()
            (directory / "index.xml").write_text('''<phpunit xmlns="https://schema.phpunit.de/coverage/1.0">
                <project source="/var/www/html/app"><directory name="/">
                <file href="Phone.php.xml"/><directory name="Sub"><file href="Sub/Phone.php.xml"/>
                </directory></directory></project></phpunit>''')
            (directory / "Phone.php.xml").write_text(COVERAGE_XML)
            (directory / "Sub/Phone.php.xml").write_text(COVERAGE_XML)

            check.restrict_coverage(directory, {"app/Phone.php": [11], "app/Sub/Phone.php": [14]})

            self.assertEqual(check.parse_coverage_xml((directory / "Phone.php.xml").read_text()),
                             {"Tests\\Unit\\PhoneTest::test_a": {11}, "Tests\\Unit\\PhoneTest::test_b": {11}})
            self.assertEqual(check.parse_coverage_xml((directory / "Sub/Phone.php.xml").read_text()),
                             {"Tests\\Unit\\PhoneTest::test_b": {14}})

    def test_unselected_method_ranges_cannot_restore_pruned_coverage(self):
        import tempfile
        import xml.etree.ElementTree as ET
        from pathlib import Path
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "index.xml").write_text('''<phpunit xmlns="https://schema.phpunit.de/coverage/1.0">
                <project source="/var/www/html/app"><file href="Phone.php.xml"/></project></phpunit>''')
            (directory / "Phone.php.xml").write_text('''<phpunit xmlns="https://schema.phpunit.de/coverage/1.0">
                <file><class><method name="boot" start="1" end="5" coverage="100"/>
                <method name="selected" start="10" end="20" coverage="100"/></class>
                <coverage><line nr="3"><covered by="X::test_a"/></line>
                <line nr="11"><covered by="X::test_a"/></line></coverage></file></phpunit>''')

            check.restrict_coverage(directory, {"app/Phone.php": [11]})

            self.assertEqual(check.parse_coverage_xml((directory / "Phone.php.xml").read_text()), {"X::test_a": {11}})
            self.assertEqual({m.get("name"): m.get("coverage") for m in
                              ET.parse(directory / "Phone.php.xml").iter(f"{check.COV_NS}method")},
                             {"boot": "0", "selected": "100"})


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

    def fake_run(self, calls, junit_xml='<testsuites><testcase name="test_a" class="X"/></testsuites>'):
        import json as _json
        from pathlib import Path
        from types import SimpleNamespace

        def run(cmd, progress=False):
            calls.append(cmd)
            if "--do-not-cache-result" in cmd:
                return SimpleNamespace(returncode=0, stdout="", stderr="")
            if "vendor/bin/phpunit" in cmd:
                out = Path(next(c for c in cmd if c.startswith("--log-junit=")).split("=", 1)[1].removeprefix("/var/www/html/")).parent
                (out / "coverage-xml").mkdir(parents=True, exist_ok=True)
                (out / "junit.xml").write_text(junit_xml)
                (out / "coverage-xml" / "Sub").mkdir(exist_ok=True)
                for name in ("A.php.xml", "Sub/B.php.xml"):
                    (out / "coverage-xml" / name).write_text(COVERAGE_XML)
                (out / "coverage-xml" / "index.xml").write_text('''<phpunit xmlns="https://schema.phpunit.de/coverage/1.0">
                    <project source="/var/www/html/app"><file href="A.php.xml"/>
                    <file href="Sub/B.php.xml"/></project></phpunit>''')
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

    def invoke(self, options=(), junit_xml='<testsuites><testcase name="test_a" class="X" time="33.158556"/></testsuites>'):
        import contextlib
        import io
        import sys
        from unittest import mock
        calls = []
        argv = ["check.py", "app/A.php", "tests/XTest.php", "--out", "out", *options]
        with mock.patch.object(check, "run", self.fake_run(calls, junit_xml)), mock.patch.object(sys, "argv", argv), \
                mock.patch.object(check, "ensure_infection", return_value="/var/www/html/infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()):
            check.main()
        return calls

    def test_parallel_workers_are_prepared_before_infection_with_distinct_tokens(self):
        import xml.etree.ElementTree as ET
        from unittest import mock
        from types import SimpleNamespace
        from pathlib import Path
        Path("phpunit.xml").write_text('<phpunit><testsuites/><source/><php>'
                                      '<server name="APP_ENV" value="testing"/>'
                                      '<server name="TEST_TOKEN" value="99" force="true"/>'
                                      '<server name="LARAVEL_PARALLEL_TESTING" value="0" force="true"/>'
                                      '</php></phpunit>')
        calls, tokens = [], []
        delegate = self.fake_run(calls)

        def run(cmd, progress=False):
            if any(arg.endswith("parallel-phpunit.xml") for arg in cmd):
                calls.append(cmd)
                tokens.append(ET.parse("out/parallel-phpunit.xml").find("php/server[@name='TEST_TOKEN']").get("value"))
                return SimpleNamespace(returncode=0, stdout="", stderr="")
            return delegate(cmd, progress)

        import contextlib
        import io
        import sys
        with mock.patch.object(check, "run", run), mock.patch.object(sys, "argv", [
                "check.py", "app/A.php", "tests/XTest.php", "--out", "out", "--threads", "3"]), \
                mock.patch.object(check, "ensure_infection", return_value="infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            check.main()

        self.assertEqual(tokens, ["1", "2", "3"])
        infection = next(cmd for cmd in calls if any(a.startswith("--configuration=") for a in cmd))
        self.assertEqual(infection[:2], ["env", "LARAVEL_PARALLEL_TESTING=1"])
        self.assertIn("--threads=3", infection)
        self.assertLess(max(i for i, cmd in enumerate(calls) if "--do-not-cache-result" in cmd), calls.index(infection))
        config = ET.parse("out/phpunit.xml")
        self.assertEqual(config.getroot().get("bootstrap"), "/var/www/html/out/parallel-bootstrap.php")
        self.assertIsNone(config.find("php/server[@name='TEST_TOKEN']"))
        self.assertEqual(config.find("php/server[@name='LARAVEL_PARALLEL_TESTING']").get("value"), "1")
        self.assertEqual(config.find("php/server[@name='APP_ENV']").get("value"), "testing")

    def test_preparation_failure_leaves_methods_unscored_and_never_starts_infection(self):
        import contextlib
        import io
        import json
        import sys
        from pathlib import Path
        from types import SimpleNamespace
        from unittest import mock
        calls = []
        delegate = self.fake_run(calls)
        def run(cmd, progress=False):
            if "--do-not-cache-result" in cmd:
                calls.append(cmd)
                return SimpleNamespace(returncode=1, stdout="Laravel did not isolate the Infection worker database", stderr="")
            return delegate(cmd, progress)
        Path("out").mkdir()
        Path("out/infection.json").write_text('{"killed": [], "stats": {"msi": 100}}')
        with mock.patch.object(check, "run", run), mock.patch.object(sys, "argv", [
                "check.py", "app/A.php", "tests/XTest.php", "--out", "out", "--threads", "2"]), \
                mock.patch.object(check, "ensure_infection", return_value="infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            check.main()

        result = json.loads(Path("out/result.json").read_text())
        self.assertEqual(result["mutants"], {"error": "parallel database 1 preparation failed: Laravel did not isolate the Infection worker database"})
        self.assertEqual(result["methods"]["X::test_a"]["status"], "unscored")
        self.assertFalse(any(a.startswith("--configuration=") for cmd in calls for a in cmd))

    def test_default_worker_count_keeps_serial_database_setup(self):
        calls = self.invoke()
        infection = next(cmd for cmd in calls if any(a.startswith("--configuration=") for a in cmd))
        self.assertIn("--threads=1", infection)
        self.assertNotIn("LARAVEL_PARALLEL_TESTING=1", infection)
        self.assertFalse(any("--do-not-cache-result" in cmd for cmd in calls))

    def test_coverage_only_does_not_prepare_parallel_databases(self):
        calls = self.invoke(["--threads", "4", "--no-mutation"])
        self.assertFalse(any("--do-not-cache-result" in cmd for cmd in calls))

    def test_nonpositive_thread_count_is_rejected_before_container_access(self):
        import contextlib
        import io
        import sys
        from unittest import mock
        with mock.patch.object(sys, "argv", ["check.py", "app/A.php", "tests/XTest.php", "--out", "out", "--threads", "0"]), \
                mock.patch.object(check, "run", self.fake_run([])), \
                mock.patch.object(check, "ensure_infection", return_value="infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()), \
                contextlib.redirect_stderr(io.StringIO()) as stderr, self.assertRaises(SystemExit) as error:
            check.main()
        self.assertEqual(error.exception.code, 2)
        self.assertIn("--threads must be positive", stderr.getvalue())

    def test_mutation_timeout_exceeds_the_measured_class_time(self):
        import json
        from pathlib import Path
        self.invoke()
        self.assertEqual(json.loads(Path("out/infection.json5").read_text()).get("timeout"), 72)

    def test_only_selects_exact_methods_and_all_their_data_sets_for_coverage(self):
        import re
        calls = self.invoke(["--only", "X::test_a", "Y::test_b"])
        unit = next(cmd for cmd in calls if "vendor/bin/phpunit" in cmd)
        pattern = next((arg.removeprefix("--filter=").strip("/") for arg in unit if arg.startswith("--filter=")), ".*")
        self.assertIsNotNone(re.search(pattern, 'X::test_a with data set "first"'))
        self.assertIsNotNone(re.search(pattern, "Y::test_b"))
        self.assertIsNone(re.search(pattern, "X::test_a_extra"))
        self.assertIsNone(re.search(pattern, "OtherX::test_a"))

    def test_covered_only_keeps_uncovered_mutants_out_of_the_gate(self):
        calls = self.invoke(["--covered-only"])
        infection = next(cmd for cmd in calls if any(a.startswith("--configuration=") for a in cmd))
        self.assertNotIn("--with-uncovered", infection)

    def test_progress_enables_infection_output_while_stdout_stays_json(self):
        import contextlib
        import io
        import sys
        from unittest import mock
        output = io.StringIO()
        calls = []
        argv = ["check.py", "app/A.php", "tests/XTest.php", "--out", "out", "--progress"]
        with mock.patch.object(check, "run", self.fake_run(calls)), mock.patch.object(sys, "argv", argv), \
                mock.patch.object(check, "ensure_infection", return_value="/var/www/html/infection.phar"), \
                contextlib.redirect_stdout(output):
            check.main()
        import json
        self.assertEqual(json.loads(output.getvalue())["source"], "app/A.php")
        infection = next(cmd for cmd in calls if any(a.startswith("--configuration=") for a in cmd))
        self.assertIn("--force-progress", infection)
        self.assertNotIn("--no-progress", infection)

    def test_line_filter_prunes_the_xml_infection_reads_and_disables_uncovered_mutants(self):
        import json
        from pathlib import Path
        Path("lines.json").write_text(json.dumps({"app/A.php": [11]}))

        calls = self.invoke(["--mutation-lines", "lines.json"])

        self.assertEqual(check.parse_coverage_xml(Path("out/coverage-xml/A.php.xml").read_text()),
                         {"Tests\\Unit\\PhoneTest::test_a": {11}, "Tests\\Unit\\PhoneTest::test_b": {11}})
        self.assertEqual(check.parse_coverage_xml(Path("out/coverage-xml/Sub/B.php.xml").read_text()), {})
        infection = next(cmd for cmd in calls if any(a.startswith("--configuration=") for a in cmd))
        self.assertNotIn("--with-uncovered", infection)

    def test_wall_timeout_marks_an_existing_partial_log_inconclusive(self):
        import contextlib
        import io
        import json
        import sys
        from pathlib import Path
        from unittest import mock
        calls = []
        delegate = self.fake_run(calls)
        def run(cmd, progress=False):
            result = delegate(cmd, progress)
            if cmd[0] == "timeout":
                result.returncode = 124
            return result
        argv = ["check.py", "app/A.php", "tests/XTest.php", "--out", "out", "--mutation-timeout", "300"]
        with mock.patch.object(check, "run", run), mock.patch.object(sys, "argv", argv), \
                mock.patch.object(check, "ensure_infection", return_value="/var/www/html/infection.phar"), \
                contextlib.redirect_stdout(io.StringIO()):
            check.main()

        self.assertEqual(json.loads(Path("out/result.json").read_text())["mutants"],
                         {"error": "Infection exceeded 300s wall-time limit", "wall_time_limit_seconds": 300})
        infection = next(cmd for cmd in calls if any(a.startswith("--configuration=") for a in cmd))
        self.assertEqual(infection[:5], ["timeout", "--signal=TERM", "--kill-after=5s", "300s", "php"])


class ProgressTest(unittest.TestCase):
    def test_progress_forwards_output_and_preserves_the_child_exit_code(self):
        import contextlib
        import io
        import sys
        from unittest import mock
        stderr = io.StringIO()
        with mock.patch.object(check, "EXEC", []), contextlib.redirect_stderr(stderr):
            got = check.run([sys.executable, "-c", "import sys; print('mutants 2/3'); sys.exit(7)"], progress=True)
        self.assertEqual(got.returncode, 7)
        self.assertEqual(got.stdout, "mutants 2/3\n")
        self.assertIn("mutants 2/3", stderr.getvalue())
        self.assertIn("Infection running: 0s elapsed", stderr.getvalue())

    def test_a_silent_child_gets_a_heartbeat_before_its_output(self):
        import contextlib
        import io
        import itertools
        import sys
        from unittest import mock
        stderr = io.StringIO()
        real_select = check.select.select
        pending = [True]
        def readiness(*args):
            if pending:
                pending.pop()
                return [], [], []
            return real_select(*args)
        with mock.patch.object(check, "EXEC", []), contextlib.redirect_stderr(stderr), \
                mock.patch.object(check.select, "select", side_effect=readiness), \
                mock.patch.object(check.time, "monotonic", side_effect=itertools.chain([0], itertools.repeat(15))):
            got = check.run([sys.executable, "-c", "print('done')"], progress=True)
        self.assertEqual(got.stdout, "done\n")
        self.assertIn("Infection running: 15s elapsed", stderr.getvalue())
        self.assertLess(stderr.getvalue().index("15s elapsed"), stderr.getvalue().index("done"))


if __name__ == "__main__":
    unittest.main()
