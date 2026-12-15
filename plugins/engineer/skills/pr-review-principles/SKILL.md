---
name: pr-review-principles
description: Trigger this when user/task requires triaging and answering a PR review.
---

<!-- argument-hint: [optional: the PR number or URL, when the session does not already have one] -->

# PR Review Principles

The work is to be right about each finding and leave a record the next reader can follow — not to make threads go away.

**fetch → discard the noise → judge → answer → fix → verify → push → report**

## Rule 0 — you were asked, so triage

"Look at the review" is the confirmation: no menu of findings for the user to pick from, no asking which ones matter. Form a verdict on each, act on it, report at the end.

One interruption only: **drafted replies going to a human**, since they go out under the user's name to a colleague. Show all drafts in one block; post only what comes back approved.

Two hard stops: an uncommitted working tree unrelated to the review, and unauthenticated `gh`.

**Answer before pushing:** bots treat each push as a fresh round and ignore replies or reactions added after it. Post the decision record ("applied", "deferred to a ticket", "intended behavior") and resolve bot threads before pushing so bots do not re-flag handled items. Answer humans in the same pass — unanswered threads are the main reason finished PRs stall.

## Step 1 — fetch the whole review

Invoke `Skill(utils:gh-communication)` and read `references/review-threads.md` for the three surfaces (inline threads, top-level comments, review bodies), the `isResolved` GraphQL query, bot detection, and react/reply/resolve calls. Do not improvise APIs — resolving is GraphQL-only and thread replies have their own endpoint.

Fetch each thread's full conversation, not just its opening comment.

## Step 2 — discard the noise, and never mention it

**Only test: is this comment arguing with a line this PR wrote?** If not, skip it — no reply, no reaction, no resolve, and no mention in the report.

Discarded on sight: CODEOWNERS and approval notices · CI, deploy, preview, and build bots · coverage, bundle-size, complexity, and license reports · Dependabot, Renovate, changelog, release, size, stale, and welcome bots · a review bot's summary or round banner (read it for protocol — round count, re-review trigger — then ignore it) · comments on files this PR did not touch.

**Failing required checks are real work, not threads.** Fix if your diff broke them; note once in the report if pre-existing. Never reply to them.

Tag every surviving item `bot` or `human`. **Ambiguous author → human** (never risk thumbs-downing or closing a colleague's thread).

## Step 3 — judge each finding

Not a rubber stamp. Read the cited file before assigning one verdict:

| Verdict      | Means                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------- |
| **apply**    | Real, and worth fixing in this PR.                                                          |
| **defer**    | Real, but out of scope — a ticket, or unrelated blast radius. Agree, decline to do it here. |
| **disagree** | Wrong, a false positive, or intended behavior. Push back with evidence.                     |
| **answer**   | No change asked for. The reply _is_ the deliverable. Mostly a human category.               |

- **Bots:** Most output is not worth acting on; treating it as a task list makes PRs worse. Exception: inconsistency findings where part of the diff follows a pattern and one spot missed it ("the other FormRequests add `Rule::unique`") — align the laggard to the existing pattern, never a third way. Be most skeptical of architectural opinions.
- **Humans hold context you do not** — product, past incidents, upcoming releases. Re-read code and history before **disagree**, and check what they actually asked: a question ("isso não deveria ser um enum?") may close with **answer** and no diff.
- **"I did not understand this" is an apply, not an answer.** They found a code defect, not a reading error. Clarify the code or add a why-comment — a thread is read once, the code forever.

## Step 4 — answer every thread, before touching the code

Two lanes, and they never cross:

| Author    | React                                                | Reply                                  | Resolve                                                                |
| --------- | ---------------------------------------------------- | -------------------------------------- | ---------------------------------------------------------------------- |
| **Bot**   | `+1` when valid, `-1` only on genuine disagreement   | one factual line — the decision record | yes, before the push                                                   |
| **Human** | **never** — reacting instead of answering is a shrug | a real written answer                  | **never** — the reviewer's call, even when you applied their exact ask |

Every reply: **no emoji in replies, commits, or status lines** (a reaction is not text), **no opening compliment** ("Great catch", "You're absolutely right"), and match the reviewer's language and register (pt-BR → pt-BR, one-liner → one-liner). Read [`references/examples-and-antipatterns.md`](./references/examples-and-antipatterns.md) → Reply wording before drafting, alongside `avoid-ai-writing` and `writing-clearly-and-concisely` when available.

Use reply prefixes (`**Done**`, `**Done, differently**`, `**Not doing**`, `**Deferred**`, `**Question**`) from `utils:gh-communication` → `references/templates.md` → Review replies; react and resolve mechanics are in its `references/review-threads.md`.

Verify every handled **bot** thread is resolved; leave human threads open (do not chase zero).

## Step 5 — apply the fixes

Only the **apply** set, and only what each finding names — triage, not a refactor pass, since growing the diff invites another round. For each behavior fix, use `Skill(engineer:test-principles)` to verify a test catches the regression — extend or add one only if none does.

## Step 6 — verify, commit, push

Discover and run the repo's own checks on touched areas (do not assume a stack): formatter/linter, typechecker, targeted tests for the touched area, and any pre-push or CI static-analysis gate as CI runs it.

Commit stating what changed (`fix: ajustes da revisão`), then push. After pushing, re-request review from anyone who left `CHANGES_REQUESTED` — resolved threads do not clear it. If the push produces new threads, loop to Step 1.

## The report

Short, omitting all Step 2 discards: one line per finding acted on (verdict, location, change) · deferred items and where they went · disagreements and the evidence given · verification commands run · open human threads and re-requested reviewers · any pre-existing failing check.

## Elsewhere

[`references/examples-and-antipatterns.md`](./references/examples-and-antipatterns.md) also holds three worked rounds and sources.

Out of scope: reviewing someone else's PR (review skill + `utils:gh-communication`), opening or rewriting a PR (`Skill(engineer:pr-principles)`), history rewrites, squashing, rebasing, and unrequested scope changes.
