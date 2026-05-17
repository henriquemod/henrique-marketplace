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
