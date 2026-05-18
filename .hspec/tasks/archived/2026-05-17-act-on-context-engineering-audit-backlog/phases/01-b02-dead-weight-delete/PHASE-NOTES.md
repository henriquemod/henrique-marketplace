# Phase 01 — Notes

Closing notes for Phase 01 (B-02 dead-weight delete). Records cross-finding
overlaps with §5 (cross-skill) findings whose dead-weight aspect was absorbed
by this phase but whose additive recommendations are deferred to later phases
per the locked plan in `ROADMAP.md`.

## F-XS-07 — overlap with F-DW-13 (dead `pr-review` stage)

F-XS-07 recommends adding an explicit per-stage Conventional-Commits type
whitelist to `commit-task.sh`. The dead-weight intersection that B-02 nominally
owned was the `pr-review` entry in the stage list of `commit-task.sh` — that
intersection was **handled by T-13**, which discovered the stage is live
(consumed by `hspec-pr-comments-review`) and recorded the finding as a false
positive in `FALSE-POSITIVES.md`. There is nothing dead to delete; the
dead-stage aspect of F-XS-07 is closed (absorbed by T-13's false-positive
record).

The remainder of F-XS-07 — the additive per-stage type whitelist — is
**deferred to phase B-01 (`02-b01-reconcile-stage-chain`)**, which is the
locked owner of stage-chain reconciliation work.

## F-XS-08 — overlap with F-DW-12 (legacy worktree stages)

F-XS-08 recommends extending `hspec-state.sh:legal_transitions` with a parallel
`post_transition_commit_required` boolean column to make commit-stage coupling
explicit in the state machine table. The dead-weight intersection that B-02
owns is the legacy worktree stage chain in `hspec-state.sh` — the legacy
stages `dispatched | executor-finished-verifier-pending | verifier-passed |
verifier-flagged-minor | verifier-flagged-major` were **absorbed by T-12**,
which deleted them along with the permissive transition branch that routed
them.

The remainder of F-XS-08 — the additive `post_transition_commit_required`
schema column — is **deferred to phase B-01
(`02-b01-reconcile-stage-chain`)**, which is the locked owner of stage-chain
reconciliation work.
