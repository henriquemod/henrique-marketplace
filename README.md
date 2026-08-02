# henrique-plugins

A personal Claude Code plugin marketplace.

## Add this marketplace

```
/plugin marketplace add henrique-souza/henrique-marketplace
```

## Install a plugin

```
/plugin install <plugin-name>@henrique-plugins
```

## Plugins

*(none yet)*

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest
plugins/
  <plugin-name>/
    .claude-plugin/plugin.json          # plugin manifest
    skills/
      <skill-name>/SKILL.md             # skill definition
```
