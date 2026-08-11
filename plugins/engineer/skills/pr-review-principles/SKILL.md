---
name: pr-review-principles
description: Triage and answer the review on a PR you opened, from humans or bots (CodeRabbit, Releezy, Copilot, Sourcery). Use when asked to answer, triage or resolve review comments. Not for reviewing someone else's PR — that is pr-principles.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 2.1.0
---

<!-- argument-hint: [optional: the PR number or URL, when the session does not already have one] -->

# PR Review Principles

The work is to be right about each finding and to leave a record the next reader can follow — not to make the threads go away.

**fetch → discard the noise → judge → answer → fix → verify → push → report**

## Rule 0 — you were asked, so triage

"Look at the review" is the confirmation: no table of findings for the user to pick from, no asking which ones matter. Form a verdict on each, act on it, report at the end.

Exactly one thing interrupts the run: **reply text going to a human**, since it goes out under the user's name to a colleague. Draft every one, show them in a single block, post only what comes back approved. One interruption, not a negotiation.

Two conditions stop the run outright: an uncommitted working tree unrelated to the review, and `gh` not authenticated.

**Why answering comes before pushing:** bots re-run on every push and treat each push as a fresh round, so **a reply or reaction added after the push is ignored**. The decision record ("applied", "deferred to a ticket", "intended behavior") has to be on the thread, and the thread resolved, before the push. Backwards, and the bot re-flags what you handled while your rationale is nowhere. Humans have no such constraint, but answer them in the same pass anyway — a thread with no reply is the most common reason a finished PR does not ship.

## Step 1 — fetch the whole review

Invoke `Skill(utils:gh-communication)` and read `references/review-threads.md`: the three surfaces (inline threads, top-level comments, review bodies), the GraphQL query exposing `isResolved`, bot detection, and the react/reply/resolve calls. Do not improvise the API from memory — resolving is GraphQL-only and thread replies have their own endpoint.

Fetch each thread's full conversation, not its opening comment. A back-and-forth answered at the top is not answered.

## Step 2 — discard the noise, and never mention it

**The only test: is this comment arguing with a line this PR wrote?** If not, it does not enter triage — no reply, no reaction, no resolve, and **no line about it in the report**.

Discarded on sight: CODEOWNERS, required-approval and "awaiting review from X" notices · CI, deploy, preview-environment and build bots · coverage, bundle-size, complexity and license reports · Dependabot, Renovate, changelog and release bots · size labelers, stale bots, "thanks for contributing" templates · a review bot's own summary or round announcement (read it for its protocol — round count, "push and I will re-review" — then leave it alone) · any comment anchored to a file this PR did not touch.

**A failing required check is real work, and it is still not a thread.** If your diff broke it, fix the diff; if it was already failing, one line in the final report. Either way nothing gets replied to.

What survives is one list, each item tagged `bot` or `human`. **Ambiguous author → human**: the polite lane is never wrong, whereas the reverse thumbs-downs a colleague and closes their thread on them.

## Step 3 — judge each finding

Not a rubber stamp. One verdict per surviving finding, decided after reading the cited file:

| Verdict | Means |
| --- | --- |
| **apply** | Real, and worth fixing in this PR. |
| **defer** | Real, but out of scope — a ticket, or unrelated blast radius. Agree, decline to do it here. |
| **disagree** | Wrong, a false positive, or intended behavior. Push back with evidence. |
| **answer** | No change asked for. The reply *is* the deliverable. Mostly a human category. |

- **Bots.** Most of a bot's output is not worth acting on; treating it as a task list is how a PR gets worse under review. The cheap exception is an inconsistency finding — part of the diff did it right and one spot did not ("the other FormRequests add `Rule::unique`") — almost always real, almost always small: align the laggard to the pattern the rest already follows, never a third way. A bot's *architectural* opinion is written without knowing why the code looks like that; be most sceptical there.
- **Humans hold context you do not** — the product, the incident that produced this code, what ships next week. Re-read the code and the history before landing on **disagree**, and read what they actually asked: a question ("isso não deveria ser um enum?") may close the thread with no diff at all.
- **"I did not understand this" is an apply, not an answer.** They found a defect in the code, not in their reading; whoever opens the file in a year will not understand it either. Fix the code, or state the why in a comment in the code — a thread is read once, the code forever.

## Step 4 — answer every thread, before touching the code

Two lanes, and they never cross:

| Author | React | Reply | Resolve |
| --- | --- | --- | --- |
| **Bot** | `+1` when valid, `-1` only on genuine disagreement | one factual line — the decision record | yes, before the push |
| **Human** | **never** — reacting instead of answering is a shrug | a real written answer | **never** — closing the conversation is the reviewer's call, even when you did exactly what they asked |

Non-negotiable in every reply: **no emoji in text** (a reaction is not text), **no opening compliment** ("Great catch", "You're absolutely right"), and the reviewer's own language and register — pt-BR gets pt-BR, a one-line remark gets a one-line answer. The rest of the wording, with worked replies, is `references/examples-and-antipatterns.md` → Reply wording; read it before drafting, alongside `avoid-ai-writing` and `writing-clearly-and-concisely` when available.

Reply vocabulary (`**Done**`, `**Done, differently**`, `**Not doing**`, `**Deferred**`, `**Question**`) is in `utils:gh-communication` → `references/templates.md` → Review replies; reaction and resolve mechanics in its `references/review-threads.md`.

Then verify every **bot** thread meant to be closed is closed. Open human threads are correct — do not chase a zero.

## Step 5 — apply the fixes

Only the **apply** set, and only what each finding names — triage, not a refactor pass, since a round that grows the diff invites another round. A fix that changes behavior gets a test, per `Skill(engineer:test-principles)`; a behavior fix with no test is what gets re-flagged next round.

## Step 6 — verify, commit, push

Run the repo's own checks on what changed — discover them, do not assume a stack: format or lint (`pint`, `eslint`, `ruff`, `prettier`), types (`tsc`, `phpstan`, `mypy`), the tests for the touched area rather than the whole suite, and any pre-push or CI static-analysis gate the way CI runs it.

Commit saying what these changes are (`fix: ajustes da revisão`), then push — Step 4 landed first, so the bot's next round starts clean. After the push, re-request review from anyone who left `CHANGES_REQUESTED`: that state outlives every resolved thread and only a fresh review from that person clears it. If the push produces new threads, loop to Step 1.

## The report

Short, and only this: one line per finding acted on (verdict, location, what changed) · what was deferred, and where it went · what you disagreed with, and the evidence you gave · verification actually run, with the command · human threads left open and waiting on a reviewer, plus anyone re-requested · a check that was already failing before this diff, if there was one.

Never a word about CODEOWNERS, coverage, or any other Step 2 discard.

## Elsewhere

[`references/examples-and-antipatterns.md`](./references/examples-and-antipatterns.md) also holds three rounds end to end, the anti-patterns this standard prevents, and its sources — read it when a round does not resemble the flow, or to check the run before reporting.

Out of scope: reviewing someone else's PR (a review skill plus `utils:gh-communication`), opening or rewriting a PR (`Skill(engineer:pr-principles)`), history rewrites, squashing, rebasing, and any change to the PR's scope the review did not ask for.
