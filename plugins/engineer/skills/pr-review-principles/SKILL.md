---
name: pr-review-principles
description: The standard for triaging and answering the review left on a pull request you opened — human reviewers and code-review bots (CodeRabbit, Releezy, Copilot, Sourcery) alike. Use whenever asked to deal with review feedback ("analisa os comentários do PR", "responde a revisão", "resolve as threads", "responder o CodeRabbit", "o que o revisor pediu", "triage the review", "answer the reviewer", "check the unresolved comments"), or when a session with an open PR receives new feedback. Silently ignores CODEOWNERS checks, CI status, coverage and dependency bots and anything else not arguing with a line of the diff. Answers and resolves before pushing, because a review bot ignores whatever lands after the push. Do NOT use for reviewing someone else's PR, or for opening one — that is engineer pr-principles.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

<!-- argument-hint: [optional: the PR number or URL, when the session does not already have one] -->

# PR Review Principles

A review is someone spending their attention on your change. The work is not to make the threads go away — it is to be right about each one, and to leave a record the next reader can follow.

Two forces shape every rule here. **A reviewer who did not understand the code found a defect in the code, not in their reading** — if they did not understand it, neither will the person who opens the file in a year, so the first response is to fix the code, not to explain it in a thread ([Google eng-practices](https://google.github.io/eng-practices/review/developer/handling-comments.html)). And **most of what a review bot writes is not worth acting on**: the industry's own sanity line is roughly 60% actionable findings, and below 40% teams learn to skip past every comment the tool ever leaves ([Graphite](https://graphite.com/guides/resolving-comments-conversations-github)). Treating a bot's output as a task list is how a PR gets worse under review.

## Rule 0 — you were asked, so triage

"Look at the review" is the confirmation. No table of findings for the user to pick from, no asking which ones matter. Form a verdict on each, act on it, report at the end.

The sequence: **fetch → discard the noise → judge → answer → fix → verify → push → report.**

Exactly one thing interrupts it: **the reply text going to a human**. Those go out under the user's name to a colleague, so draft every one of them, show them in a single block, post only what comes back approved. One interruption, not a negotiation.

Two conditions stop the run outright: an uncommitted working tree unrelated to the review, and `gh` not authenticated.

## The ordering everything else serves

Review bots re-run on every push and treat each push as a fresh round. **A reply or a reaction added after the push is ignored** — the bot already read the state it saw at push time and moved on.

So the decision record for a finding ("applied", "deferring to a ticket", "intended behavior") has to be a comment on the thread, and the thread has to be resolved, **before** the push that triggers re-review. Get it backwards and the bot re-flags what you already handled, and your rationale is nowhere.

Humans have no such constraint — a person reads notifications whenever. Answer them in the same pass anyway, because a thread with no reply is the most common reason a finished PR still does not ship.

## Step 1 — fetch the whole review

Invoke `Skill(utils:gh-communication)` and read `references/review-threads.md`. It carries the three surfaces (inline threads, top-level comments, review bodies), the GraphQL query that exposes `isResolved`, bot detection, and the react/reply/resolve calls. Do not improvise the API from memory — resolving is GraphQL-only and thread replies have their own endpoint.

Fetch the full conversation on each thread, not its opening comment. A back-and-forth answered at the top is not answered.

## Step 2 — discard the noise, and never mention it

**The only test: is this comment arguing with a line this PR wrote?** If not, it is not review feedback and it does not enter triage. No reply, no reaction, no resolve, and **no line about it in the report**.

Discarded on sight:

| Noise | Why |
| --- | --- |
| **CODEOWNERS** checks, required-approval notices, "awaiting review from X" | Ownership rules request the right people by themselves. There has never been anything here for the author to do, and raising it wastes the user's attention every single time. |
| CI status, deploy, preview-environment and build bots | A check is a signal, not a comment. See below. |
| Coverage, bundle-size, complexity and license reports | A number posted at a PR. Nobody asked a question. |
| Dependabot, Renovate, changelog and release bots | Different change, different PR. |
| Size labelers, stale bots, "thanks for contributing" templates | Automation talking to itself. |
| A review bot's own summary or round announcement | Read it for its protocol — round count, "push and I will re-review" — then leave it alone. It is not a finding. |
| Any comment anchored to a file this PR did not touch | Not this PR's review. |

**A failing required check is real work, and it is still not a thread.** If your diff broke it, fix the diff. If the check was already failing, say so in one line of the final report. Either way, nothing gets replied to.

What survives is one list, each item tagged `bot` or `human`. **When the author is ambiguous, tag it human** — the polite lane is never the wrong one, whereas the reverse thumbs-downs a colleague and closes their thread on them.

## Step 3 — judge each finding

You are not a rubber stamp. Every surviving finding gets one verdict, with evidence read from the cited file before you decide:

| Verdict | Means |
| --- | --- |
| **apply** | Real, and worth fixing in this PR. |
| **defer** | Real, but out of scope — a ticket, or a change with unrelated blast radius. Agree, decline to do it here. |
| **disagree** | Wrong, a false positive, or intended behavior. Push back with evidence. |
| **answer** | No change asked for. The reply *is* the deliverable. Mostly a human category. |

**The tell that makes bot triage cheap:** a bot flags inconsistency where part of the diff did it right and one spot did not ("the other FormRequests add `Rule::unique`, this one does not"). Those are almost always real and almost always small — the fix is aligning the laggard to the pattern the rest already follows. A bot's *architectural* opinion, by contrast, is written without knowing why the code looks like that, and is the category that deserves the most scepticism.

**Weigh a human differently.** A bot pattern-matches a diff; a reviewer knows the product, the incident that produced this code, and what ships next week. When a human contradicts your reading, the prior is that they hold context you do not — re-read the code and the history *before* landing on **disagree**. And read what they actually asked: "isso não deveria ser um enum?" is usually a question, and answering it may close the thread with no diff at all.

**"I did not understand this" is an apply, not an answer.** The fix is clearer code, or a comment in the code explaining why it is there — not a paragraph in a thread that no future reader will ever see.

## Step 4 — answer every thread, before touching the code

Two lanes. They never cross:

| Author | React | Reply | Resolve |
| --- | --- | --- | --- |
| **Bot** | `+1` when the finding is valid, `-1` only on genuine disagreement | One factual line — the decision record | Yes, before the push |
| **Human** | **never** | A real written answer | **never** |

Reacting to a person instead of answering them is a shrug. Resolving their thread closes a conversation they have not finished — that is the reviewer's call, always, even when you did exactly what they asked ([Graphite](https://graphite.com/guides/resolving-comments-conversations-github)). Say what you did and leave it open.

Reaction and resolve mechanics live in `utils:gh-communication` → `references/review-threads.md`. Reply vocabulary (`**Done**`, `**Done, differently**`, `**Not doing**`, `**Deferred**`, `**Question**`) lives in the same skill's `references/templates.md` → Review replies.

### The wording

Invoke `avoid-ai-writing` and `writing-clearly-and-concisely` when available. What holds regardless:

- **No emoji anywhere in text.** A GitHub reaction is not text; an emoji in a reply is the first thing that reads as generated. Nothing in a reply, a commit message, or a status line.
- **No opening compliment.** No "Great catch", no "You're absolutely right", no acknowledgement paragraph before the content.
- **Match the reviewer's language and register.** A pt-BR review gets a pt-BR reply. A one-line remark gets a one-line answer, not three paragraphs.
- **Plain verbs and the actual file and line.** "Movi a validação pro FormRequest" beats "Refatorei para garantir que a validação seja tratada de forma apropriada".
- **Disagreement is a question with evidence, never a verdict.** "Fui de X por causa de Y — tem um caso que eu não cobri?" The shape that fails is "No, I'm not going to do that" ([eng-practices](https://google.github.io/eng-practices/review/developer/handling-comments.html)).
- **Never respond in anger**, and never to the tone. Extract what the comment was trying to say and answer that. The reply is permanent and public.

Then verify: every **bot** thread you meant to close is closed. Human threads staying open is correct — do not chase a zero.

## Step 5 — apply the fixes

Only the **apply** set, and only what each finding names. This is triage, not a refactor pass — a review round that grows the diff invites another round.

A consistency finding matches the pattern the codebase already uses; do not invent a third way. A fix that changes behavior gets a test, per `Skill(engineer:test-principles)` — a behavior fix with no test is what gets re-flagged next round.

## Step 6 — verify, commit, push

Run the repo's own checks on what changed — discover them, do not assume a stack. Lint or format (`pint`, `eslint`, `ruff`, `prettier`), types (`tsc`, `phpstan`, `mypy`), and the tests for the touched area, not the whole suite. If a pre-push or CI static-analysis gate exists, run it the way CI will.

Commit saying what these changes are (`fix: ajustes da revisão`), then push. Because Step 4 landed first, the bot's next round starts clean.

After the push, re-request review from anyone who left `CHANGES_REQUESTED` — that state outlives every resolved thread and only a fresh review from that person clears it.

If the push produces new threads, loop to Step 1.

## The report

Short, and only this:

- One line per finding acted on — verdict, location, what changed.
- What was deferred, and where it went.
- What you disagreed with, and the evidence you gave.
- Verification actually run, with the command.
- Human threads left open and waiting on a reviewer, plus anyone re-requested.
- A check that was already failing before this diff, if there was one.

Never a word about CODEOWNERS, coverage, or any other Step 2 discard.

## Examples

**A CodeRabbit round on a PR with a CODEOWNERS check.** Fetch finds 9 threads. Six are the missing-approval bot, the coverage delta and a Renovate note — discarded, never mentioned. Three real ones: a missing `Rule::unique` matching a sibling FormRequest (apply), an "extract this into a service" suggestion (disagree — the class is 40 lines and the pattern does not exist in this repo), and an N+1 on a page that loads 12 rows (defer, ticketed). All three get `+1`/`-1`, one factual line, and a resolve. Then the fix, `pest --filter=DriverStore`, commit, push. Report is four lines.

**A colleague asks a question.** `question` on line 88, no change requested. Verdict **answer**. Draft the reply, show it, post it after approval, do not react, do not resolve. No code changes at all, and the report says exactly that.

**"Não entendi esse cálculo."** Not an answer — an **apply**. Rename the two variables the reviewer stumbled on and add one line in the code stating why the rounding is there. The reply is one sentence pointing at the change, and the thread stays open for them to close.

## Out of scope

Reviewing someone else's PR — that is a review skill plus `utils:gh-communication`. Opening or rewriting a PR — `Skill(engineer:pr-principles)`. History rewrites, squashing, rebasing, and any change to the PR's scope the review did not ask for.

## Anti-patterns

- **Mentioning CODEOWNERS.** There is nothing to do about it, and saying so costs the user a read every time.
- **Treating the bot's output as a task list.** Most of it is not actionable; that is the documented state of the tools.
- **Reacting to a human, or resolving their thread.** Both take a conversation away from the person who started it.
- **Replying after the push.** The bot never sees it. The whole ordering exists for this.
- **Explaining in the thread what should have been fixed in the code.** The thread is read once; the code is read forever.
- **"You're absolutely right"** followed by a paragraph. Say what changed and where.
- **A triage that grows the diff.** Refactors smuggled in under a review finding start round three.
- **Chasing zero unresolved threads.** Human threads are supposed to stay open.
