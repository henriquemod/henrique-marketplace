# comment-guardrails

Keeps code comments earning their lines.

An agent writing code writes comments at a rate no human would, and every one of them becomes context the next agent reads and imitates. The loop ends in a codebase that is more commentary than code. This plugin breaks the loop at two points: before a comment is written, and long after it merged.

## What it does

| Piece | When | What |
| --- | --- | --- |
| `PreToolUse` hook | Once per session, just before the first `Write`/`Edit` | Injects a short rule plus a pointer to the full standard. A session that only reads, runs tests or answers questions never sees it |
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

Requires `sh`.

Hooks target Claude Code events (`SessionStart`, `PreToolUse`). `SessionStart` only clears the once-per-session marker; it injects nothing. Prose/config edits (`*.md`, `*.yaml`, `*.json`, `*.env` and similar) do not trigger the standard. Skills still load wherever the host discovers them.

## Interoperation

- **ponytail** — `ponytail:` markers are explicitly protected. They name a deliberate ceiling and its upgrade path, which is exactly the rationale a comment is for.
- **gh-communication** — `/comment-review` finds; that skill posts. It owns the Conventional Comments labels and the show-before-posting rule.
