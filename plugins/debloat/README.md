# debloat

debloat finds tests that cost more than they protect. It examines each suspicious test, measures it, and proposes an action. A reviewer agent reads every test it selects. A second agent checks every proposal. A person decides. debloat does not delete a test during the audit.

The plugin has one skill now: `php-test`, for PHPUnit suites. It is built and calibrated on the `px-torre-core` repo.

## Why an audit and not a prune command

Bloat is spread thin. In `px-torre-core`, approximately 10–14% of the tests were low value, and most of those tests match no pattern. A pattern only finds a lead. Somebody must read the test.

A finding is not proof, and `priority` is not value: `priority` only sets the order of review (the prior rate of low value times the seconds a test takes). Infection gives the credit for a kill to the first test that fails, thus a kill count per test cannot show redundancy. A test with zero kills can also guard a database index, a contract or an ownership check that no mutant reaches. debloat collects the evidence. Then a person decides with that evidence.

## How php-test works

php-test keeps a ledger: `storage/coverage/debloat/ledger.json` holds one row for each lead, with its status, the verdicts, the evidence and your decision. Only `scripts/ledger.py` writes it. A row is `open`, `kept`, `proposed`, `needs_evidence`, `verified`, `disputed`, `accepted` or `rejected`. A row is judged once: a new run selects it again only if the body of the test or of its `setUp` changed. So you can run `/php-test` many times on the same suite and each run goes on where the last one stopped.

One run goes in these steps:

1. `ledger.py start` runs the static scan, writes `runs/<id>/` (manifest, summary, batch files) and selects the open leads with the highest `priority`. `--limit` (default 40) bounds how many leads a run selects, and `--batch` (default 15) bounds a batch.
2. One `debloat:reviewer` agent for each batch reads its tests with their `setUp` and helpers, and writes one verdict for each lead: `delete`, `replace`, `merge`, `move`, `strengthen`, `cheapen` or `keep`. `cheapen` keeps the test and lowers its cost: a fixture it does not use, or model observers that are on.
3. `ledger.py record` refuses a verdict file that does not fit the schema (a lead with no verdict, a `delete` with no destination for its obligation, and so on). It changes nothing when it refuses.
4. `ledger.py evidence` runs a leave-out for each duplicate `delete` and each `merge` that drops cases, and writes the result into the row. No agent writes evidence.
5. One `debloat:verifier` agent, which is never a reviewer, re-reads every proposal without the reviewer's reasoning, and agrees or disagrees. The row becomes `verified` or `disputed`.
6. `ledger.py report` renders `runs/<id>/report.md` from the ledger.
7. You decide with `ledger.py decide <test id> accept|reject "<note>"`. A decision lands in the ledger. Applying a proposal is a separate request.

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

3. Read the report. Each proposal has a verdict, the evidence, what it saves, and the new location of its obligation. A `cheapen` saving is an estimate from the 2026-09-29 suite time anatomy, not a measurement of that test.
4. Record your decision on each proposal: `ledger.py decide <test id> accept "<note>"` or `reject`.
5. If you accept a proposal, tell Claude Code to apply it. Then examine the diff and commit it yourself.

The scope can have these values:

| Scope | What php-test examines |
|---|---|
| `branch` (default) | The test methods that the branch adds or changes. Use it before a PR that adds tests. |
| `repo` | All of `tests/`. The static scan of the full repo takes approximately 30 seconds. `--limit` bounds how many leads one run reviews. |
| A directory | All the `.php` files in the directory. |
| A file | One file, in depth. |

NOTE: A mutation run takes approximately 1 minute for a small class, and more for database tests. php-test gives an estimate and asks you before leave-out runs of more than 10 minutes in total. It never runs the full test suite.

## Use the scripts without the skill

Run these commands from the root of the repo. `SCRIPTS` is the `skills/php-test/scripts/` directory of the installed plugin.

To run the ledger flow by hand, run `python3 $SCRIPTS/ledger.py start <scope>`, then `record`, `evidence`, `report` and `decide` (see the docstring of `ledger.py`). To scan a directory and rank the leads without the ledger, run:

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

php-test writes all its files to `storage/coverage/debloat/`: the ledger, and one `runs/<id>/` directory for each run. The `px-torre-core` repo ignores that directory.

## Limits

- The static findings are leads. This README gives no hit rate for a detector: the rates that the first calibration reported do not reproduce from the labels. Your `accepted` and `rejected` decisions in the ledger are the labels that can give one.
- A reduction metric does not make a deletion safe. Reduction by coverage lost up to 20.5% of killed mutants (Shi et al., FSE 2014), and on real CI failures reduced suites missed up to 52.2% (Shi et al., ISSTA 2018). An unchanged mutation score does not prove a deletion is safe.
- A leave-out run examines the mutants of one source file only. A test can still be the only guard of a different class.
- In `px-torre-core`, the nightly JUnit report has times only for the Feature and Inertia suites. For other suites, php-test runs the scoped files one time to get the times.
- Clone detection finds only bodies with the same structure. Similar bodies with small differences are not found.
- php-test does not examine flaky tests. Use `px-torre-core:flaky-test-analysis` for those.
