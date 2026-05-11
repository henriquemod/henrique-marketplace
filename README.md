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
```

## Plugins

- **[productivity](./plugins/productivity)** — General workflow tools, not code-specific.
  - `grill-me` — get relentlessly interviewed about a plan until every branch is resolved.

## Layout

```
.claude-plugin/marketplace.json     # marketplace manifest
plugins/
  productivity/
    .claude-plugin/plugin.json      # plugin manifest
    skills/
      grill-me/SKILL.md             # skill definition
```
