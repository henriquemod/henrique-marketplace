# Vendored bats test runtime

This directory contains a pinned, vendored copy of the
[bats-core](https://github.com/bats-core/bats-core) test framework plus the
two helper libraries it relies on at test time. The framework drives every
`*.bats` test under `plugins/engineering/tests/`.

Only the runtime files required by this plugin are kept in-tree:

- `bats-core/`: `bin/`, `lib/`, `libexec/`, license, README
- `bats-support/`: `load.bash`, `src/`, license, README
- `bats-assert/`: `load.bash`, `src/`, license, README

## Pinned versions

| Component     | Upstream tag / commit                      | Path              |
|---------------|--------------------------------------------|-------------------|
| bats-core     | `v1.11.0` (tagged release)                 | `bats-core/`      |
| bats-support  | `0954abb9925cad550424cebca2b99255d4eabe96` | `bats-support/`   |
| bats-assert   | `697471b7a89d3ab38571f38c6c7c4b460d1f5e35` | `bats-assert/`    |

`plugins/engineering/tests/vendor-bats.sh` is the single source of truth for
the pinned refs and the vendoring layout.

## Provisioning procedure (initial vendor / upgrade)

To re-vendor or bump:

```bash
plugins/engineering/tests/vendor-bats.sh
```

The script downloads GitHub source archives for the pinned refs and prunes
them to the runtime files this plugin actually loads. No `git clone`, no
submodules, and no `.git` directories are kept in-tree.

## Verification

```bash
plugins/engineering/tests/run-bats.sh --version
# expects: Bats 1.11.0

plugins/engineering/tests/run-bats.sh plugins/engineering/tests/
# expects: exit 0 for the current suite
```

## Why vendor instead of submodule or prerequisite

- **Zero new runtime dependencies.** Contributors do not need to install bats
  globally; CI does not need to fetch it.
- **Deterministic, offline-capable.** No network calls during `run-bats.sh`.
- **Archive-based vendoring is simpler than clone-based vendoring.** Upgrades
  are a single script run, and the repo does not carry upstream git metadata.
- **Trimmed runtime only.** We do not keep upstream docs, tests, CI files, or
  packaging metadata that our test runner never uses.
- **Submodules would add fragility** for a leaf dependency whose runtime is a
  small set of shell scripts.

The trade-off is that upgrades are no longer a plain `git pull` in three
directories; they should go through `vendor-bats.sh` so the pinned refs and
pruning rules stay consistent. The current trimmed footprint is about `336K`
across the three vendored runtimes.

## Empty-suite tolerance

`run-bats.sh` exits 0 when invoked against a directory that contains no
`*.bats` files (under any path except the vendored framework's own
`.bats/` tree, which is excluded). This is part of the runner contract because
Wave-2 namespace tasks start with an empty suite and add test files
incrementally.
