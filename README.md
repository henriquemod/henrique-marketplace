# henrique-plugins

Skills, plugins, hooks, and engineering standards for Claude Code, Codex, Cursor, OpenCode, Pi, Antigravity (`agy`), and 13+ other AI coding harnesses — installed and synced from one repo through an interactive TUI or scriptable CLI.

This repository is a dual native plugin marketplace (`.claude-plugin/marketplace.json` for Claude Code & Codex, `.cursor-plugin/marketplace.json` for Cursor). Antigravity (`agy`) imports plugin directories natively via `agy plugin install`. OpenCode gets symlinks plus a hook adapter. Pi gets managed-clone entries in `~/.pi/agent/settings.json`. Every other harness (Cursor `.cursor/skills`, GitHub Copilot, Gemini CLI, Windsurf, Cline, Roo Code, Hermes, Aider, Kiro, Kilo Code, TRAE, Amazon Q, Augment, and shared `.agents/skills`) gets lockfile-tracked skill installs (copy or symlink, local project or global user scope). `hp` handles all of them.

## Install

You need Node 20+. The repository is public — no SSH keys required.

### Interactive TUI (recommended)

```bash
npx github:henriquemod/henrique-marketplace
```

Or run common commands directly without entering the wizard:

```bash
# Install all 4 plugins into every detected native host
npx github:henriquemod/henrique-marketplace install --all

# Install all 50 skills (including knowledgebase & tlc) into specific harnesses
npx github:henriquemod/henrique-marketplace install --all-skills --agent cursor,claude-code --global

# Install every skill from a plugin or category
npx github:henriquemod/henrique-marketplace install --category tlc/development
npx github:henriquemod/henrique-marketplace install --category knowledgebase/software-design

# Install specific skills
npx github:henriquemod/henrique-marketplace install --skill tlc-spec-lean pr-principles
```

Running via `npx` clones the repo to `~/.local/share/henrique-plugins`, links `~/.local/bin/hp` if that directory exists, and runs the bundled zero-dependency CLI (`bin/hp.js`). From then on, run `hp` directly.

> npm 12 refuses git specs by default (`EALLOWGIT`). Allow it for one run with `npx --allow-git=all github:henriquemod/henrique-marketplace`, or once globally with `npm config set allow-git all`.

Host-specific notes:

- **Codex** runs plugin hooks only after you trust them. Open `codex`, run `/hooks`, and trust the `henrique-plugins` entries (repeat after hook changes). To inspect installed plugins without stalling on other remote marketplaces, pass `-m henrique-plugins`: `codex plugin list -m henrique-plugins`.
- **OpenCode** reads its config at startup. Restart it after `hp install` or `hp sync`.
- **Pi** reads its settings at startup. Restart it after `hp install` or `hp sync`.

## Interactive wizard & CLI commands

Running `hp` (or `hp install`) in a terminal opens an interactive Ink TUI where you can:

1. **Install individual skills** — browse all **50 skills** segregated by **plugin tabs** (`1-5` / `[` `]`: `All`, `knowledgebase`, `utils`, `engineer`, `tlc`) and **collapsible categories** (e.g. `knowledgebase / software-design`, `tlc / development`), live `/` search, `e` expand/collapse all, `space` to toggle a skill or an entire category, `ctrl+a` to select all skills in view, side detail panel with `SKILL.md` preview, harness picker, Global vs Local scope, and Copy vs Symlink.
2. **Install full plugins** — install plugin bundles (`knowledgebase`, `utils`, `engineer`, `tlc` — skills + hooks + output styles) with automatic dependency resolution.
3. **Sync & update** — pull the managed clone and update outdated plugins (by `plugin.json` version) and outdated skills (by SHA-256 content hash in `.agents/.hp-lock.json`).
4. **Remove** — uninstall plugins or individual skills cleanly from chosen harnesses.
5. **Status & catalog browser** — inspect installed versions, hash drift, duplicate skills, and browse the full catalog.

### Common CLI usage

Install individual skills, categories, or the entire skill catalog (local project by default, or `-g` for global):

```bash
hp install --skill tlc-spec-lean
hp install -s tlc-spec-lean pr-principles -a cursor claude-code
hp install -c tlc/development knowledgebase/systems-architecture -a cursor -g
hp install --all-skills -a cursor,windsurf,gemini --global --symlink
```

Install full plugins (with transitive dependencies):

```bash
hp install --all
hp install engineer
hp install --host codex
hp install engineer utils --host claude,opencode
hp install engineer --host cursor
```

Pull latest and sync both installed plugins and hash-tracked skills:

```bash
hp sync
hp update -s tlc-spec-lean
```

Browse catalog, inspect harnesses, check status, or view the audit log:

```bash
hp list                   # interactive browser in TTY, grouped catalog in pipes
hp list --agents          # show all 19 supported harnesses + detected status
hp list --json            # machine-readable catalog
hp status                 # versions, skill hash drift, and duplicate warnings
hp status --json
hp audit -n 20            # recent install / update / remove audit log
```

Remove a plugin or skill:

```bash
hp remove tlc --host codex
hp remove -s tlc-spec-lean -a cursor
hp remove -s tlc-spec-lean -g
```

Supported harness IDs (aliases like `claude-code`, `antigravity`, `copilot` also work):
- **Native plugin hosts**: `claude`, `codex`, `opencode`, `pi`, `agy`
- **Multi-harness skill targets**: `cursor` (also ships native `.cursor-plugin/` manifests), `github-copilot`, `gemini`, `windsurf`, `cline`, `roo`, `hermes`, `agents`, `aider`, `kiro`, `kilocode`, `trae`, `amazon-q`, `augment`

Rerunning `hp install` is safe and idempotent — it skips plugins at the current version and skills whose lockfile content hash already matches.

### Native host CLIs & `npx skills` (optional alternatives)

You can also install directly through a host's native marketplace CLI:

- **Claude Code:** `claude plugin marketplace add henriquemod/henrique-marketplace` then `claude plugin install <plugin>@henrique-plugins`
- **Codex:** `codex plugin marketplace add https://github.com/henriquemod/henrique-marketplace.git` then `codex plugin add <plugin>@henrique-plugins`
- **Cursor:** add `https://github.com/henriquemod/henrique-marketplace` in Cursor, then `/add-plugin <name>`
- **Antigravity (`agy`):** `agy plugin install ./plugins/<plugin>`
- **`npx skills`:** if you prefer Vercel's generic CLI, pass `--full-depth` so it also discovers the nested `knowledgebase` and `tlc` categories (`npx skills add henriquemod/henrique-marketplace --full-depth --list`). Without `--full-depth`, `npx skills` only sees the 15 top-level skills and skips hooks/plugins.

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
| Mechanism | `.claude-plugin/` marketplace via `hp` | `.claude-plugin/` marketplace via `hp` | `.cursor-plugin/` marketplace + `hp` skills | symlinks in `~/.config/opencode/skills/henrique-plugins/` | `skills` entries in `~/.pi/agent/settings.json` | `agy plugin install` into `~/.gemini/config/plugins/` | `hp install` copy/symlink + `.agents/.hp-lock.json` |
| Hooks | `hooks/hooks.json`, native | same file, native, trusted once via `/hooks` | not yet mapped | same file, run by `opencode/henrique-plugins.js` | not yet supported | staged by `agy plugin install` | skills only |
| Plain output style | `output-styles/`, native | injected by `engineer` session-start hook | not yet mapped | same hook, through adapter | not yet supported | not yet supported | skills only |
| Sees a change | `plugin.json` bump + `hp sync` | `plugin.json` bump + `hp sync` | `plugin.json` bump / `hp sync` | `hp sync` + restart | `hp sync` + restart | `plugin.json` bump + `hp sync` | `hp sync` (SHA-256 hash check) |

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
bin/hp.js                               # bundled self-contained Ink TUI + CLI (zero runtime deps)
cli/src/                                # TypeScript source for hp CLI and Ink TUI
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
  build-cli.mjs                         # esbuild bundler for bin/hp.js
  sync-cursor-manifests.mjs             # mirrors .claude-plugin/ manifests into .cursor-plugin/
  validate-plugins.mjs                  # validates both marketplaces, plugin schemas, and SKILL.md frontmatter
  vendor-tlc.py                         # add / update / status vs TLC registry
```

## Testing & validation

`npm test` runs TypeScript typechecking, CLI bundling, manifest validation, CLI unit tests, OpenCode adapter checks, hook tests, `visual-mental-map` tests, and `drawing-charts` integration tests. Before the first `drawing-charts` run, install its renderer and browser:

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

Commit, push, and update your hosts (`hp sync`). Avoid installing the same TLC skills via both this plugin marketplace and TLC's standalone CLI (`npx @tech-leads-club/agent-skills`), or hosts like Codex and OpenCode will load two copies.
