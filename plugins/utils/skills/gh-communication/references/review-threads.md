# Review Threads — fetching, replying, resolving

The GitHub mechanics for working on the review left on a pull request. Read this when the task is to read, answer, react to or resolve review feedback. The judgment — which findings are real, which are noise, what to reply — is not here; that is `engineer:pr-review-principles`.

## Contents

- [Three different objects](#three-different-objects)
- [Fetch the review state](#fetch-the-review-state)
- [Bot or human](#bot-or-human)
- [React, reply, resolve](#react-reply-resolve)
- [Top-level comments](#top-level-comments)
- [CHANGES_REQUESTED](#changes_requested)
- [Gotchas](#gotchas)

---

## Three different objects

A "PR comment" is three unrelated API resources, and fetching one and calling it done is the most common way findings get missed:

| Object | Endpoint | What lives there |
| --- | --- | --- |
| **Issue comments** | `issues/{pr}/comments` | The top-level conversation. No line anchor, no thread, cannot be resolved. |
| **Reviews** | `pulls/{pr}/reviews` | The review summary plus its `state` (`APPROVED`, `CHANGES_REQUESTED`, `COMMENTED`). |
| **Review comments** | `pulls/{pr}/comments` | The inline findings, threaded. This is where bots live almost entirely. |

## Fetch the review state

```bash
O=<owner>; R=<repo>; PR=<number>

gh api repos/$O/$R/issues/$PR/comments --paginate \
  --jq '.[] | {user:.user.login, kind:.user.type, body}'
gh api repos/$O/$R/pulls/$PR/reviews --paginate \
  --jq '.[] | {user:.user.login, state, body}'
```

Only GraphQL exposes `isResolved` and the thread node id needed to resolve. Map each thread to its first comment's `databaseId`, which is what REST reacts and replies to:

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

Fetch the **whole** thread, not just its first comment. A human thread is often a back-and-forth, and answering the opening line while ignoring the follow-up is worse than not answering. React and reply always target the **first** comment's `databaseId` — that is what keeps the reply inside the thread.

Head SHA, when a reply needs to cite the commit that fixed something:

```bash
gh pr view $PR --repo $O/$R --json headRefOid --jq .headRefOid
```

## Bot or human

- **Bot** — author login ends in `[bot]`, or GraphQL `author{__typename}` is `Bot`, or REST `user.type` is `Bot`.
- **Human** — everything else.

Some reviewer apps post as ordinary users, so **when unsure, treat it as human.** Worst case you were polite to a robot; the reverse means thumbs-downing a colleague and closing their thread on them.

## React, reply, resolve

```bash
gh api "repos/$O/$R/pulls/comments/$CID/reactions" -f content='+1'          # or -1
gh api "repos/$O/$R/pulls/$PR/comments/$CID/replies" -f body="$MSG"
gh api graphql -f query='mutation($t:ID!){resolveReviewThread(input:{threadId:$t}){thread{isResolved}}}' \
  -f t="$TID" --jq '.data.resolveReviewThread.thread.isResolved'
```

`$CID` is the comment `databaseId`, `$TID` the thread node id (`PRRT_…`). They are not interchangeable.

Reaction codes are `+1`, `-1`, `eyes`, `rocket`, `heart`, `laugh`, `confused`, `hooray`. The API takes the code, never a literal emoji character.

For a body with backticks or quotes, write the text to a file and use `-F body=@file` rather than fighting shell quoting.

Verify the resolves landed by re-running the GraphQL query and confirming nothing you meant to close is still `isResolved:false`.

## Top-level comments

No thread object exists, so there is nothing to resolve and the reply is the entire record. Quote what you are answering so it stays readable later:

```bash
gh pr comment "$PR" --repo "$O/$R" --body "> <trecho citado>

<resposta>"
```

## CHANGES_REQUESTED

A `CHANGES_REQUESTED` review **keeps blocking the merge after every thread is resolved**. Only a new review from that same person clears it. Re-request them after the push so it lands in their queue:

```bash
gh api "repos/$O/$R/pulls/$PR/requested_reviewers" -f 'reviewers[]=<login>'
```

## Gotchas

- **Resolving is GraphQL-only.** REST has no endpoint for it, and it needs the thread node id, not the comment id.
- **`gh pr comment` does not reply to a thread.** It posts a detached top-level comment. Thread replies go to `pulls/{pr}/comments/{id}/replies`.
- **`gh pr review` cannot carry inline comments.** It only sets a review body.
- **`--paginate` on every list endpoint**, or findings past page 1 silently vanish.
- **`.line` is null on an outdated comment** — the diff moved under it. Fall back to `.original_line` and read the file to locate it.
- A review bot may state its own protocol in the summary (round counts, "push and I will re-review"). Read it; it is the ordering constraint in writing.
