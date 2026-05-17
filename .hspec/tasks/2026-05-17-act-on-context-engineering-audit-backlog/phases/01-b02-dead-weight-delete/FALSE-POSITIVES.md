# Phase 01 — False positives discovered during execution

This file records audit findings that the planner staged as in-scope dead-weight
deletes but that turned out to be live on execution. Each entry documents the
evidence and the decision to leave the code untouched.

## F-DW-13 / T-13 — `pr-review` stage in `commit-task.sh`

**Status:** false positive — code NOT modified.

**Evidence found at execution time:**

- `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:12` documents the stage usage in prose.
- `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:167` actively invokes `commit-task.sh --stage pr-review --type <fix|refactor|chore|perf>` for per-comment fix commits.
- `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:242` actively invokes `commit-task.sh --stage pr-review --type docs` for the round-closing summary.

**Decision:** F-DW-13's premise ("no consumer exists") is wrong as of 2026-05-17. The `pr-review` stage is a live, exercised path in `hspec-pr-comments-review`. Deleting the stage would break a deployed skill. The task spec for T-13 explicitly allows this exit ("If a consumer surfaces, ABORT this task and flag a scope conflict — F-DW-13 would then be a false positive").

**Follow-up:** none. F-DW-13 should be marked as a false positive in any retro of the originating context-engineering audit. No code change in this phase.

## F-DW-16 / T-16 — `--strict` flag in `research-dispatch.sh`

**Status:** false positive — code NOT modified.

**Evidence found at execution time:**

- `plugins/engineering/scripts/tests/test_research_dispatch.sh:215` exercises `bash "$DISPATCH_SH" --strict gemini "$BRIEF"` (Scenario E asserts double-miss + strict aborts).
- `plugins/engineering/scripts/tests/test_research_dispatch.sh:185, :198, :211, :219` reference the flag in scenario comments and exit-code expectations.
- `plugins/engineering/scripts/tests/research-dispatch-smoke.sh:145` conditionally appends `--strict` to dispatcher args when `STRICT=1` is set in the environment.

**Decision:** F-DW-16's premise ("no surveyed consumer passes `--strict`") was narrow — it surveyed only `web-research`, `hspec-research`, `hspec-ui-research` (the production callers). The task spec for T-16 widens the check to "across `plugins/engineering/` including skills AND other scripts"; the test harness counts under that wider net. Deleting `--strict` would break Scenario E and the strict-propagation path of the smoke test.

**Follow-up:** none beyond marking F-DW-16 as a false positive in any retro of the originating context-engineering audit. The audit could be revised to scope its consumer survey explicitly (production callers only) or to treat the test harness as a first-class consumer.

## F-DW-17 / T-17 — `--validate-only` flag in `extract-plan.sh`

**Status:** false positive — code NOT modified.

**Evidence found at execution time:**

- `plugins/engineering/agents/plan-builder.md:118-156` documents `extract-plan.sh --validate-only` as a normative validate-and-retry loop with a 3-attempt cap. The flag is part of the planner agent's contract, not just commentary.
- `plugins/engineering/skills/hspec-create-plan/SKILL.md:165` references the same invocation as part of the planner-iteration loop.
- `plugins/engineering/scripts/tests/test_extract_plan.sh:56-62` is a dedicated test asserting that `--validate-only` produces no stdout while exiting 0 — a behavioral contract being verified by CI.

**Decision:** F-DW-17's premise ("the only known consumer (`compute-waves.sh`) never uses it") is wrong. The flag has THREE non-trivial consumers: the planner agent contract (`plan-builder.md`), the planner skill prompt (`hspec-create-plan/SKILL.md`), and a dedicated test scenario. The task spec for T-17 anticipated only ONE additional consumer (the create-plan SKILL prompt) and offered to fix it in the same commit; it did NOT anticipate the planner agent file or the test fixture. Resolving all three in a single atomic commit would expand scope well beyond the F-DW-17 perimeter and pre-empt B-03/B-04 work that owns shared/-library extraction.

**Follow-up:** F-DW-17 should be marked as a false positive in any retro of the originating context-engineering audit. If a future task wants to retire `--validate-only`, it must update `plan-builder.md`, `hspec-create-plan/SKILL.md`, and `test_extract_plan.sh` together — that is a separate, larger change.
