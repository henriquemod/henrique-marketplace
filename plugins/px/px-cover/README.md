# px-cover

px-cover makes PHPUnit tests for one class in the `px-torre-core` repo. Five agents do the work, and scripts decide which tests stay.

The design comes from AutoCover, a system that Uber uses to make tests. The paper is "Automated Software Test Generation at Industry Scale Using a Multi-Agent Architecture and Workflow Integration" (ICSE-SEIP 2026, [doi:10.1145/3786583.3786918](https://doi.org/10.1145/3786583.3786918)).

## How px-cover works

px-cover keeps a test only when the test passes and kills a mutant that the current tests do not kill. A mutant is a copy of the code with one small error in it. Infection makes the mutants. If a test fails on a mutant, the test kills that mutant. Thus each test that stays can find a real error that the current suite cannot find.

Line coverage does not decide which tests stay. A test can touch a line and examine nothing. px-cover shows coverage in the report, but only the mutants decide.

The five agents have these jobs:

| Agent | Model | Job |
|---|---|---|
| `preparer` | Opus | Finds the current tests and runs the baseline. Writes the target map: the requirements, the scenarios, and the mutants that stay alive. |
| `generator` | Sonnet | Writes candidate tests for one method. One generator operates for each method, and the generators operate at the same time. |
| `executor` | Sonnet | Runs the scripts. Removes the tests that the scripts reject. At the end, moves the accepted tests into the real test file. |
| `validator` | Opus | Examines the accepted tests for the problems that a mutant cannot show: a copied oracle, a fragile assertion, a test that is not deterministic. |
| `fixer` | Sonnet | Repairs a failed test with the smallest edit. It does not make an assertion weaker. If the code is wrong, it reports a possible bug. |

The agents decide what to test and write the code. The scripts in `skills/px-cover/scripts/` make all the decisions:

| Script | Job |
|---|---|
| `check.py` | Runs PHPUnit with pcov, then Infection, then Pint. Gives one status for each test method. |
| `loop.py` | Keeps the ledger. Removes duplicate tests, keeps snapshots, and restores a file if a fix breaks a test that passed. Moves accepted tests into the real file. |
| `tests.php` | Edits PHP test files through the syntax tree (nikic/php-parser). Also lists the dependencies of a class: models, factories, helpers, and facades. |

## Requirements

- The `px-torre-core` repo, with its `vendor` directory installed.
- Docker, with the Sail stack of the repo.
- Python 3.10 or a later version on the host.
- The `engineer` plugin. px-cover uses its `test-principles` skill.

px-cover gets Infection 0.35.6 the first time it runs. It keeps the file in `storage/coverage/px-cover/`. The repo ignores that directory, so Git does not show it.

`check.py` sets Infection's timeout to twice the fresh JUnit time plus five seconds, with a ten-second minimum. Infection uses class-level JUnit times even when running only covering methods. Callers can select methods before coverage with `--only CLASS::METHOD ...`, omit uncovered mutants with `--covered-only`, and stream progress plus a 15-second heartbeat to stderr with `--progress`. Stdout remains the JSON verdict. Covered-only runs stop on the first mutant timeout.

`--mutation-lines FILE` accepts a JSON map of host-relative source paths to line numbers, for example `{"app/Phone.php": [11, 14]}`. It prunes the XML coverage handed to Infection and implies covered-only mutation. Files omitted from the map have no retained coverage. `--mutation-timeout SECONDS` uses GNU `timeout` inside the app container to cap Infection's wall time, with at most five seconds for forced cleanup. A timeout returns mutation error evidence even if Infection wrote a partial log. Both options are opt-in; php-speed supplies them for each side of its gate.

`--threads N` defaults to 1. With more workers, `check.py` prepares and verifies one Laravel database per Infection token (`px_tests_test_1` through `px_tests_test_N`) by running `Tests\TestCase` serially. The mutant bootstrap reuses the migrated, seeded databases, and `LARAVEL_PARALLEL_TESTING=1` lets Laravel switch each worker's default connection. Preparation failure leaves mutation scoring unscored. Coverage collection stays serial.

The app database user needs permission to create test databases. Laravel isolates the default connection; separately configured replica connections still need the repo's test routing settings. The databases persist, as with ParaTest. Do not overlap this run with another Infection or ParaTest run using the same worker databases.

## Install px-cover

1. Install the plugin with `hp`:

   ```bash
   hp install px-cover
   ```

2. Start a new Claude Code session, so that Claude Code loads the plugin.

## Prepare px-torre-core

1. Go to the root of `px-torre-core`.
2. Start the Sail stack:

   ```bash
   vendor/bin/sail up -d
   ```

3. Make sure that the test database exists. If it does not exist, run `vendor/bin/sail artisan test:prepare-database`.
4. Make sure that the class file and its test file have no changes that are not committed.

NOTE: px-cover sends each PHP command to the `laravel.test` container through `docker compose exec`.

## Make tests for a class

1. Open Claude Code in the root of `px-torre-core`.
2. Type the command with the path of one class file under `app/`:

   ```text
   /px-cover app/PHP8/Helpers/BrazilianPhoneHelper.php
   ```

3. Wait for the run to complete. A small class takes approximately 10 minutes. Each check takes approximately 1 minute.
4. Read the report. The section "Read the report" tells you what each part shows.
5. Examine the diff of the test file:

   ```bash
   git diff tests/
   ```

6. Run the test file one more time before you commit it:

   ```bash
   vendor/bin/sail artisan test --compact tests/Unit/BrazilianPhoneHelperTest.php
   ```

7. Commit the test file yourself. px-cover does not commit.

NOTE: px-cover stops and asks you what to do if one of these conditions is true:

- The class is not under `app/`.
- The class file or the test file has changes that are not committed.
- The directory `tests/PxCover/` exists.

### What occurs during a run

px-cover does these steps in sequence:

1. The preparer finds the current tests and runs the baseline. It writes `target-map.json`.
2. If the baseline has no mutant that stays alive and no line that tests do not touch, px-cover stops. The class does not need more tests.
3. The generators write candidate tests in `tests/PxCover/`.
4. The executor removes duplicate tests, runs the check, and updates the ledger.
5. The validator examines the accepted tests.
6. The fixer repairs the failed tests and the tests that the validator flagged.
7. Steps 4 to 6 repeat. The maximum is three rounds.
8. The executor moves the accepted tests into the real test file and deletes `tests/PxCover/`.
9. The executor runs the check one last time on the real test file. Then it runs Pint.

The loop stops before the third round when all of these conditions are true:

- No test fails.
- The validator reports no problem that stays open.
- Each mutant that stays alive is equivalent. An equivalent mutant gives the same result as the original code, thus no test can kill it.

## Read the report

The report has these parts:

- **Tests that stay.** Each test has one sentence about the rule that it keeps safe, its new kills, and its new lines.
- **Mutation score (MSI) and lines that tests do not touch.** The report shows the values before and after the run.
- **Possible bugs.** Each one shows a test that obeys a requirement, but the code does not obey it. These tests are in `possible-bugs/` in the run directory.
- **Removed tests.** The report gives the reason for each test that px-cover removed.
- **Mutants that stay alive.** The report tells you if a mutant is equivalent.

### Characterization tests

A characterization test keeps the current behavior of the code. It does not come from a written requirement. The report labels these tests. Before you commit a characterization test, make sure that the current behavior is correct.

### Merged cases

Sometimes a new test has the same body as a test in the real file, and that test has a data provider. px-cover does not copy the new test. It adds the new cases to the data provider. All the tests that use that provider then run the new cases.

## Files of a run

px-cover keeps all the files of a run in `storage/coverage/px-cover/<ClassName>/`:

| File | Contents |
|---|---|
| `target-map.json` | The requirements, the scenarios, the dependencies, and the test file that gets the new tests |
| `deps.json` | The collaborators, models, factories, helpers, and facades of the class |
| `baseline/result.json` | The check result for the current tests |
| `round-<n>/result.json` | The check result for each round |
| `final/result.json` | The check result for the real test file after the run |
| `ledger.json` | The status of each candidate test and the reason for each removal |
| `snapshots/` | The copies of candidate files before the fixer changes them |
| `possible-bugs/` | The tests that show a possible bug in the code |

The ledger uses these statuses:

| Status | Description |
|---|---|
| `accepted` | The test passes and kills a new mutant. It stays, also if a later round gives the kill to a different test. |
| `failing` | The test fails. The fixer gets it. |
| `no_new_kills` | The test kills no mutant that the current tests do not kill. px-cover removes it. |
| `skipped` | PHPUnit skipped the test. px-cover removes it. |
| `frozen` | The test failed three times. px-cover removes it. |
| `duplicate` | The test is the same as a test that px-cover rejected before, a test in the real file, or a different candidate. |
| `dropped` | The validator rejected the test. |
| `possible-bug` | The test shows that the code does not obey a requirement. |

## Use the scripts without the agents

You can run the scripts yourself from the root of `px-torre-core`. In these commands, `SCRIPTS` is the `skills/px-cover/scripts/` directory of the installed plugin.

To get the mutation score of a class and its tests, run `check.py`:

```bash
python3 $SCRIPTS/check.py app/PHP8/Helpers/BrazilianPhoneHelper.php tests/Unit/BrazilianPhoneHelperTest.php
```

The output is one JSON object. These fields are the most important:

- `methods`: the status, new kills, and new lines of each test method.
- `open_mutants`: the mutants that no test kills.
- `lines.uncovered`: the lines that no test touches.

To show the dependencies of a class, run `loop.py deps`:

```bash
python3 $SCRIPTS/loop.py deps storage/coverage/px-cover/MyClass app/Services/MyService.php
```

`check.py` has these options:

| Option | Effect |
|---|---|
| `--baseline FILE` | Counts only the lines and kills that are not in this earlier result |
| `--out DIR` | Writes the result to this directory |
| `--threads N` | Sets the number of Infection threads. The default is 1. |
| `--no-mutation` | Runs PHPUnit and coverage only |
| `--without ID...` | Keeps these tests away from all mutants. An ID is `Class::method` or `Class::method#data set`. The `debloat` plugin uses this option to find the mutants that only these tests kill. |

CAUTION: Do not set `--threads` to more than 1 for tests that use the database. Each Infection process writes the seed data. Two processes cause a collision, and the collision shows as a false kill.

## Troubleshooting

| Problem | Cause | Action |
|---|---|---|
| "app container not reachable" | The container is stopped, or `PX_COVER_EXEC` is incorrect. | Start Sail, or set `PX_COVER_EXEC`. See "If the app container cannot start". |
| "phpunit did not run" | A test file has a syntax error or an autoload error. | Run the check on each file to find the incorrect file. |
| A test is `unscored` | Infection did not run. | Read `mutants.error` in the result. |
| "Test database does not exist" | The test database is not prepared. | Run `vendor/bin/sail artisan test:prepare-database`. |
| The run stops at the start | `tests/PxCover/` exists from an earlier run. | Examine the files in it, then delete the directory. |
| A test that has passed now fails | A fix broke it. | `loop.py record` restores the snapshot. The fixer gets the file again. |

## Limits

- px-cover operates only on `px-torre-core`. It supports PHPUnit and Infection only.
- px-cover makes tests for one class in each run.
- Infection uses one thread. A large class with database tests can take more than 10 minutes for each check.
- Each check also shows the convention problems of the current test file. px-cover does not repair the tests that were in the file before the run.
