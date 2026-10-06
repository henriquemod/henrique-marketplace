---
name: px-cover
description: Generate PHPUnit tests for one px-torre-core class with five agents (preparer, generator, executor, validator, fixer), modeled on Uber's AutoCover, keeping only tests that kill a mutant the existing suite lets survive. Use when the user says "px-cover", "/px-cover", or asks to generate or raise tests for a px-torre-core class or file. Not for fixing a failing or flaky test (that is torre-php-tests or flaky-test), and not for other repos.
argument-hint: <app/Path/To/Class.php>
---

# px-cover

The agents decide what to test and write the code. `scripts/check.py` decides whether a test stays. Never override its verdict by reasoning.

A test stays only when it **passes and kills at least one mutant that the existing tests let survive**. Infection breaks the code for you, which is the proof obligation of `engineer:test-principles`, automated. Line coverage is reported but never decides. A new scenario that kills no new mutant guards nothing the suite does not already guard, so it goes.

## Setup

1. Work from the px-torre-core root. The target is one file under `app/`. Refuse anything else.
2. `git status --short <target>` must be clean. If it isn't, stop and ask: the run must not mix with uncommitted edits.
3. Build the check command once and pass it verbatim to every agent:
   `CHECK="python3 <skill-dir>/scripts/check.py"` and `LOOP="python3 <skill-dir>/scripts/loop.py"`, where `<skill-dir>` is the `Base directory for this skill:` line injected above. `${CLAUDE_PLUGIN_ROOT}` does not exist in Bash.
   - If the default container (`laravel.test` via `docker compose exec`) is down, the script says so. When the user runs the app another way, prefix the command: `PX_COVER_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -e XDEBUG_MODE=off -w /var/www/html <container>' python3 …`. Do not start or stop containers without asking.
4. Run directory: `RUN=storage/coverage/px-cover/<ClassName>`. The repo already ignores it. Candidate tests live in `tests/PxCover/` and never leave it until integration.

## The loop

Run the agents in the main session: subagents cannot start other subagents. Pass each one the target, `CHECK`, `LOOP`, `RUN`, and the paths it needs. `RUN/ledger.json` is the single record of every candidate method. Only `LOOP` writes it: never edit it by hand.

1. **Preparer** (`px-cover:preparer`, one call). It finds the existing tests, runs the baseline, and writes `RUN/target-map.json`. Then check that `git status --short <destination>` is clean and that `tests/PxCover/` does not exist. If either fails, stop and ask. If the baseline shows nothing to gain (no uncovered lines, no escaped or uncovered mutants), report that and stop. Do not generate tests for a class that is already pinned.
2. **Generator** (`px-cover:generator`, one call per entry in `target-map.json` `methods`, all in one message so they run in parallel). Each writes only its own candidate file, `tests/PxCover/<Class><Method>Test.php`. Pass it its slice of the map and the ledger rows for its method, so it does not retry a test that was already rejected.
3. **Executor** (`px-cover:executor`, one call per round). It runs `LOOP dedup`, then `CHECK` with the baseline, then `LOOP record`, and returns the status of each method. `record` prunes `no_new_kills`, `skipped` and frozen methods. It also keeps a method accepted once it has been accepted: kill credit depends on which test fails first, and that order shifts between rounds.
4. **Validator** (`px-cover:validator`, one call) on the methods with status `accepted`. It returns `keep`, `fix: <finding>` or `drop: <reason>` per method. For each `drop`, run `LOOP mark RUN <Class::method> dropped "<reason>"`.
5. **Fixer** (`px-cover:fixer`, one call per candidate file that has `failing` methods or `fix:` findings, in parallel). Run `LOOP snapshot RUN <files...>` first. If the next round's `record` finds that a fix broke a test that had passed, it restores the snapshot and the file goes back to the Fixer. For each `possible-bug`, run `LOOP mark RUN <Class::method> possible-bug "<requirement / expected / got>"`. That keeps a copy of the test as evidence in `RUN/possible-bugs/` and removes it from the run. Never change its oracle to match the code.

Repeat steps 3–5 at most **3 rounds**. Stop early when nothing is `failing`, no Validator finding is open, and every entry in the round's `open_mutants` is one the Preparer or Validator called equivalent. A new Generator round goes only to open mutants that are not equivalent. `record` freezes a method still failing after two Fixer attempts.

6. **Integrate** (`px-cover:executor`, final call). `LOOP integrate` moves every accepted method into the destination named in `target-map.json` by editing the syntax tree, then deletes `tests/PxCover/`. The executor then runs `CHECK` once on the destination with the baseline. No method may fail, or the moved one that fails is removed. Finally it runs Pint on the file.

## Report

Write the report from `RUN/ledger.json` and the final check result:

- Per method kept: the behavior it pins in one sentence, its new kills, its new lines.
- MSI and uncovered lines, before and after.
- Frozen and dropped methods with the reason. List every `possible-bug` first, with its test from `RUN/possible-bugs/`: it may be a real defect in the code.
- Mutants that still escape, and why none of the tests could pin them, if the agents found out.
- Changed files. Do not commit; the user reviews the diff.
