---
name: php-speed
description: Squeeze a PHPUnit target for time, then for lines, on a local branch. Each change (delete a duplicate, fold, move to a lighter base class, push down, observers off, trim the setUp fixture, remove sleeps, merge near-copies into a provider) is applied, then kept only when the target stays green, loses no mutant kill (Infection on both sides) and runs faster, or with fewer lines for a merge. One local commit per kept change, never pushed. Use when the user says "/php-speed", "squeeze", or asks to make a PHP test file, test, folder or branch faster or smaller. Edits only the target's test files and new test files; never app/, shared test infrastructure, phpunit.xml or CI. Not an audit: php-test reports, php-speed changes.
argument-hint: <file | file::method | dir | branch>
---

# php-speed

Scripts measure and gate. Agents propose and edit. Nothing stays without passing the gate, and nothing leaves the person's machine.

`scripts/speed.py` is the only writer of the run record, `storage/coverage/debloat/speed/<slug>/run.json`, and the only thing that commits. Each kept change becomes one commit on the local branch `debloat/speed-<slug>`. A rejected change is restored, so the branch only ever holds changes that passed.

The levers, what each one changes and the fold exception to `engineer:test-principles` rule 5 are in `references/levers.md`. Read it before you dispatch an agent.

## Scope: `$ARGUMENTS`

Pass the argument to `speed.py start` as it is. It accepts exactly four forms:

- **a file**: that test file.
- **`<file>::<method>`**: only candidates that remove or change that method.
- **a directory**: its `*Test.php` files one at a time, on one branch named after the directory.
- **`branch`**: only the methods that the current branch adds or changes against `origin/main`.

Anything else makes `start` exit 2 and print the four forms. Say what was received, show that message, and stop. `repo` is not a scope: Infection over the whole suite does not fit one run.

## Setup

1. Work from the repo root (where `phpunit.xml` is). This version is built and calibrated on px-torre-core.
2. `SPEED="python3 <skill-dir>/scripts/speed.py"`, where `<skill-dir>` is the `Base directory for this skill:` line above.
3. PHP runs in the app container. If the app does not run as `docker compose exec laravel.test`, prefix the commands with `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html <container>'` and the same value in `PX_COVER_EXEC`. Do not start or stop containers without asking.
4. The working tree must be clean. The container mounts this checkout, so it stays on `debloat/speed-<slug>` until the run ends: tell the person before you start.

## Flow

1. **Start.** `$SPEED start <scope>`. It refuses a dirty tree (exit 3) and a red target (exit 4, naming each failing test: a failing test kills no mutant, so there is nothing to compare). It times the target 3 times, creates or resumes the branch, scans the target and adds the candidates the scan alone can find (`observers`, `fixture`, `move`, `sleep`, and `merge` for near-copies). It prints the slug and the run record. If the branch exists, it resumes: a candidate with an outcome is never tried again.
2. **Propose.** Dispatch one `debloat:squeezer` in `propose` mode with the slug, the run record, `<run>/scan.json` and `references/levers.md`. It reads the target and writes the `delete`, `fold` and `push_down` candidates it can defend to `<run>/proposals.json`. Then `$SPEED propose <slug> <run>/proposals.json`. A refused file names each problem: send it back to the squeezer once.
3. **Loop.** Until `$SPEED next <slug>` prints `none`:
   1. `next` prints one candidate as JSON, in lever order: every speed candidate before any merge.
   2. Dispatch a `debloat:squeezer` in `apply` mode with that JSON. It edits the working tree for that candidate only and commits nothing.
   3. `$SPEED gate <slug> <id>`. It checks the paths, the lever's rules, 3 pairs of fresh HEAD and candidate timed runs (5 when exactly one of the first 3 loses) and the mutation gate, then commits or restores. Each pair alternates which side runs first. It prints one line: the lever, the outcome, the reason and the median seconds before and after. An unchanged tree is `no_change`. A rejection does not end the run: go on with `next`. To drop a candidate that has no outcome, for example one a corrected proposal replaces, run `$SPEED withdraw <slug> <id> --reason "<why>"`: never gate it on a clean tree to get rid of it. `next` itself closes a scan candidate that an accepted change made moot, as `superseded`.

   `$SPEED gate <slug> <id> --threads N` selects Infection's worker count (default 1) on both sides. It prepares one migrated, seeded Laravel test database per worker and stops scoring if preparation fails. Timing pairs stay serial. Do not overlap runs that share ParaTest's worker databases; Laravel isolates only the default connection.

   Infection first runs the old tests. Errors, timeouts, skipped mutants or no kills outside boot lines reject the candidate before the replacements run. Both sides use the same line filter: lines the old tests cover, minus boot lines. Shared lines stay in the filter because coverage alone does not prove the replacements kill the same mutants. Each side collects coverage only for its selected methods. A mutant's timeout comes from the fresh JUnit time; each Infection process also has a fixed 300-second wall-time limit, with at most five seconds to kill remaining processes. Exceeding it rejects the candidate as `mutation_inconclusive`, even with a partial kill log. The run record holds the line filter and limit, and the rejection names the line and file counts. GNU `timeout` must be available in the app container. The gate forwards Infection's progress to stderr and prints an elapsed-time heartbeat every 15 seconds. Run `gate` directly, without `grep` or `cut` pipes that buffer its output.
4. **Verify.** Once every candidate has an outcome, dispatch `debloat:speed-verifier` as a fresh agent, never the `debloat:squeezer` that wrote the changes. Pass the slug and the run record. It re-reads every accepted change and writes `<run>/verifier.json`. Then `$SPEED record-verifier <slug> <run>/verifier.json`. A refused file goes back to the verifier once.
5. **Report.** `$SPEED report <slug>` writes `<run>/report.md`. Give the person its header, its floor line, `Accepted`, `Rejected`, `Withdrawn` and `Disputed`, and the last two lines: the branch and the `git diff` command. Do not add numbers it does not hold, and do not revert a disputed change: that is the person's call.

## Exit codes of speed.py

| Code | Meaning | What to do |
|---|---|---|
| 0 | Done | Go on. |
| 1 | Refused input (a candidate file, a verifier file, an unknown run) | Read the message, fix the file. |
| 2 | Unknown scope | Show the four forms and stop. |
| 3 | Uncommitted changes to tracked files | Ask the person to commit or stash. |
| 4 | Red baseline | Report the failing tests and stop. |
| 5 | App container unreachable | The half-applied change is already restored. Ask the person to start the container, then `start` again: it resumes with the same candidate. |
| 6 | Another `speed.py` command holds the lock | Wait for it. |

## Rules

- Write only to the target's test files and to new `*Test.php` files under `tests/`. The gate rejects any other path with `outside_tests`: `app/`, `tests/TestCase.php`, `tests/Traits/`, helpers, `phpunit.xml`, `composer.json`, `.github/`. Route caches, process counts and the rest of CI are out of scope.
- Never push, open a pull request or commit by hand. `speed.py gate` makes every commit.
- Never weaken an assertion to make a change pass. A red gate is a rejected candidate, not a test to fix.
- Times are local, measured in the app container. Never quote them as CI times.
