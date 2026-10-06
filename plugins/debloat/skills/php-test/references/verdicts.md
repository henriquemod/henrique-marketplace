# Verdict rules, evidence and sources

Read this when a lead is not obvious, or before you propose a deletion.

## What each finding means, and what clears it

The rates are the share labelled low value in the px-torre-core sample of 2026-09-29 (one annotator, a model, small n: ±30 points). They rank leads. They do not decide anything.

| Finding | Detector | Low rate (n) | Clears it |
|---|---|---|---|
| `never_run` | No `<testsuite>` loads the file (no `Test.php` suffix, or outside every directory). Deliberate `<exclude>` entries are not counted. | not sampled | An owner who wants it wired in. Then fix the suite, do not delete. |
| `skipped` | `markTestSkipped`/`markTestIncomplete` as a top-level statement of the test or `setUp`, or every JUnit run skipped. | not sampled | A skip for a missing local tool (Redis, qpdf) that CI has. |
| `zero_assert` | No assertion, mock expectation, `expectException`, artisan output expectation or inherited helper call, and PHPUnit counted none. | not sampled | A helper the scan could not see. Check the JUnit `assertions` count. |
| `true_true` | `assertTrue(true)` or `assertTrue(1)`. | 50% (2) | A test whose point is "this does not throw". Then `expectNotToPerformAssertions` or a real outcome is the fix: strengthen. |
| `mock_only` | Mock expectations and no assertion on an outcome. | 67% (6) | The call is the contract: an external notification, a token that must never be sent, protocol order. |
| `authz_status_only` | Only 401 or 403 status assertions. | 57% (7) | It checks ownership or IDOR (another user's resource), a tampered token, or a permission specific to one action. Then keep it. |
| `status_only_err` | Only 4xx or 5xx status assertions. | 33% (9) | A state guard ("approve when not in review"). Usually strengthen: also assert that nothing changed. |
| `framework_structure` | `Route::has`, `getFillable`/`getCasts`, `assertInstanceOf(BelongsTo::class)`, reflection, or a small enum test. | 40% (5) | Enums with logic, and casts on money or state fields. The name-based version was 3 of 5 real, so read the body. |
| `cross_file_template` | The same structure (literals abstracted) in 3 or more files. | 1 of 1 sampled | Literals that differ in meaning (different JWT failure reasons and status codes). Then it is a provider, not a template. |
| `within_file_clone` | The same structure twice or more in one file. | 0% (7 in the calibration, 11% of 18 in the catalog) | Usually real scenarios (tier tables, permutations). Merging them saves code only. |
| `slow` | 1 s or more in JUnit. | n/a | It is the only test of a costly path. Shrink the fixture (`cheapen`), do not delete. |
| `db_free_files` | Every test and `setUp` in a file on `Tests\TestCase` makes no database or HTTP call. | n/a | Helpers that create data indirectly. Read `setUp` and the traits. |

Patterns the catalog measured and found to be noise: `validation_only` (0 of 6 low) and `weak_only` (0 of 3). The scan does not flag them.

## Rules

**Delete** only when one of these holds:

- The obligation is obsolete: the feature or command is gone.
- The test is vacuous, and you can show why: it never reaches the behavior its name claims, or its assertion cannot fail.
- It is a duplicate, and you can show it: the same observable outcome is asserted elsewhere (cite the test and the line), and leave-out shows `lost: []`.
- It is a change detector: it restates config, freezes a hash, or counts a set that grows.
- It tests the framework, a library, a getter or the language.
- It never runs, and nobody wants it wired in.

Never delete a test because it is flaky: the flake can be a real race. Use px-torre-core:flaky-test-analysis. Never delete on a similar name or on coverage overlap alone. Never delete because of a name or comment that claims importance, or lacks it.

**Replace** a cross-file template with one data-driven test that iterates the registry or route table. The new test must fail when any one resource loses the property, so make sure that it checks every resource and is not a sample. Test the shared mechanism (the gate middleware, the registry) once, directly.

**Merge** clones into a provider only when they differ in input alone and check the same obligation. Keep every partition, boundary and failure outcome that the originals carried. Give each case a name that states the rule it checks, not the input.

**Move** a test down a level only when the lower level still contains the fault. A mocked database cannot prove a constraint, a transaction or a query. Keep integration tests for the real schema, SQL, serialization, transactions, routing, auth and framework seams.

**Strengthen** when the obligation is real and the oracle is weak. Name the missing check, a plausible fault that passes today, and the cheapest proof. Example: a rejection test that asserts only 403 also asserts that no transfer row exists.

**Cheapen** when the obligation is real and the oracle is fine, and the cost sits in what the test builds. Keep its level and its assertions. The scan gives three facts per method: `setup_creates` (the `$this->create*` helpers `setUp` calls, which every test of the class pays for), `creates` (the ones the method calls) and `observer_trait` (whether the class uses `DisableModelObserver`). Read the test before you choose a lever:

- `observers`: `observer_trait` is false and nothing the test asserts depends on a model observer's side effect. Name the observer you checked. If the test needs it, keep the test.
- `fixture`: a helper in `setup_creates` that the method never uses, or builds more than it reads. Name the helper and the cheaper build. A helper that the other tests of the class need stays in `setUp`.

The report prints the saving as an estimate from the 2026-09-29 suite time anatomy (model observers on cost 307 ms per test against 154 ms; `createFreight` is used by 9,177 tests and costs 36.4 min in total). It is not measured on this test, so do not write a number of your own.

**Keep**, even when a finding fires:

- An interaction assertion when the call is the contractual effect.
- A characterization test, labelled as observed behavior.
- A test that never failed but guards a rare, costly risk. Historical yield is not a reason to delete.
- An assertion that looks silly but guards a financial invariant or an incident regression.
- Siblings that differ only in a number or a date. In payments and freight, those are the classic tests that are not redundant.

## Evidence that counts, and evidence that does not

Counts:

- An obligation map: one row per removed obligation, with its destination.
- Leave-out with `lost: []` and no `inconclusive`, on the exact set being removed.
- An execution receipt: the destination test ran and reported tests > 0. A green exit code alone is not a receipt.
- A baseline run before the change, so failures that were already there are not blamed on it.

Does not count:

- Coverage overlap (`subsume`). It is only a shortlist.
- An empty `lost` for a class the obligation does not live in. Leave-out mutates one source file, so a feature test can show nothing lost against the model and still be the only guard of the policy.
- A per-test kill count from a normal Infection run. It is first-failure credit, and the order decides it.
- An unchanged MSI on its own.
- One mutant that turns many tests red. That shows a shared sensitivity, not identical detection.
- Similar names, matching totals, an LLM's judgment, or an agent's claim that it ran something.
- A leave-out where Infection skipped the mutants or timed out. Setup crashes, timeouts and runs that select zero tests are not kills.

## Known traps in px-torre-core

- `Tests\TestCase::setUp` costs 1–2 ms on every test, measured (feature flags, disk fakes, `Http::fake`, service mocks). The Laravel boot costs 57 ms, and route loading is 32 of those 57 ms. So `setUp` is not where a database-free file loses time: moving it to a lighter base class saves the database work, not `setUp`'s 1–2 ms. Deleting one 120 ms test saves little.
- The Inertia suite (about 7.2k executions) runs nightly only, not on PRs. Thinning it saves nightly time and code, not PR time.
- 66 copies of `test_gate_denies_v2_user_without_super_admin_role` test one middleware (`InertiaRoleGate`). This is the model case for `replace`.
- Route caching once hid two ownership tests, which returned 200 instead of 404. Status-only ownership tests are real guards.
- `tests/Observers` and non-`*Test.php` files never run. `tests/Feature/Seeds` is excluded on purpose (`rich-seeds-local-only`).

## Sources

OpenViking (Henrique's knowledge base):

- `viking://user/default/resources/torre-test-suite/findings/2026-09-29-bloat-catalog.md`: the catalog. The detectors, the clone method, the sampled low-value rates and the ranked thinning list come from it.
- `viking://user/default/resources/torre-test-suite/findings/2026-09-29-suite-time-anatomy.md`: where the time goes. The `cheapen` saving estimates (observers 307 against 154 ms per test, `createFreight` in 9,177 tests at 36.4 min) come from it.
- `viking://user/default/resources/torre-test-suite/decisions.md`: do the high-confidence cleanups and stop the inflow at PR time. Providers save code, not runtime.
- `viking://user/default/resources/torre-test-suite/datasets/2026-09-29-test-value-labels-100.json`: 100 hand labels. The calibration in this skill ran against them.
- `viking://user/default/resources/test-effectiveness/industry-research-2026-10/review-and-restructure.md`: obligation map, merge and move rules, strengthen versus delete.
- `viking://user/default/resources/test-effectiveness/industry-research-2026-10/deterministic-gates.md`: execution receipts, protected validators.
- `viking://user/default/resources/test-effectiveness/case-forkspan-browser-suite-2026-10.md`: 295 tests down to 45. In that case, 222 proofs ran nothing, kept journeys were already red, and builders re-added vacuous assertions.

Papers and reports:

- Shi, Gyori, Gligoric, Zaytsev, Marinov, "Balancing Trade-offs in Test-Suite Reduction", FSE 2014. Statement-coverage reduction lost up to 20.5% of killed mutants. Reduction based on killed mutants lost none (18 Java projects, PIT). Their ISSTA 2018 study (Shi et al., ISSTA 2018) found that, on real CI failures, reduced suites missed up to 52.2%. https://mir.cs.illinois.edu/gyori/pubs/fse14reduction.pdf
- Memon et al., "Taming Google-Scale Continuous Testing", ICSE-SEIP 2017. 91.3% of test targets never failed. The authors recommend running them less often, not deleting them.
- Panichella et al., "Test Smells 20 Years Later", EMSE 2022. Smells were common but rarely matched real flaws: do not delete on smell counts alone.
- Hora and Robbes, "Are Coding Agents Generating Over-Mocked Tests?", MSR 2026 (arXiv:2602.00409). 36% of agent test commits add mocks, against 26%.
- Chen et al., "Rethinking the Value of Agent-Generated Tests", arXiv:2602.07900. A study of the throwaway troubleshooting tests that agents write while they work on an issue (SWE-bench Verified), not of tests kept as regression tests. It is no evidence about the value of a kept test.
- Infection 0.35.6 source: mutant runs set `stopOnDefect` and `executionOrder="defects"`. The Stryker report's `killedBy` holds at most one test. The PHPUnit filter drops data-set keys, then the whole filter, past about 30k characters.
