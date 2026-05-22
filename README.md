# henrique-plugins

A personal Claude Code plugin marketplace.

## Add this marketplace

```
/plugin marketplace add henrique-souza/henrique-marketplace
```

(Replace with your GitHub `owner/repo` once pushed.)

## Install a plugin

```
/plugin install productivity@henrique-plugins
/plugin install engineering@henrique-plugins
/plugin install hspec@henrique-plugins
```

## Plugins

- **[productivity](./plugins/productivity)** — General workflow tools, not code-specific.
  - `grill-me` — get relentlessly interviewed about a plan until every branch is resolved.
- **[engineering](./plugins/engineering)** — Engineering-focused workflow tools for code-heavy projects.
  - *(empty — add skills as you create them)*
- **[hspec](./plugins/hspec)** — hspec: spec-driven engineering workflow: new-task → grill → create-plan → implement-plan → audit.
  - `grill-with-docs` — grilling session that stress-tests your plan against the existing domain model and updates `CONTEXT.md` / ADRs inline.

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest
plugins/
  productivity/
    .claude-plugin/plugin.json          # plugin manifest
    skills/
      grill-me/SKILL.md                 # skill definition
  hspec/
    .claude-plugin/plugin.json          # plugin manifest
    skills/
      grill/SKILL.md                    # skill definition
      audit/SKILL.md                    # skill definition
      ...                               # (13 skills total)
```
