# Templates — PR Descriptions, Issues, Review Replies

Read the one section matching the request. Rule 0 from SKILL.md applies to all of them: draft, show, post only on confirmation.

## Contents

- [PR descriptions](#pr-descriptions)
- [Issues](#issues)
- [Review replies](#review-replies)

---

## PR descriptions

Written when opening a PR, or rewriting a thin one. The reader is a reviewer who has not seen the ticket and will not read the diff until they know why it exists.

### Template

````markdown
## What

One paragraph. The change in plain terms, from the outside: what behaves
differently after this merges.

## Why

The problem being solved, and why now. Link the ticket, and still state the
problem in a sentence or two — the link may be dead or private to whoever
reads this next. If this is the second attempt at something, say what the
first one got wrong.

Fixes #482

## How

Only the decisions a reviewer could not infer from the diff — the approach
taken, what was rejected and why, anything that looks odd on purpose, and
what the approach gives up.

- Serialised refresh behind a per-session lock rather than a global mutex, so
  unrelated sessions do not queue behind each other.
- Left the retry loop in place; removing it is a separate change.

## Testing

- [ ] `pnpm test` — all green
- [ ] Added `auth.spec.ts:refresh concurrency` covering the race
- [ ] Manually verified against staging with 20 concurrent refreshes

## Risk

> [!WARNING]
> Touches the auth hot path. Rollback is a straight revert — no migration.

<details>
<summary>Screenshots</summary>

![before and after](url)

</details>
````

### Rules

- **Sections are dropped, never emptied.** No `## Risk` followed by "N/A". A trivial PR is `## What` + `## Why` and nothing else.
- **`Fixes #123` goes in the description**, not a comment — the closing keyword only works there. Use `Fixes` for bugs, `Closes` for everything else.
- **`## Why` must survive a dead link.** Reviewers read this without opening the ticket, and the ticket outlives nobody. A body whose only content is a link is not a body.
- **`## How` is for decisions, not a file tour.** If every line restates the diff, delete the section. The shortcomings of the approach belong here — they are the one thing a reviewer cannot reconstruct from the code.
- **No emoji, and no section written to look thorough.** Empty completeness is what makes a reviewer discount the description before reading it.
- **`## Testing` is a task list**, so reviewers can see at a glance what was actually verified. Unchecked boxes are honest; fabricated checks are not.
- **`## Risk` carries an alert** and appears only when there is real blast radius: data migrations, auth, payments, anything hard to roll back. Otherwise omit.
- **Screenshots and long logs go in `<details>`.** Never inline a 200-line stack trace.

---

## Issues

Two shapes. Pick by whether something is broken or missing.

### Bug report

````markdown
## Summary

One sentence: what breaks, for whom.

## Reproduction

1. Log in as a user with two active sessions
2. Trigger a token refresh from both tabs within ~200ms
3. Observe the second tab

```
Environment
  version:  2.14.0 (a1b2c3d)
  platform: macOS 15.2 / Chrome 132
  server:   staging
```

## Expected

Both tabs continue with a valid token.

## Actual

The second tab receives a 401 and is logged out. The stored token is the
pre-refresh one.

<details>
<summary>Server log</summary>

```
2026-08-02T14:22:01Z WARN  auth: token mismatch for session 88f2…
```

</details>

## Impact

> [!WARNING]
> Any user with two tabs open loses their session roughly once a day.
Not data-destructive, but it looks like a random logout.
````

### Feature request

````markdown
## Problem

The situation that is worse than it needs to be, stated without a solution in
it. Who hits it, how often, what they do instead today.

## Proposal

The change being asked for, concretely enough to estimate.

## Alternatives considered

- Doing nothing — workaround is manual and costs ~10 min per occurrence
- Fixing it in the client only — leaves the API contract inconsistent

## Out of scope

Things that would balloon this if not fenced off now.
````

### Rules

- **Reproduction steps are numbered and start from a known state.** "Just open the app" is not step 1.
- **Expected and Actual are separate sections**, never one sentence with a "but". This is where most bug reports become unactionable.
- **Environment goes in a plain fenced block**, not prose — it gets skimmed, not read.
- **Logs, stack traces, and screenshots go in `<details>`.**
- **`## Impact` uses an alert only when the impact is severe.** A cosmetic bug with a `[!CAUTION]` box trains people to ignore alerts.
- **A feature request states the problem before the solution.** If the Problem section can only be written as "we don't have X", the request is not yet understood.
- Search before filing: `gh issue list --search "<keywords>" --state all`. Link the duplicate instead of opening a second one.

---

## Review replies

Written when responding to feedback on your own PR. The reviewer needs to know, per thread, whether they need to look again.

### Vocabulary

Every reply opens with exactly one of these, bolded:

| Opener | Means |
| --- | --- |
| `**Done**` | Changed as asked. Link the commit. |
| `**Done, differently**` | Problem addressed, but not the way suggested. Say why. |
| `**Not doing**` | Declining, with a reason. The reviewer may push back. |
| `**Deferred**` | Agreed, but out of scope here. Link the follow-up issue. |
| `**Question**` | Cannot act until something is clarified. |

### Templates

Straightforward fix:

```markdown
**Done** — a1b2c3d
```

Fixed a different way:

```markdown
**Done, differently** — a1b2c3d

Used a per-session lock rather than the global mutex: a global one would
serialise refreshes across unrelated users, and this path runs on every
request.
```

Declining:

```markdown
**Not doing** — the retry loop is load-bearing for the offline case
(`sync.ts:120` depends on it swallowing transient 503s). Removing it needs
that path reworked first, which is bigger than this PR.

Happy to be overruled if you want it gone now.
```

Deferring:

```markdown
**Deferred** — #517. Agreed the naming is inconsistent, but renaming it here
touches 40 files and would bury the actual change.
```

Needs clarification:

```markdown
**Question** — do you mean the token should be refreshed eagerly on every
request, or only when it is within the expiry window? The first doubles
traffic to the auth service.
```

### Rules

- **One reply per thread, not one omnibus comment.** Reply where the comment lives so GitHub can resolve the thread.
- **Always link the commit** for `Done` and `Done, differently`. A bare "done" makes the reviewer hunt through the diff.
- **Never resolve a thread you did not open** unless the reviewer said to, or the change is mechanical and the commit is linked.
- **Disagreement is stated once, plainly, then dropped.** Make the case, offer to be overruled, and let the reviewer decide. No re-arguing a settled point.
- **No apologising.** "Good catch, sorry about that, my bad" adds nothing. `**Done** — a1b2c3d` is a complete reply.
- **A summary comment after a round of fixes is optional** and only worth it above ~5 threads:

  ```markdown
  Pushed a1b2c3d addressing the review:

  - [x] Command injection in `runner.ts` — now uses `execFile`
  - [x] Token refresh race — per-session lock + regression test
  - [ ] Naming in `utils.ts` — deferred to #517

  @reviewer ready for another look.
  ```
