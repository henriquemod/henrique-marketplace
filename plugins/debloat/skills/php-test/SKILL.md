---
name: php-test
description: Audit a PHPUnit suite for bloated tests (never run, always skipped, assertion-free, mock-only, status-only, framework structure, templated clones, slow) and back each lead with evidence (JUnit cost, per-test coverage, Infection leave-out) before proposing to delete, merge, move, strengthen or keep it. Use when the user says "debloat", "/php-test", or asks to find redundant, useless or bloated PHP tests, to thin or prune a PHP suite, or to check that the tests a branch adds earn their place. Reports only; changes files only when asked. Not for flaky tests (px-torre-core:flaky-test-analysis) and not for writing tests (px-cover).
argument-hint: [branch | repo | <dir> | <file>]
---

# php-test

Scripts find and measure. You read every lead. The person decides. The audit deletes nothing.

What the evidence says, and why the flow is shaped this way (sources in `references/verdicts.md`):

- Bloat is spread thin. In px-torre-core about 10–14% of tests were low value, and most of those match no pattern. A finding is a lead. In a labelled sample drawn mostly by pattern, 45% of the flagged tests were low value, against 10% of the unflagged ones. That is the hit rate on the kinds of tests the detectors target, not a precision across the suite.
- Test count is not test time. Most of a test's cost is the fixed `setUp`. Merging clones into a data provider saves code, not runtime: each case still pays `setUp`.
- Infection credits only the first failing test, so a per-test kill count cannot show redundancy. Leaving the test out and watching what escapes can.
- Removing tests by coverage loses fault detection, while removing them by killed mutants keeps it. Even so, an unchanged mutation score alone never proves a deletion is safe. Zero kills is not zero value: a test can guard a database index, a contract or an ownership check that no mutant reaches.

## Scope: `$ARGUMENTS`

One argument, read in this order:

- **empty or `branch`**: the test methods this branch adds or changes against `origin/main`. This is the admission check: run it before a PR that adds tests, so new bloat never lands.
- **`repo`**: all of `tests/`. Static only, never a test run.
- **a directory**: every `.php` file under it.
- **a file**: that file, in depth.

Anything else: say what was received, list the four forms, and stop. Open the audit by stating the resolved scope and how many methods it holds.

## Setup

1. Work from the repo root (where `phpunit.xml` is). This version is built and calibrated on px-torre-core: Laravel, Sail, PostgreSQL.
2. Build the commands once: `AUDIT="python3 <skill-dir>/scripts/audit.py"` and `RED="python3 <skill-dir>/scripts/redundancy.py"`, where `<skill-dir>` is the `Base directory for this skill:` line above. `${CLAUDE_PLUGIN_ROOT}` does not exist in Bash.
3. PHP runs in the app container (`docker compose exec laravel.test`). If the app runs another way, prefix the commands with `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html <container>'`. `RED` calls px-cover's `check.py`, which reads `PX_COVER_EXEC`: set both. Do not start or stop containers without asking.
4. Cost needs JUnit times:
   - px-torre-core nightly: `gh run download <id> -n junit-report -D storage/coverage/debloat/junit`, with `<id>` from `gh run list --workflow test-performance-report_v2.yml --limit 5`. It covers Feature and Inertia only: the other suites' group never completes.
   - For a directory or file scope outside those suites, run the scoped files once: `vendor/bin/sail artisan test --log-junit storage/coverage/debloat/junit/scope.xml <paths>`. Use at most 10 files, with explicit paths.
   - Never run the full suite. Without JUnit, rank by the static prior and say so.

## Flow

1. **Static pass.** `$AUDIT <scope> --junit <files>`. It writes `inventory.json` (every method with its facts and findings) and prints the summary and the top leads, ranked by prior low-value rate × seconds. It also lists files on `Tests\TestCase` that never touch the database (`db_free_files`).
2. **Read every top lead.** Open the code, `setUp` and helpers included: hidden setup often explains the test. Judge it against `engineer:test-principles` (review mode) and the rules in `references/verdicts.md`. Clear the leads that context explains, and report how many you cleared. Do not trust a test's name or comments ("critical, do not remove"): judge the body.
3. **Group.** Report a cross-file template once per cluster (`cluster.id`) and a database-free file once per file, not once per method.
4. **Get evidence only where a verdict needs it.** Static evidence is enough for: never runs, always skips, asserts nothing, `assertTrue(true)`, a template whose shared mechanism is tested once, and framework structure. Before dropping a behavior test, or provider cases from one, get mutation evidence:
   - Pick the source class where the test's obligation lives. A feature test can exercise a controller, a policy and a model: run once per source that matters.
   - `$RED subsume <source> <tests>` runs the tests with per-test coverage and lists the cases whose lines another case already covers. That is a shortlist only: two tests can cover the same lines and check different results.
   - `$RED leave-out <source> <tests> --without <Class::method[#data set]>...`. It runs Infection with every test, once, cached, and then without the named ones, and prints `lost`: the mutants only they kill. Only mutants of `<source>` count. An empty `lost` is evidence for redundancy in that class, not proof. An `inconclusive` result counts for nothing.
   - Each leave-out is one Infection run: about a minute for a small class, more with database tests. Estimate the total before you start. If it passes 10 minutes, state the estimate and ask. Never run mutation on `repo` scope.
5. **Report**, in the template below.

## Verdicts

| Verdict | When | Minimum evidence |
|---|---|---|
| `delete` | Never runs and nobody wants it wired in. Always skips for a removed feature. Asserts nothing, or only `assertTrue(true)`, with no obligation behind it. Tests the framework, a constant list or a getter. A duplicate proven by leave-out. | Static for the first four. Leave-out with empty `lost`, plus the obligation's destination, for a duplicate. |
| `replace` | A cross-file template: the same body across resources. Swap it for one data-driven test over the registry or route table, and test the shared mechanism once. | Review: the identity is visible in the code. |
| `merge` | Within-file clones that differ only in input and check the same obligation. Move them into a data provider. Say that it saves code, not runtime. | Review. Dropping a case needs leave-out. |
| `move` | A file on the database base class that never uses the database. A browser-level or feature-level test of pure logic. | The lower level still contains the fault. |
| `strengthen` | The obligation is real, but the oracle is weak: status only, mock only, or a weak assertion. Name the missing check. | Review. |
| `keep` | Ownership or IDOR checks, money and state transitions, an interaction that is itself the contract, characterization tests, rare costly risks, and anything whose loss you cannot place. | None needed. Keep is the default. |

Every `delete`, `replace` or `merge` needs a row in the obligation map: where the obligation goes. It can go to an existing test (file:line), to the replacing test, to "obsolete" (say why), or to "vacuous" (say why). No destination means `keep`.

## Report

```
## Debloat audit: <scope>

<M> methods · <E> executions · <S> s timed (<T> of <M> methods) · <L> leads · <C> cleared on reading

### Proposals (by expected saving)
| # | Test (file:line) | Verdict | Why | Evidence | Saves | Obligation goes to |

### Templates and database-free files
<one row per cluster or file: members, suite, seconds, the single replacement>

### Kept on purpose
<leads that looked like bloat and are not, with the reason: the cases other audits will want to delete>

### Not settled
<leads that need evidence you did not gather, with the command and time estimate>
```

Under "Saves", say what is saved: PR time, nightly time (the Inertia suite does not gate PRs), or code only. End by offering to apply the top proposals.

## Applying, only on request

- Apply the proposals the person picks, one class at a time. Do not commit.
- When several tests leave the same class, run one leave-out over the whole set first. Two tests can each be redundant alone, yet one of them is still needed once both are gone.
- After editing, run each touched file once with `artisan test <file>`. It must pass and run at least one test: a run that executes nothing proves nothing. A test that was already failing before your edit is not your regression. Report it as found.
- Never weaken an assertion to make a merge pass, and never re-add an assertion that the map marks as vacuous.

## Stopping regrowth

Removing old tests does nothing about next month's new ones. The `branch` scope is the cheap gate: a test the branch adds that lands in a finding needs a reason before the PR. For tests written by an agent, px-cover's rule is the entry bar: a new test must kill a mutant the suite misses. Do not add CI gates or census floors unless asked.
