# henrique-plugins

Skills, plugins, hooks, and engineering standards for Claude Code, Codex, Cursor, Antigravity (`agy`), OpenCode, Pi, and any agent supported by `npx skills`.

This repository is a dual native plugin marketplace (`.claude-plugin/marketplace.json` for Claude Code & Codex, `.cursor-plugin/marketplace.json` for Cursor). Antigravity imports plugin directories natively via `agy plugin install`. OpenCode and Pi link directly from a local clone via a tiny zero-dependency helper. Individual skills across any other harness install through [`npx skills`](https://skills.sh).

## Install

### Individual skills (any harness)

Install individual skills into Cursor, Claude Code, Codex, Windsurf, Copilot, Gemini CLI, Antigravity, OpenCode, or `.agents/skills` using `npx skills`:

```bash
# List all 50 skills (including nested knowledgebase and tlc categories)
npx skills add henriquemod/henrique-marketplace --full-depth --list

# Install specific skills interactively or non-interactively
npx skills add henriquemod/henrique-marketplace --full-depth --skill tlc-spec-lean
npx skills add henriquemod/henrique-marketplace --full-depth --skill pr-principles --skill test-principles -g
```

> `--full-depth` is required so `skills` also discovers the category-nested skills under `plugins/knowledgebase/skills/` and `plugins/tlc/skills/`.

### Full plugins (skills + hooks + output styles)

Install full plugins through each host's native marketplace or CLI:

```bash
# Claude Code
claude plugin marketplace add henriquemod/henrique-marketplace
claude plugin install utils@henrique-plugins
claude plugin install engineer@henrique-plugins
claude plugin install knowledgebase@henrique-plugins
claude plugin install tlc@henrique-plugins

# Codex
codex plugin marketplace add https://github.com/henriquemod/henrique-marketplace.git
codex plugin add utils@henrique-plugins
codex plugin add engineer@henrique-plugins
codex plugin add knowledgebase@henrique-plugins
codex plugin add tlc@henrique-plugins

# Cursor (native marketplace via .cursor-plugin/marketplace.json)
# Add https://github.com/henriquemod/henrique-marketplace in Cursor, then /add-plugin <name>

# Antigravity (agy) — from a local clone of this repo
agy plugin install ./plugins/utils
agy plugin install ./plugins/engineer
agy plugin install ./plugins/knowledgebase
agy plugin install ./plugins/tlc
```

`engineer` depends on `utils` (its hooks and review standards reference `utils` skills).

### OpenCode & Pi (local clone)

OpenCode and Pi do not have a plugin marketplace CLI. Clone the repo and link it directly:

```bash
git clone https://github.com/henriquemod/henrique-marketplace.git ~/repos/henrique-marketplace
cd ~/repos/henrique-marketplace

# Link all plugins into OpenCode (~/.config/opencode/) and Pi (~/.pi/agent/settings.json)
node scripts/setup-local-hosts.mjs

# Or narrow to a single host / plugin (resolves dependencies automatically)
node scripts/setup-local-hosts.mjs --host opencode engineer
node scripts/setup-local-hosts.mjs --host pi engineer

# Remove links
node scripts/setup-local-hosts.mjs --remove --host opencode engineer
```

Host-specific notes:

- **Codex** runs plugin hooks only after you trust them. Open `codex`, run `/hooks`, and trust the `henrique-plugins` entries (repeat after hook changes). To inspect installed plugins without stalling on other remote marketplaces, pass `-m henrique-plugins`: `codex plugin list -m henrique-plugins`.
- **OpenCode** reads its config at startup. Restart it after linking or pulling hook changes.
- **Pi** reads its settings at startup. Restart it after updating `~/.pi/agent/settings.json`.

### Updating

- **Claude Code:** `claude plugin marketplace update henrique-plugins` then `claude plugin update <plugin>@henrique-plugins`
- **Codex:** `codex plugin marketplace upgrade henrique-plugins` then `codex plugin add <plugin>@henrique-plugins`
- **Antigravity:** `git pull` then `agy plugin install ./plugins/<plugin>`
- **OpenCode / Pi:** `git pull` in your clone, then restart the host
- **Standalone skills:** `npx skills update`

## Using the skills

The same skill has a different invocation prefix on each host.

| Host | Skill | Command-style skill |
| --- | --- | --- |
| Claude Code | `/engineer:test-principles` | `/utils:to-prd` |
| Codex | `$engineer:test-principles` | `$utils:to-prd` |
| Cursor | `/test-principles` | `/to-prd` |
| OpenCode | `/test-principles` | `/to-prd` |
| Pi | `/skill:test-principles` | `/skill:to-prd` |

OpenCode, Cursor, and Pi drop the plugin prefix. Skills that mention another skill by its prefixed name (`engineer:pr-principles`) still work there; the model drops the prefix.

Hooks run on their own. On Claude Code and Codex the hosts run `hooks/hooks.json` natively. On OpenCode, `opencode/henrique-plugins.js` runs the same scripts. Pi support currently covers skills; its hook adapter is a separate follow-up.

## How each host loads it

| | Claude Code | Codex | Cursor | OpenCode | Pi | Antigravity (`agy`) | Other harnesses |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Mechanism | `.claude-plugin/` marketplace | `.claude-plugin/` marketplace | `.cursor-plugin/` marketplace | symlinks in `~/.config/opencode/skills/henrique-plugins/` | `skills` entries in `~/.pi/agent/settings.json` | `agy plugin install` into `~/.gemini/config/plugins/` | `npx skills add ... --full-depth` |
| Hooks | `hooks/hooks.json`, native | same file, native, trusted once via `/hooks` | not yet mapped | same file, run by `opencode/henrique-plugins.js` | not yet supported | staged by `agy plugin install` | skills only |
| Plain output style | `output-styles/`, native | injected by `engineer` session-start hook | not yet mapped | same hook, through adapter | not yet supported | not yet supported | skills only |
| Sees a change | `plugin.json` bump + `claude plugin update` | `plugin.json` bump + `codex plugin add` | `plugin.json` bump + Cursor refresh | `git pull` + restart | `git pull` + restart | `plugin.json` bump + `agy plugin install` | `npx skills update` |

After editing a `.claude-plugin/plugin.json`, run `npm run sync-cursor` and `npm run validate` to keep `.cursor-plugin/` in sync. `vendor-tlc.py` keeps both manifests in sync automatically.

## Plugins

- **[knowledgebase](./plugins/knowledgebase)**: book-derived knowledge skills for design and software craft.
  - `oracle` routes a goal to the most relevant books and chapters.
  - Books are grouped under product design, software design, systems architecture, people and process, mental models, and technical writing.
  - See the [complete knowledgebase catalog](./plugins/knowledgebase/README.md).
- **[utils](./plugins/utils)**: utility skills for day-to-day development and a [Jev commit attribution guard](./plugins/utils/hooks/README.md). Export `JEV_API` before starting your host.
  - `likec4-dsl`: exact LikeC4 DSL and CLI guidance for models, views, deployment topology, and exports.
  - `drawing-charts`: single-canvas Mermaid diagrams composed as editable Excalidraw scenes. Includes comparison, radial and annotated-flow examples, adaptable wireframes, and optional native image generation for hybrid or whole-image output. [Setup and rendering](./plugins/utils/skills/drawing-charts/references/rendering.md).
  - `visual-communication`: principles for a LikeC4 diagram a human reads at a glance, and the short flow to deliver one PNG on its own. Loaded by `visual-mental-map` and on its own whenever a picture would carry an explanation.
  - `visual-mental-map`: explains complex ideas through small LikeC4 diagrams and connected prose in one of four writing styles. Composes the PDF with Typst on page wireframes; exports Markdown and assets. Requires the OpenViking `simplified-technical-english` skill.
  - `gh-communication`: formats for PR reviews, PR descriptions, issues and review replies, plus the API mechanics for review threads.
  - `jira-communication`: formats for Jira text at PX. Tickets, comments, transition notes, QA verdicts, announcements, release notes.
  - `unslop`: cuts AI tells from any writing and puts a human voice back in.
  - `to-prd`: writes a Product Requirements Document to `tasks/prd-[feature-name].md`. Manual only (`/to-prd`); the agent does not trigger it on its own.
  - `grilling`: interviews you relentlessly about a plan or design, one question at a time, until every decision is resolved.
  - `grill-with-viking`: grills you about a plan or design in rounds and records the resolved terms (glossary) and hard-to-reverse decisions (ADRs) in OpenViking under `viking://~/resources/domain-models/<repo-slug>/`. Manual only (`/grill-with-viking`). Requires the OpenViking MCP tools.
- **[engineer](./plugins/engineer)**: engineering standards that hold regardless of stack. Depends on `utils`.
  - `test-principles`: the standard for writing and judging tests. A test that cannot fail is worthless.
  - `pr-principles`: the standard for opening a PR. Title convention, branch name, and a description a reviewer can act on.
  - `pr-review-principles`: the standard for triaging the review on your own PR. Discard the automation noise, judge every finding on the code, answer before the push.
  - `thermo-nuclear-code-quality-review`: extremely strict maintainability review for abstraction quality, giant files (>1k lines), and spaghetti-condition growth; pushes for ambitious structural simplification ("code judo"). Manual only (`/thermo-nuclear-code-quality-review`). Adapted from Cursor's `cursor-team-kit` (MIT).
  - `Plain` output style: short answers in plain language, depth only when asked, no invented task IDs (`M1`, `T2`, `Phase 3`) in prose or code. Native on Claude Code; on Codex and OpenCode the session-start hook injects it.
  - A session-start hook that points at the test standard, and a prompt hook that names the PR, review-triage or Jira standard when a prompt calls for one.
- **[tlc](./plugins/tlc)**: 14 skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills), grouped by upstream category. Third-party, mixed licenses, not MIT. See [LICENSE](./LICENSE).
  - `architecture`: `domain-analysis`, `modular-decomposition`, `modular-design-principles`, `legacy-migration-planner`, `react-composition-patterns`.
  - `development`: `tlc-spec-driven` (Specify, Design, Tasks, Execute with Python validation gates) and `tlc-spec-lean` (Plan, Build, Review).
  - `quality`, `performance`: `the-judge`, `web-quality-audit`, `perf-web-optimization`.
  - `creation`, `tooling`, `web-automation`: `skill-architect`, `subagent-creator`, `mermaid-studio`, `playwright-skill`.
  - The category is a folder, not a namespace. Skills are still invoked as `/tlc:<skill>`.
  - TLC's `the-judge` reviews a PR and posts one consolidated GitHub review with inline comments via `gh`. `engineer`'s `pr-review-principles` triages the review on your own PR. Different jobs, similar trigger.
  - See the [plugin README](./plugins/tlc/README.md) for per-skill notes.
  - Add or update with `python3 scripts/vendor-tlc.py`. It bumps the plugin's patch version so native plugin hosts see the update.

## Writing for multiple hosts

Where the hosts agree and where they differ. Every plugin here already follows this.

- Hook commands are one string: `"command": "sh \"${CLAUDE_PLUGIN_ROOT}/hooks/x.sh\""`. Codex ignores the `args` form.
- The prompt text arrives as `user_prompt` on Claude Code and `prompt` on Codex. `prompt-router.sh` reads both.
- Edits arrive as `Write` or `Edit` with `file_path` on Claude Code and OpenCode, and as `apply_patch` on Codex with the patch text under `tool_input.command`.
- Only Claude Code sets `CLAUDE_PROJECT_DIR` for hooks. A hook that needs to behave differently elsewhere keys off that.
- Commands are skills with `disable-model-invocation: true`. Codex dropped custom prompts, and OpenCode turns every skill into a slash command anyway.
- Cross-plugin references such as `engineer:pr-principles` resolve on Claude Code and Codex. On OpenCode and Pi the model has to drop the prefix.
- The OpenCode adapter maps SessionStart, UserPromptSubmit and PreToolUse `additionalContext` into the system prompt, a PreToolUse exit 2 or deny into a refused tool call, and a Stop `{"decision":"block"}` into one follow-up prompt with the reason, then `stop_hook_active: true` on the next stop. It is one file with both entrypoints: `setup(ctx)` for OpenCode 2 and `server()` for OpenCode 1.18.29. Pi has no hook adapter yet.

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest, read by Claude Code and Codex
.cursor-plugin/marketplace.json         # marketplace manifest, read by Cursor
schemas/                                # JSON Schemas for .cursor-plugin/ validation
opencode/henrique-plugins.js            # OpenCode adapter: runs each plugin's hooks.json
plugins/
  knowledgebase/
    .claude-plugin/plugin.json          # plugin manifest (mirrored to .cursor-plugin/plugin.json)
    skills/
      oracle/
      product-design/
      software-design/
      systems-architecture/
      people-process/
      mental-models/
      technical-writing/
  utils/
    .claude-plugin/plugin.json
    hooks/                              # Jev commit attribution guard
    skills/
      drawing-charts/
      gh-communication/
      grill-with-viking/
      grilling/
      jira-communication/
      likec4-dsl/
      to-prd/
      unslop/
      visual-communication/
      visual-mental-map/
  engineer/
    .claude-plugin/plugin.json          # depends on utils
    hooks/                              # session-start pointer (+ Plain style off Claude Code), prompt router
    output-styles/                      # Plain
    skills/
      pr-principles/
      pr-review-principles/
      test-principles/
      thermo-nuclear-code-quality-review/
  tlc/
    .claude-plugin/plugin.json          # names each category; a path is scanned one level deep
    vendored.json                       # pins (version + contentHash + license)
    skills/                             # 14 skills, grouped by upstream category
scripts/
  setup-local-hosts.mjs                 # link/unlink plugins into OpenCode and Pi from this checkout
  sync-cursor-manifests.mjs             # mirrors .claude-plugin/ manifests into .cursor-plugin/
  validate-plugins.mjs                  # validates both marketplaces, plugin schemas, and SKILL.md frontmatter
  vendor-tlc.py                         # add / update / status vs TLC registry
```

## Testing & validation

`npm test` runs manifest validation, OpenCode adapter checks, local-host setup checks, hook tests, `visual-mental-map` tests, and `drawing-charts` integration tests. Before the first `drawing-charts` run, install its renderer and browser:

```sh
npm ci --prefix plugins/utils/skills/drawing-charts/scripts
node plugins/utils/skills/drawing-charts/scripts/node_modules/puppeteer/lib/puppeteer/node/cli.js browsers install chrome
npm run test:drawing-charts
```

The chart tests use local Chrome and bundled fonts; they make no image-generation or external service calls.

## Vendoring TLC skills

```bash
python3 scripts/vendor-tlc.py add <skill-name>
python3 scripts/vendor-tlc.py update
python3 scripts/vendor-tlc.py status
```

Commit, push, and update your hosts. Avoid installing the same TLC skills via both this plugin marketplace and TLC's standalone CLI (`npx @tech-leads-club/agent-skills`), or hosts like Codex and OpenCode will load two copies.
