---
name: comment-review
description: Reviews the comments in a diff, branch, PR, or path against the comment standard — finds the ones that restate the code, narrate the change, reference a spec that will not survive the merge, or sit on a TODO with no ticket. Use when the user says "review the comments", "check the comments in this diff", "are these comments necessary", "clean up the comments", "comment review", or invokes /comment-review. Complements a correctness review; this one only judges comments, and it applies no edits unless asked.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

<!-- argument-hint: [optional: PR number, branch, or path — defaults to the working diff] -->

# Comment Review

Judges every comment in a change against [`../../standards/comment-standard.md`](../../standards/comment-standard.md). One line per finding. The change's best outcome is fewer comment lines than it started with.

## Rule 0 — report, don't edit

The deliverable is the finding list. Apply nothing until the user says to. `/comment-review` is a verdict, not a cleanup — that is what makes it safe to run on a branch you don't own.

Exception: the user said "fix them" or "clean them up" in this conversation.

## Step 1 — get the change

| Argument | Command |
| --- | --- |
| none | `git diff -U0 HEAD` plus `git ls-files -o --exclude-standard` for new files |
| a branch | `git diff -U0 $(git merge-base HEAD <branch>)..HEAD` |
| a PR number | `gh pr diff <n>` |
| a path | `git diff -U0 HEAD -- <path>`, or read the files if nothing is uncommitted |

Review only comment lines that the change **added or modified**. A pre-existing comment the diff merely moved is out of scope — that is `/comment-audit`'s job.

Skip prose paths entirely: `*.md`, `*.mdx`, `*.markdown` (specs, plans, READMEs, skill docs). Their headings, lists, and HTML comments are not code comments; judging them against this standard is a false positive.

## Step 2 — one verdict per comment

Read the standard's earning test first if it isn't already loaded. Then tag each added comment with exactly one label:

| Tag | Means | Fix |
| --- | --- | --- |
| `delete:` | A reader of the adjacent code could have written it. The most common finding by far | Remove |
| `narrate:` | Describes the change, not the code: "now uses", "updated to", "changed from" | Remove — it is a commit message |
| `dangling:` | References something that won't resolve after merge: task IDs, phase or step numbers, plan filenames, "as requested" | Remove, or restate the fact inline, or cite a Jira ID |
| `unlink:` | `TODO`/`FIXME`/`HACK` with no ticket and no owner | Add a Jira ID or remove |
| `stale:` | Contradicts what the code now does | Correct it, or remove it |
| `rewrite:` | Carries a real fact, but at the code's own level or in the code's own words | Show the shorter, higher-value line |
| `noise:` | Attribution, banner, divider, decorative, conversational, apologetic | Remove |
| `missing:` | Genuinely non-obvious code with nothing explaining it | Name the one fact a comment should state |

`missing:` is the only finding that adds a line. Use it sparingly — at most one or two per review. Hunting for places to add comments is how a comment review turns into the problem it was meant to fix.

## Step 3 — format

`<file>:L<line>: <tag> <what>. <fix>.`

Drop the filename for a single-file diff. One line per finding, no preamble, no grouping headers.

```
UserService.php:L42: delete: "Get the user by id" above getUserById(). Nothing survives.
UserService.php:L88: dangling: "Task 3.2 — add retry". Merge kills the spec. → "Gateway 502s under load; three retries clears it. DEVX-4821."
checkout.ts:L17: narrate: "Updated to use the new pricing endpoint". Commit message.
checkout.ts:L31: unlink: bare TODO. Jira ID or delete.
Order.php:L12: noise: "// ===== PUBLIC API =====" banner. If the file needs signposting it needs splitting.
payments.py:L64: rewrite: "Loop over the charges" → "Charges arrive newest-first; settlement needs oldest-first."
gateway.ts:L90: missing: the 1200ms sleep. State why that number and what breaks below it.
```

## Step 4 — score

End with one line:

```
net: -<N> comment lines.
```

Nothing to cut → `Comments earn their lines. Ship.` and stop. Say it in one line; do not pad a clean review with praise for individual comments.

## Never flag

These look like comments and are code. Flagging them is a false positive that costs trust:

- Lint and type pragmas: `eslint-disable`, `@ts-expect-error`, `# type: ignore`, `# noqa`, `nolint`, `@phpstan-*`, `@psalm-*`
- License and copyright headers; generated-file markers (`DO NOT EDIT`)
- Directives a parser reads: `"use client"`, `/* @__PURE__ */`, PHP attributes, container annotations, OpenAPI blocks, i18n extraction markers
- `ponytail:` markers — a named ceiling plus an upgrade path is rationale, which earns its line
- Docblocks a documentation generator actually publishes

## Posting to GitHub

The findings above are a review, not a comment thread. To publish them, hand them to `/gh-communication` — it owns the Conventional Comments labels, the batching into a single submitted review, and the show-before-posting rule. Map the tags: `delete`/`narrate`/`dangling`/`noise` → `suggestion(non-blocking)`, `stale` → `issue`, `unlink` → `chore`, `missing` → `question` or `suggestion`.

## Anti-patterns

- **Reviewing comments the diff didn't touch.** Scope creep that turns a focused review into an unreviewable one. Use `/comment-audit` for the repo.
- **Hedged findings.** "You may want to consider whether this comment is necessary" is not a verdict. Every line is delete, rewrite, or keep.
- **Listing the keeps.** Only findings get lines. A comment that earns its place is silently kept.
- **Hunting for `missing:`.** The inverse check runs once, at the end, and usually returns nothing.
- **Rewriting into a longer comment.** A `rewrite:` that adds lines failed. The replacement is shorter and says more.
- **Applying edits unasked.** Rule 0.
