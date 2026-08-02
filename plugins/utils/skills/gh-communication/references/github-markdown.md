# GitHub Markdown Capability Cheatsheet

Exact syntax for every construct worth using in a PR comment, review body, issue, or PR description. Read this when composing anything richer than a paragraph, or when unsure whether a construct renders on GitHub.

## Contents

- [Suggestion blocks](#suggestion-blocks) — committable fixes
- [Diff blocks](#diff-blocks) — before/after that isn't committable
- [Alerts](#alerts) — the five callout styles
- [Collapsed sections](#collapsed-sections)
- [Permalinks to code](#permalinks-to-code)
- [Tables](#tables)
- [Task lists](#task-lists)
- [References and mentions](#references-and-mentions)
- [Text styling](#text-styling)
- [Footnotes](#footnotes)
- [Mermaid diagrams](#mermaid-diagrams)
- [Images](#images)
- [Hidden markers](#hidden-markers)
- [What does NOT render](#what-does-not-render)

---

## Suggestion blocks

The highest-value construct in a review. GitHub renders it as a diff with a **"Commit suggestion"** button — the author applies your fix in one click.

````markdown
```suggestion
const { stdout } = await execFile("git", ["log", "--oneline", ref]);
```
````

Rules:

- Only valid in **inline review comments**, not in the review body or a general PR comment.
- The block replaces **exactly the lines the comment is anchored to**. A one-line anchor replaces one line; use `start_line` + `line` in the API to anchor a range and replace the whole range.
- Include the **full replacement text with original indentation**. Whitespace inside the block is literal — a suggestion with wrong indentation commits wrong indentation.
- An empty suggestion block deletes the anchored lines.
- Cannot suggest changes to a file the PR does not touch, or to lines outside the diff hunks.

## Diff blocks

When the fix belongs somewhere the suggestion mechanism can't reach — a different file, a line outside the diff, or a change spanning several places — show it as a diff instead. Not committable, but unambiguous.

````markdown
```diff
- const users = orders.map(o => db.user.find(o.userId));
+ const ids = orders.map(o => o.userId);
+ const users = await db.user.findMany({ where: { id: { in: ids } } });
```
````

## Alerts

Five types. Each renders with its own color and icon.

```markdown
> [!NOTE]
> Useful information the reader should know even when skimming.

> [!TIP]
> Optional advice for doing something better.

> [!IMPORTANT]
> Key information needed to achieve the stated goal.

> [!WARNING]
> Urgent information needing immediate attention to avoid problems.

> [!CAUTION]
> Advises about risks or negative outcomes of an action.
```

Rules:

- The `> [!TYPE]` line must be the **first line** of the blockquote, on its own.
- Every following line of the alert needs its own `>` prefix.
- Alerts **do not nest** inside another blockquote or a list item — they render as a plain quote instead.
- Leave a blank line before and after the alert block.

## Collapsed sections

```markdown
<details>
<summary>Label shown when collapsed</summary>

Markdown content here. The blank line above is required, or the markdown
inside renders as literal text.

</details>
```

- Add `open` (`<details open>`) to render expanded by default.
- The blank line after `</summary>` and before `</details>` is **mandatory** for the inner markdown to render.
- `<summary>` accepts inline HTML but not markdown — use `<code>foo</code>`, not `` `foo` ``.

## Permalinks to code

A commit-pinned blob URL renders as an **embedded code snippet card**, not a bare link. This survives force-pushes; a branch URL does not.

```
https://github.com/OWNER/REPO/blob/COMMIT_SHA/path/to/file.ts#L10-L24
```

Get the SHA with `gh pr view <n> --json headRefOid --jq .headRefOid`.

For a plain text link instead of a card, wrap it: `[\`orders.ts:44\`](https://github.com/...#L44)`.

## Tables

```markdown
| Severity | Finding | Location |
| --- | --- | --- |
| `issue(blocking)` | Command injection | [`runner.ts:12`](url) |
| `nitpick` | Naming drift | [`utils.ts:9`](url) |
```

- Alignment: `:---` left, `:---:` center, `---:` right.
- Pipes inside cell content must be escaped as `\|`.
- A table cannot contain a code block. Use inline code spans.

## Task lists

Renders as real checkboxes the author can tick off directly in the UI, and GitHub tracks the completion count.

```markdown
- [ ] Fix the command injection in `runner.ts`
- [ ] Add a regression test for the token refresh race
- [x] Rebase onto `main`
```

## References and mentions

```markdown
@username                     mention a user (sends a notification)
@org/team-name                mention a team
#123                          issue or PR in this repo
owner/repo#123                issue or PR in another repo
GH-123                        same as #123
a1b2c3d                       commit SHA, renders as a short link
Fixes #123                    closes the issue when the PR merges
```

Closing keywords: `close`, `closes`, `closed`, `fix`, `fixes`, `fixed`, `resolve`, `resolves`, `resolved`. Only effective in a **PR description** or a commit message, not in a comment.

## Text styling

```markdown
**bold**  *italic*  ***bold italic***  ~~strikethrough~~
`inline code`
<sub>subscript</sub>  <sup>superscript</sup>  <ins>underline</ins>
\*escaped literal asterisks\*
```

Line breaks inside a paragraph: end the line with two spaces, or a backslash, or `<br>`.

Color chips: an inline code span containing `#0969DA`, `rgb(9, 105, 218)`, or `hsl(212, 92%, 45%)` renders with a color swatch.

## Footnotes

```markdown
The refresh path is not reentrant[^1].

[^1]: See the lock introduced in a1b2c3d.
```

Footnotes work in issues, PRs, and comments — but not in inline review comments on a diff. Prefer a collapsed section there.

## Mermaid diagrams

````markdown
```mermaid
sequenceDiagram
    Client->>API: POST /refresh
    API->>Store: read token
    Note over API,Store: both requests pass the expiry check
```
````

Useful for explaining a race, a state machine, or a call flow that prose makes worse. Do not reach for it when two sentences suffice.

## Images

```markdown
![alt text](https://url/to/image.png)
```

Themed images (light/dark):

```markdown
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="dark.png">
  <img alt="Checkout flow" src="light.png">
</picture>
```

## Hidden markers

An HTML comment is invisible in the rendered output. Use it to tag a comment your tooling will later find and edit rather than duplicate.

```markdown
<!-- gh-communication:review-summary -->
```

## What does NOT render

- Arbitrary HTML — GitHub sanitizes everything except a small allowlist (`details`, `summary`, `sub`, `sup`, `ins`, `picture`, `img`, `kbd`, `br`, `div`, `p`, basic tables). No `style` attributes, no `script`, no CSS.
- Nested alerts, or an alert inside a list item.
- Markdown inside `<summary>`.
- Suggestion blocks anywhere other than an inline review comment.
- Footnotes inside inline review comments.
