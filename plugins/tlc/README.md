# tlc

Skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills).

Upstream remains the source of truth. This plugin is the copy that ships with `henrique-marketplace`, so every machine that installs `tlc@henrique-plugins` gets the same set.

## Skills

| Skill | What it does |
| --- | --- |
| `tlc-spec-driven` | Specify → Design → Tasks → Execute, auto-sized by complexity. Ships Python gates for spec/tasks/commit/state validation. |
| `domain-analysis` | Maps business domains and proposes service boundaries with DDD strategic design. |
| `modular-decomposition` | Monolith-to-modular pipeline: inventories components, finds duplicated domains, analyzes coupling, groups the result into candidate units. |
| `modular-design-principles` | Technology-agnostic guidance on module boundaries, explicit contracts, and split/merge criteria. |
| `legacy-migration-planner` | Modernization roadmaps — strangler fig, incremental extraction, cross-language rewrites, framework upgrades. |
| `react-composition-patterns` | Compound components, render props, and context APIs for component libraries that scale. React 19. |
| `skill-architect` | Structured conversation for designing a new skill from scratch. |
| `pr-review` | Reviews a GitHub PR with six parallel agents, posts inline comments plus one summary via `gh`. |
| `web-quality-audit` | Performance, accessibility, SEO, and best practices in one Lighthouse-shaped review. |
| `perf-web-optimization` | Bundle size, images, caching, lazy loading, Time to Interactive. |
| `playwright-skill` | Browser automation — dev-server detection, forms, screenshots, responsive and login flows. |
| `mermaid-studio` | Mermaid authoring, validation, and SVG/PNG/ASCII rendering across 20+ diagram types. |

Versions, checksums, authors, and licenses live in [`vendored.json`](./vendored.json) — the only place they are recorded. Run `python3 scripts/vendor-tlc.py status` from the marketplace root to compare against upstream.

## Two versions, two owners

| Version | Lives in | Owned by | Answers |
| --- | --- | --- | --- |
| Upstream skill | `vendored.json` | tech-leads-club | Am I due for a sync? |
| Plugin | `plugin.json` | this repo | Do the other machines have my latest? |

They move independently and neither is derived from the other.

**The PATCH digit is not yours.** Claude Code uses `plugin.json`'s version as the cache key that decides whether an update is available: push vendored content without bumping it and `/plugin update` reports *"already at the latest version"* forever. So `vendor-tlc.py` bumps PATCH itself whenever the vendored tree actually changes — never remember to do it, and never skip the script by hand-copying files in.

**MAJOR and MINOR are yours.** Bump them by hand for changes to the wrapper: a new vendored skill, a manifest change, a rewrite of this README.

Do not add a `version` to the `tlc` entry in `marketplace.json`. `plugin.json` wins over it, so a second copy only goes stale. `vendor-tlc.py status` fails if one appears, and fails if `plugin.json`'s version goes missing or stops being `MAJOR.MINOR.PATCH` — because then the script can no longer bump it.

## Caveat: anything written into the skill directory

The plugin cache path is keyed by the version in `plugin.json` —
`~/.claude/plugins/cache/henrique-plugins/tlc/1.1.0/…`. Every bump is a new
directory, so anything a skill installs *next to itself* is left behind by the
next update, silently. Two skills here do that:

`tlc-spec-driven` — `references/implement.md` offers to wire a git hook:

```bash
ln -sf <skill-dir>/scripts/check_commit.py .git/hooks/commit-msg
```

The symlink dangles after the next update and the hook stops running without
saying so. Copy the script instead of linking it.

`mermaid-studio` — `scripts/setup.sh` npm-installs mermaid-cli, puppeteer and
friends into `<skill-dir>/.deps`, which the next update orphans (and it is not
small). Point it somewhere stable instead:

```bash
export MERMAID_STUDIO_DIR="$HOME/.local/share/mermaid-studio"
```

## Caveat: routing hints point outside the plugin

Ten of these twelve skills carry "do NOT use for X — use `<other-skill>`"
hints naming siblings in the TLC catalog that are not vendored here
(`gh-fix-ci`, `core-web-vitals`, `subagent-creator`, and others). They are
routing suggestions in the descriptions, not dependencies — every skill's own
body is self-contained and works alone. The pointers just lead nowhere. Vendor
the named skill if you want one to resolve.

## Licensing

The vendored skills are third-party work, copied unmodified, under their own
licenses — not one shared license. `vendored.json` records each skill's
license and author individually:

- **CC-BY-4.0** — `tlc-spec-driven`, `legacy-migration-planner`,
  `mermaid-studio`, `skill-architect` (Felipe Rodrigues,
  [github.com/felipfr](https://github.com/felipfr)); `pr-review`
  ([github.com/augusto-dmh](https://github.com/augusto-dmh))
- **MIT** — `react-composition-patterns` (vercel), `web-quality-audit`
  (web-quality-skills)
- **Not declared upstream** — `domain-analysis`, `modular-decomposition`,
  `modular-design-principles`, `perf-web-optimization`, `playwright-skill`.
  Their `SKILL.md` frontmatter carries no `license` or `author` key, so
  `vendored.json` stores `null`. That records the absence; it does not grant a
  license.

The MIT license at the repo root does not cover `plugins/tlc/skills/`.

## Vendor workflow

From the marketplace root:

```bash
# add a skill from the TLC registry
python3 scripts/vendor-tlc.py add tlc-spec-driven

# refresh every vendored skill (skips unchanged contentHash)
python3 scripts/vendor-tlc.py update

# refresh one skill
python3 scripts/vendor-tlc.py update tlc-spec-driven

# show local vs upstream, and verify the vendored tree is untampered
python3 scripts/vendor-tlc.py status
```

Then commit, push, and on each machine run `/plugin update tlc@henrique-plugins`.
