# Vendored bats-core test framework

This directory contains a pinned, vendored copy of the
[bats-core](https://github.com/bats-core/bats-core) test framework plus the
two helper libraries it relies on at test time. The framework drives every
`*.bats` test under `plugins/engineering/tests/`.

## Pinned versions

| Component     | Upstream tag / commit                    | Path                |
|---------------|------------------------------------------|---------------------|
| bats-core     | `v1.11.0` (tagged release)               | `bats-core/`        |
| bats-support  | `0954abb` (head as of 2026-05-17)        | `bats-support/`     |
| bats-assert   | `697471b` (head as of 2026-05-17)        | `bats-assert/`      |

The README's tag/commit lines are the single source of truth for the pinned
versions. The vendored trees themselves have had their `.git` directories
stripped — there is no upstream history kept in-tree.

## Provisioning procedure (initial vendor / upgrade)

To re-vendor or bump:

```bash
cd plugins/engineering/tests/.bats

# Remove the prior copies (preserve this README).
rm -rf bats-core bats-support bats-assert

# Clone at the desired refs.
git clone --depth 1 --branch v1.11.0 https://github.com/bats-core/bats-core.git
git clone --depth 1                  https://github.com/bats-core/bats-support.git
git clone --depth 1                  https://github.com/bats-core/bats-assert.git

# Capture the bats-support / bats-assert head commits and update the table
# above. bats-core is always pinned to a tag.
( cd bats-support && git log -1 --format='%h %s' )
( cd bats-assert  && git log -1 --format='%h %s' )

# Strip upstream history.
rm -rf bats-core/.git bats-support/.git bats-assert/.git
```

## Verification

```bash
plugins/engineering/tests/run-bats.sh --version
# expects:  Bats 1.11.0

plugins/engineering/tests/run-bats.sh plugins/engineering/tests/
# expects: exit 0 (empty-suite tolerated by the runner contract)
```

## Why vendor instead of submodule or prerequisite

- **Zero new runtime dependencies.** Contributors do not need to install bats
  globally; CI does not need to fetch it.
- **Deterministic, offline-capable.** No network calls during `run-bats.sh`.
- **Mirrors how this plugin already vendors small Bash helpers.**
- **Submodules would add fragility** for a leaf dependency that ships in its
  entirety as a few shell scripts.

The trade-off is a fatter repo on first checkout (~1 MB across the three
copies). Per the decision in `phase 03 PLAN.md` task T-01, that cost is
acceptable.

## Empty-suite tolerance

`run-bats.sh` exits 0 when invoked against a directory that contains no
`*.bats` files (under any path except the vendored framework's own
`.bats/bats-core/test/` tree, which is excluded). This is part of the runner
contract because Wave-2 namespace tasks start with an empty suite and add
test files incrementally.
