# comment-guardrails

Keeps code comments earning their lines.

An agent writing code writes comments at a rate no human would, and every one of them becomes context the next agent reads and imitates. The loop ends in a codebase that is more commentary than code. This plugin breaks the loop at three points: before a comment is written, immediately after, and long after it merged.

## What it does

| Piece | When | What |
| --- | --- | --- |
| `SessionStart` hook | Every session, including resume and compact | Injects a short rule plus a pointer to the full standard. Progressive disclosure — the standard is read only when a comment is actually in play |
| `Stop` / `SubagentStop` hook | Only on turns that added comment lines | Blocks the turn, forces keep/rewrite/delete, then requires a proxy close: original outcome + comment lines + pending user actions. Silent otherwise |
| `/comment-review` | On demand | Reviews the comments in a diff, branch, PR, or path. Findings only |
| `/comment-audit` | On demand | Repo-wide sweep for comment debt, ranked by cost to a future reader |

The standard itself is [`standards/comment-standard.md`](./standards/comment-standard.md), with docblock rules for PHP, TypeScript and Python in [`standards/languages.md`](./standards/languages.md).

## The stance

**No comment is ever mandatory.** Not on classes, not on public methods. A comment has to earn its line by passing both halves of the earning test: it says something the code cannot, *and* a reader of the adjacent code could not have written it themselves.

That is deliberately not Ousterhout's position — he argues for commenting every class, method and variable. The rule kept from him is the one that does the work: comments must sit at a *different level of detail* than the code, and anything a reader could derive from the code beside it is noise. In the largest labelled study of inline comments, that single defect — "obvious" — accounted for 30.8% of all comments.

## The reference rule

The rule this plugin exists for. A comment may reference only what a future reader can resolve from the merged repository or a durable external system.

Spec task IDs, phase numbers, plan filenames and "as requested" all fail. They are written while a spec is open and become dangling pointers the moment the branch merges without it — sending the next reader, human or agent, hunting for context that does not exist.

**The merge test:** this branch merges, the spec folder is gone. Does the reference still resolve?

Allowed: identifiers in the code · Jira ticket IDs · GitHub issue and PR links · documentation URLs · commit SHAs.

## Install

```
/plugin install comment-guardrails@henrique-plugins
```

Requires `sh`, `git` and `grep`. The hooks no-op outside a git repository.

## How the Stop gate decides

It counts comment lines present in the working tree but absent from the session base commit — tracked modifications plus new files — and compares against a baseline recorded at session start. Only a net increase triggers a review, so uncommitted work that predates the session never fires it.

Prose/config paths are excluded (`*.md`, `*.mdx`, `*.markdown`, `*.txt`, `*.yaml`, `*.yml`, `*.rst`, `*.adoc`, `*.env`, `*.env.*`): their `#` / `*` / `<!--` markers match the same patterns as real comments and would otherwise fire on every spec or config edit.

Two independent loop guards, because a Stop hook that blocks forever burns a session: the `stop_hook_active` flag, and a marker that stores the count at block time so a continuation that adds still more comments cannot silently raise the baseline.

When the gate fires, the forced continuation must end with a **proxy close** — a short outcome of the original task, the comment verdicts, and any pending user actions — so the user does not have to scroll up past the review.

The count is a gate signal, not a linter. A false positive costs one extra review pass.

Hooks target Claude Code events (`SessionStart`, `Stop`, `SubagentStop`). Skills still load wherever the host discovers them.

## Interoperation

- **ponytail** — `ponytail:` markers are explicitly protected. They name a deliberate ceiling and its upgrade path, which is exactly the rationale a comment is for.
- **gh-communication** — `/comment-review` finds; that skill posts. It owns the Conventional Comments labels and the show-before-posting rule.
