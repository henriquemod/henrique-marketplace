import unittest

import loop


class NextRowTest(unittest.TestCase):
    def test_a_method_accepted_once_survives_losing_its_kill_credit(self):
        row, _ = loop.next_row({}, "accepted")
        row, drop = loop.next_row(row, "no_new_kills")
        self.assertEqual((row["status"], drop), ("accepted", False))

    def test_a_method_never_accepted_is_removed_when_it_kills_nothing_new(self):
        row, drop = loop.next_row({}, "no_new_kills")
        self.assertEqual((row["status"], drop), ("no_new_kills", True))

    def test_freezes_on_the_third_failure_and_not_before(self):
        row, drop = loop.next_row({}, "failing")
        row, drop2 = loop.next_row(row, "failing")
        self.assertEqual((row["status"], drop, drop2), ("failing", False, False))
        row, drop3 = loop.next_row(row, "failing")
        self.assertEqual((row["status"], drop3), ("frozen", True))

    def test_a_failing_accepted_method_is_failing_not_kept(self):
        row, _ = loop.next_row({}, "accepted")
        row, drop = loop.next_row(row, "failing")
        self.assertEqual((row["status"], drop), ("failing", False))


def method(name, h, test=True):
    return {"name": name, "hash": h, "test": test}


class DuplicatesTest(unittest.TestCase):
    F = "tests/PxCover/PhoneTest.php"

    def test_drops_a_test_identical_to_one_rejected_before(self):
        ledger = {"Tests\\PxCover\\OldTest::test_old": {"status": "no_new_kills", "hash": "h1"}}
        found = loop.duplicates({self.F: [method("test_new", "h1")]}, ledger, set())
        self.assertEqual([(f, n) for f, n, _ in found], [(self.F, "test_new")])

    def test_drops_a_rejected_test_regenerated_under_the_same_name(self):
        ledger = {"Tests\\PxCover\\PhoneTest::test_new": {"status": "no_new_kills", "hash": "h1"}}
        found = loop.duplicates({self.F: [method("test_new", "h1")]}, ledger, set())
        self.assertEqual([n for _, n, _ in found], ["test_new"])

    def test_keeps_a_test_whose_hash_matches_only_a_live_one(self):
        ledger = {"Tests\\PxCover\\PhoneTest::test_new": {"status": "failing", "hash": "h1"}}
        self.assertEqual(loop.duplicates({self.F: [method("test_new", "h1")]}, ledger, set()), [])

    def test_drops_the_second_of_two_identical_siblings_and_ignores_providers(self):
        found = loop.duplicates({self.F: [method("test_a", "h"), method("test_b", "h"), method("cases", "p", False),
                                          method("more_cases", "p", False)]}, {}, set())
        self.assertEqual([n for _, n, _ in found], ["test_b"])

    def test_drops_a_test_already_in_the_destination(self):
        found = loop.duplicates({self.F: [method("test_a", "h")]}, {}, {"h"})
        self.assertEqual([n for _, n, _ in found], ["test_a"])


class MergeTargetsTest(unittest.TestCase):
    def test_merges_a_provider_test_whose_body_matches_one_in_the_destination(self):
        cand = [{"name": "test_new", "test": True, "providers": ["p"], "body_hash": "b"},
                {"name": "test_solo", "test": True, "providers": [], "body_hash": "b"},
                {"name": "test_other", "test": True, "providers": ["q"], "body_hash": "x"}]
        dest = [{"name": "test_old", "test": True, "providers": ["cases"], "body_hash": "b"}]
        self.assertEqual(loop.merge_targets(["test_new", "test_solo", "test_other"], cand, dest), {"test_new": "test_old"})

    def test_never_merges_into_a_destination_test_without_a_provider(self):
        cand = [{"name": "test_new", "test": True, "providers": ["p"], "body_hash": "b"}]
        dest = [{"name": "test_old", "test": True, "providers": [], "body_hash": "b"}]
        self.assertEqual(loop.merge_targets(["test_new"], cand, dest), {})


class PathsTest(unittest.TestCase):
    def test_class_and_file_map_both_ways(self):
        self.assertEqual(loop.class_of("tests/PxCover/PhoneTest.php"), "Tests\\PxCover\\PhoneTest")
        self.assertEqual(loop.file_of("Tests\\PxCover\\PhoneTest::test_a"), "tests/PxCover/PhoneTest.php")


if __name__ == "__main__":
    unittest.main()
