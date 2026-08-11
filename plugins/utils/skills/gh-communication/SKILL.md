---
name: gh-communication
description: Standard formats for GitHub text — PR review comments, PR descriptions, issue reports, replies to review feedback — plus the API mechanics for review threads. Use when writing anything posted to GitHub. Not for performing the review itself — that is engineer pr-review-principles.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 2.0.0
---

# GitHub Communication

Fixed formats for everything written to GitHub, so output is identical in shape every time regardless of who or what produced it.

## Rule 0 — never post without showing first

Every mode in this skill ends with the same three beats:

1. **Draft** the full text.
2. **Show** it to the user, rendered as raw markdown in the terminal, with the exact command that will post it.
3. **Post** only after the user says to. No implicit consent. "Review this PR" is not permission to publish a review.

A single exception: the user explicitly said to post without asking in this conversation.

## Route

Read the one reference file whose row matches the request. Nothing else.

| Request | Go to |
| --- | --- |
| Post a review, comment on a diff, point out issues found in a PR | `references/review-comments.md` — labels, alerts, comment anatomy, review state, the batched payload |
| Write the body of a PR being opened | `references/templates.md` → PR descriptions |
| File a bug or a feature request | `references/templates.md` → Issues |
| Reply to reviewer feedback, resolve a thread, report what changed | `references/templates.md` → Review replies |
| Fetch the review on a PR, react, reply in a thread, resolve it | `references/review-threads.md` — the API mechanics |
| Unsure whether a markdown construct renders on GitHub | `references/github-markdown.md` |

Deciding *which* review findings are real and what to do about each one is `engineer:pr-review-principles`, not this skill. This one covers the wording and the API calls.

## What holds in every mode

- **One label from a closed set per finding**, never severity by adjective. The vocabulary and the alert mapping live in `references/review-comments.md`.
- **A fix, not a description of one.** `suggestion` and `diff` blocks exist so the author can commit the change; prose like "consider using a lock here" wastes the mechanism.
- **No padding.** No opening compliment, no sign-off, no restating the diff back to its author.
- **Findings that belong on lines go on lines**, batched into a single submitted review so the author gets one notification.
