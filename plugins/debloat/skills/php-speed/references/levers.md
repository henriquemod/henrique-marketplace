# Levers

A lever is one kind of change php-speed tries. The gate tries them in this order, because the first ones remove whole tests and the last ones only trim: `delete`, `fold`, `move`, `push_down`, `observers`, `fixture`, `sleep`, then `merge` once no speed candidate is left.

## Where the time goes

In px-torre-core every database-backed test pays 85.7 ms (p10) to 126.7 ms (p50) on CI for app boot and database setup before its body runs (nightly JUnit, 2026-09-29). A test on `PHPUnit\Framework\TestCase` pays about 0.1 ms. Model observers on cost 307 ms per test against 154 ms off. So the levers that save the most remove a test's setup: fewer tests (`delete`, `fold`), or a lighter base class (`move`). A data provider does not save time: each case still pays the setup.

## Every candidate

The squeezer writes a candidate as JSON:

```json
{"lever": "fold", "tests": ["tests/Unit/XTest.php::test_a", "tests/Unit/XTest.php::test_b"],
 "replacements": ["tests/Unit/XTest.php::test_a_and_b"], "why": "one sentence a person can check"}
```

- `tests`: every method the change removes or changes, as `path::method`. The mutation gate runs these, in their form at the last accepted commit, against the mutants.
- `replacements`: the methods that carry their obligations after the change. Leave it out for a scan candidate: the gate takes the methods kept in place plus the ones the edit added.
- `destinations` (`delete` only): one `{"assertion", "destination"}` per deleted assertion. `assertion` is the call's exact text, copied from `assert_calls[].text` in `scan.json`. `destination` is the `path::method` of the test that stays and makes it: a method name survives other edits, a line number does not.

`propose` scans the named files again before it adds a delete or a fold, because `scan.json` is the tree at `start` and each accepted change moves methods. It refuses a delete whose test is gone, whose `assertion` is not the text of a call the deleted tests make, whose `destination` is not a test that stays, or that leaves an assertion without a destination. It refuses a fold that `fold_unlabelled` would reject whatever the edit, below. A refused file adds nothing.

`next` scans again before it hands out a scan candidate once a change has been accepted. When the scan no longer finds it, for example `observers` on a class an earlier `move` took off `Tests\TestCase`, the candidate is closed as `superseded`. `speed.py withdraw <slug> <id> --reason "..."` closes a candidate that has no outcome yet, for example one replaced by a corrected proposal, and restores the working tree. Both show under `Withdrawn` in the report with their reason.

The gate, in order: a changed tree (`no_change` otherwise), the paths (`outside_tests`), the testsuite (`suite_changed`), the lever's own rules below, 3 pairs of timed runs of the touched files at fresh HEAD and with the candidate (`red`, then `not_faster` or, for a merge, `no_line_saving` and `slower`), and the mutation gate (`lost_kill`, `mutation_inconclusive`). It alternates which side runs first in each pair, at the real file paths so relative includes work. A speed change stays when every one of the 3 candidate runs beats its paired HEAD run. When exactly one of the 3 loses, which may be load, the gate runs 2 more pairs and keeps the change when 4 of the 5 win. A merge keeps its 3 pairs. The run record holds `before_totals`, `after_totals` and `paired_savings`. Five pairs can still reject a small saving under noisy load; they do not guarantee detection of a 1–2% change. A change to `setUp`, the trait list or the base class puts every test of the class on both sides of the mutation gate.

Both mutation sides use the old tests' covered lines minus boot lines. Lines the replacements also cover stay in scope: the same assertion text on different inputs can lose a kill. Each Infection process has a 300-second wall-time limit enforced inside the app container, followed by at most five seconds for forced cleanup. A timeout rejects as `mutation_inconclusive`, with the limit and scope size in the reason. Large candidates can remain unproven; the gate never samples shared lines or treats a partial run as passing.

## The levers

| Lever | From | What the squeezer does | Extra gate |
|---|---|---|---|
| `delete` | squeezer | Removes a test whose every assertion another test already makes. | `no_destination`: each deleted assertion, by its exact text, names a `path::method` that stays. `carrier_changed`: an assertion in a kept test changed beyond gaining a message. |
| `fold` | squeezer | Turns several tests into one test with one setup and every assertion kept. | `fold_mixed_entry`, `fold_unlabelled`, `fold_lost_assertion`, below, and `carrier_changed`. |
| `move` | scan, squeezer | Moves tests that touch no database and make no HTTP call to a new `*Test.php` on `PHPUnit\Framework\TestCase` (or `Tests\TestCaseWithoutDB` when they need the app), in the same testsuite directory. The scan follows the class's own helpers and proposes no move when `setup_db` is true. A provider the original file still uses stays there; point at it with `#[DataProviderExternal]`. | `suite_changed`. |
| `push_down` | squeezer | Replaces a feature test with a direct call to the method it reaches, when the route adds nothing the test asserts. | none |
| `observers` | scan | Adds `use DisableModelObserver;` to a class on `Tests\TestCase` that lacks it. When a test depends on an observer, keeps it with `registerModelObserver(Model::class)` in that test. | none |
| `fixture` | scan | Moves the build of each named `setUp` property into the tests that read it, and out of `setUp`. | none |
| `sleep` | scan | Removes `sleep` and `usleep`, or replaces them with `$this->travel()` when the test needs time to pass. | none |
| `merge` | scan | Turns near-copies (4-token shingle Jaccard ≥ 0.8, literals abstracted) into one test with a data provider. Saves lines, not time. | `no_line_saving`, `slower` (median above the highest fresh HEAD run), `provider_unnamed`: every case needs a string key that names the rule it checks. |

## Folding is an exception to rule 5

Rule 5 of `engineer:test-principles` is "one behavior, one reason to fail". A fold breaks it on purpose: tests that pay for the same setup become one test, which saves one setup per folded test. php-speed allows a fold only when all four of these hold: the original tests call the same route or public method, their fixtures can exist together in one database state, the folded test carries a failure message on every assertion that names the behavior of the test it came from, and the mutation gate shows no lost kill. The gate checks the first and third mechanically (`fold_mixed_entry`, `fold_unlabelled`, and `fold_lost_assertion` when an assertion is missing), the fourth with Infection, and the verifier reads the second. A failure then still says which behavior broke, which is what rule 5 protects.

A response assertion (`$response->assertOk()`) takes no message. It may stay without one only when every original test made the same assertion method with the same arguments, ignoring the receiver and its request chain. The assertion-count check still uses the full original calls, so distinct request assertions cannot be dropped. Interpolated and concatenated query strings share a route when its literal path is known. The scan passes literal arguments through the class's own helpers and resolves private literal endpoint properties that the class never writes. A dynamic path or reassigned helper argument remains unresolved and refuses a fold.

The same holds for every other call with no message parameter, such as Laravel's `assertDatabaseHas`, `assertDatabaseMissing` and `assertDatabaseCount`, whose third argument is the connection. When only some originals make one, no edit can label it, so `propose` refuses that fold. Leave those tests unfolded.

## What the squeezer must not do

- Edit any file other than the target's test files, or create anything but a new `*Test.php` under `tests/`.
- Weaken, drop or reword an assertion beyond adding its message. In a test that stays, that includes renaming a variable an assertion reads: the gate rejects it as `carrier_changed`.
- Change `tests/TestCase.php`, a trait, a helper, `phpunit.xml`, `composer.json` or CI: those reach every test in the suite.
- Commit. `speed.py gate` commits.
