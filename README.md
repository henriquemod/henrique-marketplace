# henrique-plugins

Skills for Claude Code, Codex, OpenCode, Pi and Antigravity; hooks and an output style for Claude Code, Codex and OpenCode, installed from one repo with one command.

The repo is a Claude Code plugin marketplace. Codex reads the same manifests, so it gets a marketplace too. Antigravity (`agy`) imports each `.claude-plugin/` directory natively through `agy plugin install`. OpenCode has no marketplace, so it gets symlinks and a small adapter that runs the same hooks. Pi reads skill paths from `~/.pi/agent/settings.json`, so `hp` adds one stable managed-clone directory per plugin. `bin/hp.js` handles all five.

## Install

You need Node and SSH access to GitHub. The repo is private.

```bash
npx github:henriquemod/henrique-marketplace install
```

That clones the repo to `~/.local/share/henrique-plugins`, installs every plugin into every host it finds on `PATH`, and links `~/.local/bin/hp` if that directory exists. From then on, use `hp`. If `~/.local/bin` is not on your `PATH`, call `~/.local/share/henrique-plugins/bin/hp.js` instead.

npm 12 refuses git specs by default and fails with `EALLOWGIT`. Allow it for this one command:

```bash
npx --allow-git=all github:henriquemod/henrique-marketplace install
```

Or once, for good: `npm config set allow-git all`.

Two steps `hp` cannot do for you:

- Codex runs plugin hooks only after you trust them. Open `codex`, run `/hooks`, and trust the `henrique-plugins` entries. Codex trusts a hook by its hash, so repeat this after any hook changes.
- OpenCode reads its config at startup. Restart it after `hp install` or `hp sync`.
- Pi reads its settings at startup. Restart it after `hp install` or `hp sync`.

## Common cases

Install one plugin into every host on the machine:

```bash
hp install engineer
```

Install everything into one host only:

```bash
hp install --host codex
```

Install two plugins into two hosts:

```bash
hp install engineer utils --host claude,opencode
```

Pull the latest repo and update whatever each host already has:

```bash
hp sync
```

See what each host has, which versions are behind the repo, and which skills are installed twice:

```bash
hp status
```

Remove a plugin from one host:

```bash
hp remove tlc --host codex
```

Host names are `claude`, `codex`, `opencode`, `pi` and `agy`. Plugin names are the ones in the list below. Without `--host`, `hp` targets every host whose CLI answers `--version`. Without plugin names, it targets every plugin. `hp` installs declared plugin dependencies first.

Rerunning `hp install` is safe. It skips what is already at the repo's version.

## Using the skills

The same skill has a different name on each host.

| Host | Skill | Command-style skill |
| --- | --- | --- |
| Claude Code | `/engineer:test-principles` | `/utils:to-prd` |
| Codex | `$engineer:test-principles` | `$utils:to-prd` |
| OpenCode | `/test-principles` | `/to-prd` |
| Pi | `/skill:test-principles` | `/skill:to-prd` |

OpenCode and Pi drop the plugin prefix. Skills that mention another skill by its prefixed name (`engineer:pr-principles`) still work there; the model drops the prefix.

Hooks run on their own. On Claude Code and Codex the hosts run `hooks/hooks.json` natively. On OpenCode, `opencode/henrique-plugins.js` runs the same scripts. Pi support currently covers skills; its hook adapter is a separate follow-up.

## Without hp

The same install by hand:

```bash
# Claude Code
claude plugin marketplace add henriquemod/henrique-marketplace
claude plugin install engineer@henrique-plugins

# Codex
codex plugin marketplace add git@github.com:henriquemod/henrique-marketplace.git
codex plugin add engineer@henrique-plugins

# OpenCode
git clone git@github.com:henriquemod/henrique-marketplace.git ~/.local/share/henrique-plugins
ln -s ~/.local/share/henrique-plugins/plugins/engineer ~/.config/opencode/skills/henrique-plugins/engineer
ln -s ~/.local/share/henrique-plugins/opencode/henrique-plugins.js ~/.config/opencode/plugins/henrique-plugins.js

# Pi — merge one entry per plugin into ~/.pi/agent/settings.json:
# {
#   "skills": ["~/.local/share/henrique-plugins/plugins/engineer"]
# }

# Antigravity (agy)
agy plugin install ~/.local/share/henrique-plugins/plugins/engineer
```

## How each host loads it

| | Claude Code | Codex | OpenCode | Pi | Antigravity (`agy`) |
| --- | --- | --- | --- | --- | --- |
| Mechanism | marketplace, native | same `.claude-plugin/` manifests, native | symlinks in `~/.config/opencode/skills/henrique-plugins/` | `skills` entries in `~/.pi/agent/settings.json` | `agy plugin install` converts each plugin into `~/.gemini/config/plugins/` |
| Hooks | `hooks/hooks.json`, native | same file, native, trusted once via `/hooks` | same file, run by `opencode/henrique-plugins.js` | not yet supported | staged by `agy plugin install`, but hook scripts speak Claude/Codex JSON (not Antigravity protojson yet) |
| Plain output style | `output-styles/`, native | injected by the `engineer` session-start hook | same hook, through the adapter | not yet supported | not yet supported |
| Sees a change | after a `plugin.json` version bump and `hp sync` | same | on the next restart; the links point at the checkout | on the next restart; entries point at the managed clone | after a `plugin.json` version bump and `hp sync` |

Claude Code, Codex and Antigravity track plugins by their `plugin.json` version. Content pushed without a bump never reaches another machine. `hp status` shows which installed versions are behind the repo. `vendor-tlc.py` bumps `tlc` on its own; bump the other plugins by hand.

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
  - `design-taste-frontend`: frontend standard for landing pages, portfolios and redesigns. Read the brief first, pick a real design system when one fits, audit before a redesign, run the pre-flight check before shipping. Not for dashboards or multi-step product UI.
  - `Plain` output style: short answers in plain language, depth only when asked, no invented task IDs (`M1`, `T2`, `Phase 3`) in prose or code. Native on Claude Code; on Codex and OpenCode the session-start hook injects it.
  - A session-start hook that points at the test standard, and a prompt hook that names the PR, review-triage or Jira standard when a prompt calls for one.
- **[px-torre-core](./plugins/px/px-torre-core)**: skills for the `px-torre-core` repo. Depends on `engineer`.
  - `inertia-parity-fix`: end-to-end flow for a Jira ticket on a screen already migrated to Inertia (V2), from decoding the product request to the PR and ticket triage.
  - `flaky-test`: what makes a test flaky in this repo. 16 classes, each with its log signature, its code signature and its fix, plus the flaky-versus-real-failure verdict rule.
  - `flaky-test-analysis [repo|branch|path]`: user-invoked audit of a scope for latent flakes, using the catalogue's code signatures. Defaults to `branch`. Never runs the full suite, only the ranked offenders.
- **[px-cover](./plugins/px/px-cover)**: generates PHPUnit tests for one `px-torre-core` class with five agents modeled on Uber's AutoCover: preparer, generator, executor, validator and fixer. A test stays only if it passes and kills an Infection mutant that the existing suite misses. Depends on `engineer`.
  - `px-cover <app/Path/Class.php>`: runs the loop. The decisions are made by scripts, not prompts. `scripts/check.py` runs PHPUnit with pcov, Infection and Pint inside the app container and returns one verdict per test method. `scripts/loop.py` owns the ledger, drops duplicate candidates, rolls back a fix that broke a passing test, maps the class's dependencies, and moves accepted tests into the real file through `nikic/php-parser` (`scripts/tests.php`).
- **[debloat](./plugins/debloat)**: finds tests that cost more than they protect, and backs every deletion with evidence. Depends on `engineer` and `px-cover`.
  - `php-test [branch|repo|path]`: audits a PHPUnit suite. `scripts/audit.py` scans every test method through `nikic/php-parser` for dead, skipped, assertion-free, mock-only, status-only, framework-structure and templated tests, and ranks them by the sampled low-value rate times JUnit seconds. `scripts/redundancy.py` lists coverage-subsumed cases and runs Infection with chosen tests left out, to show the mutants only they kill. Reports only; `branch` (the default) is the admission check for the tests a PR adds. Calibrated on `px-torre-core`.
- **[comment-guardrails](./plugins/comment-guardrails)**: keeps code comments earning their lines.
  - A session-start hook that resets state and a pre-edit hook that injects the comment standard before the first edit.
  - `comment-review`: judges the comments in a diff, branch or PR.
  - `comment-audit`: repo-wide sweep for comment debt, ranked by cost to a future reader.
- **[spec-guard](./plugins/spec-guard)**: blocks a `git push` whose new commits carry spec-driven scratch files. Commit them freely; they never reach the PR.
- **[tlc](./plugins/tlc)**: 14 skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills), grouped by upstream category. Third-party, mixed licenses, not MIT. See [LICENSE](./LICENSE).
  - `architecture`: `domain-analysis`, `modular-decomposition`, `modular-design-principles`, `legacy-migration-planner`, `react-composition-patterns`.
  - `development`: `tlc-spec-driven` (Specify, Design, Tasks, Execute with Python validation gates) and `tlc-spec-lean` (Plan, Build, Review).
  - `quality`, `performance`: `the-judge`, `web-quality-audit`, `perf-web-optimization`.
  - `creation`, `tooling`, `web-automation`: `skill-architect`, `subagent-creator`, `mermaid-studio`, `playwright-skill`.
  - The category is a folder, not a namespace. Skills are still invoked as `/tlc:<skill>`.
  - TLC's `the-judge` reviews a PR and posts one consolidated GitHub review with inline comments via `gh`. `engineer`'s `pr-review-principles` triages the review on your own PR. Different jobs, similar trigger.
  - See the [plugin README](./plugins/tlc/README.md) for per-skill notes.
  - Add or update with `python3 scripts/vendor-tlc.py`. It bumps the plugin's patch version so `hp sync` reaches other machines.

## Writing for four hosts

Where the hosts agree and where they differ. Every plugin here already follows this.

- Hook commands are one string: `"command": "sh \"${CLAUDE_PLUGIN_ROOT}/hooks/x.sh\""`. Codex ignores the `args` form.
- The prompt text arrives as `user_prompt` on Claude Code and `prompt` on Codex. `prompt-router.sh` reads both.
- Edits arrive as `Write` or `Edit` with `file_path` on Claude Code and OpenCode, and as `apply_patch` on Codex with the patch text under `tool_input.command`. `pre-edit.sh` reads both.
- Only Claude Code sets `CLAUDE_PROJECT_DIR` for hooks. A hook that needs to behave differently elsewhere keys off that.
- Commands are skills with `disable-model-invocation: true`. Codex dropped custom prompts, and OpenCode turns every skill into a slash command anyway.
- Cross-plugin references such as `engineer:pr-principles` resolve on Claude Code and Codex. On OpenCode and Pi the model has to drop the prefix.
- The OpenCode adapter maps SessionStart, UserPromptSubmit and PreToolUse `additionalContext` into the system prompt, a PreToolUse exit 2 or deny into a refused tool call, and a Stop `{"decision":"block"}` into one follow-up prompt with the reason, then `stop_hook_active: true` on the next stop. It is one file with both entrypoints: `setup(ctx)` for OpenCode 2 and `server()` for OpenCode 1.18.29. Pi has no hook adapter yet.

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest, read by Claude Code and Codex
bin/hp.js                               # install / sync / remove / status across the five hosts
opencode/henrique-plugins.js            # OpenCode adapter: runs each plugin's hooks.json
plugins/
  knowledgebase/
    .claude-plugin/plugin.json          # plugin manifest, read by Claude Code and Codex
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
    skills/
      gh-communication/
      jira-communication/
      unslop/
      to-prd/
      grilling/
      grill-with-viking/
  engineer/
    .claude-plugin/plugin.json          # depends on utils
    hooks/                              # session-start pointer (+ Plain style off Claude Code), prompt router
    output-styles/                      # Plain
    skills/
      test-principles/
      pr-principles/
      pr-review-principles/
      design-taste-frontend/
  px/                                   # company-specific plugins
    px-torre-core/
      .claude-plugin/plugin.json        # depends on engineer
      skills/
        inertia-parity-fix/
        flaky-test/                    # the flake catalogue the audit reads
        flaky-test-analysis/           # user-invoked: audit a scope for latent flakes
    px-cover/
      .claude-plugin/plugin.json        # depends on engineer
      agents/                           # preparer, generator, executor, validator, fixer
      skills/
        px-cover/                      # the loop; scripts/ hold the verdict, ledger and AST splicing
  debloat/
    .claude-plugin/plugin.json          # depends on engineer, px-cover (its check.py runs Infection)
    skills/
      php-test/                         # the audit; scripts/ hold the scan, the ranking and the leave-out runs
  comment-guardrails/
    .claude-plugin/plugin.json
    hooks/                              # session-start + pre-edit
    standards/                          # the comment standard itself
    skills/
      comment-review/
      comment-audit/
  spec-guard/
    .claude-plugin/plugin.json
    hooks/                              # push gate
  tlc/
    .claude-plugin/plugin.json          # names each category; a path is scanned one level deep
    vendored.json                       # pins (version + contentHash + license)
    skills/                             # 14 skills, grouped by upstream category
scripts/
  vendor-tlc.py                         # add / update / status vs TLC registry
```

`npm test` runs the `hp` and adapter checks, the hook checks, visual-mental-map tests and drawing-charts integration tests. Before the first drawing-charts run, install its renderer and browser:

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

Commit, push, then `hp sync` on each machine.

Install these skills only through this repo. TLC's own CLI (`npx @tech-leads-club/agent-skills`) puts a second copy under `~/.codex/skills` or `~/.config/opencode/skills`, and Codex and OpenCode then load both. `hp status` lists such duplicates.
