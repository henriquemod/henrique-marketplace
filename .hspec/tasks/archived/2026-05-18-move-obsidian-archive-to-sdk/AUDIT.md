# AUDIT: 2026-05-18-move-obsidian-archive-to-sdk

**Audited:** 2026-05-18
**Status:** audited
**Commits:** 10 (range: 46bba35..654f2fc)

## 1. Intent

> O sistema que deveria operar para mover o par archive do obisian vault não esta funcionando, a abordagem atual com hooks é muito falha, vamos mover isso para o nosso sdk, entao quando o usuario rodar o comando de archive como roda hoje, vamos rodar o nosso sdk e ele vai fazer todas a magica de jogar para o vault, vamos ser mais explicitos também, por padrao VAMOS salvar no vault, se a env não for identificada soltamos um erro, o archive no projeto ja deve caontecer se o usuario chamar o comando de archive com a flag --local

**Goal.** Replace the fragile `archive_transpile.py` PreToolUse hook with an explicit SDK command. `hspec archive task` becomes the single authority for archiving a task, vault-first by default, hard-error on missing env, with `--local` as an opt-in for local-only archive.

**Scope (TASK.md).** In/Out resolved in FINDINGS.md §Scope; no open questions captured at task seed.

## 2. Grill phase

**Decisions locked:** 15 (see `decisions.json`, `phase=grill`)

- #1: Hard error when env missing and `--local` not passed — replaces implicit hook fallback with explicit contract.
- #2: Delete hook + update audit call-site in same task — single authority is the point.
- #3: New `hspec archive` namespace + `hspec archive task` subcommand in Python — mirrors existing SDK pattern (`state`/`commit`/`vault`).
- #4: Vault-first ordering with rollback while SRC still exists — prevents "phantom archive" mode.
- #5: Unified `--force` / `--suffix=ts` flags acting on whichever side collided — explicit-over-implicit.
- #6: Reuse hook test fixtures, rewrite assertions against the SDK contract — fixtures are expensive to rebuild.
- #7: `--local` fully disables the vault leg (no best-effort) — symmetry with decision #1.
- #8: Deny-list applies to BOTH destinations — deliberate reversal of current hook behaviour.
- #9: Symmetric filtered `copytree` to both sides + `rm -rf` SRC + state mutation — single pipeline, trivial rollback.
- #10: Standalone path closes with `hspec commit run --stage archive` — pays down the documented "no terminal commit" debt.
- #11: Refactor lands every call-site in the same task (skill `hspec-archive`, skill `hspec-audit`, hook, script, tests) — zero legacy call-sites at hook death.
- #12: `--no-commit` flag for the integrated path — preserves the audit pipeline's existing commit chain.
- #13: Promote `_vault_paths.py` to `scripts/lib/vault_paths.py` — stable name, reusable.
- #14: Delete `archive-task.sh` outright — zero shim.
- #15: SDK messages in en-US, skill translates to pt-BR — consistent with LANGUAGE-POLICY.

**Glossary deltas (CONTEXT.md):** no changes.

**ADRs created:** no ADRs created.

**Open-for-planner items deferred:** 4 (see FINDINGS.md §4) — module placement (`scripts/` vs `scripts/lib/`), standalone commit subject convention, audit-skill integration line, rollback structural form.

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, `phase=planning`)

**Plan mode:** single-plan (9 tasks, T-01..T-09).

**Iterations to PASS:** see `plan-reviews/` (verdicts retained). The plan locked the 4 open-for-planner items into concrete coordinates: `scripts/archive_impl.py`, `scripts/lib/vault_paths.py`, `lib/cmd-archive.sh`, `--stage archive` as commit hook, and the audit skill's smallest viable edit.

**Open-for-planner items resolved vs. still open:**

| Open item | Resolved in plan? | Where |
|---|---|---|
| Module path | yes | T-01 / T-02 file paths |
| Standalone commit subject | yes (via `hspec commit run --stage archive`) | T-02 verification |
| Audit-skill integration line | yes | T-08 (smallest viable edit) |
| Rollback structural form | yes (tracked-list + re-raise) | T-02 description |

## 4. Implementation phase

**Decisions locked:** 2 (see `decisions.json`, `phase=implementation`)

- #16: T-08 also touched `ARCHIVE-COMMIT.md` (the SKILL.md companion). Classified **minor**, auto-recorded.
- #17: T-09 renamed the three hook tests to intent-driven names (`test_archive_task_happy.sh`, `_negative.sh`, `_collisions.sh`) and dropped the orphan `test_archive_task.sh`. Classified **minor**, auto-recorded.

**Waves executed:** 6 (sequential-on-main lane).

| Wave | Tasks |
|------|-------|
| 1 | T-01 |
| 2 | T-02 |
| 3 | T-03, T-05 |
| 4 | T-04 |
| 5 | T-07, T-08, T-09 |
| 6 | T-06 |

**Verifier findings:** 2 minor deviations (#16, #17); no major deviations.

**Commits** (`git log --oneline 46bba35^..654f2fc`):

```
654f2fc chore(archive): close implementation stage
cfe65ed chore(scripts): drop legacy archive-task.sh
7260a78 test(archive): rewrite hook tests against the SDK
bc4da75 docs(audit): route archive step through the SDK
2886688 docs(archive): point standalone command at the SDK
1440bb9 chore(hooks): drop archive_transpile PreToolUse hook
6ec518f feat(hspec): register archive namespace in dispatcher
a77e242 feat(archive): add cmd-archive namespace wrapper
24e2d38 feat(archive): add SDK entry point for task archiving
46bba35 refactor(vault-paths): promote helpers to scripts/lib
```

## 5. Causal trace

- `plugins/engineering/scripts/lib/vault_paths.py` (renamed from `hooks/_vault_paths.py`) → task `T-01` → grill decision #13 → intent "vamos mover isso para o nosso sdk".
- `plugins/engineering/scripts/archive_impl.py` (354 lines, new) → task `T-02` → grill decisions #3, #4, #5, #7, #8, #9, #10, #12, #15 → intent "vamos rodar o nosso sdk e ele vai fazer todas a magica de jogar para o vault" + "por padrao VAMOS salvar no vault, se a env não for identificada soltamos um erro" + "--local".
- `plugins/engineering/lib/cmd-archive.sh` (new, 77 lines) → task `T-03` → grill decision #3 → intent "rodar o nosso sdk".
- `plugins/engineering/bin/hspec` (namespace registration) → task `T-04` → grill decision #3 → intent "rodar o nosso sdk".
- `plugins/engineering/hooks/archive_transpile.py` deleted; `hooks/hooks.json` + `hooks/README.md` updated → task `T-05` → grill decision #2 → intent "a abordagem atual com hooks é muito falha".
- `plugins/engineering/scripts/archive-task.sh` deleted → task `T-06` → grill decision #14 → intent "rodar o nosso sdk" (single authority).
- `plugins/engineering/commands/hspec-archive.md` rewritten → task `T-07` → grill decisions #10, #11, #15 → intent "quando o usuario rodar o comando de archive como roda hoje, vamos rodar o nosso sdk".
- `plugins/engineering/skills/hspec-audit/SKILL.md` + `ARCHIVE-COMMIT.md` updated → task `T-08` → grill decisions #11, #12 + impl decision #16 → intent "rodar o nosso sdk" (integrated path).
- `plugins/engineering/scripts/tests/test_archive_task_{happy,negative,collisions}.sh` (new) + three legacy hook tests deleted → task `T-09` → grill decisions #6, #8, #4, #5, #7 + impl decision #17 → intent "a abordagem atual com hooks é muito falha" (regression coverage moves to the new contract).

**Chain breaks identified:** 0

*Nenhum chain break identificado.* Every grill decision maps to at least one task with a corresponding diff; every file in the diff traces back to a task and a decision; the original intent's four assertions (replace hooks, run via SDK, default-to-vault with hard error, `--local` flag) all close on code.

## 6. Debrief summary

The refactor delivered exactly what the intent asked for, in a single task, with no legacy call-sites surviving the boundary. The hook (`archive_transpile.py`), its registration in `hooks.json`, the README coverage prose, and the legacy `archive-task.sh` all die in the same range; the new authority (`hspec archive task`) ships as a Python module with a Bash wrapper and a registered namespace, vault-first by default and explicit-error on missing env. Both call-sites (the standalone skill and the audit-integrated path) migrate to the SDK in the same task.

The two surprises were structural and minor: the audit-skill edit (T-08) had to touch the companion `ARCHIVE-COMMIT.md` to keep its B.3 step in sync with the new SKILL.md preamble, and the converted test suite was renamed away from the `_hook` suffix to reflect that the hook no longer exists. Both were auto-recorded as implementation decisions (#16, #17) and neither required user adjudication.

Lesson worth carrying forward: the deny-list policy reversal (decision #8, "apply to both destinations") was the only subtle behaviour change buried inside an otherwise mechanical migration. Tasks that look like refactors often hide one such reversal; the grill phase caught it explicitly because the question was asked head-on. The DEBRIEFING.md companion picks up the narrative thread in pt-BR for PR defence.
