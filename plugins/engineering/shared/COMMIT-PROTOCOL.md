# COMMIT-PROTOCOL — canonical hspec commit ceremony

Single source of truth for the commit ceremony repeated across every
hspec stage skill. Skills MUST cite this file with a one-line pointer
rather than restating the recipe inline.

Per-transition obligations (which stage transitions are expected to
produce a closing commit) are registered in
[POST-TRANSITION-COMMITS.md](POST-TRANSITION-COMMITS.md); `hspec state
transition` reads that register to emit a non-fatal `commit_required`
warning when applicable.

## Invocation

The canonical SDK invocation for every hspec stage commit is:

```bash
git add <paths>
hspec commit run \
  --stage <stage> \
  --subject "<type>(<thematic-scope>): <thematic-description>" \
  --body-file .hspec/tasks/<slug>/.commit-bodies/<stage>.md
```

Followed by the truly-final clean-tree assertion:

```bash
hspec tree assert-clean
```

The body is sourced from `.hspec/tasks/<slug>/.commit-bodies/<stage>.md`
when present (preferred). An inline `--body "..."` override is permitted
when no on-disk body is needed; do NOT pass both `--body` and
`--body-file`. The contract is 0-3 prose bullets: no H2 headings, no
filename bullets, no PASS/FAIL checklists.

The files to commit MUST already be staged before `hspec commit run`.
The SDK does not auto-stage and does not inject type/slug/prefixes into
the header. If the index is empty, `hspec commit run` exits `24` with a
pedagogical "stage files first" diagnostic.

As of phase 06 (B-05 / T-17), the legacy deprecation shims
(`commit-task.sh`, `assert-clean-tree.sh`, and seven peers) have been
deleted per decision D7. Skills MUST cite the SDK form
(`hspec commit run`, `hspec tree assert-clean`); the historical shim
names survive only in archived task artifacts under
`.hspec/tasks/archived/`.

If the SDK invocation exits non-zero, relay its diagnostic output to the
user — scripts emit en-US; translate when surfacing it to the user (see
[LANGUAGE-POLICY.md](LANGUAGE-POLICY.md)). Correct the invocation and
re-run. Do NOT fall back to `git add` + `git commit`.

## Hard rules

- **Never run `git commit` directly during an hspec stage.** Every stage
  commit goes through `hspec commit run`. The SDK owns stage-aware body
  validation, slug leak checks, and subject normalization.
- **Never bypass `--stage` gating.** The stage flag drives default type,
  default body-file lookup, and body validation. Omitting it is a usage
  error (exit 2).
- **Always stage the exact files before invoking the SDK.** `hspec commit run`
  commits only what is already in the index; it does not auto-stage and
  it exits `24` when nothing is staged.
- **Never run `git commit --amend` to fix a per-stage commit.** Re-run
  `hspec commit run` after fixing the underlying problem, or open a
  follow-up task.
- **Never run `git commit` after the SDK's clean-tree assertion fails.**
  Diagnose residue first; commit nothing on top of dirty state.

## Stages (canonical enum)

The stage enum is owned by the SDK. The runtime source is the case
statement in `commit-task-impl.sh`; `hspec state stages` will expose it
as a subcommand in a future phase. Drift between the SDK enum and any
skill that enumerates peers is resolved in favor of the SDK.

| Stage             | One-line description                                                       |
|-------------------|----------------------------------------------------------------------------|
| `new-task`        | Initial task scaffolding committed by `hspec-new-task`.                    |
| `grill`           | Decisions + FINDINGS commit at end of `hspec-grill`.                       |
| `create-plan`     | Synonym for `plan`; used by `hspec-create-plan`'s terminal commit.         |
| `plan`            | PLAN.md commit at end of plan generation (multi-phase or single-plan).     |
| `implement-plan`  | Per-task commits during `hspec-implement-plan` execution and its close.    |
| `implement`       | Legacy synonym for `implement-plan` (still accepted).                      |
| `audit`           | AUDIT.md + DEBRIEFING.md commit at end of `hspec-audit`.                   |
| `debrief`         | Synonym for `audit` (still accepted).                                      |
| `archive`         | Archive commit moving the task to `.hspec/tasks/archived/` (uses --slug).  |
| `update-ticket`   | Jira-comment commit emitted by `hspec-update-ticket`.                      |
| `pr-review`       | Resolution commits emitted by `hspec-pr-comments-review`.                  |
| `nuke`            | Destructive teardown commit emitted by `hspec-nuke`.                       |
| `open-ticket`     | Folder-rename commit emitted by `hspec-open-ticket` after Jira creation.   |

Skills MUST NOT restate this list. Pass `--stage <X>` with the single
stage relevant to the skill; do not enumerate peers as documentation.

The per-stage Conventional-Commit `--type` whitelist enforced by
`hspec commit` lives in
[shared/COMMIT-TYPES.md](COMMIT-TYPES.md).

## Worktree stage transitions (canonical chain)

When `use_worktrees=true`, the implementation skill tracks each
per-task executor through this canonical chain in
`.hspec/tasks/<slug>/state.json` under `implementation.worktrees[]`:

```
dispatched
  → executor-finished-verifier-pending
  → verifier-passed | verifier-flagged-minor | verifier-flagged-major
  → committed
  → merged
```

Failure terminals: `failed` (verifier or merge gave up) and
`blocked_on_rebase_conflict` (executor wrote
`<worktree-root>/.hspec-rebase-conflict.json` and exited non-zero; the
orchestrator preserved the worktree for forensics).

This chain is more granular than an earlier script-side chain
(`spawned → committed → rebased → merged → removed`) that the legacy
`hspec-state.sh` once documented before being deleted in phase 06
(T-17, D7). The implement-plan chain is canonical because it matches
the actual subagent lifecycle. The legacy chain is preserved here only
as a cross-reference; the live SDK source of worktree stage rules is
`scripts/hspec-state-impl.sh`.

The legal transitions out of each stage are enforced by
`hspec state set-worktree-stage`; never mutate the worktrees array
directly.

## Forbidden patterns

The forbidden-subject and forbidden-body anti-pattern catalogue lives
in `plugins/engineering/shared/COMMIT-FORBIDDEN.md`. Skills MUST cite
that companion rather than restating the list inline.

## Provenance

This document resolves the following findings from the
`2026-05-17-context-engineering` audit
(`docs/hspec/audits/2026-05-17-context-engineering.md`):

- **F-DUP-01** — Commit-protocol recipe replicated across six stage
  skills. Sources reconciled here: `hspec-grill/SKILL.md:61-109`,
  `hspec-create-plan/SKILL.md:235-313`, `hspec-audit/SKILL.md:172-223`,
  `hspec-implement-plan/SKILL.md:321-368,480-516`,
  `hspec-update-ticket/SKILL.md:200-252`, `hspec-new-task/SKILL.md`
  (terminal commit step). Tie-breaker: most recent unambiguous wording
  in the file with the longest stage chain — `hspec-implement-plan`
  wins for the worktree section, `hspec-grill` wins for the invocation
  block (clearest example wording with both file-body and inline-body
  variants spelled out).
- **F-DUP-07** — Stage list duplicated inside the legacy `commit-task`
  script and asserted from consuming skills. Canonical location is the
  SDK enum documented in the "Stages" section above; the runtime source
  is `scripts/commit-task-impl.sh`.
- **F-DUP-09** — Worktree stage enum drift between the legacy
  `hspec-state` script (`spawned → committed → rebased → merged →
  removed`) and `hspec-implement-plan/SKILL.md:232-245,301-311`
  (`dispatched → executor-finished-verifier-pending → ...`). Picked
  the implement-plan chain as canonical per the rationale above; the
  script-side chain is preserved only as a cross-reference.
