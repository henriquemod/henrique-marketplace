# FINDINGS: 2026-05-18-move-obsidian-archive-to-sdk

**Generated:** 2026-05-18 | **Grilled decisions:** 15

## 1. Narrative thread

Today the only path that copies an archived hspec task into the Obsidian vault is a `PreToolUse` hook (`archive_transpile.py`) that regex-matches `Bash` commands looking for a single `mv`/`git mv` whose destination contains `.hspec/tasks/archived/`. The heuristic is fragile (any pipeline, chained command or slightly different invocation slips through silently) and the failure mode is implicit: with `SPEC_OBSIDIAN_VAULT` unset the hook is a no-op and the local archive proceeds, so users discover days later that nothing landed in the vault. This refactor replaces that indirection with an explicit, vault-first SDK command and deletes every legacy moving part in the same task.

The new authority is a fresh `hspec archive` SDK namespace, `hspec archive task [--local] [<slug>]` (see decision #3), encoded in Python so it can cannibalise the existing logic in `archive_transpile.py` plus the helpers in `_vault_paths.py` (decision #13 promotes those helpers to `scripts/` with a stable name). The default behaviour is vault-first with a hard error when the env is missing or the vault is unreachable: no fallback, no interactive prompt, no archive happens, `active_task` stays as is (decision #1). The opt-out is `--local`, which fully disables the vault leg — even if the env is set — and degenerates `--force`/`--suffix=ts` to act only on the local side (decision #7).

The pipeline itself is symmetric on both destinations (decision #9): filtered `copytree` (deny-list) of `SRC` into the vault, filtered `copytree` of `SRC` into `.hspec/tasks/archived/<slug>/`, `rm -rf SRC`, then update `active_task` in `.hspec/state.json`. The deny-list (`.commit-bodies/`, `.judge-cache/`, `PLAN-REVIEW-iter-*.md`, `feasibility-verdict-*.json`, `alignment-verdict-*.json`, `*.tmp`, `*.bak`, `*~`) applies to both sides (decision #8) — this is a deliberate reversal of the current hook, which keeps the local archive raw. Rollback while `SRC` still exists is trivial: `rm -rf` whichever destinations were already populated; the source is intact (decision #4). Collisions on either destination raise an explicit error by default; `--force` overwrites wherever it collides, `--suffix=ts` appends a UTC timestamp wherever it collides — flags are unified across both legs (decision #5).

The command closes by chaining `hspec commit run --stage archive` to land `archived/<slug>/` and the mutated `state.json` in a single thematic commit (decision #10) — paying down the "no terminal commit on the standalone path" debt explicitly documented in `hspec-archive.md`. The integrated path (`hspec-audit`) keeps its existing commit pipeline by invoking the SDK with `--no-commit` (decision #12), which leaves all four side effects on disk for the audit's own terminal commit to absorb. This task carries every necessary update across the boundary: the skill `hspec-archive` is rewritten to call `hspec archive task` (including replacing the "no terminal commit" paragraph), the skill `hspec-audit` swaps its raw `git mv` for the SDK call, and `archive-task.sh` is deleted outright (decisions #11, #14). No call-site of the old hook remains; the hook (`archive_transpile.py`), its hook registration in `hooks.json`, and the `hooks/README.md` coverage section all die together (decision #2). The three existing hook tests are converted by reusing their fixtures and rewriting the assertions against the SDK contract (decision #6). All script-side messages are en-US per the language policy, with translation deferred to the calling skill (decision #15).

## 2. Scope (resolved)

**In:**

- New SDK namespace `hspec archive` and subcommand `hspec archive task [--local] [--force | --suffix=ts] [--no-commit] [<slug>]`, implemented in Python and routed through the existing `bin/hspec` dispatch (mirrors `state`/`commit`/`decision`/`vault`/`tree` pattern).
- Vault-first default pipeline with hard error when `SPEC_OBSIDIAN_VAULT` is unset or unreachable (no fallback, `active_task` preserved on error).
- Symmetric filtered `copytree` into vault and `.hspec/tasks/archived/<slug>/`, followed by `rm -rf SRC` and `active_task` clearing; deny-list applied to both destinations.
- Rollback-on-mid-failure: while `SRC` exists, abort cleans whichever destinations were already populated.
- Unified collision flags `--force` (overwrite where colliding) and `--suffix=ts` (UTC timestamp where colliding), with a canonical en-US error message that names which side(s) collided.
- `--local` flag that fully disables the vault leg, ignoring the env even if set; compatible with `--force`/`--suffix=ts`.
- `--no-commit` flag that skips the terminal `hspec commit run --stage archive`; without the flag, the standalone path commits.
- Deletion of `hooks/archive_transpile.py`, its registration in `hooks/hooks.json`, and the hook-coverage prose in `hooks/README.md`.
- Promotion of `hooks/_vault_paths.py` into `scripts/` (or `scripts/lib/`) under a stable name (`vault_paths.py`), with imports updated.
- Deletion of `scripts/archive-task.sh`.
- Rewrite of the skill `engineering:hspec-archive` (`commands/hspec-archive.md`) to invoke `hspec archive task` directly and to reflect the new terminal-commit contract (the "Sem commit terminal no caminho standalone" paragraph is removed/replaced).
- Update of the skill `engineering:hspec-audit` to invoke `hspec archive task --no-commit` instead of `git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}`.
- Conversion of the three existing shell tests (`test_archive_transpile_hook.sh`, `test_archive_transpile_hook_negative.sh`, `test_archive_transpile_hook_local_fallback.sh`) by reusing their fixtures and rewriting assertions against the SDK contract — covering: happy path (env set), hard error on missing env, `--local`, collision with default error, `--force`, `--suffix=ts`, rollback on mid-failure, deny-list applied on both sides.
- All script-side messages emitted in en-US; skill `hspec-archive` translates to pt-BR when surfacing to the user.

**Out:**

- Any restructuring of the `hspec-audit` commit pipeline beyond swapping its archive call (decision #12 keeps the current audit/debrief/archive stage chain intact via `--no-commit`).
- New SDK subcommands beyond `hspec archive task` (no `hspec archive list`, no `hspec archive restore`, no `hspec archive show` — namespace is reserved but only `task` ships).
- Interactive prompts inside the SDK script (the skill keeps owning `AskUserQuestion`; SDK is non-interactive).
- Changes to `grill_vault.py` / `hspec vault` namespace (orthogonal — vault namespace stays focused on grill-time mutations).
- Garbage collection of old archived tasks in either destination.
- Backwards-compatibility shims for `archive-task.sh` or for the hook.

## 3. Out of scope (for this task)

- Keeping the hook alive as a regression marker (rejected in decision #2: single authority is the point).
- Best-effort vault attempt under `--local` with stderr warning (rejected in decision #7: re-introduces the implicit anti-pattern).
- Sobrescrever vault silently on collision like the current hook does (rejected in decision #5: violates explicit-over-implicit).
- Local-first ordering, or vault-first without rollback (rejected in decision #4: reproduces the "phantom archive" failure mode).
- Splitting the vault-copy logic into the `hspec vault` namespace (rejected in decision #3: archiving a full task is conceptually distinct from grill-time vault mutations).

## 4. Open for planner

- Exact filesystem location of the new Python module: `scripts/archive_impl.py` vs `scripts/lib/archive.py` vs other; precedent in the directory supports either, and decision #13 leaves the same question open for the relocated `vault_paths.py` (`scripts/` vs `scripts/lib/`). Constraint locked by grill: the module is Python, lives under `scripts/`, and the bash dispatcher in `lib/cmd-archive.sh` (or named per `bin/hspec` convention) is a thin wrapper analogous to `cmd-vault.sh`.
- Exact subject-line convention for the terminal commit invoked by the SDK on the standalone path (decision #10). Constraint locked: must go through `hspec commit run --stage archive`, must be thematic, must not contain the slug or the word "grill". Concrete subject template is for the planner to choose.
- How `hspec-audit` integrates the new `hspec archive task --no-commit` call into its current Step 5 / B.3 (where today it emits `git mv` followed by stage-aware commit). Constraint locked: D2/D3 of task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au` must continue to hold (per-task `state.json` staged explicitly, working tree clean at end of audit). The planner reads the current `hspec-audit/SKILL.md` and decides the smallest viable edit that preserves D2/D3.
- Whether the rollback (decision #4) is best implemented as a Python `try/finally` with a tracking list of populated destinations, vs. a context manager. Constraint locked: rollback must run before raising the underlying exception, and must be safe to call when zero/one/two destinations have been populated.

## 5. Suggested entry points

- `plugins/engineering/hooks/archive_transpile.py` — current vault-copy logic, deny-list and `_DENY_GLOBS`, env handling; to be cannibalised then deleted.
- `plugins/engineering/hooks/_vault_paths.py` — `detect_owner_repo` + `vault_task_dst`; to be moved to `scripts/` (decision #13) under a stable name and imported by the new module.
- `plugins/engineering/hooks/hooks.json` — registration of the hook; the `PreToolUse`/`Bash` entry is removed (file likely empty afterwards — planner decides whether to drop the file entirely).
- `plugins/engineering/hooks/README.md` — "Hook coverage" and "Contrato vivo" sections; rewritten or removed to reflect that archive transpilation is no longer hook-mediated.
- `plugins/engineering/scripts/archive-task.sh` — current canonical archive script; deleted (decision #14).
- `plugins/engineering/scripts/tests/test_archive_transpile_hook.sh`, `test_archive_transpile_hook_negative.sh`, `test_archive_transpile_hook_local_fallback.sh` — fixtures reused, assertions rewritten against the SDK contract.
- `plugins/engineering/commands/hspec-archive.md` — skill standalone path; the "Step 2 — Invocar archive-task.sh" block and the "Notes" paragraph on "Sem commit terminal no caminho standalone" both rewritten to reflect the new SDK call and decision #10.
- `plugins/engineering/skills/hspec-audit/SKILL.md` — integrated path; `git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}` replaced by `hspec archive task --no-commit ${SLUG}` (planner picks the exact line).
- `plugins/engineering/bin/hspec` — dispatcher; `HSPEC_NAMESPACES=(state commit decision plan research vault tree)` extended with `archive` and the usage-block updated accordingly.
- `plugins/engineering/lib/cmd-vault.sh` — closest structural precedent for the new `lib/cmd-archive.sh` wrapper (thin Bash shim over a Python module).
- `plugins/engineering/shared/LANGUAGE-POLICY.md`, `plugins/engineering/shared/COMMIT-PROTOCOL.md` — referenced for en-US script messages (decision #15) and for `hspec commit run --stage archive` invocation contract (decisions #10/#12).
