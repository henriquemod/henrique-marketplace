# henrique-plugins

Skills, plugins, hooks, and engineering standards for Claude Code, Codex, Cursor, OpenCode, Pi, Antigravity (`agy`), and 13+ other AI coding harnesses — installed and synced from one repo through an interactive TUI or scriptable CLI.

This repository is a dual native plugin marketplace (`.claude-plugin/marketplace.json` for Claude Code & Codex, `.cursor-plugin/marketplace.json` for Cursor). Antigravity (`agy`) gets absolute skill-directory entries in `~/.gemini/config/skills.json` so both terminal `agy` and T3 Code load them. OpenCode gets symlinks plus a hook adapter. Pi gets managed-clone entries in `~/.pi/agent/settings.json`. Every other harness (Cursor `.cursor/skills`, GitHub Copilot, Gemini CLI, Windsurf, Cline, Roo Code, Hermes, Aider, Kiro, Kilo Code, TRAE, Amazon Q, Augment, and shared `.agents/skills`) gets lockfile-tracked skill installs (copy or symlink, local project or global user scope). `hp` handles all of them.

## Install

You need Node 20+ to run `hp` (the bundled `archify` skill CLI requires Node.js 18+). The repository is public — no SSH keys required.

### Interactive TUI (recommended)

```bash
npx github:henriquemod/henrique-marketplace
```

Or run common commands directly without entering the wizard:

```bash
# Install all 4 plugins into every detected native host
npx github:henriquemod/henrique-marketplace install --all

# Install all 39 skills (including knowledgebase & tlc) into specific harnesses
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

1. **Install individual skills** — browse all **39 skills** segregated by **plugin tabs** (`1-5` / `[` `]`: `All`, `knowledgebase`, `utils`, `engineer`, `tlc`) and **collapsible categories** (e.g. `knowledgebase / software-design`, `tlc / development`), live `/` search, `e` expand/collapse all, `space` to toggle a skill or an entire category, `ctrl+a` to select all skills in view, side detail panel with `SKILL.md` preview, harness picker, Global vs Local scope, and Copy vs Symlink.
2. **Install full plugins** — install plugin bundles (`knowledgebase`, `utils`, `engineer`, `tlc` — skills + hooks) with automatic dependency resolution.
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
hp prefs                  # view or manage remembered harnesses (~/.config/henrique-plugins/preferences.json)
hp prefs --reset          # revert to auto-detected harnesses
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
- **Antigravity (`agy`):** `hp install --host agy` (writes absolute skill directories to `~/.gemini/config/skills.json` so both terminal `agy` and T3 Code load them)
- **`npx skills`:** if you prefer Vercel's generic CLI, pass `--full-depth` so it also discovers the nested `knowledgebase` and `tlc` categories (`npx skills add henriquemod/henrique-marketplace --full-depth --list`). Without `--full-depth`, `npx skills` only sees the 17 top-level skills and skips hooks/plugins.

## Using the skills

The same skill has a different invocation prefix on each host.

| Host | Skill | Command-style skill |
| --- | --- | --- |
| Claude Code | `/engineer:test-principles` | `/utils:grill-with-viking` |
| Codex | `$engineer:test-principles` | `$utils:grill-with-viking` |
| Cursor | `/test-principles` | `/grill-with-viking` |
| OpenCode | `/test-principles` | `/grill-with-viking` |
| Pi | `/skill:test-principles` | `/skill:grill-with-viking` |

OpenCode, Cursor, and Pi drop the plugin prefix. Skills that mention another skill by its prefixed name (`engineer:pr-principles`) still work there; the model drops the prefix.

Hooks run on their own. On Claude Code and Codex the hosts run `hooks/hooks.json` natively. On OpenCode, `opencode/henrique-plugins.js` runs the same scripts. Pi support currently covers skills; its hook adapter is a separate follow-up.

## How each host loads it

| | Claude Code | Codex | Cursor | OpenCode | Pi | Antigravity (`agy`) | Other harnesses |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Mechanism | `.claude-plugin/` marketplace via `hp` | `.claude-plugin/` marketplace via `hp` | `.cursor-plugin/` marketplace + `hp` skills | symlinks in `~/.config/opencode/skills/henrique-plugins/` | `skills` entries in `~/.pi/agent/settings.json` | `entries` in `~/.gemini/config/skills.json` | `hp install` copy/symlink + `.agents/.hp-lock.json` |
| Hooks | `hooks/hooks.json`, native | same file, native, trusted once via `/hooks` | not yet mapped | same file, run by `opencode/henrique-plugins.js` | not yet supported | not yet supported | skills only |
| Sees a change | `plugin.json` bump + `hp sync` | `plugin.json` bump + `hp sync` | `plugin.json` bump / `hp sync` | `hp sync` + restart | `hp sync` + restart | `hp sync` | `hp sync` (SHA-256 hash check) |

After editing a `.claude-plugin/plugin.json`, run `npm run sync-cursor` and `npm run validate` to keep `.cursor-plugin/` in sync. `vendor-tlc.py` and `vendor-archify.py` keep both manifests in sync automatically.

## Plugins

- **[knowledgebase](./plugins/knowledgebase)**: book-derived knowledge skills for design and software craft.
  - `oracle` routes a goal to the most relevant books and chapters.
  - Books are grouped under product design, software design, systems architecture, people and process, mental models, and technical writing.
  - See the [complete knowledgebase catalog](./plugins/knowledgebase/README.md).
- **[utils](./plugins/utils)**: utility skills for day-to-day development and a [Jev commit attribution guard](./plugins/utils/hooks/README.md). Export `JEV_API` before starting your host.
  - `gh-communication`: formats for PR reviews, PR descriptions, issues and review replies, plus the API mechanics for review threads.
  - `jira-communication`: formats for Jira text at PX. Tickets, comments, transition notes, QA verdicts, announcements, release notes.
  - `unslop`: cuts AI tells from any writing and puts a human voice back in.
  - `grilling`: interviews you relentlessly about a plan or design, one question at a time, until every decision is resolved.
  - `grill-with-viking`: grills you about a plan or design in rounds and records the resolved terms (glossary) and hard-to-reverse decisions (ADRs) in OpenViking under `viking://~/resources/domain-models/<repo-slug>/`. Manual only (`/grill-with-viking`). Requires the OpenViking MCP tools.
  - `verify-this`: proves or disproves a bug fix, behavior, or performance/memory claim with repeatable before/after evidence and a `VERIFIED` / `NOT VERIFIED` / `INCONCLUSIVE` verdict.
  - `csi`: investigates engineering claims, PR review comments, discrepancies, and technical questions with domain-matched proof (screenshots for UI, logs/tables/numbers for backend, before/after comparisons for regressions or performance) before answering, contesting, or deferring.
  - `council`: runs three parallel read-only flagship model delegates from different providers to audit or score a review across rounds and summarizes the results table in the thread and PR description.
  - `browsing`: routes browser tasks by mode: `agent-browser` (with install check and CLI-served `core`/`dogfood` skills) for autonomous QA and validation, or the closest visible browser (harness built-in browser, then MCPs/extensions, then native OS browser) for user-facing pages, never substituting `curl` or throwaway scripts.
  - `archify`: generates validated standalone interactive HTML diagrams (architecture, workflow, sequence, dataflow, lifecycle, ERD, class, tree, timeline, waterfall), one-page explainers, guided stories, and repository code analysis. Requires **Node.js 18+**. Vendored unmodified from [tt-a1i/archify](https://github.com/tt-a1i/archify) (Apache-2.0, third-party, not MIT — see [LICENSE](./LICENSE) and [plugins/utils/vendored.json](./plugins/utils/vendored.json)); update with `python3 scripts/vendor-archify.py`.
- **[engineer](./plugins/engineer)**: engineering standards that hold regardless of stack.
  - `babysit-pr`: monitors a pull request through review and CI using `watch_pull_request` (in T3 Code) or the bundled `scripts/pr-wait` watcher, handling bot reviews, checks, and base-branch drift without polling loops.
  - `test-principles`: the standard for deciding coverage, writing, and reviewing tests — default to no new test unless guarding a consequential regression, with independent oracles and red-to-green evidence.
  - `pr-principles`: the standard for opening a PR. Title convention, branch name, and a description a reviewer can act on.
  - `pr-review-canvas`: generates a standalone interactive HTML PR review walkthrough with reviewer annotations, collapsed boilerplate, and moved-code diff detection. Manual only (`/pr-review-canvas`).
  - `pr-review-principles`: the standard for triaging the review on your own PR. Discard the automation noise, judge every finding on the code, answer before the push.
  - `technical-writing`: standards for writing, editing, and reviewing technical docs, READMEs, RFCs, guides, PR descriptions, and commit messages (Diátaxis modes, Google developer style, STE, and Global English).
  - `thermo-nuclear-code-quality-review`: extremely strict maintainability review for abstraction quality, giant files (>1k lines), and spaghetti-condition growth; pushes for ambitious structural simplification ("code judo"). Manual only (`/thermo-nuclear-code-quality-review`). Adapted from Cursor's `cursor-team-kit` (MIT).
- **[tlc](./plugins/tlc)**: vendored skill from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills), grouped by upstream category. Third-party, not MIT. See [LICENSE](./LICENSE).
  - `development`: `tlc-spec-lean` (Plan, Build, Review).
  - The category is a folder, not a namespace. Skills are still invoked as `/tlc:<skill>`.
  - See the [plugin README](./plugins/tlc/README.md) for details.
  - Add or update with `python3 scripts/vendor-tlc.py`. It bumps the plugin's patch version so native plugin hosts see the update.

## Writing for multiple hosts

Where the hosts agree and where they differ. Every plugin here already follows this.

- Hook commands are one string: `"command": "sh \"${CLAUDE_PLUGIN_ROOT}/hooks/x.sh\""`. Codex ignores the `args` form.
- The prompt text arrives as `user_prompt` on Claude Code and `prompt` on Codex.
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
    vendored.json                       # upstream pin for archify (tag + commit + contentHash + license)
    hooks/                              # Jev commit attribution guard
    skills/
      archify/                          # vendored from tt-a1i/archify (Apache-2.0)
      browsing/
      council/
      csi/
      gh-communication/
      grill-with-viking/
      grilling/
      jira-communication/
      unslop/
      verify-this/
  engineer/
    .claude-plugin/plugin.json
    skills/
      babysit-pr/
      pr-principles/
      pr-review-canvas/
      pr-review-principles/
      technical-writing/
      test-principles/
      thermo-nuclear-code-quality-review/
  tlc/
    .claude-plugin/plugin.json          # names each category; a path is scanned one level deep
    vendored.json                       # pins (version + contentHash + license)
    skills/                             # vendored skills, grouped by upstream category
scripts/
  build-cli.mjs                         # esbuild bundler for bin/hp.js
  sync-cursor-manifests.mjs             # mirrors .claude-plugin/ manifests into .cursor-plugin/
  validate-plugins.mjs                  # validates both marketplaces, plugin schemas, and SKILL.md frontmatter
  vendor-archify.py                     # update / status vs tt-a1i/archify release tags
  vendor-tlc.py                         # add / update / status vs TLC registry
```

## Testing & validation

`npm test` runs TypeScript typechecking, CLI bundling, manifest validation, CLI unit tests, OpenCode adapter checks, and hook tests.

## Vendoring upstream skills

### TLC (`plugins/tlc`)

```bash
python3 scripts/vendor-tlc.py add <skill-name>
python3 scripts/vendor-tlc.py update
python3 scripts/vendor-tlc.py status
```

### Archify (`plugins/utils/skills/archify`)

```bash
python3 scripts/vendor-archify.py update v3.3.5   # pin a specific release tag
python3 scripts/vendor-archify.py update          # update to latest release tag
python3 scripts/vendor-archify.py status          # verify tree integrity and check upstream
```

Commit, push, and update your hosts (`hp sync`). Avoid installing the same vendored skills via both this plugin marketplace and standalone installers (such as `npx @tech-leads-club/agent-skills` or global `~/.claude/skills/archify` / `~/.agents/skills/archify`), or hosts may load two copies.
