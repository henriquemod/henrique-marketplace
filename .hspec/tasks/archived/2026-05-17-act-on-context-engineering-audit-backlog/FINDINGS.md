# FINDINGS — act on context-engineering audit backlog

## Narrative thread

The archived audit (`docs/hspec/audits/2026-05-17-context-engineering.md`) produced 56 ranked findings across five axes and grouped them into a five-item backlog (B-01..B-05). This task executes the full backlog, but the grill expanded the scope by promoting one deferred follow-on — `F-EXT-07 bin/hspec-sdk` — into a dedicated phase placed mid-sequence. The other deferred follow-on, `F-EXT-08` (context/loop instrumentation), stays deferred for a future task because it is a feature, not refactor.

The work is decomposed into **six sequential phases**, each producing its own `PLAN.md`:

1. **B-02** — dead-weight delete (lowest risk, shrinks the surface before the SDK absorbs it).
2. **B-01** — reconcile stage chain: route `hspec-nuke`, `hspec-open-ticket`, `hspec-update-ticket` through `commit-task.sh`; align worktree enum drift between `hspec-state.sh` and `hspec-implement-plan/SKILL.md`.
3. **SDK** — consolidate the shell-script surface behind a single Bash dispatcher `bin/hspec` with namespaced subcommands (`state`, `commit`, `decision`, `plan`, `research`, `vault`, `tree`). Built TDD-first with `bats-core`. Three waves: (W1) bootstrap dispatcher + test framework; (W2) parallel subagents — one per namespace — each migrating its script under TDD; (W3) cutover skill invocations and convert old scripts into deprecation shims.
4. **B-03** — extract `shared/` reference library (`COMMIT-PROTOCOL.md`, `COMMIT-FORBIDDEN.md`, `LANGUAGE-POLICY.md`, `PRECONDITIONS.md`, `lib/research-schema.json`). All references point at the SDK surface from day one.
5. **B-04** — adopt declarative `<required_reading>` blocks, author `CONTEXT-BUDGET.md` doctrine, `GATES.md` taxonomy, four-signal dead-weight rubric; rewrite every skill `description:` frontmatter as a trigger-surface (WHAT + WHEN + positive + negative triggers).
6. **B-05** — split the five oversized `SKILL.md` files (`hspec-implement-plan`, `hspec-create-plan`, `hspec-grill`, `hspec-update-ticket`, `hspec-audit`) into parent + companion files; chunk `hspec-state.sh` header into per-subcommand `--help`; externalize `research-dispatch.sh` model IDs into `lib/research-config.sh`; delete SDK deprecation shims and migrate any lingering callers.

The ordering is dependency-driven: dead-weight must come out before the SDK absorbs the surface (B-02 → SDK); stage routing must be fixed before extracting shared protocol docs (B-01 → B-03); the SDK must exist before shared docs reference its CLI (SDK → B-03); shared docs must exist before `<required_reading>` consumes them (B-03 → B-04); frontmatter must stabilize before the trigger-diff baseline (B-04 → B-05).

## Scope

**In:**

- Execute all 56 findings from the archived audit, grouped into six phases as listed above. Coverage is total; the only legitimate skip is a finding revealed to be a false positive during execution, justified in the phase's `PLAN.md`.
- Build `bin/hspec` as a Bash-only dispatcher with seven namespaces mirroring today's script set (`state`, `commit`, `decision`, `plan`, `research`, `vault`, `tree`), each backed by `lib/cmd-<ns>.sh` and `tests/cmd-<ns>.bats`. TDD-first on every namespace in Wave 2 (one subagent per namespace, parallel).
- Convert today's eight scripts (`hspec-state.sh`, `commit-task.sh`, `add-decision.sh`, `extract-plan.sh`, `compute-waves.sh`, `research-dispatch.sh`, `grill_vault.py`, `assert-clean-tree.sh`) into deprecation shims that warn and delegate to the SDK during phases SDK → B-04, then **delete the shims in phase B-05** as the final cutover.
- Validate B-04 + B-05 changes with three mechanical layers: (a) lint structural — frontmatter validity, reference resolution, no orphan companions; (b) trigger-surface regression diff — YAML fixture of canonical invocation scenarios + a `skill-router-tester` subagent that confirms the rewritten descriptions still route correctly; (c) end-to-end smoke run of every affected skill happy-path against a real archived hspec task.
- Granularity inside each phase follows the per-phase calibration locked in decision #8: B-02 finding-level (~18 atomic deletes), B-01 skill-affected level (~5), SDK wave-level (~15), B-03 file + consumer level (~12), B-04 shared-doc + per-skill-frontmatter (~16), B-05 SKILL.md + lint + trigger-diff + smoke + shim-delete (~9). Every task = one atomic commit via `commit-task.sh`.

**Out:**

- `F-EXT-08` — context/loop instrumentation hooks analogous to `gsd-context-monitor.js` / `gsd-read-guard.js`. Deferred to a future task because it is a feature (new runtime hooks, measurement design, alarm thresholds), not refactor.
- Reorganizing the audit storage convention itself — the mirror at `docs/hspec/audits/` stays as-is. Whether the mirror becomes canonical and the in-task copy is dropped is a hspec-framework decision that belongs to a separate task, to be revisited "when the second audit runs" as the archived debriefing noted.
- Net-new features outside the audit: no new skills, no new ceremonies, no new stages. Only refactor of what exists.
- Migration of external callers of the legacy scripts outside the plugin. The plugin is self-contained; if any external repo invokes these scripts directly, that integration is out of scope and will see deprecation warnings before the shims are deleted.
- The hspec language policy itself is not being rewritten; B-03 extracts the existing policy into `shared/LANGUAGE-POLICY.md` verbatim. Substantive changes to which artifacts are en-US vs pt-BR are not part of this task.

## Open for planner

These are real concerns that must be addressed during planning of the corresponding phase, not ambiguities about scope:

- **SDK W2 commit coordination.** Seven namespace subagents run in parallel; each commits atomically through `commit-task.sh`. The SDK phase `PLAN.md` must define how the wave-dispatcher serializes commits across parallel subagents without lost updates (likely: each subagent commits when its bats suite is green; dispatcher waits for all before W3 starts).
- **bats-core dependency.** `bats-core` is currently not a declared project dependency. The SDK phase `PLAN.md` must specify how it is provisioned (vendored in `tests/.bats/`, or documented prereq, or installed via a script). Decision belongs to SDK phase planning.
- **Trigger-diff fixture content.** Phase B-05 needs a YAML fixture of canonical invocation scenarios (one per skill, covering positive and negative triggers). The fixture is implementation detail — the B-05 `PLAN.md` defines the scenario list and the `skill-router-tester` agent contract.
- **Context-budget thresholds.** Phase B-04 introduces `CONTEXT-BUDGET.md`. The concrete numbers (read-depth limits, alarm thresholds, per-skill budget) must be derived during B-04 planning from current SKILL.md sizes and a target reduction.
- **Shim deprecation warning format.** When the SDK phase emits deprecation warnings from the legacy script shims, the SDK `PLAN.md` must specify the warning surface (stderr-only, exit-code-unchanged) and the cutoff condition (deleted in B-05) so users see a consistent message across the four phases the shims live.
- **Audit storage convention revisit.** Document explicitly in the post-task debriefing that "promote mirror to canonical" is the next-audit decision, so it does not get lost.

### Needs external research

*(empty — all design decisions derive from the archived audit, existing GSD comparison already captured, and well-known Bash conventions. No live external lookup required.)*

## Suggested entry points

When planning each phase, the planner should start by re-reading the corresponding section of the archived audit report:

- Phase B-02 → `docs/hspec/audits/2026-05-17-context-engineering.md` §4 (Axis C — Dead weight, F-DW-01..18) and the dead-flag/dead-stage callouts in §5 (F-XS-07/08).
- Phase B-01 → §5 (Axis D — Cross-skill inconsistency, F-XS-01..06).
- Phase SDK → §6.E.1 (GSD side-by-side, especially `gsd-tools.cjs` analog) and F-EXT-07 in §6.
- Phase B-03 → §2 (Axis A — Duplication, F-DUP-01..10) for the full list of duplicated payloads to centralize.
- Phase B-04 → §6 (Axis E — External reference, F-EXT-01..06) for the GSD-derived scaffolds and trigger-surface format.
- Phase B-05 → §3 (Axis B — Progressive disclosure, F-PD-01..12) for the size-ranked split list and the `*-FORMAT.md`/`*-PROTOCOL.md` companion convention.

Code entry points worth opening on day one of each phase:

- **B-02 / B-01 / SDK:** `plugins/engineering/scripts/` (full directory) and `plugins/engineering/skills/hspec-state.sh` callers.
- **B-03 / B-04:** every `plugins/engineering/skills/hspec-*/SKILL.md` (14 files) and existing `*-FORMAT.md` companions for the convention.
- **B-05:** the five oversized `SKILL.md` files named above, plus `plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` (287 lines, larger than its parent).
