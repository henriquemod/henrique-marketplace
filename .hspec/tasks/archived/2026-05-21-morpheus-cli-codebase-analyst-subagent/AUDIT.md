# AUDIT: 2026-05-21-morpheus-cli-codebase-analyst-subagent

**Audited:** 2026-05-21
**Status:** audited
**Commits:** 20 (range: `6a3c355..0361a5e`)

## 1. Intent

> Preciso criar um subagent para analise de codebase, esse agente vai ser responsavel por tirar o maximo de proveito do Morpheus CLI, acesse http://localhost:3000/introduction.html para ter mais informações a respeito

**Goal:** Define and ship a specialized codebase-analysis subagent that orchestrates the Morpheus CLI as its primary tool, encapsulating its commands so any orchestrator caller obtains quality analyses without learning Morpheus internals.

**Scope:** Captured in `TASK.md` (In/Out deferred to `FINDINGS.md §Scope`).

## 2. Grill phase

**Decisions locked:** 14 (see `decisions.json`, phase=grill)

- #1: Use case = open-ended exploration (Explore-style); subagent is the canonical entry point for codebase scan/understanding in Morpheus-equipped projects.
- #2: Output contract = markdown prose with `file:line` refs (Explore parity).
- #3: Tools = Bash, Read, Grep, Glob — Morpheus-first via Bash, fallback for non-Rust/TS/JS/PHP, non-code, or over-budget contexts.
- #4: Agent auto-runs `morpheus init` if uninitialized; refuses full-rebuild bootstrap. *(Superseded by #11.)*
- #5: Location = `plugins/engineering/agents/<name>.md`; caller = hspec framework skills.
- #6: Canonical name = `codebase-analyst` (role-based).
- #7: Integration split = broad skills delegate to analyst; narrow agents receive direct Morpheus CLI in their prompts.
- #8: Artifact set = 1 new + 8 modified files; Morpheus becomes a hard hspec requirement (architecturally captured in ADR-0001).
- #9: "Morpheus installed + repo bootstrapped" gate lives in a new `hspec doctor` subcommand; called in every stage skill preamble and from `hspec-new-task`; `PRECONDITIONS.md` gains a "Dependency preconditions" section.
- #10: `hspec doctor` fully owns per-repo `morpheus init`; verifies install and runs init when not ready; refuses full-rebuild bootstrap; analyst can assume `status:ready` unconditionally.
- #11: Decision #4 superseded — responsibility migrates entirely to doctor; agent assumes `status:ready`.
- #12: `codebase-analyst` model = `sonnet`.
- #13: `codebase-analyst` body language = en-US.
- #14: Post-mutation index freshness handled by `hspec commit run` auto-invoking `morpheus sync` after every successful commit (single choke point).

**Glossary deltas (CONTEXT.md):** no CONTEXT.md changes in this task — terminology landed inside ADR-0001 and PRECONDITIONS.md instead.
**ADRs created:** `docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md`.
**Open-for-planner items deferred:** 6 (see `FINDINGS.md §4`).

## 3. Planning phase

**Decisions locked:** 0 explicitly tagged `phase=planning` in `decisions.json` — the planning loop's outputs landed as PLAN.md content per phase plus ROADMAP.md, not as new decision records.
**Plan mode:** multi-phase (3 phases — see `ROADMAP.md`).
**Iterations to PASS:**

- Phase 01 (`doctor-gate-and-sync-invariant`): **iter-1 PASS** on both judges. No issues raised.
- Phase 02 (`codebase-analyst-agent`): **iter-1 PASS** on both judges. No issues raised.
- Phase 03 (`caller-integration`): **iter-1 PASS** on both judges with one *minor* scope-boundary note from `plan-alignment-judge` (T-01 introduces `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`, technically outside decision #8's literal "1 novo + 8 modificados" count — but sanctioned by `FINDINGS.md §4 bullet 3` as planner discretion on snippet shape). **iter-2 PASS** on both judges: PLAN.md added an explicit `<notes>` block titled "AUTHORING-AFFORDANCE RATIONALE" inside T-01 explaining why the shared snippet is non-behavioral and citing the FINDINGS sanction. The minor was therefore neutralized rather than substantive; iter-2 confirmed the rationale.

**Open-for-planner items resolved vs. still open:**

| §4 item | Resolved in phase | Notes |
|---|---|---|
| 1. Body of `codebase-analyst.md` | Phase 02 (T-P2-01..04) | sonnet, en-US, Morpheus-first playbook + fallback + workflow + anti-patterns. |
| 2. Delegate waypoints in 4 broad skills | Phase 03 (T-P3-02..04) | anchors cited per-skill in iter-2 alignment notes. |
| 3. Shape of direct-CLI block | Phase 03 (T-P3-01) | shared snippet at `agents/shared/MORPHEUS-DIRECT-CLI.md`. |
| 4. `morpheus sync` failure-mode policy | Phase 01 (T-03) | best-effort with stderr warning; non-blocking. |
| 5. `lib/cmd-doctor.sh` layout | Phase 01 (T-01) | pure script, in-file helpers. |
| 6. Test coverage strategy | Phase 01 (T-06, T-07) | dedicated bats-style scripts per surface. |

All six items resolved; none still open.

## 4. Implementation phase

**Decisions locked:** 0 (no implementation-phase decisions recorded in `decisions.json`).
**Waves executed:**

- Phase 01 — 3 waves over 7 tasks (executor = claude, legacy sequential-on-main lane):
  - W1: T-01 (`cmd-doctor.sh`), T-03 (commit hook).
  - W2: T-02 (dispatcher registration), T-07 (`test_commit_morpheus_sync.sh`).
  - W3: T-04 (`PRECONDITIONS.md`), T-05 (README callout), T-06 (`test_cmd_doctor.sh`).
- Phase 02 — 4 sequential single-file commits (T-P2-01..T-P2-04) authoring `plugins/engineering/agents/codebase-analyst.md`.
- Phase 03 — 2 waves over 8 tasks:
  - W1: T-P3-01 (shared snippet), T-P3-02 (grill delegate), T-P3-03 (create-plan delegate), T-P3-04 (implement+audit bundled delegate).
  - W2: T-P3-05 (`plan-builder`), T-P3-06 (`plan-decomposer` — also added Bash to frontmatter), T-P3-07 (`plan-vs-code-verifier`), T-P3-08 (`debriefing-code-judge`).

**Verifier findings:** No deviations escalated to the user. Two minor verifier-criteria flaws were recorded in `IMPLEMENTATION.md` for the auditor — both are verification-regex bugs, not implementation flaws:

1. Phase 02/T-04 workflow-section step-count check uses `awk '/^## Workflow$/,/^## /'` whose range stops on the start pattern itself — grep returns 0 despite six numbered workflow steps being present.
2. Phase 02/T-04 forbidden-instruction regex `(run|invoke|execute) [^.]*morpheus (init|bootstrap|sync)` matches negative prohibitions (e.g., "you never run morpheus init") — false positive on prohibitions, not on instructions.

Spirit of the plan was met in both cases; neither was promoted to major.

**Commits:** see git log block in §5 inputs. 19 atomic per-task commits via `hspec commit run --stage implement-plan` plus 1 closing `chore(morpheus): fechar implementação do plano` (`0361a5e`) that mutated only state.json, IMPLEMENTATION.md, and `.commit-bodies/implementation.md` — no production code.

## 5. Causal trace

Mapping (one line per plan task, code → task → decision → intent):

- `plugins/engineering/lib/cmd-doctor.sh:1-162` → T-01 (phase 01) → grill #9, #10 → intent "encapsulate Morpheus so callers stay simple" (gate the dependency).
- `plugins/engineering/bin/hspec:5` → T-02 (phase 01) → grill #9 → intent "make doctor a first-class hspec verb".
- `plugins/engineering/scripts/commit-task-impl.sh:1-16` → T-03 (phase 01) → grill #14 → intent "keep Morpheus index fresh without burdening callers".
- `plugins/engineering/shared/PRECONDITIONS.md:25-55` → T-04 (phase 01) → grill #9 → intent "make Morpheus a hard requirement of hspec" (ADR-0001).
- `plugins/engineering/README.md` (callout) → T-05 (phase 01) → grill #8 → intent "broadcast the new hard dependency".
- `plugins/engineering/scripts/test_cmd_doctor.sh:1-210` → T-06 (phase 01) → grill #9, #10 → intent "lock the gate behavior under tests".
- `plugins/engineering/scripts/test_commit_morpheus_sync.sh:1-180` → T-07 (phase 01) → grill #14 → intent "lock the post-commit sync invariant".
- `plugins/engineering/agents/codebase-analyst.md` (frontmatter + scaffold) → T-P2-01 (phase 02) → grill #5, #6, #12, #13 → intent "create the canonical analyst subagent".
- `plugins/engineering/agents/codebase-analyst.md` (Morpheus playbook) → T-P2-02 (phase 02) → grill #1, #3 → intent "exploit Morpheus CLI fully".
- `plugins/engineering/agents/codebase-analyst.md` (fallback + output contract) → T-P2-03 (phase 02) → grill #2, #3 → intent "Explore-parity output with safe fallback".
- `plugins/engineering/agents/codebase-analyst.md` (workflow + anti-patterns) → T-P2-04 (phase 02) → grill #1, #11 → intent "make the agent self-driving and gate-aware".
- `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md:1-37` → T-P3-01 (phase 03) → grill #7, #11 → intent "single source of truth for direct-CLI rubric across narrow agents".
- `plugins/engineering/skills/hspec-grill/SKILL.md:151` → T-P3-02 (phase 03) → grill #7 → intent "broad skills delegate to analyst".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` (`## Inputs to load`) → T-P3-03 (phase 03) → grill #7 → intent "broad skills delegate to analyst".
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (`## Inputs to load`) and `plugins/engineering/skills/hspec-audit/SKILL.md` (`## Step 1`) → T-P3-04 (phase 03) → grill #7 → intent "broad skills delegate to analyst".
- `plugins/engineering/agents/plan-builder.md:+4` → T-P3-05 (phase 03) → grill #7 → intent "narrow agents call Morpheus directly".
- `plugins/engineering/agents/plan-decomposer.md:+11` (incl. Bash tool in frontmatter) → T-P3-06 (phase 03) → grill #3, #7 → intent "narrow agents call Morpheus directly with required tool".
- `plugins/engineering/agents/plan-vs-code-verifier.md:+4` → T-P3-07 (phase 03) → grill #7 → intent "narrow agents call Morpheus directly".
- `plugins/engineering/agents/debriefing-code-judge.md:+2` → T-P3-08 (phase 03) → grill #7 → intent "narrow agents call Morpheus directly".

**Chain breaks identified:** 0

*Nenhum chain break identificado.*

Notes on candidates considered and dismissed:

- **`plugins/engineering/skills/hspec-new-task/SKILL.md` not in diff stat.** FINDINGS.md and several decisions imply hspec-new-task should invoke the doctor preamble. Inspection of the file confirms it does not contain a direct `hspec doctor` call. However, the planner deliberately omitted a Phase 03 edit because the file already required-reads `plugins/engineering/shared/PRECONDITIONS.md` (line 11 of the SKILL.md), and Phase 01/T-04 placed the binding "doctor gate" contract inside that PRECONDITIONS.md (lines 36-55). The iter-1 alignment.json for Phase 03 explicitly records: *"hspec-new-task is intentionally not touched (FINDINGS §1 says Phase 01 wired the doctor preamble via the shared PRECONDITIONS.md block, so hspec-new-task no longer needs a Phase 03 edit)."* The dependency contract is reachable transitively — not a chain break, but worth surfacing as a design-time trade-off for future maintainers.
- **Grill decision #4 superseded by #11.** Decision-to-code chain still complete: #11 redirects responsibility to `hspec doctor`, which is fully implemented by T-01 (`cmd-doctor.sh`). Recorded as a normal supersession, not a chain break.

## 6. Debrief summary

Delivery matches the original intent. The codebase-analyst subagent now exists at `plugins/engineering/agents/codebase-analyst.md` (sonnet, en-US, Morpheus-first), the `hspec doctor` dependency gate enforces both Morpheus invariants before any stage skill runs, and `hspec commit run` keeps the Morpheus index fresh as a single choke point. Broad orchestrator skills (grill, create-plan, implement-plan, audit) delegate exploratory lookups to the analyst; narrow agents (plan-builder, plan-decomposer, plan-vs-code-verifier, debriefing-code-judge) call Morpheus directly with the shared rubric. ADR-0001 records the hard-requirement decision so the contract is durable.

Surprises were small. The shared `MORPHEUS-DIRECT-CLI.md` snippet was a planner-time judgement call against a strict reading of decision #8 ("1 new + 8 modified") — the iter-2 alignment loop documented the rationale (drift prevention; user preference for rigid standards) and the file was accepted as a non-behavioral authoring affordance. The two minor verifier-regex mismatches in Phase 02/T-04 (over-strict awk range; over-greedy forbidden-instruction grep) are flaws in verification criteria rather than implementation. The hspec-new-task SKILL.md path to the doctor gate is transitive (through `PRECONDITIONS.md`) rather than a direct call — worth keeping in mind if a future task tightens that contract.

Lessons for future tasks: (a) when planners legitimately extend the literal scope from a decision, the AUTHORING-AFFORDANCE-style `<notes>` block is a clean way to land it without triggering chain-break alarms; (b) verification regexes should be unit-tested against both positive and negative phrasing before being adopted as plan acceptance criteria; (c) hard-requirement decisions like ADR-0001 should ride alongside the gate code that enforces them so the audit trail is colocated. The companion `DEBRIEFING.md` (pt-BR, dev-to-dev voice) will cover the same shipment for a PR-reviewer audience: what changed, what to look for during review, why the shared snippet exists, and the two known verifier-regex quirks the next auditor can refine.
