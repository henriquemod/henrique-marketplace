# debloat

debloat finds tests that cost more than they protect. It examines each suspicious test, measures it, and proposes an action. A person decides. debloat does not delete a test during the audit.

The plugin has one skill now: `php-test`, for PHPUnit suites. It is built and calibrated on the `px-torre-core` repo.

## Why an audit and not a prune command

Bloat is spread thin. In `px-torre-core`, approximately 10–14% of the tests were low value, and most of those tests match no pattern. A pattern only finds a lead. Somebody must read the test.

A low score is not proof. Infection gives the credit for a kill to the first test that fails, thus a kill count per test cannot show redundancy. A test with zero kills can also guard a database index, a contract or an ownership check that no mutant reaches. debloat collects the evidence. Then a person decides with that evidence.

## How php-test works

php-test uses three levels of evidence. Each level costs more than the level before it:

| Level | Script | What it shows |
|---|---|---|
| Static | `audit.py` (runs `scan.php`) | The findings for each test method, the clone clusters, and the time of each test from JUnit |
| Coverage | `redundancy.py subsume` | The test cases whose lines another case also covers. This is a shortlist only. |
| Mutation | `redundancy.py leave-out` | The mutants that only the named tests kill. Infection runs with all the tests, then without the named tests. |

The static scan finds these problems:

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

The scan also lists each file that uses the database base class but never uses the database.

## Requirements

- The `engineer` plugin and the `px-cover` plugin. php-test uses `px-cover`'s `check.py` to run Infection.
- A Laravel repo with `nikic/php-parser` in its `vendor` directory.
- Docker, with the app container of the repo.
- Python 3.10 or a later version on the host.
- The `gh` CLI, if you use the nightly JUnit report.

## Install

1. Install the plugin with `hp`:

   ```bash
   hp install debloat
   ```

2. Start a new Claude Code session.

## Audit tests

1. Open Claude Code in the root of the repo.
2. Type the command with a scope:

   ```text
   /php-test tests/PHP8/Feature/Inertia
   ```

3. Read the report. Each proposal has a verdict, the evidence, what it saves, and the new location of its obligation.
4. If you agree with a proposal, tell Claude Code to apply it. Then examine the diff and commit it yourself.

The scope can have these values:

| Scope | What php-test examines |
|---|---|
| `branch` (default) | The test methods that the branch adds or changes. Use it before a PR that adds tests. |
| `repo` | All of `tests/`. Static only. The full repo takes approximately 30 seconds. |
| A directory | All the `.php` files in the directory. |
| A file | One file, in depth. |

NOTE: A mutation run takes approximately 1 minute for a small class, and more for database tests. php-test gives an estimate and asks you before a run of more than 10 minutes. It never runs the full suite, and it never runs mutation on the full repo.

## Use the scripts without the skill

Run these commands from the root of the repo. `SCRIPTS` is the `skills/php-test/scripts/` directory of the installed plugin.

To scan a directory and rank the leads, run:

```bash
python3 $SCRIPTS/audit.py tests/Unit --junit storage/coverage/debloat/junit/report.xml
```

To list the test cases whose lines a different case also covers, run:

```bash
python3 $SCRIPTS/redundancy.py subsume app/PHP8/Helpers/BrazilianPhoneHelper.php tests/Unit/BrazilianPhoneHelperTest.php
```

To find the mutants that only one test kills, run:

```bash
python3 $SCRIPTS/redundancy.py leave-out app/PHP8/Helpers/BrazilianPhoneHelper.php tests/Unit/BrazilianPhoneHelperTest.php \
  --without 'Tests\Unit\BrazilianPhoneHelperTest::test_espaco_antes_do_mais_continua_sendo_internacional'
```

The output field `lost` lists the mutants that escape without the named tests. If `inconclusive` has a value, a test that you left out ran again, and the result is not valid.

These environment variables change how the scripts reach PHP:

| Variable | Used by | Default |
|---|---|---|
| `DEBLOAT_EXEC` | `audit.py` | `docker compose exec -T -u sail -e XDEBUG_MODE=off laravel.test` |
| `PX_COVER_EXEC` | `redundancy.py`, through `check.py` | The same command |

php-test writes all its files to `storage/coverage/debloat/`. The `px-torre-core` repo ignores that directory.

## Limits

- The static findings are leads. In a labelled sample, 45% of the flagged tests were low value, and 10% of the tests without a finding were low value. The sample was selected mostly by pattern, thus these values do not apply to the full suite.
- A leave-out run examines the mutants of one source file only. A test can still be the only guard of a different class.
- In `px-torre-core`, the nightly JUnit report has times only for the Feature and Inertia suites. For other suites, php-test runs the scoped files one time to get the times.
- Clone detection finds only bodies with the same structure. Similar bodies with small differences are not found.
- php-test does not examine flaky tests. Use `px-torre-core:flaky-test-analysis` for those.
