# Wave-2 Commit Coordination Protocol

This document locks the rules by which the seven Wave-2 subagents (one per
hspec SDK namespace: `commit`, `decision`, `plan`, `research`, `state`,
`tree`, `vault`) coordinate their commits during phase 03 of the hspec
context-engineering refactor.

It is referenced by PLAN.md (T-04) and by the wave-dispatcher orchestrator
that fans out the seven parallel subagents.

## 1. File ownership — strict per-namespace isolation

Each Wave-2 subagent owns exactly two files inside the engineering plugin:

- `plugins/engineering/lib/cmd-<ns>.sh`     — namespace implementation
- `plugins/engineering/tests/cmd-<ns>.bats` — namespace bats suite

No subagent touches another namespace's files. No subagent edits shared
files (`bin/hspec`, `lib/dispatch.sh`, golden
fixtures, etc.). Cross-cutting changes must be hoisted out of Wave-2 into
a separate task.

## 2. Green-bar precondition

A subagent commits **only** when both of the following are true:

1. Its full bats suite for the namespace is green.
2. The repo-level runner exits 0:

   ```
   plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-<ns>.bats
   ```

If either check fails, the subagent iterates locally and does not attempt
the commit step.

## 3. Commit mechanism

Each subagent committed via `commit-task.sh`. (Historical: this was the
phase-03 entry point; the script became a deprecation shim in Wave 3 and
was deleted in phase 06 / T-17. The current SDK invocation is
`hspec commit run`.) The shim conversion happened in Wave 3 (see the
removed `legacy-shim.sh`), so Wave-2 subagents did NOT anticipate that
change.

The conventional commit message prefix is fixed:

```
feat(hspec-sdk): cmd-<ns> …
```

One commit per namespace. Subagents do not squash, amend, or rewrite
history.

## 4. Serialization via flock

The wave-dispatcher serializes the seven commit invocations by holding a
file-level lock so that only one subagent commits at a time. The lock file
is:

```
plugins/engineering/tests/.W2-commit.lock
```

Each subagent wraps its `hspec commit run` invocation in `flock`
(historical Wave-2 form used `commit-task.sh`; preserved for context):

```bash
flock -w 60 plugins/engineering/tests/.W2-commit.lock \
    plugins/engineering/bin/hspec commit run "$@"
```

Subagents that fail to acquire the lock (timeout, EBUSY) retry with
exponential backoff (initial 2 s, doubling, capped at 30 s, max 5
attempts). The lock file itself is created on demand and is not committed
to the repo (it is covered by `.gitignore` via the existing
`*.lock` rule under `tests/`).

## 5. Wave-3 entry gate

Wave 3 cannot start until `git log` on the working branch shows seven
commits whose subject line begins with the conventional prefix
`feat(hspec-sdk): cmd-<ns>` — one per namespace, in any order. The
dispatcher verifies this by:

```bash
git log --format=%s | grep -c '^feat(hspec-sdk): cmd-'
```

The count must equal 7 before Wave-3 dispatch proceeds. If fewer commits
are present, the dispatcher halts and surfaces which namespace(s) are
missing.
