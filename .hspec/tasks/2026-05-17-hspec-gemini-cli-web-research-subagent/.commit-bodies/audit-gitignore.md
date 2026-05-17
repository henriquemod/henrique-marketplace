# audit (cont): ignore session-local capability marker

## Outcome
Adds `.gitignore` so the host-local capability gate (`.claude/agent-runtime`) and worktree scratch (`.claude/worktrees/`) do not leak into the working tree state and block hspec lifecycle finalization. Unblocks `assert-clean-tree.sh` after the AUDIT.md/DEBRIEFING.md commit.

## Decisions revisited
- None.

## Verification trail
- `assert-clean-tree.sh`: blocked on untracked `.claude/agent-runtime` → unblocked after `.gitignore` is committed.

## Follow-ups (optional)
- None.
