# Plan Format

Canonical structure for `.hspec/tasks/<slug>/plan.md` (single-plan mode) or `.hspec/tasks/<slug>/phases/NN-<slug>/plan.md` (multi-phase mode). Produced by the `plan-builder` agent and audited by `plan-feasibility-judge` + `plan-alignment-judge`.

## Structure

```markdown
# PLAN: <task or phase name>

**Mode:** single-plan | multi-phase phase NN
**Generated:** YYYY-MM-DD
**Iteration:** N (of max 3)

## Summary

<2-3 sentences: what this plan accomplishes and how it traces back to TASK.md goal.>

## Pre-conditions

<Bullets. State of the codebase and prior phases this plan assumes.>

## Tasks

### T-01 — <short imperative name>

- **Description:** <one paragraph: what to build and why>
- **Files to touch:** `path/to/file1.ts`, `path/to/file2.ts`
- **Depends on:** [] | [T-XX, T-YY]
- **Verification criteria:** <one or more bullets describing how the verifier confirms this task is done correctly>
- **Notes:** <optional — call out gotchas, link to decisions.json ids, etc>

### T-02 — <next task>

...
```

## Hard rules (enforced by plan-feasibility-judge)

1. **Every task must have all six fields**: `id` (T-NN), `name`, `description`, `files_to_touch`, `depends_on`, `verification_criteria`. Missing any → REVISE.

2. **`depends_on` is mandatory** (may be empty array). Without it, the wave-based executor cannot derive execution order. Missing `depends_on` → REVISE.

3. **`depends_on` references must exist** within the same plan. Forward references and references to nonexistent tasks → REVISE.

4. **`files_to_touch` must be real paths** when referencing existing files, or new paths consistent with project conventions. Files claimed but not in the repo or in a sensible new-file location → REVISE.

5. **Task ids are sequential** (T-01, T-02, …). No gaps, no reuse across iterations.

6. **No circular dependencies** in the `depends_on` graph. Cycles → REVISE.

7. **Verification criteria are testable** — written so the `plan-vs-code-verifier` can mechanically check ("file X exports function Y", "command Z runs without error", "JSON schema includes field W"). Vague criteria ("works correctly") → REVISE.

## Alignment rules (enforced by plan-alignment-judge)

1. **No contradictions with `decisions.json`** for the same task. Plan asserting an approach that contradicts a locked grill decision → BLOCK.

2. **No contradictions with ADRs** (`docs/adr/*.md`). Plan violating an architectural decision → BLOCK.

3. **Goal coverage** — every Goal item from TASK.md must be addressable by at least one task in the plan, or explicitly listed in `Pre-conditions` as already-done. Missing goal coverage → REVISE.

4. **Open-for-planner items from FINDINGS.md** must be either resolved by the plan (with rationale visible in task descriptions) or explicitly deferred in `Summary`. Silent omission → REVISE.

5. **Suggested entry points from FINDINGS.md** should appear in `files_to_touch` for the relevant task, unless the plan has a documented reason to use different code paths.

## Multi-phase variant

When `hspec-create-plan` runs in multi-phase mode, an additional `ROADMAP.md` is written at task root:

```markdown
# ROADMAP: <task slug>

**Mode:** multi-phase | **Phases:** N

## Phase 01 — <name>

- **Goal:** <one sentence>
- **Depends on:** [] | [01, 02]
- **Status:** pending | planned | implementing | done
- **Plan file:** phases/01-<slug>/plan.md

## Phase 02 — <name>

...
```

Each phase's `plan.md` follows the structure above. Task ids restart at T-01 within each phase but are globally unique when prefixed (e.g., `phase-01:T-01`).

## Anti-patterns

- ❌ Tasks that bundle "implement and test" into one — split or make verification criteria explicit.
- ❌ Empty `depends_on` on every task when there are real dependencies — defeats parallelization.
- ❌ Tasks that describe *behavior* without specifying *files* — verifier cannot anchor what to check.
- ❌ Summary that paraphrases TASK.md instead of stating the plan's specific approach.
