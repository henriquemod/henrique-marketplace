# henrique-plugins

A personal Claude Code plugin marketplace.

## Add this marketplace

```
/plugin marketplace add henriquemod/henrique-marketplace
```

## Install a plugin

```
/plugin install knowledgebase@henrique-plugins
/plugin install tlc@henrique-plugins
```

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
  - `Plain` output style — short answers in plain language, depth only when asked, and no invented task IDs (`M1`, `T2`, `Phase 3`) in prose or code. Ships with `force-for-plugin`, so it applies on every machine the plugin is enabled on, with nothing to configure locally.
  - Session-start hook injecting a one-line pointer to the test standard, and a prompt hook that restates the no-invented-IDs rule on any turn asking for a spec, plan, or task breakdown.
- **[px-torre-core](./plugins/px/px-torre-core)** — Company-specific skills for the `px-torre-core` repo. Depends on `engineer`.
  - `inertia-parity-fix` — End-to-end flow for a Jira ticket on a screen already migrated to Inertia (V2), from decoding the product request to the PR and ticket triage.
  - `flaky-test` — The catalogue of what makes a test flaky in this repo: 16 classes earned commit by commit, each with its log signature, its code signature, and its canonical fix, plus the flaky-vs-real-failure verdict rule.
  - `/flaky-test-analysis [repo|branch|path]` — Command that audits a scope for latent flakes using the catalogue's code signatures. Defaults to `branch`; never runs the full suite, only the ranked offenders.
- **[comment-guardrails](./plugins/comment-guardrails)** — Keeps code comments earning their lines.
  - Session-start hook injecting the comment standard, and a stop hook that reviews every comment written.
  - `comment-review` — Judges the comments in a diff, branch, or PR.
  - `comment-audit` — Repo-wide sweep for comment debt, ranked by cost to a future reader.
- **[tlc](./plugins/tlc)** — 12 skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills), grouped under their upstream category. Third-party, mixed licenses, not MIT — see [LICENSE](./LICENSE).
  - `architecture` — `domain-analysis`, `modular-decomposition`, `modular-design-principles`, `legacy-migration-planner`, `react-composition-patterns`.
  - `development` — `tlc-spec-driven`, Spec → Design → Tasks → Execute with Python validation gates.
  - `quality`, `performance` — `pr-review`, `web-quality-audit`, `perf-web-optimization`.
  - `creation`, `tooling`, `web-automation` — `skill-architect`, `mermaid-studio`, `playwright-skill`.
  - The category is a folder, not a namespace — skills are still invoked as `/tlc:<skill>`.
  - Note the overlap: TLC's `pr-review` posts inline comments via `gh`, while `engineer`'s `pr-review-principles` is the standard for triaging your own PR. Different jobs, similar trigger.
  - See the [plugin README](./plugins/tlc/README.md) for per-skill notes and caveats.
  - Add/update with `python3 scripts/vendor-tlc.py`, which bumps the plugin's PATCH itself so syncs actually reach other machines.

## Layout

```
.claude-plugin/marketplace.json         # marketplace manifest
plugins/
  knowledgebase/
    .claude-plugin/plugin.json          # plugin manifest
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
    hooks/                              # session-start pointer
    output-styles/                      # Plain, applied while enabled
    skills/
      test-principles/
      pr-principles/
      pr-review-principles/
      design-taste-frontend/
  px/                                   # company-specific plugins
    px-torre-core/
      .claude-plugin/plugin.json        # depends on engineer
      commands/
        flaky-test-analysis.md         # audit a scope for latent flakes
      skills/
        inertia-parity-fix/
        flaky-test/                    # the flake catalogue the audit reads
  comment-guardrails/
    .claude-plugin/plugin.json
    hooks/                              # session-start + stop gate
    standards/                          # the comment standard itself
    skills/
      comment-review/
      comment-audit/
  tlc/
    .claude-plugin/plugin.json          # names each category; a path is scanned one level deep
    vendored.json                       # pins (version + contentHash + license)
    skills/                             # 12 skills, grouped by upstream category
      architecture/
      creation/
      development/
      performance/
      quality/
      tooling/
      web-automation/
scripts/
  vendor-tlc.py                         # add / update / status vs TLC registry
```

## Vendoring TLC skills

```bash
python3 scripts/vendor-tlc.py add <skill-name>
python3 scripts/vendor-tlc.py update
python3 scripts/vendor-tlc.py status
```

Commit the result, push, then on each machine: `/plugin update tlc@henrique-plugins`.
