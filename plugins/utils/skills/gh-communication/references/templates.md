# Templates — PR Descriptions, Issues, Review Replies

Read only the matching section. Follow Rule 0 in `SKILL.md` (PR creation runs directly when asked; issues, reviews, and replies to humans confirm first).

## PR descriptions

Write for a reviewer who hasn't read the ticket and won't open the diff until they know why it exists.

### Template

```markdown
## What

One paragraph describing the external behavior change after merge.

## Why

Problem being solved and why now (survive a dead/private ticket link; note any prior failed attempt).

Fixes #482

## How

Only non-obvious decisions, rejected alternatives, intentional quirks, and tradeoffs:

- Serialised refresh behind a per-session lock rather than a global mutex, so
  unrelated sessions do not queue behind each other.
- Left the retry loop in place; removing it is a separate change.

## Testing

- [x] `pnpm test` — all green
- [x] Added `auth.spec.ts:refresh concurrency` covering the race
- [ ] Manually verify against staging with 20 concurrent refreshes

## Risk

> [!WARNING]
> Touches the auth hot path. Rollback is a straight revert — no migration.

<details>
<summary>Screenshots</summary>

![before and after](url)

</details>
```

### Rules

- **Drop unused sections** (never write "N/A"). A trivial PR is `## What` + `## Why` only.
- **`Fixes #123` (bugs) / `Closes #123` (other)** belong in the PR body, not comments.
- **`## Why` must stand alone** — a bare ticket URL is not a body.
- **`## How` is decisions and tradeoffs**, not a file tour; delete it if it only restates the diff.
- **No emoji or filler sections.**
- **`## Testing` is a task list** — unchecked boxes are honest; fabricated checks are not.
- **`## Risk` carries an alert** only for real blast radius (migrations, auth, payments, hard rollback); otherwise omit.
- **Collapse screenshots and long logs in `<details>`.**

---

## Issues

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

Second tab gets a 401 and is logged out; stored token is pre-refresh.

<details>
<summary>Server log</summary>

```
2026-08-02T14:22:01Z WARN  auth: token mismatch for session 88f2…
```

</details>

## Impact

> [!WARNING]
> Any user with two tabs loses their session ~once/day. Not data-destructive, looks like a random logout.
````

### Feature request

```markdown
## Problem

What's worse than it needs to be, without embedding a solution (who hits it, how often, current workaround).

## Proposal

Concrete change requested, specific enough to estimate.

## Alternatives considered

- Doing nothing — manual workaround costs ~10 min/occurrence
- Client-only fix — leaves API contract inconsistent

## Out of scope

Things fenced off to prevent scope creep.
```

### Rules

- **Numbered repro steps** starting from a known state (not "just open the app").
- **Keep `Expected` and `Actual` separate** — never merge into one "but" sentence.
- **`Environment` in a plain fenced block** for skimming; **logs, traces, screenshots in `<details>`**.
- **`## Impact` alert only when severe** (no `[!CAUTION]` on cosmetic bugs).
- **Feature `## Problem` states the pain before the solution** ("we don't have X" isn't a problem).
- **Search duplicates first:** `gh issue list --search "<keywords>" --state all`.

---

## Review replies

Tell the reviewer, per thread, whether they need to look again.

### Vocabulary

Open every reply with one bolded opener:

| Opener                  | Means                                          |
| ----------------------- | ---------------------------------------------- |
| `**Done**`              | Changed as asked; link commit.                 |
| `**Done, differently**` | Fixed another way; link commit + say why.      |
| `**Not doing**`         | Declining with reason; reviewer may push back. |
| `**Deferred**`          | Agreed, out of scope; link follow-up issue.    |
| `**Question**`          | Blocked on clarification.                      |

### Templates

```markdown
**Done** — a1b2c3d
```

```markdown
**Done, differently** — a1b2c3d

Used a per-session lock rather than a global mutex so unrelated users don't
queue on a hot path.
```

```markdown
**Not doing** — the retry loop is load-bearing for offline mode (`sync.ts:120`
relies on swallowing transient 503s); reworking it is out of scope here.

Happy to be overruled if you want it gone now.
```

```markdown
**Deferred** — #517. Renaming touches 40 files and would bury the real diff.
```

```markdown
**Question** — refresh eagerly on every request, or only within the expiry
window? Eager refresh doubles auth traffic.
```

### Rules

- **One reply per thread** (never one omnibus comment) so threads can resolve.
- **Link the commit** on `Done` and `Done, differently`.
- **Never resolve a human reviewer's thread** — leave resolution to the reviewer, even after applying their exact ask. Resolve automated bot threads before pushing.
- **State disagreement once, plainly, offer to be overruled**, then drop it.
- **No apologising** ("good catch, my bad"); `**Done** — a1b2c3d` is complete.
- **Optional round summary** only above ~5 threads:

  ```markdown
  Pushed a1b2c3d addressing the review:

  - [x] Command injection in `runner.ts` — now uses `execFile`
  - [x] Token refresh race — per-session lock + regression test
  - [ ] Naming in `utils.ts` — deferred to #517

  @reviewer ready for another look.
  ```
