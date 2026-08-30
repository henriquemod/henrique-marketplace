# henrique-plugins

One set of skills, hooks and standards, installed the same way into Claude Code, Codex and OpenCode.

The repo is a Claude Code plugin marketplace. Codex reads that same manifest format natively, so both get it as a marketplace. OpenCode has no marketplace, so it gets symlinks plus a small adapter that runs the same hooks. `bin/hp.js` drives all three.

## Install

```bash
npx github:henriquemod/henrique-marketplace install
```

The repo is private, so this needs SSH access to GitHub. It clones the repo to `~/.local/share/henrique-plugins` (pulls it on later runs) and runs `hp` from there, so nothing points into npm's cache. The same without npx:

```bash
git clone git@github.com:henriquemod/henrique-marketplace.git ~/.local/share/henrique-plugins
~/.local/share/henrique-plugins/bin/hp.js install
```

`install` puts every plugin into every host found on `PATH`, and links `~/.local/bin/hp` when that directory exists. Narrow it with names and `--host`:

```bash
hp install engineer utils --host codex,opencode
hp status            # what each host has, which versions are behind, duplicate skills
hp sync              # pull the managed clone, then update whatever each host already has
hp remove tlc --host codex
```

Two things `hp` cannot do for you:

- **Codex runs plugin hooks only after you trust them once.** Open `codex`, run `/hooks`, trust the `henrique-plugins` entries. Repeat after any hook change (the trust is per hook hash).
- **OpenCode reads config at startup.** Restart it after `install` or `sync`.

Without `hp`, the same thing by hand:

```
claude plugin marketplace add henriquemod/henrique-marketplace && claude plugin install engineer@henrique-plugins
codex plugin marketplace add git@github.com:henriquemod/henrique-marketplace.git && codex plugin add engineer@henrique-plugins
ln -s <repo>/plugins/engineer ~/.config/opencode/skills/henrique-plugins/engineer
ln -s <repo>/opencode/henrique-plugins.js ~/.config/opencode/plugins/henrique-plugins.js
```

## How each host loads it

| | Claude Code | Codex | OpenCode |
| --- | --- | --- | --- |
| Mechanism | marketplace, native | same `.claude-plugin/` manifests, read natively | symlinks in `~/.config/opencode/skills/henrique-plugins/` |
| Skill names | `/engineer:test-principles` | `$engineer:test-principles` | `/test-principles` (flat, no plugin prefix) |
| Hooks | `hooks/hooks.json`, native | same file, native, trusted once via `/hooks` | same file, run by `opencode/henrique-plugins.js` |
| Plain output style | `output-styles/`, native | injected by the `engineer` session-start hook | same hook, through the adapter |
| Picks up a change | after a `plugin.json` version bump and `hp sync` | same | immediately; the links point at the checkout |

Versions matter for Claude Code and Codex: both cache a plugin by its `plugin.json` version, so content pushed without a bump never reaches another machine. `hp status` shows which installed versions are behind the repo. `vendor-tlc.py` bumps `tlc` itself; bump the others by hand.

## Writing for three hosts

What the hosts agree on, and where they differ. Every plugin here already follows this.

- Hook commands are one string: `"command": "sh \"${CLAUDE_PLUGIN_ROOT}/hooks/x.sh\""`. Codex ignores the `args` form.
- The prompt text arrives as `user_prompt` on Claude Code and `prompt` on Codex; `prompt-router.sh` reads both.
- Edits arrive as `Write`/`Edit` with `file_path` on Claude Code and OpenCode, and as `apply_patch` on Codex, with the patch text under `tool_input.command`; `pre-edit.sh` reads both.
- `CLAUDE_PROJECT_DIR` is set by Claude Code hooks only. A hook that needs to behave differently elsewhere keys off that.
- Commands are skills with `disable-model-invocation: true`. Codex dropped custom prompts, and OpenCode turns every skill into a slash command anyway.
- Cross-plugin references such as `engineer:pr-principles` resolve on Claude Code and Codex. OpenCode names skills without the plugin, so the model has to drop the prefix there.
- The OpenCode adapter maps: SessionStart, UserPromptSubmit and PreToolUse `additionalContext` into the system prompt; a PreToolUse exit 2 or deny into a refused tool call; a Stop `{"decision":"block"}` into one follow-up prompt with the reason, then `stop_hook_active: true` on the next stop.

## Plugins

- **[knowledgebase](./plugins/knowledgebase)** — Book-derived knowledge skills for design and software craft.
  - `oracle` — Routes a goal to the most relevant books and chapters.
  - Books are grouped under product design, software design, systems architecture, people and process, and mental models.
  - See the [complete knowledgebase catalog](./plugins/knowledgebase/README.md).
- **[utils](./plugins/utils)** — Utility skills for day-to-day development workflows.
  - `gh-communication` — Standard formats for PR reviews, PR descriptions, issues, and review replies, plus the API mechanics for review threads.
  - `jira-communication` — Standard formats for Jira text at PX — tickets, comments, transition notes, QA verdicts, announcements, release notes.
  - `unslop` — Cuts AI tells from any writing and puts a human voice back in.
  - `to-prd` — Writes a Product Requirements Document (PRD) to `tasks/prd-[feature-name].md`. Manual only (`/to-prd`); the agent does not auto-trigger it.
- **[engineer](./plugins/engineer)** — Engineering standards that hold regardless of stack. Depends on `utils`.
  - `test-principles` — The standard for writing and judging tests; a test that cannot fail is worthless.
  - `pr-principles` — The standard for opening a PR: title convention, branch name, and a description a reviewer can act on.
  - `pr-review-principles` — The standard for triaging the review on your own PR: discard the automation noise, judge every finding on the code, answer before the push.
  - `design-taste-frontend` — Anti-slop frontend standard for landing pages, portfolios, and redesigns: read the brief first, pick a real design system when one fits, audit before a redesign, and run the pre-flight check before shipping. Not for dashboards or multi-step product UI.
  - `Plain` output style — short answers in plain language, depth only when asked, and no invented task IDs (`M1`, `T2`, `Phase 3`) in prose or code. Native on Claude Code (`force-for-plugin`); on Codex and OpenCode the session-start hook injects it.
  - Session-start hook injecting a one-line pointer to the test standard, and a prompt hook that names the PR, review-triage or Jira standard on any prompt that calls for one.
- **[px-torre-core](./plugins/px/px-torre-core)** — Company-specific skills for the `px-torre-core` repo. Depends on `engineer`.
  - `inertia-parity-fix` — End-to-end flow for a Jira ticket on a screen already migrated to Inertia (V2), from decoding the product request to the PR and ticket triage.
  - `flaky-test` — The catalogue of what makes a test flaky in this repo: 16 classes earned commit by commit, each with its log signature, its code signature, and its canonical fix, plus the flaky-vs-real-failure verdict rule.
  - `flaky-test-analysis [repo|branch|path]` — User-invoked skill that audits a scope for latent flakes using the catalogue's code signatures. Defaults to `branch`; never runs the full suite, only the ranked offenders.
- **[comment-guardrails](./plugins/comment-guardrails)** — Keeps code comments earning their lines.
  - Session-start hook resetting state, a pre-edit hook injecting the comment standard before the first edit, and a stop hook that reviews every comment written.
  - `comment-review` — Judges the comments in a diff, branch, or PR.
  - `comment-audit` — Repo-wide sweep for comment debt, ranked by cost to a future reader.
- **[spec-guard](./plugins/spec-guard)** — Blocks a `git push` whose new commits carry spec-driven scratch files, so they can be committed freely and never reach the PR.
- **[tlc](./plugins/tlc)** — 13 skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills), grouped under their upstream category. Third-party, mixed licenses, not MIT — see [LICENSE](./LICENSE).
  - `architecture` — `domain-analysis`, `modular-decomposition`, `modular-design-principles`, `legacy-migration-planner`, `react-composition-patterns`.
  - `development` — `tlc-spec-driven`, Spec → Design → Tasks → Execute with Python validation gates.
  - `quality`, `performance` — `pr-review`, `web-quality-audit`, `perf-web-optimization`.
  - `creation`, `tooling`, `web-automation` — `skill-architect`, `subagent-creator`, `mermaid-studio`, `playwright-skill`.
  - The category is a folder, not a namespace — skills are still invoked as `/tlc:<skill>`.
  - Note the overlap: TLC's `pr-review` posts inline comments via `gh`, while `engineer`'s `pr-review-principles` is the standard for triaging your own PR. Different jobs, similar trigger.
  - See the [plugin README](./plugins/tlc/README.md) for per-skill notes and caveats.
  - Add/update with `python3 scripts/vendor-tlc.py`, which bumps the plugin's PATCH itself so syncs actually reach other machines.

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest — Claude Code and Codex both read it
bin/hp.js                               # install / sync / remove / status across the three hosts
opencode/henrique-plugins.js            # OpenCode adapter: runs each plugin's hooks.json
plugins/
  knowledgebase/
    .claude-plugin/plugin.json          # plugin manifest — Claude Code and Codex both read it
    skills/
      oracle/
      product-design/
      software-design/
      systems-architecture/
      people-process/
      mental-models/
  utils/
    .claude-plugin/plugin.json
    skills/
      gh-communication/
      jira-communication/
      unslop/
      to-prd/
  engineer/
    .claude-plugin/plugin.json          # depends on utils
    hooks/                              # session-start pointer (+ Plain style off Claude Code), prompt router
    output-styles/                      # Plain, applied while enabled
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
  comment-guardrails/
    .claude-plugin/plugin.json
    hooks/                              # session-start + pre-edit + stop gate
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
    skills/                             # 13 skills, grouped by upstream category
scripts/
  vendor-tlc.py                         # add / update / status vs TLC registry
```

Checks: `npm test` runs the `hp` and adapter self-checks and the three hook self-checks.

## Vendoring TLC skills

```bash
python3 scripts/vendor-tlc.py add <skill-name>
python3 scripts/vendor-tlc.py update
python3 scripts/vendor-tlc.py status
```

Commit the result, push, then `hp sync` on each machine. The vendored copy is the only way these skills should reach a host: installing the same skills through TLC's own CLI (`npx @tech-leads-club/agent-skills`) puts a second copy under `~/.codex/skills` or `~/.config/opencode/skills`, and Codex and OpenCode then load both. `hp status` lists such duplicates.
