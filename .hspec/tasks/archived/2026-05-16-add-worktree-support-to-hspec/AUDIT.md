# AUDIT: 2026-05-16-add-worktree-support-to-hspec

**Audited:** 2026-05-16
**Status:** audited
**Commits:** 6 (range: `6e69296..30277f3`)

## 1. Intent

> Vamos implementar o uso de worktree no hspec, analise a fundo como o GSD faz (~/.claude/), o gsd acaba te dando a opção de usar o repositorio corrent do diretorio, dependendo da complexidade pergunta se quer criam uma branch ou trabalhar com worktree, para não complicar muito acho que trabalhar com worktree deveria ser o default para evitar 2 tarefas em paralelo de tentarem editar o mesmo arquivo OU a validacao de erro de um agente dar erro por conta da change de outro agente que estava rodando em paralelo. Outra coisa é que o GSD acaba criando as worktreen em .claude/.worktrees no proprio projeto, eu  gsoto muito disso, acho que é hora de oficializar um diretorio no home do usuário destinado a esse framework, hj vai ter apenas a pasta de worktree mas no futuro pode expandir, e para manter organização, vamos separar a arvode de pastas em worktrees/REPO_OWNER/REPO_NAME/worktree_XXXXXX ou algo assim, pq podemos ter multiplas sessoes de claude code em diferentes projetos rodando essa spec

Goal (agent interpretation): add git-worktree isolation as the default for hspec so parallel tasks cannot collide on files or contaminate each other's verifier runs, and officialize a central framework directory under `$HOME` (starting with the worktree folder, organized as `worktrees/<REPO_OWNER>/<REPO_NAME>/worktree_XXXXXX/`) so multiple Claude Code sessions across projects can coexist.

Scope (as recorded in TASK.md): in/out were left "a definir durante o grill" — refined and locked during the grill phase (see §2).

## 2. Grill phase

**Decisions locked:** 9 (see `decisions.json`, phase=grill — ids #1..#9)

- #1: Worktree granularity — one worktree per task-executor inside a wave, with orchestrator merge-back; mirrors GSD `execute_waves` structure and directly addresses the parallel-edit collision in the intent.
- #2: Default vs choice — `hspec-implement-plan` presents an `AskUserQuestion` at the start of Step 2 calibrated by plan complexity; user keeps the choice because hspec is task-scoped and forcing worktree overhead on trivial tasks is wasteful.
- #3: Complexity signal — `max_wave_width >= 2` (existence of at least one wave with 2+ parallel tasks) separates "simple" from "parallel-relevant"; pure-sequential plans never pay the merge-back tax.
- #4: Manual vs harness-managed worktrees — delegate to the Claude Code harness via `Agent(isolation="worktree")`; hspec consumes path/branch returned by the harness. Trade-off explicitly accepted: drops the custom `~/.hspec/worktrees/<owner>/<repo>/...` layout from the raw intent in exchange for reusing GSD's mature path-safety machinery.
- #5: Crash-safe registry — extend `.hspec/tasks/<slug>/state.json` with an `implementation` field tracking `current_wave`, `total_waves`, and per-worktree entries with a fixed stage enum; atomic writes via tmpfile+rename; re-entry cross-checks with `git worktree list --porcelain`; no auto-prune of orphans.
- #6: Commit ownership + merge-back style — α1 + β2: executors commit inside their own worktree via unmodified `commit-task.sh`; orchestrator cherry-picks `worktree-agent-<id>` commits onto the main hspec branch. Diverges intentionally from GSD's `merge --no-ff` to keep linear `[hspec/<slug>]` history and produce a coherent reviewable PR diff.
- #7: Pre-dispatch safety nets — (7a) intra-wave `files_to_touch` overlap downgrades the whole wave to sequential-no-worktree; (7b) submodule paths force per-task fallback to main-tree sequential. Mandatory because cherry-pick is conflict-fragile.
- #8: Cleanup policy — silent auto-cleanup on happy path and on Revert/Refazer; manual cleanup with a single literal copyable command (`git worktree remove <path> --force && git branch -D <branch>`) on spawn/executor failure or cherry-pick conflict; no auto-prune preserves diagnostic context.
- #9: Portability/toggle/scope — (9a) fail-closed if `Agent(isolation="worktree")` unavailable; (9b) `use_worktrees` toggle in `.hspec/config.json`, default `true`; (9c) scope locked to `hspec-implement-plan/SKILL.md` + new `worktree-helpers.sh`; other skills and `commit-task.sh` untouched.

**Glossary deltas (CONTEXT.md):** no changes (no `CONTEXT.md` at repo root).

**ADRs created:** no ADRs created (no `docs/adr/` at repo root).

**Open-for-planner items deferred:** 7 (see `FINDINGS.md` §3) — implementation-state schema details, helper-script location, exact `AskUserQuestion` wording, `files_to_touch` extraction path, per-task vs per-wave fallback interplay, runtime-capability detection method, bootstrap self-reference caveat.

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, phase=planning — no decisions added; planning consumed grill decisions verbatim)

**Plan mode:** single-plan

**Iterations to PASS:** 1 (of max 3)

- **Iteration 1 — feasibility judge:** `PASS`. `extract-plan.sh` produced canonical JSON with 5 well-formed tasks (T-01..T-05); all required fields present and typed; ids unique and matching `T-NN`; `depends_on` graph (T-04 → T-01/T-02/T-03; T-05 → T-04) acyclic and references-only-existing-ids; mechanically dispatchable. No issues raised.
- **Iteration 1 — alignment judge:** `PASS`. Plan honors all 9 grill decisions, addresses every open-for-planner item, respects out-of-scope boundaries (no `~/.hspec` layout, no edits outside `hspec-implement-plan` + helpers), and T-05 explicitly defends the locked scope from decision #9 (9c). No issues raised.

Both judges passed on the first iteration; no replan needed.

**Open-for-planner items resolved vs. still open:**

| Open item (FINDINGS §3) | Resolved in plan |
|---|---|
| Schema of `state.json#implementation` | T-01 (locked enum + schema) |
| Helper-script location | T-02 (`worktree-helpers.sh`, separate from `hspec_common.sh`) |
| Exact `AskUserQuestion` wording | T-04 (item b — inline rascunho documented in SKILL.md) |
| `files_to_touch` extraction | T-02 (`detect_intra_wave_overlap` reads canonical JSON; jq/bash only) |
| Per-task submodule fallback vs per-wave overlap fallback | T-04 (items c + d — both flows landed) |
| Runtime detection for fail-closed | T-02 (`detect_worktree_runtime_capability`) |
| Bootstrap self-reference caveat | T-04 (item j — documented at top of SKILL.md) |

All 7 open items resolved; none deferred further.

## 4. Implementation phase

**Decisions locked:** 1 (see `decisions.json`, phase=implementation)

- #10: Tests placed under `plugins/engineering/scripts/test_*.sh` (existing repo convention) instead of plan's `plugins/engineering/scripts/tests/*.bats`. Applies to T-01, T-02, T-03, T-05. Recorded as minor deviation; coverage equivalent; no new dependency.

**Waves executed:** 3

- **Wave 1 (parallel):** T-01, T-02, T-03 — three executor subagents dispatched in parallel.
- **Wave 2:** T-04 — single executor; depends on T-01..T-03.
- **Wave 3:** T-05 — single executor; depends on T-04.

Note: implementation ran without `Agent(isolation="worktree")` (bootstrap self-reference — the feature did not yet exist at execution time, documented as a plan pre-condition).

**Verifier findings:**

| Task | Severity | Resolution |
|---|---|---|
| T-01 | minor | Test path deviation → recorded as decision #10. |
| T-02 | minor | Same deviation; covered by decision #10. |
| T-03 | none | — |
| T-04 | none | — |
| T-05 | none | — |

No major deviations; no user-pause occurred.

**Commits:**

```
30277f3 [hspec/2026-05-16-add-worktree-support-to-hspec] IMPLEMENTATION.md — wave summary
ff34e2a [hspec/2026-05-16-add-worktree-support-to-hspec] T-05 — Non-regression audit of commit-task.sh and adjacent skills
c4578fc [hspec/2026-05-16-add-worktree-support-to-hspec] T-04 — Rewrite Step 2 of hspec-implement-plan for worktree-aware dispatch
4d5073f [hspec/2026-05-16-add-worktree-support-to-hspec] T-03 — Add use_worktrees toggle to hspec-config.sh
bb30fa3 [hspec/2026-05-16-add-worktree-support-to-hspec] T-02 — Add worktree-helpers.sh with 8 primitives
6e69296 [hspec/2026-05-16-add-worktree-support-to-hspec] T-01 — Extend hspec-state.sh
```

## 5. Causal trace

- `plugins/engineering/scripts/hspec-state.sh` (`set-implementation`, `upsert-worktree`, `set-worktree-stage`, `read-implementation` subcommands; atomic tmpfile+rename) → task T-01 → grill decision #5 (crash-safe registry schema + atomic writes) → intent "validacao de erro de um agente dar erro por conta da change de outro agente que estava rodando em paralelo" (requires durable per-worktree stage tracking to survive crash/re-entry).
- `plugins/engineering/scripts/test_hspec_state_implementation.sh` (test path adapted via decision #10) → task T-01 → implementation decision #10 → grill decision #5.
- `plugins/engineering/scripts/worktree-helpers.sh` (`compute_max_wave_width`) → task T-02 → grill decision #3 (`max_wave_width >= 2` as the complexity signal) → grill decision #2 → intent "dependendo da complexidade pergunta se quer ... worktree".
- `plugins/engineering/scripts/worktree-helpers.sh` (`detect_intra_wave_overlap`, `compute_submodule_paths`, `task_touches_submodule`) → task T-02 → grill decision #7 (intra-wave overlap and submodule fallback safety nets) → grill decision #6 (cherry-pick merge-back) → intent "evitar 2 tarefas em paralelo de tentarem editar o mesmo arquivo".
- `plugins/engineering/scripts/worktree-helpers.sh` (`cherry_pick_worktree_branch`) → task T-02 → grill decision #6 β2 (cherry-pick instead of `merge --no-ff`) → hspec linear-history invariant.
- `plugins/engineering/scripts/worktree-helpers.sh` (`cleanup_worktree_silent`, `print_manual_cleanup_cmd`) → task T-02 → grill decision #8 (auto vs manual cleanup policy with single copyable command).
- `plugins/engineering/scripts/worktree-helpers.sh` (`detect_worktree_runtime_capability`) → task T-02 → grill decision #9 (9a) (fail-closed on non-CC runtime).
- `plugins/engineering/scripts/test_worktree_helpers.sh` → task T-02 → implementation decision #10 → grill decisions #6/#7/#8/#9.
- `plugins/engineering/scripts/hspec-config.sh` (`use_worktrees` getter with default `true`) and `plugins/engineering/scripts/init-hspec.sh` (template includes key) → task T-03 → grill decision #9 (9b) (toggle with default true) → intent "worktree deveria ser o default".
- `plugins/engineering/scripts/test_hspec_config_worktree.sh` → task T-03 → implementation decision #10 → grill decision #9 (9b).
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (Step 2 rewrite — pre-conditions toggle/capability checks; `AskUserQuestion` Q1 calibrated by `compute_max_wave_width`; pre-dispatch overlap and submodule fallbacks; `Agent(isolation="worktree")` dispatch with `worktree-path-safety.md` reference; updated "executors commit only inside their isolated worktree" hard rule; cherry-pick merge-back; cleanup branches; re-entry flow; bootstrap caveat) → task T-04 → grill decisions #1, #2, #3, #4, #5, #6, #7, #8, #9 → intent (entire raw-intent paragraph).
- `plugins/engineering/scripts/test_commit_task_in_worktree.sh` + `.hspec/tasks/.../IMPLEMENTATION-NOTES.md` (non-regression evidence) → task T-05 → grill decision #9 (9c) (scope locked; `commit-task.sh` and other skills must remain untouched) → intent (blast-radius minimization implied by the user's scope-conscious phrasing).

**Chain breaks identified:** 2

- **Intent unfulfilled — `~/.hspec/worktrees/<owner>/<repo>/worktree_XXXXXX/` layout.** The raw intent asks for a framework-owned directory under `$HOME` with `REPO_OWNER`/`REPO_NAME`/`worktree_XXXXXX` segmentation. No code reflects this: grill decision #4 explicitly traded the layout for harness-managed paths (`Agent(isolation="worktree")` owns the path). The user accepted this trade-off during the grill, but the literal goal item from TASK.md does not trace to code. Flagged for DEBRIEFING.
- **Decision unimplemented — `Agent(isolation="worktree")` runtime path is documented but not exercised.** Decisions #1, #4, and #9 (9a) prescribe harness-managed worktree dispatch; the SKILL.md change at T-04 documents the flow and the helpers at T-02 implement the primitives, but the implementation phase itself ran without spawning any worktree (bootstrap self-reference: the feature did not yet exist). Valid by construction — flagged here so future audits know the flow has never run end-to-end yet.

## 6. Debrief summary

The task delivered worktree-aware dispatch for `hspec-implement-plan` as a complete vertical: state-tracking primitives (T-01), the eight helper primitives covering complexity signal, overlap/submodule safety nets, cherry-pick merge-back, cleanup, and runtime fail-closed (T-02), the user-facing toggle defaulting to `true` (T-03), the SKILL.md rewrite stitching the flow together (T-04), and a non-regression audit confirming the blast radius held exactly where the grill locked it (T-05). All five tasks committed atomically; only one minor deviation (test path convention, decision #10) was recorded; both planning judges passed on the first iteration.

The two surprises worth carrying forward are both visible in §5. First, the literal raw-intent layout (`~/.hspec/worktrees/<owner>/<repo>/...`) did not survive contact with the GSD analysis — the harness owns the path, and trading the custom layout for free reuse of `worktree-path-safety.md` was the right call but is a meaningful divergence from what the user originally asked for; DEBRIEFING should surface this honestly. Second, the entire worktree pipeline ships unexercised: this very task ran bootstrap-sequential, so the first real end-to-end exercise of the harness-managed dispatch will happen on the next hspec task that hits `max_wave_width >= 2`.

Lessons for future tasks: (a) when an intent prescribes both a *mechanism* and a *layout*, the grill should aggressively probe whether the layout survives the mechanism — here the harness-managed path discovery in decision #4 reframed the entire feature; (b) bootstrap self-reference (feature implemented before it can be used on itself) is a legitimate plan pre-condition, not a defect, but the audit must call out the lack of end-to-end exercise so it doesn't get mistaken for verified behavior; (c) cherry-pick as the merge-back style is a hard divergence from GSD that makes the safety nets (#7) load-bearing rather than belt-and-suspenders — any future change to the wave dispatcher must preserve them.
