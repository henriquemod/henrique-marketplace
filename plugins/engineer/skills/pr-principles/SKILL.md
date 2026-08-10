---
name: pr-principles
description: The standard for opening a pull request — the title convention, the branch name, and a body a reviewer can act on. Use whenever asked to open, create, push or send a PR ("open a PR", "abre o PR", "manda o PR", "push and open a pull request", "sobe isso pra review"), and when rewriting the title or description of a PR that is already open. Opens without asking for confirmation — the request is the consent. Enforces ticket-key-first titles, the repo's own template as law, verification claims that are true, and a description that still makes sense when the ticket link is dead. Do NOT use for reviewing someone else's PR, replying to review comments, resolving review threads, or judging code.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

<!-- argument-hint: [optional: a ticket key, or a note about what to emphasise in the description] -->

# PR Principles

A pull request is a request for someone's attention. The diff is already machine-readable; the title and the description exist to spend a reviewer's scarce minutes well. Understanding the change is what consumes most of review time ([Bacchelli & Bird, ICSE 2013](https://sback.it/publications/icse2013.pdf)) — so every rule here serves one goal: shorten the reviewer's path to understanding, and never inflate it.

This matters more than it used to. Agent-authored PRs carry roughly 1.7× more review findings than human ones — 10.83 versus 6.45 per PR ([CodeRabbit, 2026](https://www.coderabbit.ai/blog/ai-is-burning-out-the-people-who-keep-open-source-alive)) — and maintainers now describe the incoming stream as draining. Your reviewer arrives suspicious. A description that reads as generated gets discounted before it is read, so the tells listed below are not style preferences; they are the reason your PR does or does not get taken seriously.

## Rule 0 — you were asked, so act

"Open the PR" is the confirmation. Do not draft-and-ask, do not offer options, do not print the body for approval. Run the sequence and report the URL.

The sequence: **preflight → title → branch → body → open → report.**

Exactly one thing interrupts it: an uncommitted working tree.

---

## Preflight

One call gathers most of what the rest needs:

```bash
gh pr list --state merged --limit 20 --json title,baseRefName
git log --oneline -20
git branch -r --sort=-committerdate | head -30
```

| Condition | What happens |
| --- | --- |
| Uncommitted changes in the tree | **Stop.** List the files and ask what belongs in this PR. Never commit work the user has not accounted for. |
| On the default branch with commits ahead of the base | Create the branch (naming below), move the commits onto it, continue |
| Zero commits vs the base | **Stop.** Say there is nothing to open |
| Branch already has an open PR | Update *that* PR's title and body. Never open a second |
| Remote is not GitHub | Do the branch, title and body work, print all three, and say `gh` cannot open it here |
| `gh` not authenticated | **Stop.** Say so and name the command that fixes it |

**Base branch:** the most common `baseRefName` among those 20 merged PRs, falling back to the repo default. This is what gets gitflow repos right, where GitHub's default is `main` but everything merges into `develop`. Anything the user said in the session overrides it.

---

## The title

The title is the only part of a PR most people ever read. It ships in the merge commit, the release notes, and the list of 200 merged PRs someone scans six months from now. **It must stand alone with zero context** ([Google eng-practices](https://google.github.io/eng-practices/review/developer/cl-descriptions.html)).

1. **The repo's shape wins.** Derive it from the 20 merged titles. If that repo writes `DEVX-123: lowercase thing`, write that. House forms below apply only when no shape is detectable.
2. **The ticket key leads.** Sources, in order: the branch name, the commit messages on the branch, what the user said in this session. **Never invent, guess, or infer a key**, and never query Jira to find one. No key found is a normal outcome, not a question to ask.
3. **Yield to a machine-enforced shape.** If `.commitlintrc*`, `commitlint.config.*`, `.releaserc*`, `release.config.*`, or a workflow running `action-semantic-pull-request` / a PR-title lint exists, that shape wins and the key moves after the colon. Nothing is lost: Jira links from the key **anywhere** in the title, or from the branch name alone.
4. **No key, no detectable shape** → Conventional Commits.
5. **The text describes this diff**, in the imperative, specific. Not the ticket's summary pasted in — a ticket often spans several PRs, and this title is about the one being opened.

| Situation | Title |
| --- | --- |
| Key, no enforced shape | `[DEVX-123] - Restore the bulk-approve action on the drivers list` |
| Key, enforced Conventional Commits | `feat(drivers): [DEVX-123] restore the bulk-approve action` |
| No key | `feat(drivers): restore the bulk-approve action` |

**Banned outright**, because they carry no information: `Fix bug`, `Fix build`, `Updates`, `Improvements`, `Refactor`, `Changes`, `Phase 1`, `WIP`, `as discussed`, and any title that is only a ticket key.

---

## The branch

**The test:** does the name say what the change is? If yes, leave it alone — a good-enough name is not worth touching.

**Rename only while the branch is unpushed.** Once a remote ref exists, keep the name and note it in one line of the report. Renaming a published branch orphans anyone who fetched it and invalidates CI links, to fix something the title already covers. `git branch -m` only — never rewrite history to fix a name.

**Shape**, when a rename is needed and the repo shows no convention of its own (`feature/`, `fix/`, `feat/` prefixes are conventions — follow them):

- With a key: `DEVX-123-restore-bulk-approve`
- Without: `restore-bulk-approve`

The key in the branch name is what makes key discovery free in a later session, and it is enough for Jira to link the work on its own.

**Names that fail the test:** the default branch itself, `wip`, `test`, `temp`, `patch-1`, `claude/*`, anything dated or timestamped, a bare ticket key with no words, and any name that would fit a hundred other changes.

---

## The body

### The repo's template is law

`gh pr create --body` bypasses the repo template silently, so read it yourself. Search order:

```
.github/PULL_REQUEST_TEMPLATE.md
.github/pull_request_template.md
PULL_REQUEST_TEMPLATE.md
docs/PULL_REQUEST_TEMPLATE.md
.github/PULL_REQUEST_TEMPLATE/*.md   ← pick the one matching the change
```

Fill every section it defines. **Add none of your own, drop none of theirs.** Their reviewers and their automation are built around that shape. A section you cannot fill honestly says so in one line — it is never deleted and never padded.

No template in the repo → invoke `Skill(utils:gh-communication)` and use its PR-description template.

### What goes in it

- **The diff decides *what*. The session and the ticket decide *why*.** Nothing that neither source supports gets written. Never describe the change you intended over the change that shipped.
- **Self-contained.** Links rot and tickets go private. The body states the problem in a sentence or two of its own, even when the ticket is linked. A body whose only content is a ticket link is not a body.
- **Say the shortcomings.** What the approach gives up, what was left for later, what looks odd on purpose. This is the highest-value paragraph in the whole description, because it is the only one a reviewer cannot reconstruct from the diff.
- **Verification: only what actually ran**, with the command. Nothing ran → one line saying exactly that: *"Not verified: no tests run against this change."* An absent section reads as "nothing worth saying"; the honest line is what lets a reviewer calibrate. **Never fabricate a check, and never tick a box you did not earn.**

### Length

Under 200 words is normal and needs no justification. Between 200 and 400, every extra paragraph must carry something the diff cannot show. Past 400 words, the reason is named — a migration, a contract change, an architectural decision — or the text gets cut.

This ceiling survives *template is law*: that rule governs which sections exist, not how much prose goes in them.

### Prose

Invoke `avoid-ai-writing` and `writing-clearly-and-concisely` when they are available. The rules that hold regardless:

- **No emoji.** Anywhere. It is the first thing reviewers pattern-match on.
- **Never restate the diff.** The reviewer has it, in colour, with syntax highlighting.
- **No section written to look thorough.** Empty completeness is the exact tell that gets a PR discounted.
- **Cut on sight:** "This PR", "In order to", "It's worth noting", "comprehensive", "robust", "seamlessly", "leverage", "ensure that", every em-dash-joined summary of what you just said.
- **Concrete over abstract:** file paths, symbols, counts and numbers instead of adjectives.
- **No hedging about your own change.** You wrote it; say what it does.
- **No AI marker of any kind** — no generated-with footer, no co-author trailer, no note that the description was drafted by an agent. Suppress the default footer.

---

## Opening

```bash
git push -u origin <branch>
gh pr create --base <base> --title "<title>" --body-file <path>
```

`--body-file` always: a heredoc body mangles backticks and quotes. Open **ready** — no `--draft`, no `--reviewer`, no `--label`, no `--assignee`. CODEOWNERS already requests the right people and a guessed label is work for someone else.

Updating a PR that already exists: `gh pr edit <n> --title "<title>" --body-file <path>`.

Never `gh pr create --fill` — it turns commit messages into a description, which is how the diff gets restated back to the reviewer.

`Fixes #123` closes issues **in the same repo only**, and belongs in the description, not a comment. A Jira key closes nothing; it only links.

---

## The report

What the user reads afterwards, and nothing more:

- The PR URL
- The title as opened
- Base branch, and the branch name — plus one line if a rename was skipped because the branch was already pushed
- One line if the description had to admit nothing was verified

---

## Out of scope

Not this skill's job, and not to be done uninvited: squashing, rebasing or any history rewrite; rewriting commit messages; critiquing the size of the diff; replying to review comments or resolving threads (that is `pr-review-triage` and `utils:gh-communication`); keeping spec scratch files out of the push (`spec-guard` already gates that).

## Anti-patterns

- **Asking whether to open it.** Rule 0. The one exception is an uncommitted tree.
- **A title that needs the diff to make sense.** `Fix drivers page` is not a title, it is a category.
- **Inventing a ticket key** because the format looks better with one.
- **Renaming a pushed branch.** Cosmetic gain, real cost to everyone who fetched it.
- **Adding your favourite sections to someone else's template.**
- **`## Testing` claiming a suite you never ran.** The single fastest way to lose a reviewer permanently.
- **A description that is the diff in prose.** Longer than the code it describes, and worth less.
