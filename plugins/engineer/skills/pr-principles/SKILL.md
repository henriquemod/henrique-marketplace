---
name: pr-principles
description: Trigger this when opening, creating, or rewriting a pull request (branch name, title, or description). Not for reviewing someone else's PR or triaging review comments.
---

<!-- argument-hint: [optional: a ticket key, or a note about what to emphasise in the description] -->

# PR Principles

The diff is already readable; the title and description exist to shorten the reviewer's path to understanding. Reviewers arrive skeptical of generated-looking PRs, so the prose rules below are requirements, not style preferences.

## Rule 0 — you were asked, so act

"Open the PR" is the confirmation. Do not draft-and-ask, offer options, or print the body for approval. Run the sequence and report the URL: **preflight → title → branch → body → open → report.**

Stop only for the preflight stop conditions below.

---

## Preflight

One call gathers most of what the rest needs:

```bash
git status --short
gh auth status
gh pr view --json number,url,title 2>/dev/null || true
gh pr list --state merged --limit 20 --json title,baseRefName
git log --oneline -20
git branch -r --sort=-committerdate | head -30
```

| Condition                                            | What happens                                                                                                |
| ---------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| Uncommitted changes in the tree                      | **Stop.** List the files and ask what belongs in this PR. Never commit work the user has not accounted for. |
| On the default branch with commits ahead of the base | Create the branch (naming below), move the commits onto it, continue                                        |
| Zero commits vs the base                             | **Stop.** Say there is nothing to open                                                                      |
| Branch already has an open PR                        | Update _that_ PR's title and body. Never open a second                                                      |
| Remote is not GitHub                                 | Do the branch, title and body work, print all three, and say `gh` cannot open it here                       |
| `gh` not authenticated                               | **Stop.** Say so and name the command that fixes it                                                         |

**Base branch:** the most common `baseRefName` among those 20 merged PRs, falling back to the repo default (handles gitflow repos merging into `develop`). Anything the user said in the session overrides it.

---

## The title

**Must stand alone with zero context** — it ships in merge commits and release notes.

1. **The repo's shape wins.** Derive it from the 20 merged titles (e.g., if the repo writes `DEVX-123: lowercase thing`, write that). House forms below apply only when no shape is detectable.
2. **The ticket key leads.** Sources, in order: the branch name, branch commit messages, what the user said in this session. **Never invent, guess, or infer a key**, and never query Jira. No key found is normal, not a question to ask.
3. **Yield to a machine-enforced shape.** If `.commitlintrc*`, `commitlint.config.*`, `.releaserc*`, `release.config.*`, or a workflow running `action-semantic-pull-request` / a PR-title lint exists, that shape wins and the key moves after the colon (Jira links from the key anywhere in the title or branch name).
4. **No key, no detectable shape** → Conventional Commits.
5. **Describe this diff**, imperative and specific — not the parent ticket's summary.

| Situation                          | Title                                                              |
| ---------------------------------- | ------------------------------------------------------------------ |
| Key, no enforced shape             | `[DEVX-123] - Restore the bulk-approve action on the drivers list` |
| Key, enforced Conventional Commits | `feat(drivers): [DEVX-123] restore the bulk-approve action`        |
| No key                             | `feat(drivers): restore the bulk-approve action`                   |

**Banned outright:** `Fix bug`, `Fix build`, `Updates`, `Improvements`, `Refactor`, `Changes`, `Phase 1`, `WIP`, `as discussed`, bare ticket keys, or vague categories like `Fix drivers page` that need the diff to make sense.

---

## The branch

**The test:** does the name say what the change is? If yes, leave it alone.

**Rename only while unpushed.** Once a remote ref exists, keep the name and note it in one line of the report (renaming breaks fetched refs and CI links). Use `git branch -m` only — never rewrite history to fix a name.

**Shape**, when renaming with no repo convention (`feature/`, `fix/`, `feat/` prefixes are conventions — follow them):

- With a key: `DEVX-123-restore-bulk-approve`
- Without: `restore-bulk-approve`

**Names that fail the test:** the default branch, `wip`, `test`, `temp`, `patch-1`, `claude/*`, anything dated or timestamped, a bare ticket key with no words, or any name that fits a hundred other changes.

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

Fill every section it defines. **Add none of your own, drop none of theirs.** If you cannot fill a section honestly, say so in one line — never delete or pad it.

No template in the repo: use short headings covering what changed, why, non-obvious decisions or shortcomings, and verification.

### What goes in it

- **The diff decides _what_. The session and the ticket decide _why_.** Write nothing neither source supports. Never describe the intended change over the shipped change.
- **Self-contained.** State the problem in 1–2 sentences even when linking a ticket; never leave a ticket link as the whole body.
- **Say the shortcomings.** What the approach gives up, what was left for later, what looks odd on purpose (the one thing a reviewer cannot reconstruct from the diff).
- **Verification: only what actually ran**, with the command. Nothing ran → one line: _"Not verified: no tests run against this change."_ **Never fabricate a check, and never tick a box you did not earn.**

### Length

Under 200 words is normal. Between 200 and 400, every extra paragraph must carry something the diff cannot show. Past 400 words, name the reason — a migration, a contract change, an architectural decision — or cut. This ceiling applies inside repo templates too.

### Prose

- **No emoji.** Anywhere.
- **Never restate the diff.**
- **No filler sections written to look thorough.**
- **Cut on sight:** "This PR", "In order to", "It's worth noting", "comprehensive", "robust", "seamlessly", "leverage", "ensure that", and em-dash-joined summaries of what you just said.
- **Concrete over abstract:** file paths, symbols, counts, and numbers instead of adjectives.
- **No hedging about your own change.**
- **No AI marker of any kind** — no generated-with footer, no co-author trailer, no note that an agent drafted the description. Suppress the default footer.

---

## Opening

```bash
git push -u origin <branch>
gh pr create --base <base> --title "<title>" --body-file <path>
```

`--body-file` always (heredocs mangle backticks and quotes). Open **ready** — no `--draft`, `--reviewer`, `--label`, or `--assignee`.

Update an existing PR with `gh pr edit <n> --title "<title>" --body-file <path>`.

Never use `gh pr create --fill` (it dumps commit messages into the body).

`Fixes #123` closes issues **in the same repo only**, and belongs in the description, not a comment. A Jira key only links; it closes nothing.

---

## The report

Report only:

- The PR URL
- The title as opened
- Base branch and branch name — plus one line if a rename was skipped because the branch was already pushed
- One line if the description had to admit nothing was verified

---

## Out of scope

Not this skill's job, and never done uninvited: squashing, rebasing, or any history rewrite; rewriting commit messages; critiquing diff size; replying to review comments or resolving threads.
