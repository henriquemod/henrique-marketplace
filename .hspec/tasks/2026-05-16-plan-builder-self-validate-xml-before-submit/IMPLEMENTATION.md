# IMPLEMENTATION

## Waves

- **Wave 1** — T-01: Migrate PLAN-FORMAT.md example to CDATA-wrapped prose fields.
- **Wave 2** — T-02: Add internal validate-and-retry loop and CDATA guidance to plan-builder agent prompt.
- **Wave 3** — T-03: Insert synthetic-REVISE XML gate between save-plan and dispatch-judges in hspec-create-plan SKILL.md.

3 waves, 3 tasks. Sequential by `depends_on` chain (T-01 → T-02 → T-03).

## Deviations

None. All three tasks passed `plan-vs-code-verifier` with `severity: none`.

(Verifier on T-01 initially flagged "minor — uncommitted state". That is a misread of the orchestrator/executor contract: executors never commit; the orchestrator commits after verification. Disregarded as not a real deviation; no decisions.json entry needed.)

## Commit range

`fef3df2..6008a8a`

- `fef3df2` planning artifacts (TASK, FINDINGS, plan, decisions, plan-reviews)
- `4d05bcb` T-01
- `7fc245f` T-02
- `6008a8a` T-03
