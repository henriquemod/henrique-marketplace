# tlc

Skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills).

Upstream remains the source of truth. This plugin is the copy that ships with `henrique-marketplace`, so every machine that installs `tlc@henrique-plugins` gets the same set.

## Skills

| Category | Skill | What it does |
| --- | --- | --- |
| `development` | `tlc-spec-lean` | Plan → Build → Review. One human-reviewed plan, vertical slices committed one at a time, one review by a fresh sub-agent and one fix pass. |

Versions, checksums, authors, and licenses live in [`vendored.json`](./vendored.json) — the only place they are recorded. Run `python3 scripts/vendor-tlc.py status` from the marketplace root to compare against upstream.

## The category is a folder, not a namespace

Skills sit under their upstream category so the vendored tree reads like the
tree it was copied from, and a sync is a directory-to-directory comparison.

It changes nothing at the call site. Claude Code builds a skill's name as
`<plugin>:<directory>` — always two segments — so it stays
`/tlc:tlc-spec-lean`, never `/tlc:development:tlc-spec-lean`. The grouping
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
`~/.claude/plugins/cache/henrique-plugins/tlc/2.0.0/…`. Every bump is a new
directory, so anything a skill installs *next to itself* is left behind by the
next update, silently.

`tlc-spec-lean` — `references/build.md` offers to wire a git hook:

```bash
ln -sf <skill-dir>/scripts/check_commit.py .git/hooks/commit-msg
```

The symlink dangles after the next update and the hook stops running without
saying so. Copy the script instead of linking it.

## Licensing

The vendored skills are third-party work, copied unmodified, under their own
licenses — not one shared license. `vendored.json` records each skill's
license and author individually:

- **CC-BY-4.0** — `tlc-spec-lean`
  (Tech Leads Club, [github.com/tech-leads-club](https://github.com/tech-leads-club))

The MIT license at the repo root does not cover `plugins/tlc/skills/`.

## Vendor workflow

From the marketplace root:

```bash
# add a skill from the TLC registry
python3 scripts/vendor-tlc.py add tlc-spec-lean

# refresh every vendored skill (skips unchanged contentHash)
python3 scripts/vendor-tlc.py update

# refresh one skill
python3 scripts/vendor-tlc.py update tlc-spec-lean

# show local vs upstream, and verify the vendored tree is untampered
python3 scripts/vendor-tlc.py status
```

Then commit, push, and on each machine run `/plugin update tlc@henrique-plugins`.
