# IMPLEMENTATION — multi-phase

> This task is multi-phase (6 phases total). Each phase ships in its own
> `/engineering:hspec-implement-plan` invocation. This document grows by
> appending one section per phase as phases close. Per-phase commit ranges
> are the canonical "what changed" reference; this file is the narrative.

## Status

| Phase | Status      | Commit range          |
|-------|-------------|-----------------------|
| 1     | closed      | `7083047..6583821`    |
| 2     | closed      | `71b5b83..02646bf`    |
| 3     | closed      | `412ca64..3cf64f0`    |
| 4     | pending     | —                     |
| 5     | pending     | —                     |
| 6     | pending     | —                     |

Phase ordering and rationale are locked in `ROADMAP.md` (decision D1).

---

## Phase 02 — B-01 reconcile stage chain

### Lane

Sequential-on-main (no worktrees). Same downgrade rationale as Phase 01:
`worktree-helpers.sh detect_intra_wave_overlap` has a jq bug that silently
misses overlapping `files_to_touch` when the canonical JSON's `tasks` field
is array-shaped, AND `compute_max_wave_width` aborts on the same input
(`jq: Cannot iterate over null`). T-01/T-02/T-03 all touch
`plugins/engineering/scripts/commit-task.sh` (allowlist + usage edits), so a
parallel worktree lane would have merge-conflicted on the same lines. The
helper bug itself is tracked in the broader B-02/B-01 backlog as residue,
not a Phase 02 concern.

### Waves executed

`compute-waves.sh` returned two waves:

- **Wave 1:** T-01, T-02, T-03, T-04 (no `depends_on`).
- **Wave 2:** T-05 (`depends_on=T-01,T-02,T-03`).

Both waves were executed serially on the main branch in the order
T-01 → T-02 → T-03 → T-04 → T-05 because of the lane downgrade. The
`depends_on` contract is satisfied trivially by this serial ordering.

### Per-task outcome

| Task | Outcome | Notes                                                                                                             |
|------|---------|-------------------------------------------------------------------------------------------------------------------|
| T-01 | DONE    | F-XS-03 (partial): `hspec-nuke` now commits via `commit-task.sh --stage=nuke`; stage registered (allowlist + chore default). |
| T-02 | DONE    | F-XS-03 (partial): `hspec-open-ticket` rename commit routed through `commit-task.sh --stage=open-ticket`; stage registered.  |
| T-03 | DONE    | F-XS-02: dropped bogus `scripts/lib/` segment from `hspec-update-ticket/SKILL.md` references (commit-task + assert-clean-tree). |
| T-04 | DONE    | F-XS-01: worktree-stage-chain narrative in `hspec-implement-plan/SKILL.md` reconciled with canonical `hspec-state.sh:32-39`. |
| T-05 | DONE    | F-XS-04/05/06 bundle: ui/research schema parity in `hspec-state.sh`; PLAN.md schema citations + id-width fix; `add-decision.sh` shared `find_hspec_root`; `grill_vault.py` docstring env-var; ADR-section enum citation in `hspec-grill/SKILL.md`. |

### Deviations

T-05 was flagged `minor` by `plan-vs-code-verifier` on first pass because
`hspec-create-plan/SKILL.md` was listed in `files_to_touch` but the executor
judged its line 158 unchanged (PLAN-FORMAT.md re-export sufficed). Verifier
disagreed: line 158 still carried `<task id="T-NN">`. Fixed in-band by
amending the SKILL line to `<task id="T-NN+">` with a cross-reference to
`extract-plan.sh:71`, then committed as part of T-05's single atomic commit.
No `decisions.json` entry was needed because the fix matched the plan
verbatim rather than diverging from it.

No `major` deviations. No `decisions.json` entries added during Phase 02
execution.

### Cross-phase coordination

- T-01/T-02 registered `nuke` and `open-ticket` in `commit-task.sh`'s stage
  allowlist; both stages now route through the canonical entry point. The
  `post_transition_commit_required` column work for F-XS-08 stays deferred
  to B-05 (per Phase 02 PLAN T-03 notes and audit line 697).
- T-04 only reconciles the chain narrative in `hspec-implement-plan/SKILL.md`;
  the live `--stage dispatched` call site at line 219 (and similar legacy
  permissive references in the rebase-conflict flow) is OUT OF SCOPE for
  Phase 02 per the T-04 notes. Phase 01's F-DW-12 already removed the
  permissive stages from the canonical enum, so those call sites are
  effectively dead code — a follow-up cleanup, not B-01 work.
- T-05's `find_hspec_root` consolidation completes the producer/consumer
  alignment for `decisions.json`; no shared/ extraction (that is B-03).

### Commit range

`71b5b83..7f43146` (5 task commits) followed by the Phase 02 close commit
`02646bf` (`docs(phase-02): close implementation with IMPLEMENTATION.md`).

---

## Phase 03 — SDK hspec dispatcher

### Lane

Sequential-on-main (no worktrees). Same rationale as Phase 02 — the bug in
`detect_intra_wave_overlap`/`compute_max_wave_width` still bites the canonical
JSON, and Wave 2 (T-05..T-11) all touch `plugins/engineering/lib/cmd-*.sh`
files that are siblings under one directory — a parallel worktree lane is
safe on paper (different files) but the lane downgrade kept consistency
with Phases 01/02.

### Waves executed

`compute-waves.sh` returned 8 waves over 15 tasks. T-01, T-02, T-03 had
already been executed and committed by an earlier orchestrator invocation
WITHOUT going through `commit-task.sh` (commits `21fae83`, `ca7123a`,
`f12d5de`); this invocation picked up at T-04 and ran through T-15
sequentially. Wave boundaries (and `depends_on`) are satisfied trivially by
the serial ordering.

### Per-task outcome

| Task | Outcome | Commit  | Notes                                                                                            |
|------|---------|---------|--------------------------------------------------------------------------------------------------|
| T-01 | DONE\*  | `21fae83` | Vendor bats-core v1.11.0 + bats-support/bats-assert under `tests/.bats/`; `run-bats.sh` runner. |
| T-02 | DONE\*  | `ca7123a` | Scaffold `bin/hspec` dispatcher with seven Wave-1 namespace stubs.                              |
| T-03 | DONE\*  | `f12d5de` | `lib/dispatch.sh` (4 helpers) + `tests/test_helper.bash` bootstrap.                             |
| T-04 | DONE    | `412ca64` | `lib/legacy-shim.sh` (`hspec_legacy_shim_warn`) + `lib/W2-COMMIT-PROTOCOL.md`.                  |
| T-05 | DONE    | `8ff5da6` | `cmd-state` namespace (shells out to `hspec-state.sh`) + 12 bats tests.                         |
| T-06 | DONE    | `06778a8` | `cmd-commit` namespace (wraps `commit-task.sh`) + 6 bats tests.                                 |
| T-07 | DONE    | `701bb75` | `cmd-decision` namespace (wraps `add-decision.sh`) + 6 bats tests (round-trip parity).          |
| T-08 | DONE    | `5dbc0fb` | `cmd-plan` namespace (wraps `extract-plan.sh` + `compute-waves.sh`) + 10 bats tests.            |
| T-09 | DONE    | `21c74b7` | `cmd-research` namespace (wraps 3 scripts) + 9 bats tests.                                      |
| T-10 | DONE    | `bf7c88e` | `cmd-vault` namespace (execs `grill_vault.py`) + 6 bats tests.                                  |
| T-11 | DONE    | `0708c71` | `cmd-tree` namespace (wraps `assert-clean-tree.sh`) + 7 bats tests.                             |
| T-12 | DONE    | `0752ad0` | Wave-3 cutover: 9 legacy scripts → deprecation shims; legacy bodies moved to `*-impl.sh`.        |
| T-13 | DONE    | `a3dd3a3` | Skill cutover: `hspec-create-plan` + `hspec-grill` invoke `hspec <ns> <sub>`.                   |
| T-14 | DONE    | `09b4d98` | Skill cutover: 8 + 3 expanded skill folders. Decision #10 records scope expansion.              |
| T-15 | DONE    | `3cf64f0` | Read-only smoke walkthrough; routes for all 7 namespaces resolve cleanly (`SMOKE-REPORT-phase-03.md`). |

\* T-01..T-03 were committed by a prior orchestrator invocation without
going through `commit-task.sh`. The subject lines are conventional-commits
compliant (`feat(hspec):`, `chore(tests):`) and the bodies preserve the
intent. No re-write was attempted in this invocation because rewriting
history is destructive; the deviation is recorded here for the audit.

### Deviations

1. **T-01/T-02/T-03 prefix divergence.** As noted above, those three
   commits were authored without `commit-task.sh`. Behavior is unaffected;
   prefix audit will need to recognize the conventional-commits subject
   form as equivalent to the canonical SDK prefix. No `decisions.json`
   entry because the deviation predates this invocation.

2. **T-12 inverted dependency (Strategy B).** The plan specified "replace
   the legacy body with a shim", which would have created a circular
   dispatch (cmd-state.sh → hspec-state.sh shim → `hspec state` → cmd-state.sh).
   Resolved by renaming legacy bodies to `*-impl.sh` and pointing the seven
   `cmd-*.sh` files at the new path; the shim at the original path execs
   `bin/hspec`. T-12's commit body documents the rationale. Two bats files
   (`cmd-plan.bats`, `cmd-research.bats`) had to update their parity
   targets from `<name>.sh` to `<name>-impl.sh` to preserve byte-identical
   stdout — minor deviation from `files_to_touch`, necessary for the bats
   suite to stay green.

3. **T-14 scope expansion (decision #10).** The plan's `files_to_touch`
   listed 8 skill folders, but the global cutover verification check picked
   up 3 more (`hspec-ui-research`, `web-research`, `hspec-pr-comments-review`)
   that contained legacy invocations. With user approval, T-14 scope was
   expanded in-band to cover all 11 folders so the global grep returns
   empty. Recorded in `decisions.json` as decision #10.

No `major` deviations triggered the verifier's halt-the-wave path.

### Cross-phase coordination

- Wave 3's cutover (T-12 + T-13 + T-14) is the inflection point: from
  commit `0752ad0` onward, every skill that previously invoked a script
  under `plugins/engineering/scripts/` now goes through `bin/hspec <ns>`.
  The shims will be deleted in Phase 06 (B-05) per decision D7.
- `grill_vault.py` is the only non-shim'd artifact — `cmd-vault.sh` execs
  it via `python3` directly. D4 (Bash dispatcher) is preserved because the
  dispatcher itself is Bash; downstream impls may exec arbitrary interpreters.
- Phase 04 (B-03 extract shared) can now reference `bin/hspec <ns>` in the
  doctrine docs and `<required_reading>` blocks it will produce — no need
  to reference the deprecated script paths.

### Commit range

`412ca64..3cf64f0` (12 task commits in this invocation; T-01..T-03 from
the prior invocation at `21fae83..f12d5de`). Followed by this Phase 03
close commit.

---

## State machine note

Task status remains `implementing` after Phase 03 closes — same convention
as Phases 01/02. The state machine is per-task, not per-phase: transitioning
to `implemented` now would block re-entry for Phases 04-06 (legal transition
out of `implemented` is only `auditing`). The transition to `implemented`
happens in the final phase's close commit.

## Next step

Phase 03 is closed; Phases 04–06 remain `pending` for future invocations
of `/engineering:hspec-implement-plan`. Per ROADMAP §"Phase order", the
next phase is **Phase 04 — B-03 extract shared/ reference library**.
