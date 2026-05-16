# AUDIT: 2026-05-16-fix-synthetic-verdict-message-field-to-problem

**Audited:** 2026-05-16
**Status:** auditing
**Commits:** 4 (range: e4b57ee..41a82ec)

## 1. Intent

> pra fix cirúrgico "message"→"problem"

Goal: align the live verdict `issues[].message` field documented in two hspec engineering files with the canonical `issues[].problem` field enforced by `plugins/engineering/scripts/validate-verdict.sh` (exit 14 on deviation), so the synthetic-REVISE gate and a spec-compliant feasibility verdict are no longer rejected by downstream validation.

Scope per TASK.md: in/out lists deferred to grill.

## 2. Grill phase

**Decisions locked:** 2 (see decisions.json, phase=grill)

- #1: Fix two live offenders — `plugins/engineering/skills/hspec-create-plan/SKILL.md:119` and `plugins/engineering/agents/plan-feasibility-judge.md:78`. Rejected the narrower alternative (SKILL.md only) because the judge contract carries the same latent bug.
- #2: Do not add a smoke test. Existing fixtures already cover valid/invalid shape; the gate fails loudly (exit 14) on regression. Cost > marginal benefit.

**Glossary deltas (CONTEXT.md):** no changes (CONTEXT.md not maintained for this task).

**ADRs created:** no ADRs created.

**Open-for-planner items deferred:** 0 — FINDINGS.md "Open-for-planner" section enumerated exact renames and verification, not deferrals.

## 3. Planning phase

**Decisions locked:** 0 (see decisions.json, phase=planning — none recorded)

**Plan mode:** single-phase, 3 tasks (T-01, T-02 parallel; T-03 dependent sweep).

**Iterations to PASS:** 1 of max 3. Both feasibility and alignment judges returned `PASS` on iter-1.

**Open-for-planner items resolved vs. still open:** all resolved — both rename targets and the repo-wide verification check made it into plan tasks T-01/T-02/T-03.

## 4. Implementation phase

**Decisions locked:** 0 (see decisions.json, phase=implementation — none recorded)

**Waves executed:** 2

- Wave 1 (parallel): T-01, T-02 — surgical key renames in two files.
- Wave 2: T-03 — repo-wide sweep, no file modifications.

**Verifier findings:** T-01 `severity: none`; T-02 `severity: none`; T-03 verified zero `"message"` hits in `plugins/engineering/` and canonical files untouched.

**Commits:**

```
e4b57ee T-01 — Rename message to problem in hspec-create-plan SKILL.md synthetic-REVISE example
fbf4dd5 T-02 — Rename message to problem in plan-feasibility-judge output contract
d3bbcc4 T-03 — Repo-wide audit confirms no stray verdict message keys remain
41a82ec IMPLEMENTATION.md — wave summary
```

## 5. Causal trace

- `plugins/engineering/skills/hspec-create-plan/SKILL.md:119` (`"message"` → `"problem"`) → task T-01 → grill decision #1 → intent "fix cirúrgico message→problem" (synthetic-REVISE gate emitted shape).
- `plugins/engineering/agents/plan-feasibility-judge.md:78` (`"message"` → `"problem"`) → task T-02 → grill decision #1 → intent (judge output contract carrying the same latent bug; surfaced during grill, not in the original intent paragraph).
- T-03 (sweep) → grill decisions #1 + #2 → intent. Produced no diff; commit `d3bbcc4` is empty for audit-trail continuity per IMPLEMENTATION.md.

**Chain breaks identified:** 1

- **Intent unfulfilled (partial, then expanded):** TASK.md intent named `plugins/engineering/agents/plan-builder.md` as a suspected offender. Grill investigation (FINDINGS.md, paragraph 3) confirmed `plan-builder.md` does **not** carry the wrong shape — the reference there is to the gate, not to the verdict body. The grill correctly closed this thread without code change. No code without decision; no plan task without code (T-03 producing no diff is the planned/expected outcome of a guard task, not a verifier false positive).

## 6. Debrief summary

What was delivered matches what the grill scoped: two single-line key renames (`"message"` → `"problem"`) plus a verification sweep, in 4 commits across two files, with both feasibility and alignment judges passing on the first iteration.

The interesting surprise is that the original intent under-counted offenders by one and over-counted by one: `plan-builder.md` was suspected but clean; `plan-feasibility-judge.md` was not in the original list but was the more dangerous offender, because it documents the contract that *every* future feasibility verdict would have followed. The grill's expansion of scope to include the judge contract — instead of deferring it to a follow-up task — is the decision worth preserving for future tasks of this shape: when an intent surfaces a downstream-validator bug, sweep all live producers of the shape before scoping.

Lesson for future audits: a guard task that produces no diff (T-03 here) is a legitimate audit-trail artifact when paired with an empty commit, not a verifier false positive — but it needs to be called out explicitly as such, both in IMPLEMENTATION.md (done) and here (this paragraph). The bridge to DEBRIEFING.md is in pt-BR and focuses on the *why* of expanding scope past the originally-named file, since that is the most likely review question.
