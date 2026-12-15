# Review Threads — fetching, replying, resolving

GitHub API mechanics for reading, reacting to, replying to, and resolving PR review feedback. Judgment on which findings are real belongs in `engineer:pr-review-principles`.

## Three different objects

A "PR comment" spans three separate API resources — fetching only one misses findings:

| Object              | Endpoint               | Contents                                                                 |
| ------------------- | ---------------------- | ------------------------------------------------------------------------ |
| **Issue comments**  | `issues/{pr}/comments` | Top-level conversation. No line anchor, no thread, unresolvable.         |
| **Reviews**         | `pulls/{pr}/reviews`   | Review summary + `state` (`APPROVED`, `CHANGES_REQUESTED`, `COMMENTED`). |
| **Review comments** | `pulls/{pr}/comments`  | Threaded inline findings (where bots live almost entirely).              |

## Fetch the review state

```bash
O=<owner>; R=<repo>; PR=<number>

gh api repos/$O/$R/issues/$PR/comments --paginate \
  --jq '.[] | {user:.user.login, kind:.user.type, body}'
gh api repos/$O/$R/pulls/$PR/reviews --paginate \
  --jq '.[] | {user:.user.login, state, body}'
```

Only GraphQL exposes `isResolved` and the thread node ID needed to resolve. Map each thread to its first comment's `databaseId` (the target for REST reactions/replies):

```bash
gh api graphql -f query='
query($o:String!,$r:String!,$n:Int!){
  repository(owner:$o,name:$r){
    pullRequest(number:$n){
      reviewThreads(first:100){
        nodes{ id isResolved
               comments(first:50){ nodes{ databaseId author{login __typename} path line body } } }
      }
    }
  }
}' -f o=$O -f r=$R -F n=$PR \
  --jq '.data.repository.pullRequest.reviewThreads.nodes[]
        | select(.isResolved|not)
        | {threadId:.id, commentId:.comments.nodes[0].databaseId, path:.comments.nodes[0].path,
           line:.comments.nodes[0].line, author:.comments.nodes[0].author.login,
           kind:.comments.nodes[0].author.__typename,
           conversation:[.comments.nodes[]|{author:.author.login, body}]}'
```

Always read the **whole** thread (not just comment 0), since humans iterate in follow-ups. React and reply always target comment 0's `databaseId` so replies stay in-thread.

Head SHA (to cite fix commits):

```bash
gh pr view $PR --repo $O/$R --json headRefOid --jq .headRefOid
```

## Bot or human

- **Bot:** login ends in `[bot]`, GraphQL `author.__typename == "Bot"`, or REST `user.type == "Bot"`.
- **Human:** everything else.

Some reviewer apps post as normal users — **when unsure, treat as human** (don't thumbs-down or close a colleague's thread).

## React, reply, resolve

```bash
gh api "repos/$O/$R/pulls/comments/$CID/reactions" -f content='+1'          # or -1
gh api "repos/$O/$R/pulls/$PR/comments/$CID/replies" -f body="$MSG"
gh api graphql -f query='mutation($t:ID!){resolveReviewThread(input:{threadId:$t}){thread{isResolved}}}' \
  -f t="$TID" --jq '.data.resolveReviewThread.thread.isResolved'
```

- `$CID` = comment `databaseId`; `$TID` = thread node ID (`PRRT_…`) — not interchangeable.
- Reaction codes (never literal emoji): `+1`, `-1`, `eyes`, `rocket`, `heart`, `laugh`, `confused`, `hooray`.
- For bodies with backticks/quotes, write to a file and pass `-F body=@file`.
- Re-run the GraphQL query after resolving to verify none remain `isResolved:false`.

## Top-level comments

No thread to resolve; quote the target so the reply stays readable:

```bash
gh pr comment "$PR" --repo "$O/$R" --body "> <quoted excerpt>

<reply>"
```

## CHANGES_REQUESTED

`CHANGES_REQUESTED` **still blocks merge after every thread is resolved** — only a new review from that reviewer clears it. Re-request them after pushing:

```bash
gh api "repos/$O/$R/pulls/$PR/requested_reviewers" -f 'reviewers[]=<login>'
```

## Gotchas

- **Resolving is GraphQL-only** (requires `$TID`, not `$CID`).
- **`gh pr comment`** posts a detached top-level comment (use `pulls/{pr}/comments/{id}/replies` for threads); **`gh pr review`** cannot carry inline comments.
- **Always pass `--paginate`** on list endpoints or page 2+ findings silently vanish.
- **`.line` is `null` on outdated comments** (diff shifted) — fall back to `.original_line` and inspect the file.
- **Read bot summaries** for bot-specific protocols (round counts, "push to re-review").
