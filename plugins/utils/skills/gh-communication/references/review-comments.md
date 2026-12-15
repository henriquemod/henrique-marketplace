# Posting a PR review

Full path from findings to a posted review: labels, alerts, anatomy, review state, summary, API payload, and validation. Judging which findings are real is outside this skill; this file covers wording and API calls.

## Step 1 — label every finding

One label per finding from this closed set:

| Label        | Means                                               | Blocking? |
| ------------ | --------------------------------------------------- | --------- |
| `issue`      | Bug, security hole, broken contract, data loss.     | Usually   |
| `suggestion` | Concrete, actionable improvement to working code.   | Sometimes |
| `todo`       | Small, necessary, uncontested change.               | Usually   |
| `question`   | Cannot judge the code until answered.               | Sometimes |
| `thought`    | Optional, non-blocking idea.                        | Never     |
| `nitpick`    | Trivial, preference-based.                          | Never     |
| `praise`     | Something genuinely well done.                      | Never     |
| `chore`      | Process work: changelog, ticket link, version bump. | Sometimes |
| `note`       | Non-blocking FYI.                                   | Never     |

Decorations in parentheses, comma-separated: `blocking`, `non-blocking`, `if-minor`, plus optional domain (`security`, `perf`, `correctness`, `a11y`, `dx`):

```
issue(blocking, security):
suggestion(non-blocking, perf):
nitpick:
question(blocking):
```

- `nitpick`, `thought`, `praise`, and `note` are **never** `blocking`.
- Anything `blocking` must name what breaks; if you can't name the failure, it's a `suggestion`.
- Omit decoration only when implied (`nitpick`, `praise`, `note`).
- Every `issue` and `todo` carries a fix (suggestion, diff, or named approach); no path forward → `question`.

## Step 2 — pick the alert by label

Mechanical mapping, never by feel:

| Label + decoration                                      | Alert                           |
| ------------------------------------------------------- | ------------------------------- |
| `issue(blocking, ...)`                                  | `> [!CAUTION]`                  |
| `issue(non-blocking, ...)`, `suggestion(blocking, ...)` | `> [!WARNING]`                  |
| `todo`, `chore`                                         | `> [!IMPORTANT]`                |
| `question`, `note`                                      | `> [!NOTE]`                     |
| `suggestion(non-blocking, ...)`, `thought`              | `> [!TIP]`                      |
| `nitpick`, `praise`                                     | **none** — bold label line only |

## Step 3 — write the comment

Fixed section order, every time:

````markdown
> [!CAUTION]
> **issue(blocking, security)** — arbitrary command execution via `req.body.ref`

`ref` goes straight from the request body into a shell string, so any
authenticated caller can append `; rm -rf /` and run it as the service user.

```suggestion
const { stdout } = await execFile("git", ["log", "--oneline", ref]);
```

<details>
<summary>Why <code>execFile</code> instead of escaping</summary>

`execFile` bypasses the shell entirely, so a future quoting bug cannot
reintroduce the hole. Escaping is per-callsite discipline that drifts.

</details>
````

1. **Alert header** — Step 2 alert, then `> **label(decorations)** — short subject` (noun phrase, <60 chars, no trailing period).
2. **Body** — 1–3 plain sentences: failure + trigger condition. Never restate the diff.
3. **Fix** — `suggestion` block if confined to anchored lines, `diff` block otherwise. Omit only for `question`, `praise`, `note`.
4. **Rationale** — `<details>` **only** when load-bearing reasoning exceeds the body. Never on `nitpick`.

No preamble, compliments, sign-offs, or diff summaries.

## Step 4 — set the review state

Derived from labels, never tone:

| Condition                                                     | State             |
| ------------------------------------------------------------- | ----------------- |
| Any `blocking` finding                                        | `REQUEST_CHANGES` |
| No `blocking`, but ≥1 `issue`, `todo`, `question`, or `chore` | `COMMENT`         |
| Only `nitpick`, `thought`, `praise`, `note`, or zero findings | `APPROVE`         |

If you didn't read the full diff, force `COMMENT` and state what was skipped in the summary.

## Step 5 — write the review summary

Posted once as the review body alongside inline comments:

```markdown
<!-- gh-communication:review-summary -->

## Review · 14 files · +420 −98

> [!WARNING]
> **2 blocking findings** — requesting changes.

| Label                            | Finding                               | Location                    |
| -------------------------------- | ------------------------------------- | --------------------------- |
| `issue(blocking, security)`      | User input reaches `exec()` unescaped | [`runner.ts:12`](permalink) |
| `issue(blocking, correctness)`   | `session.token` refresh races         | [`auth.ts:88`](permalink)   |
| `suggestion(non-blocking, perf)` | N+1 query, 51 queries per page        | [`orders.ts:44`](permalink) |
| `nitpick`                        | Naming drift vs `src/lib/*`           | [`utils.ts:9`](permalink)   |

<details>
<summary>Scope of this review</summary>

- Ran `pnpm test` — 3 failures in `auth.spec.ts`
- Did not review generated files under `src/api/gen/`

</details>
```

- Keep `<!-- gh-communication:review-summary -->` on line 1 so re-reviews edit instead of duplicating.
- Header alert mirrors state: `[!WARNING]` → `REQUEST_CHANGES`, `[!NOTE]` → `COMMENT`, `[!TIP]` → `APPROVE`.
- Table indexes every finding in severity order (blocking first), one line each.
- Locations are commit-pinned permalinks (`https://github.com/OWNER/REPO/blob/SHA/path#L44`; SHA via `gh pr view <n> --json headRefOid --jq .headRefOid`).
- Include `<details>` scope only if something was skipped or a command result matters.
- Zero findings: drop the table (alert + one sentence only).

## Step 6 — build the payload

`gh pr review` cannot post inline comments. Submit one batched `gh api` call via `review.json` (one notification):

```json
{
  "commit_id": "<head SHA>",
  "body": "<Step 5 summary>",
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

- `line`: head-commit line number (not diff offset). `side`: `"RIGHT"` (added/context) or `"LEFT"` (deleted).
- Multi-line fixes: set `start_line` + `line` on the same `side` so `suggestion` replaces the whole range.
- Every anchored line must lie inside a diff hunk (outside → 422 error).
- `event`: `REQUEST_CHANGES` | `COMMENT` | `APPROVE` (GitHub rejects `APPROVE` on your own PR → use `COMMENT`).

## Step 7 — validate, show, post

```bash
python3 <skill-dir>/scripts/check_review.py review.json <pr-number>
```

`<skill-dir>` is the skill's base directory from when it loaded (not repo-relative `scripts/...`). Fix any reported anchor errors, then show the rendered output and post command and wait for confirmation:

```bash
gh api --method POST repos/{owner}/{repo}/pulls/<pr-number>/reviews --input review.json
```

Re-reviewing an existing review summary? Find its review ID and update its body rather than duplicating:

```bash
RID=$(gh api repos/{owner}/{repo}/pulls/<pr>/reviews --paginate \
  --jq '[.[] | select(.body | contains("gh-communication:review-summary"))] | last | .id')
gh api --method PUT "repos/{owner}/{repo}/pulls/<pr>/reviews/$RID" -F body=@summary.md
```

---

## Additional examples

### Nit (no alert, no `<details>`, non-blocking)

````markdown
**nitpick** — `usrData` reads oddly next to `userProfile` and `userSession` in `src/lib/*`

```suggestion
const userData = await fetchUser(id);
```
````

### Clean approval (`APPROVE`, omit `comments` from payload)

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

## Anti-patterns

- **One giant comment / `gh pr comment`:** `gh pr comment` has no line anchor or suggestions; batch inline findings into the review API payload.
- **Severity adjectives or alerts on nits:** always use the closed label set; never put an alert box on `nitpick` or `praise`.
- **Prose fixes or gratuitous `<details>`:** write `suggestion`/`diff` code; only collapse genuinely long rationale.
- **Padding / unprompted posting:** `praise` targets specific code, not a greeting; always follow Rule 0.
