---
name: gh-communication
description: Trigger this when user/task requires a GitHub action, such as posting a review, comment, or PR body.
---

# GitHub Communication

Fixed formats for everything written to GitHub.

## Rule 0 — never post without showing first

1. **Draft** the full text.
2. **Show** it as raw markdown in the terminal with the exact posting command.
3. **Post** only after explicit user approval (no implicit consent — "review this PR" is not permission to publish), unless the user already opted in to posting without asking in this conversation.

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

Scope: wording and API calls only; deciding _which_ findings are real is `engineer:pr-review-principles`.

## Invariants

- **One closed-set label per finding** (in `review-comments.md`), never severity adjectives.
- **Concrete fixes** via `suggestion`/`diff` blocks, not prose hints.
- **No padding:** no compliments, sign-offs, or restating the diff.
- **Inline and batched:** place line findings on lines in one submitted review.
