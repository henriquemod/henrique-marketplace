# php-speed: squeeze a PHPUnit target for time, then for lines

## Problem

Pointing `/debloat:php-test` at a px-torre-core test file or folder returns almost nothing to act on. Run 0002 over `tests/PHP8/Feature/CompanyFreight` (535 test methods) produced 26 leads and two deletions that save about 0.2 s. The skill only reports. It edits nothing and measures no time saved.

The time goes somewhere it does not look. On CI every database-backed test pays 85.7 ms (p10) to 126.7 ms (p50) for app boot and database setup before its body runs (nightly JUnit, 2026-09-29). `CompanyFreightTest` runs 141 tests in 25.5 s locally (measured 2026-10-06), so about half its time is that per-test cost. Every PR waits on it: the mean PR pipeline takes 34.8 min of wall time, and the suite grows by about 1,700 tests a week.

The size is also not where the skill looks. 267 of the 535 methods have a near-copy (4-token shingle Jaccard ≥ 0.8). Exact matching found 20. In `CompanyFreightTest`, 134 of 141 tests ignore the company that `setUp` builds. Removing that company saved 14 ms per test in one local run.

The person who pays is the developer waiting on PR checks. So is the person who runs the audit and gets nothing they can apply.

When this ships, pointing the skill at a file, a test, a folder or a branch produces a local branch. On it the target runs in less measured time, with fewer tests and fewer lines. Each change is proven to lose no mutant kill, and a report gives the numbers.

## Flow

Reuses php-test's `scan.php` and `audit.py` for the facts, px-cover's `check.py` for Infection, the `debloat:verifier` pattern for the second reader, and px-torre-core's `DisableModelObserver` trait with `registerModelObserver` for the observers lever. It does not use px-torre-core's `test-optimizer` agent, which edits `app/Observers`.

```mermaid
flowchart TD
    IN["/debloat:php-speed scope"] --> START["speed.py start - new, placement: scope, clean tree, branch door 2"]
    START --> BASE["phpunit in the app container - exists: 3 timed runs, baseline"]
    BASE --> SCAN["scan.php and audit.py - exists: facts and near-copy groups"]
    SCAN --> PICK["squeezer agent - new, placement: candidates by lever"]
    PICK --> APPLY["squeezer agent - new, placement: applies one candidate to the target test files"]
    APPLY --> GATE["speed.py gate - new, placement: paths, lever rules, 3 timed runs, check.py door 3 mutation"]
    GATE -->|pass| COMMIT["git commit on debloat/speed-slug - door 2"]
    GATE -->|fail| REVERT["git restore of the touched files - exists, outcome recorded"]
    COMMIT --> PICK
    REVERT --> PICK
    PICK -->|no candidate left| VERIFY["verifier agent - exists as debloat:verifier pattern: re-reads each accepted change"]
    VERIFY --> REPORT["speed.py report - new, placement: report.md"]
```

The mutation gate compares two small sets, not the whole target. R is the set of tests a candidate removes or changes, in their old form. N is what replaces them, plus any destination test the candidate names. Unchanged tests behave the same on both sides, so a lost kill can only be a mutant that R killed and N does not.

## Impact

| Front | What changes |
| --- | --- |
| domain | new term: `lever` - one kind of change the skill tries: delete a duplicate, fold, move to a lighter base class, push down to a direct call, observers off, trim the `setUp` fixture, remove sleeps, merge. Lives in php-speed |
| domain | new term: `fold` - several tests become one test with one setup and several labelled assertions. It saves time. Today php-test's reviewer and px-cover's validator judge by rule 5 of `engineer:test-principles` (one behavior, one reason to fail) and would flag a folded test |
| domain | existing term: `merge` keeps its php-test meaning, clones into a data provider, which saves lines and not time. php-speed uses it only for the lines step |
| px-cover | `check.py`'s first argument becomes a list of sources. Its callers today (px-cover's executor and debloat's `redundancy.py`) pass one path, and that keeps working |
| php-test | unchanged, except `references/verdicts.md` gains the paragraph that a folded test is not a rule-5 finding |
| target repo | php-speed is the first debloat skill that writes to the target repo's git history: one local branch, local commits only. The app container mounts the main checkout at `/var/www/html`, so that checkout stays on `debloat/speed-<slug>` for the whole run, and the person cannot work there on another branch until it ends |
| stored data | nothing to migrate. New gitignored folder `storage/coverage/debloat/speed/<run>/` holds the run record and the report |

## Relations

None - no stored-data shape change. The run record lives in gitignored `storage/coverage/debloat/speed/`, and nothing outside the skill reads it.

## Surface

None - no HTTP route. The command's scope forms and exit codes are criteria, and `check.py`'s argument change is a Landing door.

## Landing

| One-way door | Literal shape | Alternative rejected |
| --- | --- | --- |
| fold, a written exception to rule 5 of `engineer:test-principles` | Tests of one class that call the same route or public method, and whose fixtures can exist together in one database state, may become one test. Every original assertion stays, with a message that names its behavior. The fold is kept only when the mutation gate shows no lost kill. Stated in php-speed's reference and in php-test's `verdicts.md` | data provider only: each case still pays the 85.7–126.7 ms per-test cost, so it cannot cut time |
| the skill commits in the target repo | local branch `debloat/speed-<slug>` from `HEAD`, one commit per accepted candidate, message `test(debloat): <lever> <tests> <before>s -> <after>s`, never pushed | one uncommitted diff: a rejected candidate cannot be undone without losing the accepted ones |
| `check.py` takes several sources | first positional argument `app/A.php,app/B.php`, passed as is to Infection's `--filter` (comma list, confirmed in the 0.35.6 `run --help`). One path behaves as today | one `check.py` run per source: it repeats the coverage run of the whole test file once per source |

- Nothing else in this change is hard to reverse

## Criteria

### A squeezed file on a local branch (priority 1)

Point at one test file and get a branch where that file takes less measured time and loses no mutant kill.

**Acceptance Criteria**

1. WHEN the person runs `/debloat:php-speed <file>` on a clean working tree THEN the skill SHALL create the local branch `debloat/speed-<file stem in kebab case>` from `HEAD` and switch to it before it edits any file
2. IF the working tree has uncommitted changes to tracked files THEN `speed.py start` SHALL exit 3, print every changed path, and create no branch
3. IF the branch `debloat/speed-<slug>` already exists THEN `speed.py start` SHALL switch to it and resume with only the candidates that have no recorded outcome
4. WHEN the baseline runs THEN `speed.py` SHALL run the target test files 3 times with `--log-junit` in the app container and record the median seconds of each test case, and per file the test cases, the test methods and the line count
5. IF any target test case fails or errors in a baseline run THEN `speed.py` SHALL exit 4, name each failing test, and edit nothing
6. The skill SHALL write only to the target's test files and to new `*Test.php` files under `tests/`
7. IF a candidate's diff touches any other path, such as `app/`, `tests/TestCase.php`, `tests/Traits/`, `phpunit.xml`, `composer.json` or `.github/`, THEN the gate SHALL reject it with the reason `outside_tests`
8. The skill SHALL try the speed levers in this order: delete a duplicate, fold, move to a lighter base class, push down to a direct call, observers off, trim the `setUp` fixture, remove `sleep` and `usleep` calls
9. WHEN a candidate is applied THEN the gate SHALL reject it with the reason `red` unless every test case of the touched files passes
10. WHEN a candidate passes the test gate THEN the gate SHALL compute the lost kills: the mutants of every `app/` file the removed or changed tests cover that those tests kill at the last accepted commit and that the replacements, plus any named destination tests, do not kill. A change to `setUp`, to a trait the class uses or to its base class counts every test of the class as changed. Lines that an empty test on the same base class covers (Laravel's boot) are left out of both the sources and the lost kills
11. IF the lost kills are not empty THEN the gate SHALL reject the candidate with the reason `lost_kill` and list each mutant by mutator, file and line
12. IF Infection reports an error or a timeout, or runs zero tests on either side, THEN the gate SHALL reject the candidate with the reason `mutation_inconclusive`
13. WHEN a speed candidate passes the mutation gate THEN the gate SHALL run the touched files 3 times and reject the candidate with the reason `not_faster` unless the median total is below the lowest of the 3 totals at the last accepted commit
14. WHEN a candidate passes every gate THEN the skill SHALL commit the touched files on `debloat/speed-<slug>` with a message that names the lever, the tests removed or changed, and the median seconds before and after
15. IF a candidate fails any gate THEN the skill SHALL restore the touched files to the last accepted commit, record the candidate as rejected with the gate and its numbers, and continue with the next candidate
16. WHILE any candidate has no recorded outcome the skill SHALL continue, and a rejection SHALL NOT end the run
17. The skill SHALL NOT push, open a pull request, or commit to any branch other than `debloat/speed-<slug>`
18. IF a candidate moves a test into a file that `phpunit.xml` assigns to a different testsuite than the original file THEN the gate SHALL reject it with the reason `suite_changed`

**Independent test:** run `/debloat:php-speed tests/PHP8/Feature/CompanyFreight/CompanyFreightTest.php`. Then check that the branch exists, each commit message carries its seconds, and `git diff --name-only` against the start commit lists only that file and new files under `tests/`.

### Fold under a written exception (priority 1)

Tests that pay for the same setup become one test, and no assertion is lost.

**Acceptance Criteria**

19. WHERE tests of one class call the same route or the same public method, and their fixtures can exist together in one database state, the skill SHALL be allowed to fold them into one test
20. WHEN the skill folds tests THEN every assertion of the original tests SHALL appear in the folded test with a failure message that names the behavior of the test it came from
21. IF a folded test lacks an assertion of an original test THEN the verifier SHALL mark that change `disagree` and quote the missing assertion
22. The php-speed reference SHALL state the fold exception to rule 5 of `engineer:test-principles` with the conditions in criteria 19 and 20
23. The php-test reference `references/verdicts.md` SHALL state that a folded test that meets criteria 19 and 20 is not a rule-5 finding

**Independent test:** fold the three `test_ongoing_origins_*` filter tests of `CompanyFreightTest`. Then check that the gate reports zero lost kills on `app/PHP8/Repositories/FreightRepository.php` and that the folded test carries three labelled assertions.

### Fewer lines and tests after speed (priority 2)

Once time is squeezed, near-copies become data providers and duplicates go, each with a line saving.

**Acceptance Criteria**

24. WHEN no speed candidate is left THEN the skill SHALL propose merge candidates: tests of one file whose bodies match at 4-token shingle Jaccard ≥ 0.8, with variables, strings and numbers abstracted, merged into one test with a data provider
25. WHEN a merge candidate is applied THEN the gate SHALL reject it with the reason `no_line_saving` unless the touched file has fewer lines than at the last accepted commit
26. WHEN a merge candidate is applied THEN the gate SHALL reject it with the reason `slower` if the median of 3 runs is above the highest of the 3 totals at the last accepted commit
27. WHEN the skill writes a data provider THEN every case SHALL have a string key that names the rule it checks
28. WHEN the skill deletes a duplicate THEN the run record SHALL name, for each deleted assertion, the existing test and line that still asserts it

**Independent test:** after the speed levers on `CompanyFreightTest.php`, check that each merge commit lowers `wc -l` of the file and that every provider key is a string.

### Other scope forms (priority 2)

The same flow for one test, a folder or the current branch.

**Acceptance Criteria**

29. WHEN the scope is `<file>::<method>` THEN the skill SHALL consider only candidates whose removed or changed tests include that method
30. WHEN the scope is a directory THEN the skill SHALL process its `*Test.php` files one at a time on one branch named after the directory
31. WHEN the scope is `branch` THEN the skill SHALL consider only candidates whose removed or changed tests were added or changed by the current branch against `origin/main`, and SHALL name its branch `debloat/speed-<current branch>`
32. IF the scope is none of `<file>`, `<file>::<method>`, `<dir>` or `branch` THEN `speed.py start` SHALL exit 2 and print the four accepted forms

**Independent test:** run `speed.py start nonsense` and check exit 2. Then run `/debloat:php-speed <file>::<method>` and check that every candidate in the run record names that method.

### Report and independent check (priority 1)

The person gets numbers they can check and a second reader's opinion on every change.

**Acceptance Criteria**

33. WHEN every candidate has an outcome THEN the skill SHALL dispatch one fresh verifier agent, not the agent that wrote the changes, which SHALL write agree or disagree with one reason for each accepted change
34. WHEN the verifier is done THEN `speed.py report` SHALL write `storage/coverage/debloat/speed/<run>/report.md` with the target's total median seconds, test cases, test methods and lines, before and after
35. The report SHALL list each accepted change with its lever, its commit, its median seconds before and after, and its mutation counts: killed by the removed or changed tests, killed by the replacements, and lost
36. The report SHALL list each rejected candidate with the gate it failed and that gate's numbers
37. The report SHALL list each change the verifier disagreed with under `Disputed`, and the skill SHALL NOT revert it
38. The report SHALL state the floor: the target's fastest test case time multiplied by its test cases after, as a share of the after total, labelled as cost that no test edit removes
39. The report SHALL label every time as measured locally in the app container and SHALL NOT print a CI time
40. IF no candidate was found THEN the report SHALL say `no lever found` and still print the floor
41. The report SHALL end with the branch name and the `git diff` command that compares it with the start commit

**Independent test:** open `report.md` after a run. Check that the before and after totals match the JUnit files in the run folder, and that the accepted and rejected lists account for every candidate in the run record.

## Out of scope

| Excluded | Why |
| --- | --- |
| CI and infrastructure: route cache for tests (measured −20 to −27% of total test time, 2026-09-29), PDO reuse, migration squash, timing-based shards, ParaTest process count | the user excluded devops territory: the skill acts on the tests only |
| production code, including one shared filter for the ongoing-freight queries that `FreightRepository` repeats per endpoint | tests only. That refactor is what would let the per-endpoint test copies collapse |
| shared test infrastructure: lighter `createFreight` or `createCompany` in `tests/TestCase.php`, new traits | a change there reaches every one of the 34,791 tests, not the target |
| `repo` scope | the user named a file, a test and a branch. Infection over the whole suite does not fit one run |
| strengthening weak assertions (php-test's `strengthen` verdict) | it adds checks rather than removing time or lines. Here "meaningful" means no lost kill plus the verifier's read, and strengthening stays php-test's job |
| pushing a branch or opening a pull request | outside the local blast radius. The person reviews the branch |
| repos other than px-torre-core | the floor figures and the container setup are px-torre-core's |

## Assumptions

| Assumption | Chosen default | Rationale | Confirmed? |
| --- | --- | --- | --- |
| what "only the tests" covers | the target's test files and new `*Test.php` files. Shared files under `tests/` (`TestCase.php`, traits, helpers) count as outside | a shared helper change reaches the whole suite, which is closer to infrastructure than to the target | n |
| skill shape | a new skill `php-speed` in the debloat plugin, beside `php-test`, which stays an audit | the user said one skill that does everything was not enough | n |
| run length | no wall-clock cap. The skill prints the mutant count before each Infection run | the request: "squeeze the time optimization or will die trying". Scale: run 0002's leave-out took 3 min 39 s for 4.67% of `FreightRepository`'s mutants. A fold gate covers every `app/` file its tests reach, so it can take tens of minutes per side. The class-wide levers on a 141-test file can take hours per side | n |
| timing noise | 3 runs per state, and a speed change is kept only when its median is below the lowest earlier run | one run moved `CompanyFreightTest` from 22.3 to 20.5 s, and a single run cannot separate 8% from noise | n |
| moved tests and CI lanes | a moved test stays in the same `phpunit.xml` testsuite | the PR lane leaves out the Inertia suite, and same-suite is the simplest rule that keeps a test in its lanes | n |
| red baseline | stop, and edit nothing | a failing test kills no mutant, so the gate has nothing to compare | n |
| Infection threads | one thread, as px-cover's `check.py` does today | two threads collide on the seeded `px_tests` database, and the collision reads as a kill | n |

**Open questions:** none - all resolved or logged above.

## Observable

| Surface | Decision | Landing |
| --- | --- | --- |
| command `/debloat:php-speed` | output format and verbosity | criteria 34 to 41 for the report. Progress is the existing skill pattern: a few lines per `speed.py` command |
| command `/debloat:php-speed` | every flag and its default | n/a - one positional scope and no flags. The 3 timed runs are fixed by criterion 4 |
| command `/debloat:php-speed` | exit codes | criteria 2, 5 and 32 (exit 3, 4 and 2). Exit 0 when every candidate has an outcome |
| command `/debloat:php-speed` | what it prints when it fails halfway | criterion 3: the branch keeps every accepted commit, the run record keeps every outcome, and the next start resumes |
| document `report.md` | structure | criteria 34 to 38 and 41 |
| document `report.md` | tone | existing - php-test's report style, plain and in simplified English |
| document `report.md` | depth | criteria 35 and 36: per-change numbers, not only totals |
| document `report.md` | what the reader does next | criterion 41: the branch and the diff command to review it |
| collection: commits on `debloat/speed-<slug>` | grouping criterion | criterion 14: one commit per accepted candidate |
| collection: commits on `debloat/speed-<slug>` | naming | criterion 14 and the Landing row on commits |
| collection: commits on `debloat/speed-<slug>` | ordering | criterion 8 for the speed levers, then criterion 24 for merges |
| collection: commits on `debloat/speed-<slug>` | duplicates | criterion 3: a candidate with an outcome is not tried again |
| collection: commits on `debloat/speed-<slug>` | the exception that does not fit | criterion 14: a move touches two files, and the commit holds every touched file |

## Sources

- The user's request of 2026-10-06: speed first, then fewer lines, fewer tests and meaningful tests. Folding is allowed, gated, and the skill acts on the tests only, with no devops changes.
- px-torre-core suite time anatomy, 2026-09-29: the per-test cost and the size of each lever.
- `engineer:test-principles` rule 5: the rule the fold exception departs from.
