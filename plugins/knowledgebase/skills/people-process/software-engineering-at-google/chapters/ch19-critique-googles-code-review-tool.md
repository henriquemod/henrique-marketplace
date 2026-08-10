# Chapter 19: Critique: Google's Code Review Tool

## Core Idea
A well-defined review process is only half the code-review story — tooling is the other half. Critique succeeds by staying opinionated and simple, integrating tightly with every other developer tool, and encoding trust into its mechanics: a tool can enhance trust and communication, but never replace them.

## Frameworks Introduced
- **Critique's four guiding principles**: Simplicity, Foundation of trust, Generic communication, Workflow integration.
  - When to use: designing or selecting any code review tooling.
  - How: keep the UI fast and choice-free (Simplicity); empower rather than gate — e.g., trust authors to address minor comments without a re-review phase, keep all changes openly viewable (Trust); prefer free-form comments and suggested edits over complicated protocols in the data model (Generic communication); link out to editor, code search, test results, and release tools rather than building a monolithic "Code Central" (Workflow integration).
  - Why it works / failure mode: simplicity had the most impact — many appealing features were rejected because they'd complicate the model for a small set of users. Failure mode: embedding everything sacrifices the core review experience; communication problems are rarely solved through tooling.
- **The six-stage code review flow**: Create → Request review → Comment → Modify & reply → Approve → Commit.
  - When to use: as the canonical precommit review loop to support in any tool.
  - How: (1) author uploads a snapshot, which triggers automatic analyzers, and reviews their own diff as a reviewer would; (2) author mails the change to reviewers (tool suggests them); (3) reviewers draft comments and publish them atomically as one complete thought — anyone may drive-by comment; (4) author uploads new snapshots, addresses all unresolved comments, and both sides can diff any snapshot pair; (5) reviewers grant LGTM/Approval; (6) one-button commit, gated by presubmits. Escape hatches exist: reviewer un-assignment, postponement, and emergency force-commit with post-hoc review.
- **The three-part scoring model**: LGTM + Approval + unresolved-comment count.
  - When to use: designing change-gating rules that keep velocity high while enforcing standards.
  - How: LGTM = "I reviewed this; it meets our standards, OK to commit after addressing unresolved comments"; Approval = "as a gatekeeper, I allow this into the codebase"; commit requires ≥1 LGTM, sufficient approvals, and zero unresolved comments. LGTM/Approval are hard requirements only reviewers grant (and can revoke); unresolved comments are soft — the author may resolve them by replying. Every change needs an LGTM regardless of approvals, guaranteeing two pairs of eyes.
  - Why it works / failure mode: ratings are always positive — Critique deliberately dropped "Needs More Work" and "LGTM++" — so reviewers cannot thumbs-down without tying negative feedback to something specific and fixable. No repeated LGTMs after small edits: trusting authors saves round-trips, especially across time zones.
- **The attention set ("whose turn" feature)**: each change tracks the set of people it is currently blocked on, rendered in bold; it's always at least one person's turn.
  - When to use: any multi-reviewer workflow where "who acts next?" is ambiguous.
  - How: the tool updates the set automatically on comment publication; users can manage it manually; the dashboard's default first section is "changes needing your attention." Before this feature existed, people resolved turn-taking by chat; afterward, "how did we get along without this?"

## Key Concepts
- **Snapshot**: an uploaded patch at a point in time; each upload triggers analyzers, and any two snapshots can be diffed.
- **Unresolved vs. resolved comments**: unresolved comments are crucial and must be acted on; resolved ones are optional/informational; "Done" and "Ack" buttons resolve threads cheaply.
- **Presubmits**: precommit hooks run at review-request and commit time (not per snapshot, since tests are expensive) — adding email lists, running test suites, enforcing code/description invariants; failures block sending or committing.
- **Analyzer chips**: per-analyzer status summaries on the change page (red for highlighted findings, yellow in progress, gray otherwise); actionability is deliberately binary, and findings can carry one-click-applyable fix suggestions.
- **"Please fix"**: a reviewer button that turns an analyzer finding into an unresolved comment — humans, not analyzers, decide what blocks a change.
- **GwsQ**: team review aliases that assign a specific reviewer from a configured group, distributing load and handling vacations.
- **Reviewer selection utility**: proposes a sufficient approving set using code ownership, familiarity (recent changes), availability/time zone, and GwsQ config.
- **Changelist Search**: the index over the latest state of all pre- and post-submit changes at Google, powering customizable regex-queryable dashboards.
- **Change archaeology**: browsing committed changes' comments and evolution to understand why decisions were made; supports post-commit comments and rollback tracking.
- **Gerrit**: the open source, Git-integrated review tool used by Google teams outside the monorepo (Chrome, Android); same commit-at-a-time model, plus stacked commits, fine-grained permissions, plug-ins, and a configurable scoring system with a –2 veto.

## Mental Models
- Think of review as turn-based: the tool's job is to make whose turn it is unambiguous and to notify without disrupting flow.
- Think of the author's first reviewer as the author: showing them their own diff plus analyzer results as reviewers will see it prevents misunderstandings before review starts.
- Use "hard vs. soft requirements" to encode trust: gatekeeping (LGTM/Approval) stays with reviewers; resolution of comments stays with the author.
- Optimize the diff above all: understanding the change is the core of review, so invest in intraline diffing, move detection, cross-references, whitespace knobs, artifact diffs (even screenshots), fast loading, and keyboard navigation.

## Anti-patterns
- **Building a do-everything "Code Central" tool**: Google considered and rejected it; favor links to specialized tools over embedding, keeping review the primary focus.
- **Negative-only ratings ("Needs More Work")**: allows contentless thumbs-downs; requiring negativity to live in specific unresolved comments keeps feedback actionable and the culture healthy.
- **Requiring re-review of every minor edit**: repeated LGTMs waste time and signal distrust; after a change is mostly good, trust the author.
- **Complicated comment protocols in the data model**: humans miscommunicate regardless; keep commenting generic and let people spell things out.
- **Letting analyzers auto-block changes**: findings inform; reviewers escalate via "Please fix" — actionability stays a human, binary decision.

## Worked Example
The linter-finding round-trip shows the "two clicks to fixed" design: an author uploads a snapshot; a linter analyzer detects trailing spaces and its chip appears under the change description. From the chip, one click takes the author to the offending diff line; the finding includes a fix suggestion, so one click previews the removal and another applies it to the change — no local checkout, no context switch. If the author misses it, a reviewer clicking "Please fix" converts the finding into an unresolved comment, which then blocks commit until addressed. The same machinery scales up: scoring panel shows who LGTM'ed, which approvals remain and why, and open-comment count, so the author always knows exactly what stands between them and the green "ready to commit" header — then commits with a button instead of dropping to a command line.

## Key Takeaways
1. Trust and communication are the core of code review; invest in tooling that reinforces them (open visibility, positive-only ratings, soft comment resolution) rather than trying to replace them.
2. Integrate tightly but link, don't absorb: one-click paths to editor, code search, coverage, and release state — with review as the focused center.
3. Small workflow features compound: the attention set, "Done"/"Ack" shortcuts, atomic comment publishing, and a needs-your-attention dashboard each cut real friction.
4. Gate commits on ≥1 LGTM + required approvals + zero unresolved comments; keep hard requirements few and everything else trust-based.
5. Run cheap analyzers on every snapshot and expensive tests only at presubmit; surface quick results before slow ones finish so humans review pre-cleaned code.
6. The tool is on the critical path to committing: it must load fast, handle huge changes (LSCs touching thousands of files), and scale reviewer-finding beyond what humans can track.

## Connects To
- **Ch 9 (Code Review)**: this chapter is the tooling counterpart to Ch 9's process and cultural norms (LGTM, small changes, readability).
- **Ch 16 (Version Control)**: Piper and cloud-hosted FUSE workspaces are what make tight tool integration and web-based snapshot diffs possible.
- **Ch 17 (Code Search)**: Kythe cross-references power diff navigation; change history is browsable from Code Search.
- **Ch 20 (Static Analysis)**: Tricorder analyzers feed the chips, findings, and fix suggestions in every review.
- **Ch 22 (Large-Scale Changes)**: reviewer-finding and dashboard customization matter most for LSC global reviewers.
- **Gerrit**: the open source embodiment of the same commit-per-review model for Git-based projects.
