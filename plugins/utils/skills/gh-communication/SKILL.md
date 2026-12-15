---
name: gh-communication
description: Trigger this when writing or posting to GitHub PRs, reviews, issues, or comments, or when fetching, reacting to, replying to, or resolving PR review threads.
---

# GitHub Communication

Fixed formats for everything written to GitHub.

## Rule 0 — confirm before publishing to humans

1. **Draft** the full text.
2. **Show** it as raw markdown in the terminal with the exact posting command.
3. **Post** only after explicit user approval (no implicit consent — "review this PR" is not permission to publish).

Exceptions where you act without pausing to show first:
- Opening or updating a PR when the user explicitly asked to open or update it.
- Automated bot review threads (reactions, one-line decision records, and thread resolutions).
- The user already opted in to posting without asking in this conversation.

## Route

Read only the matching reference file:

| Request                                                  | Go to                                       |
| -------------------------------------------------------- | ------------------------------------------- |
| Post a review, comment on a diff, flag PR issues         | `references/review-comments.md`             |
| Write a PR body                                          | `references/templates.md` → PR descriptions |
| File a bug or feature request                            | `references/templates.md` → Issues          |
| Reply to reviewer feedback or report changes             | `references/templates.md` → Review replies  |
| Fetch reviews, react, reply in or resolve a thread (API) | `references/review-threads.md`              |
| Check GitHub markdown support                            | `references/github-markdown.md`             |

Scope: formatting, wording, and GitHub API mechanics only; judging code or triaging review findings is outside this skill.

## Invariants

- **One closed-set label per finding** (in `review-comments.md`), never severity adjectives.
- **Concrete fixes** via `suggestion`/`diff` blocks, not prose hints.
- **No padding:** no compliments, sign-offs, or restating the diff.
- **Inline and batched:** place line findings on lines in one submitted review.
