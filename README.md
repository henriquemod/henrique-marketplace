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
```

## Plugins

- **[productivity](./plugins/productivity)** — General workflow tools, not code-specific.
  - `grill-me` — get relentlessly interviewed about a plan until every branch is resolved.
- **[engineering](./plugins/engineering)** — Engineering-focused workflow tools for code-heavy projects.
  - `grill-with-docs` — grilling session that stress-tests your plan against the existing domain model and updates `CONTEXT.md` / ADRs inline.

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest
plugins/
  productivity/
    .claude-plugin/plugin.json          # plugin manifest
    skills/
      grill-me/SKILL.md                 # skill definition
  engineering/
    .claude-plugin/plugin.json          # plugin manifest
    skills/
      grill-with-docs/
        SKILL.md                        # skill definition
        CONTEXT-FORMAT.md               # CONTEXT.md template
        ADR-FORMAT.md                   # ADR template
```
