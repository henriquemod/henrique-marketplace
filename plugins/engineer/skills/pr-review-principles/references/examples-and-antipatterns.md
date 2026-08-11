# Worked rounds and anti-patterns

Three triage rounds end to end and the failures this standard exists to prevent. Read when a round
in hand does not resemble anything in the flow, or to check the run before reporting.

## Examples

**A CodeRabbit round on a PR with a CODEOWNERS check.** Fetch finds 9 threads. Six are the missing-approval bot, the coverage delta and a Renovate note — discarded, never mentioned. Three real ones: a missing `Rule::unique` matching a sibling FormRequest (apply), an "extract this into a service" suggestion (disagree — the class is 40 lines and the pattern does not exist in this repo), and an N+1 on a page that loads 12 rows (defer, ticketed). All three get `+1`/`-1`, one factual line, and a resolve. Then the fix, `pest --filter=DriverStore`, commit, push. Report is four lines.

**A colleague asks a question.** `question` on line 88, no change requested. Verdict **answer**. Draft the reply, show it, post it after approval, do not react, do not resolve. No code changes at all, and the report says exactly that.

**"Não entendi esse cálculo."** Not an answer — an **apply**. Rename the two variables the reviewer stumbled on and add one line in the code stating why the rounding is there. The reply is one sentence pointing at the change, and the thread stays open for them to close.

## Anti-patterns

- **Mentioning CODEOWNERS.** There is nothing to do about it, and saying so costs the user a read every time.
- **Treating the bot's output as a task list.** Most of it is not actionable; that is the documented state of the tools.
- **Reacting to a human, or resolving their thread.** Both take a conversation away from the person who started it.
- **Replying after the push.** The bot never sees it. The whole ordering exists for this.
- **Explaining in the thread what should have been fixed in the code.** The thread is read once; the code is read forever.
- **"You're absolutely right"** followed by a paragraph. Say what changed and where.
- **A triage that grows the diff.** Refactors smuggled in under a review finding start round three.
- **Chasing zero unresolved threads.** Human threads are supposed to stay open.
