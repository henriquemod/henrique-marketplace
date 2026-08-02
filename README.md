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
```
