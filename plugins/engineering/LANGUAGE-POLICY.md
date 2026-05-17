# Language Policy

Canonical authoring-language rules for every durable artifact produced by the engineering plugin. This document is itself authored in en-US per its own matrix below.

## Matrix

| Artifact | Language |
|---|---|
| `SKILL.md` files | en-US |
| `*-FORMAT.md` docs | en-US |
| Scripts (code AND stderr) | en-US |
| Commit subjects | en-US |
| `.commit-bodies/*.md` | en-US |
| `TASK.md` | en-US |
| `FINDINGS.md` | en-US |
| `PLAN.md` | en-US |
| `RESEARCH.md` | en-US |
| `UI-RESEARCH.md` | en-US |
| `AUDIT.md` | en-US |
| `decisions.json` | en-US |
| `CONTEXT.md` | en-US |
| ADRs | en-US |
| Judge verdict JSON prose fields (`notes`, `reason`) | en-US |
| `state.json` structural keys and enum values | en-US |
| `DEBRIEFING.md` | pt-BR |
| PR title and body (opened by `hspec-ship`) | pt-BR |
| Jira ticket interactions (summaries, comments, transitions) | pt-BR |
| Agent↔user chat turns | pt-BR |
| `AskUserQuestion` prompt text | pt-BR |
| `state.json` free-text fields whose canonical source is pt-BR (e.g. `jira.summary`) | pt-BR |

## Exceptions

The pt-BR rows above are explicit exceptions to the en-US default. Rationale per row:

- `DEBRIEFING.md` — human-facing PR defense doc, immediate audience is the reviewer reading the PR in pt-BR.
- PR title and body — published to GitHub for human reviewers whose working language is pt-BR.
- Jira interactions — the upstream source-of-truth (the Jira board itself) is pt-BR; mirroring keeps round-trip integrity.
- Agent↔user chat turns — direct UX between the agent and the human operator.
- `AskUserQuestion` prompt text — ephemeral chat UX read once by the human and never re-audited; same surface as the chat itself (decision #2).
- `state.json` free-text fields mirroring pt-BR sources (e.g. `jira.summary`) — canonical upstream is pt-BR.

Script stderr is en-US (decision #3); when the agent surfaces stderr to the user, the agent translates/relays it as pt-BR in chat.

## Enforcement

Prose-only. This document plus a one-line pointer at the top of every consuming `SKILL.md` and `*-FORMAT.md` is the whole enforcement mechanism for this task. No regex, language detector, or other mechanical validator is added to `commit-task.sh`, `assert-clean-tree.sh`, or any other script. Mechanical enforcement is explicitly out-of-scope and may be considered as a future task once the policy has been lived-in.

## Retroactivity

The policy applies from this task forward only. Archived `TASK.md`/`FINDINGS.md`, historical commit messages, existing ADRs, and current `CONTEXT.md` entries are not rewritten. Existing artifacts remain as archaeological snapshot; the policy gates all new authoring.
