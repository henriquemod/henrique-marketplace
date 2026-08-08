# henrique-plugins

A personal Claude Code plugin marketplace.

## Add this marketplace

```
/plugin marketplace add henrique-souza/henrique-marketplace
```

## Install a plugin

```
/plugin install knowledgebase@henrique-plugins
```

## Plugins

- **[knowledgebase](./plugins/knowledgebase)** — Book-derived knowledge skills for design and software craft.
  - `design-of-everyday-things` — Don Norman's design principles and frameworks.
  - `fowler-refactoring` — Martin Fowler's refactoring catalog and smells.
  - `philosophy-of-software-design` — John Ousterhout's complexity and deep modules.
- **[utils](./plugins/utils)** — Utility skills for day-to-day development workflows.
  - `gh-communication` — Standard formats for PR reviews, PR descriptions, issues, and review replies.
- **[comment-guardrails](./plugins/comment-guardrails)** — Keeps code comments earning their lines.
  - Session-start hook injecting the comment standard, and a stop hook that reviews every comment written.
  - `comment-review` — Judges the comments in a diff, branch, or PR.
  - `comment-audit` — Repo-wide sweep for comment debt, ranked by cost to a future reader.

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest
plugins/
  knowledgebase/
    .claude-plugin/plugin.json          # plugin manifest
    skills/
      design-of-everyday-things/
      fowler-refactoring/
      philosophy-of-software-design/
  utils/
    .claude-plugin/plugin.json
    skills/
      gh-communication/
  comment-guardrails/
    .claude-plugin/plugin.json
    hooks/                              # session-start + stop gate
    standards/                          # the comment standard itself
    skills/
      comment-review/
      comment-audit/
```
