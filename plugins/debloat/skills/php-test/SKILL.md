---
name: php-test
description: Audit a PHPUnit suite for bloated tests (never run, always skipped, assertion-free, mock-only, status-only, framework structure, templated clones, slow) and back each lead with evidence (JUnit cost, per-test coverage, Infection leave-out) before proposing to delete, replace, merge, move, strengthen, cheapen or keep it. Use when the user says "debloat", "/php-test", or asks to find redundant, useless or bloated PHP tests, to thin or prune a PHP suite, or to check that the tests a branch adds earn their place. Reports only; changes files only when asked. Not for flaky tests (px-torre-core:flaky-test-analysis) and not for writing tests (px-cover).
argument-hint: [branch | repo | <dir> | <file>]
---

# php-test

Scripts find, measure and record. Reviewer agents read every lead. A second agent checks every proposal. The person decides. The audit deletes nothing.

`scripts/ledger.py` is the only writer of the record, `storage/coverage/debloat/ledger.json`. Agents write verdict files, and `ledger.py` refuses a file that does not fit its schema.

What the evidence says, and why the flow is shaped this way (sources in `references/verdicts.md`):

- Bloat is spread thin, and most low-value tests match no pattern. A finding is a lead, not a verdict, so an agent reads every lead.
- Test count is not test time. Every case of a data provider still pays its own `setUp` and fixture, so merging clones saves code, not runtime. A fixture that builds more than the test uses, or model observers that are on, cost every test: that is a `cheapen` verdict, not a `delete`.
- Infection credits only the first failing test, so a per-test kill count cannot show redundancy. Leaving the test out and watching what escapes can.
- Removing tests by coverage lost up to 20.5% of killed mutants (Shi et al., FSE 2014). Reduction by killed mutants is no safe proof either: on real CI failures, reduced suites missed up to 52.2% (Shi et al., ISSTA 2018). An unchanged mutation score alone never proves a deletion is safe. Zero kills is not zero value: a test can guard a database index, a contract or an ownership check that no mutant reaches.

## Scope: `$ARGUMENTS`

Pass the argument to `ledger.py start` as it is. Do not interpret, trim or rewrite it. With no argument, pass `branch`: `start ""` exits 2. `ledger.py` accepts exactly four forms:

- **`branch`**: the test methods this branch adds or changes against `origin/main`. This is the admission check: run it before a PR that adds tests, so new bloat never lands.
- **`repo`**: all of `tests/`. `--limit` bounds the leads a run reviews, so it bounds the leave-out runs too.
- **a directory**: every `.php` file under it.
- **a file**: that file, in depth.

Anything else makes `start` exit 2 and print the four forms. Say what was received, show that message, and stop.

## Setup

1. Work from the repo root (where `phpunit.xml` is). This version is built and calibrated on px-torre-core: Laravel, Sail, PostgreSQL.
2. Build the command once: `LEDGER="python3 <skill-dir>/scripts/ledger.py"`, where `<skill-dir>` is the `Base directory for this skill:` line above. `${CLAUDE_PLUGIN_ROOT}` does not exist in Bash. You run `LEDGER` yourself: every command prints a few lines.
3. PHP runs in the app container (`docker compose exec laravel.test`). If the app runs another way, prefix the commands with `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html <container>'`. `evidence` calls px-cover's `check.py`, which reads `PX_COVER_EXEC`: set both. Do not start or stop containers without asking.
4. Cost needs JUnit times, and the manifest must say where they came from. Pass each report as `--junit-source <file> <CI run id> <conclusion>`:
   - px-torre-core nightly: `gh run download <id> -n junit-report -D storage/coverage/debloat/junit`, with `<id>` from `gh run list --workflow test-performance-report_v2.yml --limit 5`, and the conclusion from the same list. It covers Feature and Inertia only: the other suites' group never completes.
   - For a directory or file scope outside those suites, run the scoped files once: `vendor/bin/sail artisan test --log-junit storage/coverage/debloat/junit/scope.xml <paths>`, and pass it as `--junit-source <file> local local`. Use at most 10 files, with explicit paths.
   - Never run the full suite. Without JUnit, leads rank by the static prior, and the report says how many methods were timed.

## Flow

Each step names what it needs. A refused `record` changes nothing, so you can send the file back and run it again.

1. **Start.** `$LEDGER start <scope> [--junit-source ...]`. It runs the static audit, writes `runs/<id>/` and merges the leads into the ledger. It prints the run id and the paths of `manifest.json`, `summary.json` and the batch files. `--limit` (default 40) is how many open leads it selects, by `priority`, and `--batch` (default 15) is the most leads in one batch. `priority` is the prior low-value rate times seconds, with the suite's median time when a test has none. It orders the review and says nothing about value. Open the audit by stating the scope and the `methods_in_scope` of `manifest.json`. A lead already judged is not selected again unless its method or `setUp` body changed, so running `/php-test` again resumes where the last run stopped.
2. **Review.** One `debloat:reviewer` per batch file, all in one message so they run in parallel. Pass each the run id, its batch file, the verdict path `runs/<id>/verdicts/batch-NN.json`, and the path of `references/verdicts.md`. A reviewer reads each lead with its `setUp` and helpers, judges it by `engineer:test-principles` and `references/verdicts.md`, and writes one verdict per lead. It never writes the ledger.
3. **Record.** `$LEDGER record <id> storage/coverage/debloat/runs/<id>/verdicts`. A batch with a missing lead, an unknown verdict, an obligation with no destination, a `replace` with no registry, property and cluster, or a `fixture` cheapen with no `helper` is refused with the reason. Send the message back to that batch's reviewer (a new `debloat:reviewer` with the message and the file path) and record again. After two refusals, leave that batch unreviewed: the report lists it as not settled.
4. **Evidence.** A duplicate `delete` or a `merge` that drops cases waits in `needs_evidence`. `$LEDGER evidence <id>` runs one `redundancy.py leave-out` per source class over those rows and writes `lost` and the MSI into each row. No agent types evidence. Each leave-out is one Infection run: about a minute for a small class, more with database tests. Before you run it, count the distinct `source` values of the `needs_evidence` rows in `ledger.json`. If the estimate passes 10 minutes, state it and ask. An empty `lost` is evidence for redundancy in that class, not proof. A row with a `lost` mutant or an `inconclusive` result stays in `needs_evidence` and goes to the report as not settled.
5. **Verify.** If `runs/<id>/verifier-input.json` has rows, dispatch one `debloat:verifier` (not a reviewer) with the run id. It reads that file, which leaves out the reviewer's reasoning, re-reads every proposed test and the destinations of its obligations, and writes `runs/<id>/verifier.json`. Then `$LEDGER record --verifier <id>`. A refused file goes back to the verifier the same way as in step 3.
6. **Report.** `$LEDGER report <id>` writes `runs/<id>/report.md`. Read it and give the person its header and its `Proposals`, `Disputed` and `Not settled` sections. Do not reformat it or add figures that it does not hold: the script renders it from the manifest and the ledger.
7. **Decide.** Tell the person that a proposal is theirs to settle: `$LEDGER decide <test id> accept|reject "<note>"` records the decision on a `verified` or `disputed` row. Applying a proposal stays a separate request.

## Verdicts

| Verdict | When | Minimum evidence |
|---|---|---|
| `delete` | Never runs and nobody wants it wired in. Always skips for a removed feature. Asserts nothing, or only `assertTrue(true)`, with no obligation behind it. Tests the framework, a constant list or a getter. A duplicate proven by leave-out. | Static for the first four. Leave-out with empty `lost`, plus the obligation's destination, for a duplicate. |
| `replace` | A cross-file template: the same body across resources. Swap it for one data-driven test over the registry or route table, and test the shared mechanism once. | Review: the identity is visible in the code. The row names the registry, the property and the cluster id. |
| `merge` | Within-file clones that differ only in input and check the same obligation. Move them into a data provider. Say that it saves code, not runtime. | Review. Dropping a case needs leave-out. |
| `move` | A file on the database base class that never uses the database. A browser-level or feature-level test of pure logic. | The lower level still contains the fault. |
| `strengthen` | The obligation is real, but the oracle is weak: status only, mock only, or a weak assertion. Name the missing check. | Review. |
| `cheapen` | The test earns its place but builds a fixture it does not use, or runs with model observers on. It keeps its level and lowers its cost. Lever: `fixture` or `observers`. | Review. The saving is an estimate until the test is rerun. |
| `keep` | Ownership or IDOR checks, money and state transitions, an interaction that is itself the contract, characterization tests, rare costly risks, and anything whose loss you cannot place. | None needed. Keep is the default. |

Every `delete` or `merge` needs a row in the obligation map: where the obligation goes. It can go to an existing test (`path:line`), to "obsolete" (say why), or to "vacuous" (say why). `replace` names the replacing test's registry. No destination means `keep`. The ledger refuses a `delete` or `merge` without one.

## Applying, only on request

- Apply the proposals the person picks, one class at a time. Do not commit.
- When several tests leave the same class, run one leave-out over the whole set first. Two tests can each be redundant alone, yet one of them is still needed once both are gone.
- After editing, run each touched file once with `artisan test <file>`. It must pass and run at least one test: a run that executes nothing proves nothing. A test that was already failing before your edit is not your regression. Report it as found.
- Never weaken an assertion to make a merge pass, and never re-add an assertion that the map marks as vacuous.

## Stopping regrowth

Removing old tests does nothing about next month's new ones. The `branch` scope is the cheap gate: a test the branch adds that lands in a finding needs a reason before the PR. For tests written by an agent, px-cover's rule is the entry bar: a new test must kill a mutant the suite misses. Do not add CI gates or census floors unless asked.
