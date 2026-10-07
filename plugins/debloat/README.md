# debloat

debloat finds PHPUnit tests that cost more than they protect, and gets evidence before you delete one.

You get a report. Each proposal in the report has a verdict, the evidence, and the new location of the check that the test did. A second agent examines every proposal. You make the decision. debloat does not change a test during the audit.

The plugin has two skills, built and calibrated on the `px-torre-core` repo:

- `php-test` audits a suite and reports. It changes no test.
- `php-speed` changes the tests you point it at, on a local branch, and keeps a change only when the gate proves it. See [Squeeze tests](#squeeze-tests).

`speed.py gate <slug> <id> --threads N` runs both Infection sides with N workers (default 1). px-cover prepares and verifies one migrated, seeded Laravel database per worker before mutation starts. Timed pairs stay serial. Laravel isolates the default connection; preserve the repo's test routing for other connections, and do not overlap runs using the same worker databases.

## Quick start

You need these items:

- The `engineer` plugin and the `px-cover` plugin. `php-test` uses the `check.py` script of `px-cover` to run Infection.
- A Laravel repo with `nikic/php-parser` in its `vendor` directory.
- Docker, with the app container of the repo.
- Python 3.10 or a later version on the host.
- The `gh` CLI, if you use the nightly JUnit report.

Do these steps:

1. Install the plugin:

   ```bash
   hp install debloat
   ```

2. Open a new Claude Code session in the root of the repo.
3. Audit the tests that your branch adds or changes:

   ```text
   /php-test branch
   ```

4. Open `storage/coverage/debloat/runs/<id>/report.md`. Claude Code gives you the run id.

A report has this shape (example values):

```markdown
methods: 412, leads: 40, reviewed: 40, kept: 31, proposed: 0, needs evidence: 1, verified: 6, disputed: 2, unreviewed: 0

388 of 412 methods timed
- JUnit storage/coverage/debloat/junit/report.xml: CI run 18239934411, success

## Proposals

- `Tests\Feature\Inertia\FreightIndexTest::test_index_page` (verified): strengthen. The test asserts only the 200 status. Obligation goes to: tests/Feature/Inertia/FreightIndexTest.php:41.
- `Tests\Feature\Inertia\DriverShowTest::test_show_page` (verified): cheapen. setUp builds a freight that no assertion reads. Saving (estimate, source: suite time anatomy 2026-09-29): createFreight is used by 9,177 tests and costs 36.4 min.

## Disputed

- `Tests\Unit\PhoneHelperTest::test_plus_sign` (disputed): the provider case for a leading space is the only check of trim().

## Not settled

- `Tests\Unit\PhoneHelperTest::test_empty_string` (needs_evidence): lost ['PhoneHelper.php:27 Concat']
```

## Audit tests

### Select a scope

The scope tells `php-test` which tests to examine:

| Scope | What php-test examines |
|---|---|
| `branch` (default) | The test methods that the branch adds or changes, compared with `origin/main`. Use it before a PR that adds tests. |
| `repo` | All of `tests/`. The static scan of the full repo takes approximately 30 seconds. |
| A directory | All the `.php` files in the directory. |
| A file | One file, in depth. |

Any other value stops the audit before it writes a file.

NOTE: A mutation run takes approximately 1 minute for a small class, and more for database tests. `php-test` gives an estimate and asks you before leave-out runs of more than 10 minutes in total.

### Read the report

The first line of the report counts the leads in each status. A lead is a test method that the audit selected for review. The sections follow in this order:

| Section | What it holds | What you do |
|---|---|---|
| `Proposals` | Each lead with a verdict other than `keep`, its reason, its evidence and the new location of its check | Decide on each `verified` proposal. |
| `Templates and database-free files` | Clusters of the same test body in different files, and files on the database base class that do not use the database | Read them as candidates for `replace` or `move`. |
| `Kept on purpose` | The leads that the reviewer kept | Nothing. |
| `Disputed` | The proposals that the verifier does not agree with, and its reason | Read the reason, then decide. |
| `Not settled` | The leads with no verdict, and the leads where the leave-out lost a mutant | Run the audit again, or keep the test. |

A `cheapen` saving is an estimate from the suite time anatomy of 2026-09-29. It is not a measurement of that test. The anatomy has a figure only for model observers and for the `createFreight` helper. For a different helper, the report says that the saving is not measured.

### Record your decision

`SCRIPTS` is the `skills/php-test/scripts/` directory of the installed plugin. Run the commands from the root of the repo.

1. To accept a proposal, record the decision:

   ```bash
   python3 $SCRIPTS/ledger.py decide 'Tests\Unit\PhoneHelperTest::test_plus_sign' accept "covered by the provider"
   ```

2. To refuse a proposal, use `reject` in place of `accept`.

You can decide only on a `verified` or a `disputed` proposal.

### Apply a proposal

1. Tell Claude Code to apply the accepted proposal.
2. Examine the diff.
3. Commit the change yourself.

## Run the audit again

`php-test` keeps a ledger in `storage/coverage/debloat/ledger.json`. The ledger has one row for each lead. A row holds the status of the lead, the verdicts, the evidence and your decision.

A reviewer judges a lead one time. A new audit run selects only `open` leads. A lead becomes `open` again when the body of its method or of its `setUp` changes. Thus you can run `/php-test` many times on the same suite, and each run continues from the last run.

Only `ledger.py` writes the ledger. Do not edit the ledger by hand. See [Troubleshooting](#troubleshooting) if you must.

## Squeeze tests

`php-speed` makes a test file, one test, a folder or the tests of your branch faster first, then shorter. It edits only those test files and new `*Test.php` files under `tests/`. It never changes `app/`, `tests/TestCase.php`, traits, helpers, `phpunit.xml` or CI.

```text
/php-speed tests/PHP8/Feature/CompanyFreight/CompanyFreightTest.php
```

The scope is a file, `<file>::<method>`, a directory or `branch`. The working tree must be clean. The app container mounts your checkout, so the checkout stays on the branch `debloat/speed-<slug>` until the run ends.

For each candidate change, an agent edits the tests and `speed.py gate` decides:

1. The change touches only allowed paths, and a moved test stays in its `phpunit.xml` testsuite.
2. The lever's own rules hold. A fold, for example, keeps every assertion with a failure message.
3. Three pairs of fresh HEAD and candidate runs pass, alternating which side runs first. A speed change must improve every pair. A merge must save lines and its median must not exceed the slowest fresh HEAD run.
4. Infection runs on the old form of the removed or changed tests, then on their replacements. The old tests must kill at least one mutant outside lines covered by an empty test on the same base class. Every kill outside those boot lines must survive the change. Errors, timeouts, skipped mutants or no useful old-side kills reject the candidate; the replacements run only after the old side passes.

Each mutation side selects its methods before collecting coverage. Both sides mutate the lines the old tests cover, minus boot lines, using a filter stored in the run record. Shared coverage is still checked: reaching a line does not prove the replacement catches its faults. Infection's per-mutant timeout is twice the measured JUnit time plus five seconds, with a ten-second minimum. Each Infection process also stops after 300 seconds, with at most five seconds for forced cleanup. A wall-time limit makes the candidate `mutation_inconclusive`; partial results never accept it. The rejection names the limit and scope size. This requires GNU `timeout` inside the app container. Progress and a 15-second elapsed-time heartbeat go to stderr. Run `gate` without output-filtering pipes.

A change that passes becomes one local commit, such as `test(debloat): move test_canonicaliza_telefone 3.1s -> 2.0s`. A change that fails is restored, and the run goes on. `php-speed` never pushes.

When every candidate has an outcome, a `debloat:speed-verifier` agent reads each commit again, and `speed.py report` writes `storage/coverage/debloat/speed/<slug>/report.md`. The report gives the totals before and after, each accepted and rejected change with its numbers, the changes the verifier disputes, and the floor: the part of the time that every test pays for boot and database setup, which no test edit removes. Every time is measured locally in the app container.

To review the result, run the `git diff` command on the last line of the report. Merge the branch, or delete it.

`php-speed` folds tests that share one setup into one test. This is a written exception to rule 5 of `engineer:test-principles`, with four conditions. The conditions are in `skills/php-speed/references/levers.md`.

## Reference

### Findings

The static scan gives these findings:

| Finding | Description |
|---|---|
| `never_run` | No test suite loads the file. |
| `skipped` | The test always skips. |
| `zero_assert` | The test asserts nothing. |
| `true_true` | The only assertion is `assertTrue(true)`. |
| `mock_only` | The test checks only the calls to mocks, and no result. |
| `authz_status_only` | The test asserts only a 401 or 403 status. |
| `status_only_err` | The test asserts only an error status. |
| `framework_structure` | The test examines the framework, a route registry, reflection or an enum list. |
| `cross_file_template` | The same test body is in three or more files. |
| `within_file_clone` | The same test body occurs two or more times in one file. |
| `slow` | The test takes 1 second or more. |

The scan also lists each file that uses the database base class but does not use the database. For each test, the scan records the `$this->create*` helpers in the method and in `setUp`, and if the class uses `DisableModelObserver`.

### Verdicts

| Verdict | Meaning | Evidence that it needs |
|---|---|---|
| `delete` | The test has no obligation, or another test does the same check. | A destination for each obligation. A duplicate also needs a leave-out run with no lost mutant. |
| `replace` | The same body is in many files. One data-driven test over the registry replaces them. | The registry, the property and the cluster id. |
| `merge` | Clones in one file differ only in their input. A data provider holds them. | Review. A merge that drops cases also needs a leave-out run. |
| `move` | The test is at a level that costs more than necessary. | The lower level still finds the fault. |
| `strengthen` | The obligation is real, but the assertion is weak. | Review. |
| `cheapen` | The test is necessary, but it builds a fixture that it does not use, or it runs with model observers. The lever is `fixture` or `observers`. | Review. The saving is an estimate. |
| `keep` | The test guards a real obligation. `keep` is the default. | None. |

The full rules are in `skills/php-test/references/verdicts.md`.

### Statuses

| Status | Meaning | Next step |
|---|---|---|
| `open` | No reviewer judged the lead, or its body changed. | The next audit run can select it. |
| `kept` | The reviewer gave the verdict `keep`. | None. |
| `needs_evidence` | The proposal waits for a leave-out run, or the leave-out run lost a mutant. | Read the lost mutants under `Not settled`. |
| `proposed` | The proposal waits for the verifier. | The verifier examines it in the same audit run. |
| `verified` | The verifier agrees with the proposal. | Record your decision. |
| `disputed` | The verifier does not agree with the proposal. | Read the reason, then record your decision. |
| `accepted` | You accepted the proposal. | Apply it when you are ready. |
| `rejected` | You refused the proposal. | None. |

### Commands of ledger.py

| Command | What it does |
|---|---|
| `start <scope> [--limit 40] [--batch 15] [--junit FILE] [--junit-source FILE RUN_ID CONCLUSION]` | Runs the static scan, writes `runs/<id>/` and selects the open leads with the highest `priority`. `--limit` is the maximum number of leads in one run. `--batch` is the maximum number of leads in one batch. |
| `record <id> <FILE or DIR>` | Reads the verdict files of the reviewers. If one verdict does not fit the schema, it refuses all of them and changes no row. |
| `record --verifier <id> [FILE]` | Reads the results of the verifier. The default file is `runs/<id>/verifier.json`. |
| `evidence <id>` | Runs one leave-out for each source class of the `needs_evidence` rows, and writes the result into the rows. |
| `report <id>` | Writes `runs/<id>/report.md` from the ledger. |
| `decide <test id> accept or reject "<note>"` | Records your decision on a `verified` or `disputed` row. |

The order of review is `priority`: the prior rate of low value, multiplied by the seconds that the test takes. `priority` sets only the order. It does not measure the value of a test.

### Levels of evidence

Each level costs more than the level before it:

| Level | Script | What it shows |
|---|---|---|
| Static | `audit.py` (runs `scan.php`) | The findings for each test method, the clone clusters, and the time of each test from JUnit |
| Coverage | `redundancy.py subsume` | The test cases whose lines a different case also covers. This is a list of candidates only. |
| Mutation | `redundancy.py leave-out` | The mutants that only the named tests kill. Infection runs with all the tests, then without the named tests. |

You can run the scripts without the skill. This command scans a directory and ranks the leads, and it does not change the ledger:

```bash
python3 $SCRIPTS/audit.py tests/Unit --junit storage/coverage/debloat/junit/report.xml
```

This command lists the test cases whose lines a different case also covers:

```bash
python3 $SCRIPTS/redundancy.py subsume app/PHP8/Helpers/BrazilianPhoneHelper.php tests/Unit/BrazilianPhoneHelperTest.php
```

This command finds the mutants that only one test kills:

```bash
python3 $SCRIPTS/redundancy.py leave-out app/PHP8/Helpers/BrazilianPhoneHelper.php tests/Unit/BrazilianPhoneHelperTest.php \
  --without 'Tests\Unit\BrazilianPhoneHelperTest::test_espaco_antes_do_mais_continua_sendo_internacional'
```

The output field `lost` lists the mutants that escape without the named tests. If `inconclusive` has a value, a test that you removed ran again, and the result is not valid.

### Environment variables

These variables set the command that runs PHP:

| Variable | Used by | Default |
|---|---|---|
| `DEBLOAT_EXEC` | `audit.py`, `speed.py` | `docker compose exec -T -u sail -e XDEBUG_MODE=off laravel.test` |
| `PX_COVER_EXEC` | `redundancy.py` and `speed.py`, through `check.py` | The same command |

### Files

`php-test` writes all its files in `storage/coverage/debloat/`. The `.gitignore` of `px-torre-core` lists this directory.

| File | Contents |
|---|---|
| `ledger.json` | One row for each lead. Only `ledger.py` writes it. |
| `ledger.sha1` | The hash of the last `ledger.json` that `ledger.py` wrote |
| `ledger.lock` | The lock that one `ledger.py` command holds while it runs |
| `runs/<id>/manifest.json` | The git sha, the scope, the plugin version and the JUnit sources of the run |
| `runs/<id>/summary.json` | The leads of the run, with their `priority` |
| `runs/<id>/batches/` | One file for each reviewer |
| `runs/<id>/verdicts/` | The verdict files of the reviewers |
| `runs/<id>/verifier-input.json` | The proposals, without the reasons of the reviewer |
| `runs/<id>/verifier.json` | The results of the verifier |
| `runs/<id>/report.md` | The report |

## Troubleshooting

| Message | Cause | What to do |
|---|---|---|
| `ledger busy: another ledger.py command is running` | A different `ledger.py` command holds the lock. | Wait until that command stops. Then run your command again. |
| `ledger.json was changed outside ledger.py` | A person or a tool edited `ledger.json`. | To keep the edit, delete `ledger.sha1`. To discard it, undo the edit. |
| `scope '...' is not one of: ...` | The scope is not `branch`, `repo`, a directory or a file that exists. | Correct the scope. |
| `record refused, the ledger is unchanged` | A verdict file does not fit the schema. | Read the listed errors. Tell Claude Code to correct the verdict file. |
| `audit.py failed with exit ...` | The static scan did not run. | Make sure that the app container is on. Then start the audit again. |
| `redundancy.py failed for ...` | Infection did not run. | Make sure that the app container is on. Then run `ledger.py evidence <id>` again. |

After each of these messages, the ledger is unchanged.

## How it works

One audit run has these steps:

1. `ledger.py start` scans the scope, writes `runs/<id>/` and selects the open leads with the highest `priority`.
2. One `debloat:reviewer` agent for each batch reads the tests with their `setUp` and helpers. Each reviewer writes one verdict for each lead.
3. `ledger.py record` compares the verdict files with the schema. A file with an error changes no row.
4. `ledger.py evidence` runs the leave-out runs. No agent writes evidence.
5. One `debloat:verifier` agent examines each proposal again. The verifier does not see the reasons of the reviewer, and it is never a reviewer.
6. `ledger.py record --verifier` sets each proposal to `verified` or `disputed`.
7. `ledger.py report` writes the report from the ledger.

## Limits

debloat proposes and does not delete, for these reasons:

- Bloat does not have one pattern. In `px-torre-core`, approximately 10–14% of the tests were low value, and most of these tests match no pattern.
- A finding is only a lead. A person must read the test.
- Infection gives the credit for a kill to the first test that fails. Thus a count of kills for each test does not show redundancy.
- A test with zero kills can guard a database index, a contract or an ownership check that no mutant reaches.
- A reduction metric does not make a deletion safe. Reduction by coverage lost up to 20.5% of killed mutants (Shi et al., FSE 2014), and on real CI failures reduced suites missed up to 52.2% (Shi et al., ISSTA 2018).
- An unchanged mutation score does not prove that a deletion is safe.

The audit also has these limits:

- A leave-out run examines the mutants of one source file only. A test can still be the only guard of a different class.
- The scan gives no hit rate for a detector. Your `accepted` and `rejected` decisions in the ledger are the labels that can measure it.
- In `px-torre-core`, the nightly JUnit report has times only for the Feature and Inertia suites. For other suites, `php-test` runs the scoped files one time to get the times.
- Clone detection finds only bodies with the same structure. It does not find similar bodies with small differences.
- `php-test` does not examine flaky tests. Use `px-torre-core:flaky-test-analysis` for them.
