# create-plan: 2026-05-17-revisar-enforcement-de-commits-hspec

## Plan summary

Refactor commit-task.sh and lib/hspec_commit.sh to strip framework leakage (Spec-* trailers, slug-in-scope, stage-in-text) and enforce Conventional Commits with 0-3 bullet bodies via mechanical regex; cascade matching template changes across the four hspec SKILL.md files and the test suite. Single wave-orderable plan with the validator landing first so downstream tasks (refactor, tests, template migrations) can rely on the same enforcement contract.

## Task list
- T-01: Refactor hspec_commit.sh: drop trailers, drop slug-in-subject, add body validator
- T-02: Refactor commit-task.sh: accept thematic --subject, validate body, drop legacy modes
- T-03: Update commit-task tests to the new structured-only contract
- T-04: Add a focused unit-test harness for hspec_validate_subject and hspec_validate_body
- T-05: Migrate hspec-grill SKILL.md body template to the 0-3 bullet format
- T-06: Migrate hspec-create-plan SKILL.md body template to the 0-3 bullet format
- T-07: Migrate hspec-audit SKILL.md body template to the 0-3 bullet format
- T-08: Migrate hspec-implement-plan SKILL.md body template to the 0-3 bullet format
- T-09: Cross-cutting sweep: purge residual Spec-* and slug-in-scope references across plugins/engineering

## Judge verdicts
- plan-feasibility-judge: PASS (iteration 1)
- plan-alignment-judge: PASS (iteration 1)

## Artifacts written
- .hspec/tasks/2026-05-17-revisar-enforcement-de-commits-hspec/plan.md
