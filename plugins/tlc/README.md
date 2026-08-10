# tlc

Skills vendored from [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills).

Upstream remains the source of truth. This plugin is the copy that ships with `henrique-marketplace`, so every machine that installs `tlc@henrique-plugins` gets the same set.

## Skills

| Skill | What it does |
| --- | --- |
| `tlc-spec-driven` | Specify → Design → Tasks → Execute, auto-sized by complexity. Ships Python gates for spec/tasks/commit/state validation. |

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

## Caveat: the commit-msg hook

`references/implement.md` offers to wire a git hook:

```bash
ln -sf <skill-dir>/scripts/check_commit.py .git/hooks/commit-msg
```

As a plugin, `<skill-dir>` lives under the plugin cache, and that path is keyed by version — here, the commit SHA. It therefore changes on **every** update, leaving a dangling symlink and a hook that silently stops running. Copy the script instead of linking it, or re-point the link after an update.

## Licensing

The vendored skills are third-party work under their own licenses, recorded per skill in `vendored.json`. `tlc-spec-driven` is [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) by Felipe Rodrigues ([github.com/felipfr](https://github.com/felipfr)), vendored unmodified. The MIT license at the repo root does not cover `plugins/tlc/skills/`.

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
