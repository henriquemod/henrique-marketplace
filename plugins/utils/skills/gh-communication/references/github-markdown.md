# GitHub Markdown Capability Cheatsheet

GitHub-flavored Markdown syntax for PRs, reviews, issues, and comments.

## Suggestion blocks

Renders a diff with a one-click **"Commit suggestion"** button.

````markdown
```suggestion
const { stdout } = await execFile("git", ["log", "--oneline", ref]);
```
````

- Valid **only in inline review comments** (not review bodies or general PR comments).
- Replaces the exact anchored lines (`start_line` + `line` in the API for a range); an empty block deletes them.
- Include full replacement text with exact original indentation (whitespace is literal).
- Only works on files and lines inside the PR diff hunks.

## Diff blocks

Use when a suggestion block can't reach (another file, outside diff hunks, multi-spot change). Non-committable, unambiguous.

````markdown
```diff
- const users = orders.map(o => db.user.find(o.userId));
+ const ids = orders.map(o => o.userId);
+ const users = await db.user.findMany({ where: { id: { in: ids } } });
```
````

## Alerts

Five colored callout styles:

```markdown
> [!NOTE]
> Useful context even when skimming.

> [!TIP]
> Optional advice for doing something better.

> [!IMPORTANT]
> Key information needed to achieve the goal.

> [!WARNING]
> Urgent info needing immediate attention.

> [!CAUTION]
> Risks or negative outcomes of an action.
```

- `> [!TYPE]` must be the first line on its own; every following line needs `>`.
- Leave a blank line before and after. Cannot nest inside blockquotes or list items.

## Collapsed sections

```markdown
<details>
<summary>Label shown when collapsed</summary>

Markdown content here.

</details>
```

- Use `<details open>` to expand by default.
- Blank lines after `</summary>` and before `</details>` are **mandatory** or inner markdown renders literally.
- `<summary>` accepts inline HTML (`<code>foo</code>`), not markdown (`` `foo` ``).

## Permalinks to code

A commit-pinned blob URL renders an **embedded code snippet card** and survives force-pushes (branch URLs don't):

```
https://github.com/OWNER/REPO/blob/COMMIT_SHA/path/to/file.ts#L10-L24
```

- Head SHA: `gh pr view <n> --json headRefOid --jq .headRefOid`
- Plain link instead of card: ``[`orders.ts:44`](https://github.com/...#L44)``

## Tables

```markdown
| Severity          | Finding           | Location              |
| ----------------- | ----------------- | --------------------- |
| `issue(blocking)` | Command injection | [`runner.ts:12`](url) |
| `nitpick`         | Naming drift      | [`utils.ts:9`](url)   |
```

- Alignment: `:---` left, `:---:` center, `---:` right.
- Escape pipes in cells as `\|`. No code blocks inside cells — use inline code.

## Task lists

Interactive UI checkboxes with tracked completion count:

```markdown
- [ ] Fix command injection in `runner.ts`
- [ ] Add regression test for token refresh race
- [x] Rebase onto `main`
```

## References and mentions

```markdown
@username mention user (notifies)
@org/team-name mention team
#123 / GH-123 issue or PR in this repo
owner/repo#123 issue or PR in another repo
a1b2c3d commit SHA (short link)
Fixes #123 closes issue on PR merge
```

Closing keywords (`close`/`closes`/`closed`, `fix`/`fixes`/`fixed`, `resolve`/`resolves`/`resolved`) work only in a **PR description** or commit message, not comments.

## Text styling

```markdown
**bold** _italic_ **_bold italic_** ~~strikethrough~~ `inline code`
<sub>sub</sub> <sup>sup</sup> <ins>underline</ins> \*literal asterisks\*
```

- Soft line breaks: two trailing spaces, `\`, or `<br>`.
- Color swatches: inline code with `#0969DA`, `rgb(9, 105, 218)`, or `hsl(212, 92%, 45%)`.

## Footnotes

```markdown
The refresh path is not reentrant[^1].

[^1]: See the lock introduced in a1b2c3d.
```

Works in issues, PRs, and general comments — **not** in inline review comments (use `<details>` there).

## Mermaid diagrams

````markdown
```mermaid
sequenceDiagram
    Client->>API: POST /refresh
    API->>Store: read token
    Note over API,Store: both requests pass expiry check
```
````

Use for races, state machines, or call flows that prose obscures — skip when two sentences suffice.

## Images

```markdown
![alt text](https://url/to/image.png)
```

Light/dark themed:

```markdown
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="dark.png">
  <img alt="Checkout flow" src="light.png">
</picture>
```

## Hidden markers

Invisible HTML comment used by tooling to find and edit an existing comment instead of duplicating it:

```markdown
<!-- gh-communication:review-summary -->
```

## What does NOT render

- Arbitrary HTML: sanitized outside allowlist (`details`, `summary`, `sub`, `sup`, `ins`, `picture`, `img`, `kbd`, `br`, `div`, `p`, basic tables). No `style`, `script`, or CSS.
- Alerts nested in blockquotes or list items.
- Markdown inside `<summary>`.
- Suggestion blocks outside inline review comments.
- Footnotes inside inline review comments.
