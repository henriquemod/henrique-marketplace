---
name: gh-communication
description: Standard formats for writing GitHub communication — pull request review comments, PR descriptions, issue reports, replies to review feedback — plus the API mechanics for fetching, reacting to, replying in and resolving review threads. Use when posting a PR review, commenting on a diff, writing a PR body, filing a bug or feature request, or responding to reviewer feedback, including requests like "post this review", "comment on the PR", "write the PR description", "open an issue for this", or "reply to the review". Applies Conventional Comments labels, GitHub alerts, and committable suggestion blocks, and batches inline comments into a single submitted review. Not for performing the code review itself, and not for judging which review findings deserve action — that is engineer pr-review-principles.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.1.0
---

# GitHub Communication

Fixed formats for everything written to GitHub, so review output is identical in shape every time regardless of who or what produced it.

## Rule 0 — never post without showing first

Every mode in this skill ends with the same three beats:

1. **Draft** the full text.
2. **Show** it to the user, rendered as raw markdown in the terminal, with the exact command that will post it.
3. **Post** only after the user says to. No implicit consent. "Review this PR" is not permission to publish a review.

A single exception: the user explicitly said to post without asking in this conversation.

## Route

| Request | Go to |
| --- | --- |
| Post a review, comment on a diff, point out issues found in a PR | [PR review comments](#pr-review-comments) — below |
| Write the body of a PR being opened | `references/templates.md` → PR descriptions |
| File a bug or a feature request | `references/templates.md` → Issues |
| Reply to reviewer feedback, resolve a thread, report what changed | `references/templates.md` → Review replies |
| Fetch the review on a PR, react, reply in a thread, resolve it | `references/review-threads.md` — the API mechanics |
| Unsure whether a markdown construct renders on GitHub | `references/github-markdown.md` |

Read a reference file only when the request matches its row. The PR review path below is self-contained.

Deciding *which* review findings are real and what to do about each one is `engineer:pr-review-principles`, not this skill. This one covers the wording and the API calls.

---

## PR review comments

### Step 1 — label every finding

Each finding gets exactly one label from this closed set. The label is the first thing written and it drives everything downstream.

| Label | Means | Blocking? |
| --- | --- | --- |
| `issue` | Something is wrong: a bug, a security hole, a broken contract, data loss. | Usually |
| `suggestion` | A concrete, actionable improvement to working code. | Sometimes |
| `todo` | Small, necessary, uncontested change. No debate expected. | Usually |
| `question` | You cannot judge the code until this is answered. | Sometimes |
| `thought` | A non-blocking idea, explicitly optional. | Never |
| `nitpick` | Trivial and preference-based. | Never |
| `praise` | Something genuinely well done. | Never |
| `chore` | Process work: changelog entry, ticket link, version bump. | Sometimes |
| `note` | A non-blocking FYI the author should know. | Never |

Decorations go in parentheses, comma-separated: `blocking`, `non-blocking`, `if-minor`, plus an optional domain (`security`, `perf`, `correctness`, `a11y`, `dx`).

```
issue(blocking, security):
suggestion(non-blocking, perf):
nitpick:
question(blocking):
```

Rules that keep this consistent:

- `nitpick`, `thought`, `praise`, and `note` are **always** non-blocking — never decorate them `blocking`.
- Anything decorated `blocking` must state what breaks, not just what is imperfect. If you cannot name the failure, it is a `suggestion`, not a blocking `issue`.
- Omit the decoration only when the label already implies it (`nitpick`, `praise`, `note`).
- Every `issue` and `todo` carries a fix — a suggestion block, a diff block, or a named approach. A finding with no path forward is a `question`.

### Step 2 — pick the alert by label

The alert is the comment's visual header and is chosen mechanically, never by feel:

| Label + decoration | Alert |
| --- | --- |
| `issue(blocking, ...)` | `> [!CAUTION]` |
| `issue(non-blocking, ...)`, `suggestion(blocking, ...)` | `> [!WARNING]` |
| `todo`, `chore` | `> [!IMPORTANT]` |
| `question`, `note` | `> [!NOTE]` |
| `suggestion(non-blocking, ...)`, `thought` | `> [!TIP]` |
| `nitpick`, `praise` | **no alert** — bold label line only |

Nits and praise never get an alert. A colored callout on a naming preference is the "ugly comment" failure mode.

### Step 3 — write the comment

Fixed anatomy. Sections in this order, every time:

````markdown
> [!CAUTION]
> **issue(blocking, security)** — arbitrary command execution

One or two sentences: what goes wrong, and under what conditions. Concrete
consequence, not a category name.

```suggestion
const { stdout } = await execFile("git", ["log", "--oneline", ref]);
```

<details>
<summary>Why <code>execFile</code> instead of escaping</summary>

`execFile` bypasses the shell entirely, so a future quoting bug cannot
reintroduce the hole. Escaping is per-callsite discipline that drifts.

</details>
````

Anatomy rules:

1. **Alert header** — alert type per Step 2, then `> **label(decorations)** — short subject`. The subject is a noun phrase naming the problem, under ~60 characters. No trailing period.
2. **Body** — one to three sentences of plain prose. State the failure and the trigger condition. Never restate what the code does; the author wrote it.
3. **Fix** — a `suggestion` fenced block when the fix is confined to the anchored lines, a `diff` fenced block otherwise. Skip only for `question`, `praise`, and `note`.
4. **Rationale** — a `<details>` block, used **only** when the reasoning is longer than the body and genuinely load-bearing. Never on a `nitpick`. If everything fits in three sentences, there is no `<details>`.

Nothing else. No preamble, no "Great work on this PR!", no sign-off, no restating the diff.

### Step 4 — set the review state

Derived from the labels, not from tone:

| Condition | State |
| --- | --- |
| Any finding decorated `blocking` | `REQUEST_CHANGES` |
| No blocking findings, but at least one `issue`, `todo`, `question`, or `chore` | `COMMENT` |
| Only `nitpick`, `thought`, `praise`, `note`, or nothing at all | `APPROVE` |

If you did not read the whole diff, the state is `COMMENT` regardless — and say what you skipped in the summary.

### Step 5 — write the review summary

This is the review body, posted once alongside the inline comments.

````markdown
<!-- gh-communication:review-summary -->
## Review · 14 files · +420 −98

> [!WARNING]
> **2 blocking findings** — requesting changes.

| Label | Finding | Location |
| --- | --- | --- |
| `issue(blocking, security)` | User input reaches `exec()` unescaped | [`runner.ts:12`](permalink) |
| `issue(blocking, correctness)` | `session.token` refresh races | [`auth.ts:88`](permalink) |
| `suggestion(non-blocking, perf)` | N+1 query, 51 queries per page | [`orders.ts:44`](permalink) |
| `nitpick` | Naming drift vs `src/lib/*` | [`utils.ts:9`](permalink) |

<details>
<summary>Scope of this review</summary>

- Ran `pnpm test` — 3 failures in `auth.spec.ts`
- Did not review generated files under `src/api/gen/`

</details>
````

Rules:

- Keep the `<!-- gh-communication:review-summary -->` marker on line one. A later re-review finds and edits this comment instead of stacking a duplicate.
- The header alert mirrors the review state: `[!WARNING]` for `REQUEST_CHANGES`, `[!NOTE]` for `COMMENT`, `[!TIP]` for `APPROVE`.
- The table lists every finding in severity order, blocking first. It is an index, not a second copy of the comments — one line each.
- Locations are commit-pinned permalinks: `https://github.com/OWNER/REPO/blob/SHA/path#L44`, with the SHA from `gh pr view <n> --json headRefOid --jq .headRefOid`.
- The `<details>` scope block appears only when something was skipped, or a command was run whose result matters. Omit it otherwise.
- When there are zero findings, drop the table entirely: alert + one sentence.

### Step 6 — build the payload

**`gh pr review` cannot post inline comments.** It only sets a review body. Inline comments require one `gh api` call carrying the whole review, which also means the author gets **one** notification instead of one per finding.

Write `review.json`:

```json
{
  "commit_id": "<head SHA>",
  "body": "<the Step 5 summary>",
  "event": "REQUEST_CHANGES",
  "comments": [
    {
      "path": "src/runner.ts",
      "line": 12,
      "side": "RIGHT",
      "body": "> [!CAUTION]\n> **issue(blocking, security)** — arbitrary command execution\n\n..."
    },
    {
      "path": "src/orders.ts",
      "start_line": 44,
      "line": 48,
      "side": "RIGHT",
      "body": "..."
    }
  ]
}
```

Field rules:

- `line` — line number **in the file as of the head commit**, not a diff offset. `side: "RIGHT"` for added and context lines, `"LEFT"` for deleted ones.
- Multi-line anchor: `start_line` + `line`, both on the same `side`. A suggestion block then replaces the whole range. Anchor a range whenever the fix spans more than one line.
- Every anchored line must fall inside a diff hunk. Anything outside returns a 422 with an unhelpful message — this is the most common failure.
- `event`: `REQUEST_CHANGES` | `COMMENT` | `APPROVE`. Note that GitHub rejects `APPROVE` on your own PR; use `COMMENT` there.

### Step 7 — validate, show, post

```bash
python3 scripts/check_review.py review.json <pr-number>
```

It verifies every anchor lands inside a diff hunk and prints the rendered review. Fix anything it reports before going further.

Show the user that output and the command below. Wait for confirmation.

```bash
gh api --method POST repos/{owner}/{repo}/pulls/<pr-number>/reviews --input review.json
```

Re-reviewing a PR that already has a summary comment from this skill? Find it and edit rather than duplicate:

```bash
gh api repos/{owner}/{repo}/issues/<pr>/comments --jq '.[] | select(.body | contains("gh-communication:review-summary")) | .id'
```

---

## Examples

### Example 1 — blocking security finding

User says: *"I found a command injection in runner.ts line 12, write the comment."*

````markdown
> [!CAUTION]
> **issue(blocking, security)** — arbitrary command execution via `req.body.ref`

`ref` comes straight from the request body into a shell string, so any
authenticated caller can append `; rm -rf /` and have it run as the service user.

```suggestion
const { stdout } = await execFile("git", ["log", "--oneline", ref]);
```

<details>
<summary>Why <code>execFile</code> instead of escaping</summary>

`execFile` bypasses the shell entirely, so a future quoting bug cannot
reintroduce the hole. Escaping is per-callsite discipline that drifts.

</details>
````

Review state: `REQUEST_CHANGES`.

### Example 2 — a nit

User says: *"The variable naming in utils.ts doesn't match the rest of the codebase."*

````markdown
**nitpick** — `usrData` reads oddly next to `userProfile` and `userSession` in `src/lib/*`

```suggestion
const userData = await fetchUser(id);
```
````

No alert, no `<details>`, no explanation paragraph. Non-blocking, so it does not affect the review state on its own.

### Example 3 — nothing wrong

User says: *"Review looks clean, post an approval."*

```markdown
<!-- gh-communication:review-summary -->
## Review · 3 files · +48 −12

> [!TIP]
> No findings. The token-refresh lock closes the race from #482 cleanly.

<details>
<summary>Scope of this review</summary>

- Ran `pnpm test` — all green
- Did not exercise the migration against production-shaped data

</details>
```

Review state: `APPROVE`, no inline comments, `comments` omitted from the payload.

---

## Anti-patterns

These are the specific failures this skill exists to prevent:

- **One giant comment.** Findings that belong on lines go on lines, via the batched API payload — not concatenated into the review body.
- **`gh pr comment` for review findings.** That posts an issue-style comment with no line anchor and no suggestion support. It is for conversation, not findings.
- **Severity by adjective.** "This is pretty important" is not a label. Every finding carries one label from the closed set.
- **Alerts on nits.** A red `[!CAUTION]` box on a naming preference destroys the signal of a real one.
- **`<details>` on everything.** Collapse only reasoning that is genuinely longer than the finding. Collapsing three sentences hides them for no reason.
- **Prose fixes.** "Consider using a lock here" wastes the suggestion mechanism. Write the code.
- **Padding.** No "Great PR overall!", no "Hope this helps!", no restating the diff back to its author. `praise` is a label with a specific target, not a greeting.
- **Posting unprompted.** See Rule 0.
