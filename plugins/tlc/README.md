# tlc

Skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills).

Upstream remains the source of truth. This plugin is the copy that ships with `henrique-marketplace`, so every machine that installs `tlc@henrique-plugins` gets the same set.

## Skills

| Category | Skill | What it does |
| --- | --- | --- |
| `architecture` | `domain-analysis` | Maps business domains and proposes service boundaries with DDD strategic design. |
| `architecture` | `legacy-migration-planner` | Modernization roadmaps — strangler fig, incremental extraction, cross-language rewrites, framework upgrades. |
| `architecture` | `modular-decomposition` | Monolith-to-modular pipeline: inventories components, finds duplicated domains, analyzes coupling, groups the result into candidate units. |
| `architecture` | `modular-design-principles` | Technology-agnostic guidance on module boundaries, explicit contracts, and split/merge criteria. |
| `architecture` | `react-composition-patterns` | Compound components, render props, and context APIs for component libraries that scale. React 19. |
| `creation` | `skill-architect` | Structured conversation for designing a new skill from scratch. |
| `creation` | `subagent-creator` | Agent-agnostic guide for writing specialized subagents (verifier, debugger, orchestrator). |
| `development` | `tlc-spec-driven` | Specify → Design → Tasks → Execute, auto-sized by complexity. Vertical slices with Python gates for spec, tasks, commit, proofs, and verification. |
| `development` | `tlc-spec-lean` | Plan → Build → Review. One human-reviewed plan, vertical slices committed one at a time, one review by a fresh sub-agent and one fix pass. Leaner sibling of `tlc-spec-driven`. |
| `performance` | `perf-web-optimization` | Bundle size, images, caching, lazy loading, Time to Interactive. |
| `quality` | `the-judge` | Evidence-first PR review: runs repo checks and bypass scan, verifies external claims against official docs, gates every comment, and posts one consolidated review via `gh`. |
| `quality` | `web-quality-audit` | Performance, accessibility, SEO, and best practices in one Lighthouse-shaped review. |
| `tooling` | `mermaid-studio` | Mermaid authoring, validation, and SVG/PNG/ASCII rendering across 20+ diagram types. |
| `web-automation` | `playwright-skill` | Browser automation — dev-server detection, forms, screenshots, responsive and login flows. |

Versions, checksums, authors, and licenses live in [`vendored.json`](./vendored.json) — the only place they are recorded. Run `python3 scripts/vendor-tlc.py status` from the marketplace root to compare against upstream.

## The category is a folder, not a namespace

Skills sit under their upstream category so the vendored tree reads like the
tree it was copied from, and a sync is a directory-to-directory comparison.

It changes nothing at the call site. Claude Code builds a skill's name as
`<plugin>:<directory>` — always two segments — so it stays
`/tlc:tlc-spec-driven`, never `/tlc:development:tlc-spec-driven`. The grouping
is free.

**`plugin.json` has to name every category.** A declared skills path is scanned
exactly one level deep, so a bare `"./skills"` would look for
`skills/<category>/SKILL.md`, find none, and load nothing at all. The manifest
lists each category directory instead, and `vendor-tlc.py` regenerates that list
on every `add` and `update` — otherwise the first skill of a new category
vendors cleanly, commits cleanly, and silently never loads. `status` fails if
the list drifts, and fails on any skill directory no pin claims, which is what a
category move upstream leaves behind.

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
`~/.claude/plugins/cache/henrique-plugins/tlc/1.3.0/…`. Every bump is a new
directory, so anything a skill installs *next to itself* is left behind by the
next update, silently. Three skills here do that:

`tlc-spec-driven` and `tlc-spec-lean` — `references/implement.md` and
`references/build.md` offer to wire a git hook:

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

Ten of these fourteen skills carry "do NOT use for X — use `<other-skill>`"
hints naming siblings in the TLC catalog that are not vendored here
(`gh-address-comments`, `core-web-vitals`, `cursor-subagent-creator`, and others). They are
routing suggestions in the descriptions, not dependencies — every skill's own
body is self-contained and works alone. The pointers just lead nowhere. Vendor
the named skill if you want one to resolve.

## Licensing

The vendored skills are third-party work, copied unmodified, under their own
licenses — not one shared license. `vendored.json` records each skill's
license and author individually:

- **CC-BY-4.0** — `tlc-spec-driven`, `legacy-migration-planner`,
  `mermaid-studio`, `skill-architect`, `the-judge` (Felipe Rodrigues,
  [github.com/felipfr](https://github.com/felipfr)); `tlc-spec-lean`
  (Tech Leads Club, [github.com/tech-leads-club](https://github.com/tech-leads-club))
- **MIT** — `react-composition-patterns` (vercel), `web-quality-audit`
  (web-quality-skills)
- **Not declared upstream** — `domain-analysis`, `modular-decomposition`,
  `modular-design-principles`, `perf-web-optimization`, `playwright-skill`,
  `subagent-creator`.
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
