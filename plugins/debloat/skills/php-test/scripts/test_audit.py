import os
import shutil
import tempfile
import unittest
from pathlib import Path

import audit
import redundancy

PHPUNIT_XML = """<phpunit><testsuites>
  <testsuite name="Feature">
    <directory suffix="Test.php">./tests/Feature</directory>
    <exclude>./tests/Feature/Seeds</exclude>
  </testsuite>
  <testsuite name="One"><file>./tests/Extra/Special.php</file></testsuite>
</testsuites></phpunit>"""


def row(**facts):
    base = {"suite": "Feature", "skips": False, "junit": None, "asserts": ["assertSame"], "expectations": 0,
            "expect_exception": False, "delegates": False, "no_assert_ok": False, "true_true": 0, "status": [],
            "route_registry": False, "eloquent_struct": False, "reflection": False, "sut_is_enum": False,
            "ntok": 60, "http": 0, "mocks": 0}
    return {**base, **facts}


class SuiteTest(unittest.TestCase):
    find = staticmethod(audit.suite_of(PHPUNIT_XML))

    def test_a_deliberate_exclude_is_not_a_test_that_never_runs(self):
        self.assertEqual(self.find("tests/Feature/Seeds/SeedTest.php"), audit.EXCLUDED)

    def test_a_file_without_the_suffix_or_outside_every_suite_never_runs(self):
        self.assertIsNone(self.find("tests/Feature/Helper.php"))
        self.assertIsNone(self.find("tests/Observers/ObserverTest.php"))

    def test_directory_and_file_entries_both_load(self):
        self.assertEqual((self.find("tests/Feature/A/BTest.php"), self.find("tests/Extra/Special.php")), ("Feature", "One"))


class PatternsTest(unittest.TestCase):
    def test_mock_expectations_alone_are_mock_only(self):
        self.assertEqual(audit.patterns(row(asserts=[], expectations=2)), ["mock_only"])

    def test_a_forbidden_status_alone_is_authz_and_a_404_is_an_error_status(self):
        self.assertEqual(audit.patterns(row(asserts=["assertStatus"], status=[403])), ["authz_status_only"])
        self.assertEqual(audit.patterns(row(asserts=["assertForbidden"])), ["authz_status_only"])
        self.assertEqual(audit.patterns(row(asserts=["assertStatus"], status=[404])), ["status_only_err"])

    def test_a_status_next_to_a_real_assertion_is_not_status_only(self):
        self.assertEqual(audit.patterns(row(asserts=["assertStatus", "assertDatabaseHas"], status=[403])), [])

    def test_phpunit_counting_assertions_overrides_the_static_zero(self):
        self.assertEqual(audit.patterns(row(asserts=[])), ["zero_assert"])
        junit = {"time": 0.1, "runs": 1, "skipped": 0, "assertions": 1}
        self.assertEqual(audit.patterns(row(asserts=[], junit=junit)), [])

    def test_a_test_that_always_skips_is_not_also_assertion_free(self):
        self.assertEqual(audit.patterns(row(asserts=[], skips=True)), ["skipped"])

    def test_a_small_enum_test_is_framework_structure_but_a_large_one_is_not(self):
        self.assertEqual(audit.patterns(row(sut_is_enum=True, ntok=30)), ["framework_structure"])
        self.assertEqual(audit.patterns(row(sut_is_enum=True, ntok=80)), [])


class ClustersTest(unittest.TestCase):
    def test_three_files_make_a_template_and_the_first_member_is_kept_clean(self):
        rows = [{"file": f, "line": 1, "struct": "s", "ntok": 30, "findings": []} for f in ("a", "b", "c")]
        audit.clusters(rows)
        self.assertEqual([r["findings"] for r in rows], [[], ["cross_file_template"], ["cross_file_template"]])

    def test_clones_in_one_file_are_within_file_and_tiny_bodies_never_cluster(self):
        rows = [{"file": "a", "line": n, "struct": "s", "ntok": 30, "findings": []} for n in (1, 2)]
        rows += [{"file": "a", "line": n, "struct": "t", "ntok": 5, "findings": []} for n in (3, 4)]
        audit.clusters(rows)
        self.assertEqual([r["findings"] for r in rows], [[], ["within_file_clone"], [], []])


    def test_cluster_id_is_stable_hash_prefix(self):
        struct = "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b"
        rows = [{"file": f, "line": 1, "struct": struct, "ntok": 30, "findings": []} for f in ("a", "b", "c")]
        audit.clusters(rows)
        self.assertEqual({r["cluster"]["id"] for r in rows}, {"9f86d081884c"})

        shuffled = [{"file": f, "line": 1, "struct": struct, "ntok": 30, "findings": []} for f in ("c", "a", "b")]
        other = {"file": "d", "line": 1, "struct": "ab" * 20, "ntok": 30, "findings": []}
        audit.clusters([other, *shuffled, {**other, "file": "e"}])
        self.assertEqual({r["cluster"]["id"] for r in shuffled}, {"9f86d081884c"})
        self.assertEqual(other["cluster"]["id"], "abababababab")


class RankTest(unittest.TestCase):
    def test_an_ownership_name_halves_the_score_and_says_why(self):
        junit = {"time": 1.0, "runs": 1, "skipped": 0, "assertions": 1}
        rows = [{"method": m, "findings": ["authz_status_only"], "junit": junit}
                for m in ("test_forbids_profile_of_another_company", "test_requires_authentication")]
        ranked = audit.rank(rows)
        self.assertEqual([r["method"] for r in ranked], ["test_requires_authentication", "test_forbids_profile_of_another_company"])
        self.assertIn("ownership", ranked[1]["hint"])

    def test_priority_is_the_prior_times_the_seconds(self):
        junit = {"time": 2.0, "runs": 1, "skipped": 0, "assertions": 1}
        ranked = audit.rank([{"method": "test_x", "findings": ["never_run"], "junit": junit}])
        self.assertEqual(ranked[0]["priority"], 2.0)
        self.assertNotIn("score", ranked[0])

    def test_equal_priority_orders_by_path_then_line(self):
        junit = {"time": 1.0, "runs": 1, "skipped": 0, "assertions": 1}
        rows = [{"method": "test_x", "file": f, "line": n, "findings": ["never_run"], "junit": junit}
                for f, n in (("b.php", 5), ("a.php", 30), ("a.php", 7))]
        ranked = audit.rank(rows)
        self.assertEqual(len({r["priority"] for r in ranked}), 1)
        self.assertEqual([(r["file"], r["line"]) for r in ranked], [("a.php", 7), ("a.php", 30), ("b.php", 5)])

    def test_slow_alone_is_not_a_value_lead(self):
        self.assertEqual(audit.rank([{"method": "test_x", "findings": ["slow"], "junit": None}]), [])


class DiffTest(unittest.TestCase):
    def test_added_ranges_skip_pure_deletions(self):
        diff = "@@ -10,0 +11,3 @@\n+a\n@@ -20,2 +23,0 @@\n-b\n@@ -30 +30 @@\n-c\n+d\n"
        self.assertEqual(audit.added_ranges(diff), [(11, 13), (30, 30)])


class RedundancyTest(unittest.TestCase):
    def test_a_case_is_subsumed_by_a_superset_and_failing_tests_never_count(self):
        lines = {"T::a#x": {1}, "T::a#y": {1, 2}, "T::b": {1, 2, 3}}
        self.assertEqual(redundancy.subsumed(lines, {"T::b"}), {"T::a#x": ["T::a#y"]})

    def test_killers_keep_the_data_set(self):
        log = {"killed": [
            {"processOutput": 'There was 1 failure:\n\n1) Tests\\T::test_a with data set "dez dígitos"\nFailed'},
            {"processOutput": "There was 1 failure:\n\n1) Tests\\T::test_b with data set #2\nFailed"},
            {"processOutput": "There was 1 error:\n\n1) Tests\\T::test_c\nError"}]}
        self.assertEqual(redundancy.killers(log), {"Tests\\T::test_a#dez dígitos", "Tests\\T::test_b#2", "Tests\\T::test_c"})

    def test_a_left_out_case_that_still_kills_makes_the_run_inconclusive(self):
        full = {"mutants": {"killed": {"m1": "T::a", "m2": "T::b"}, "msi": 100}}
        without = {"mutants": {"killed": {"m1": "T::a"}, "msi": 50}}
        log = {"killed": [{"processOutput": 'There was 1 failure:\n\n1) T::a with data set "x"\n'}]}
        held = redundancy.lost_kills(full, without, log, ["T::a#y"])
        self.assertEqual((held["lost"], held["inconclusive"]), (["m2"], None))
        self.assertIsNotNone(redundancy.lost_kills(full, without, log, ["T::a#x"])["inconclusive"])
        self.assertIsNotNone(redundancy.lost_kills(full, without, log, ["T::a"])["inconclusive"])


class CacheStampTest(unittest.TestCase):
    def test_leave_out_cache_stamp(self):
        root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, root, True)
        files = {n: root / n for n in ("Source.php", "ATest.php", "phpunit.xml", "composer.lock")}
        for n, f in files.items():
            f.write_text(n)

        def stamp(infection="0.35.6"):
            return redundancy.cache_stamp(str(files["Source.php"]), [str(files["ATest.php"])], infection, root)

        before = stamp()
        for n, f in files.items():
            with self.subTest(changed=n):
                f.write_text(n + " edited")
                self.assertNotEqual(stamp(), before)
                f.write_text(n)
                self.assertEqual(stamp(), before)
        with self.subTest(changed="infection version"):
            self.assertNotEqual(stamp("0.36.0"), before)
        with self.subTest(changed="mtime only"):
            for f in files.values():
                os.utime(f, (1, 1))
            self.assertEqual(stamp(), before)


if __name__ == "__main__":
    unittest.main()
