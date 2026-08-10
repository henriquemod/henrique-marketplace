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
- **[engineer](./plugins/engineer)** — Engineering standards that hold regardless of stack. Depends on `utils`.
  - `test-principles` — The standard for writing and judging tests; a test that cannot fail is worthless.
  - `pr-principles` — The standard for opening a PR: title convention, branch name, and a description a reviewer can act on.
  - `pr-review-principles` — The standard for triaging the review on your own PR: discard the automation noise, judge every finding on the code, answer before the push.
  - Session-start hook injecting a one-line pointer to the test standard.
- **[px-torre-core](./plugins/px/px-torre-core)** — Company-specific skills for the `px-torre-core` repo. Depends on `engineer`.
  - `inertia-parity-fix` — End-to-end flow for a Jira ticket on a screen already migrated to Inertia (V2), from decoding the product request to the PR and ticket triage.
- **[comment-guardrails](./plugins/comment-guardrails)** — Keeps code comments earning their lines.
  - Session-start hook injecting the comment standard, and a stop hook that reviews every comment written.
  - `comment-review` — Judges the comments in a diff, branch, or PR.
  - `comment-audit` — Repo-wide sweep for comment debt, ranked by cost to a future reader.
- **[tlc](./plugins/tlc)** — Skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills). Third-party, not MIT — see [LICENSE](./LICENSE).
  - `tlc-spec-driven` — Spec → Design → Tasks → Execute (pinned via `vendored.json`).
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
  engineer/
    .claude-plugin/plugin.json          # depends on utils
    hooks/                              # session-start pointer
    skills/
      test-principles/
      pr-principles/
      pr-review-principles/
  px/                                   # company-specific plugins
    px-torre-core/
      .claude-plugin/plugin.json        # depends on engineer
      skills/
        inertia-parity-fix/
  comment-guardrails/
    .claude-plugin/plugin.json
    hooks/                              # session-start + stop gate
    standards/                          # the comment standard itself
    skills/
      comment-review/
      comment-audit/
  tlc/
    .claude-plugin/plugin.json
    vendored.json                       # pins (version + contentHash)
    skills/
      tlc-spec-driven/                  # vendored from TLC upstream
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
