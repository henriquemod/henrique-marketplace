# spec-guard

Keeps spec-driven scratch files out of the PR, without asking you to stop committing them.

Every spec-driven framework writes markdown as it works — the spec, the design, the task list, the state file. Committing that as you go is the right call: it is the only thing standing between you and a lost afternoon when a turn goes wrong. Not committing it is how work disappears.

But none of it belongs in the pull request. Today you find that out by reading the PR the agent just opened.

## What it does

A `PreToolUse` hook on `Bash`. When the command is a `git push`, it diffs the commits that push would send against the branch point, and blocks the push if any of them touch a spec folder. Every other Bash call exits immediately.

The blocking message tells the agent how to fix it:

```
git rm -r --cached .specs/
git commit -m 'chore: untrack spec files'
```

The files stay on disk. They stay in the branch's history, so nothing is lost and any commit can still be recovered. The diff against the base branch nets to zero, so the PR shows none of it.

## Why not a git `pre-push` hook

Because a git hook is either yours alone and invisible, or committed into the repository and inflicted on everyone. A teammate who has never opened a spec folder does not want a push blocked by your agent's workflow.

This hook lives in your Claude Code config. It installs nothing into the repository, it does not touch `core.hooksPath`, and it cannot fire for anyone else. Your own `git push` from a terminal is not affected either — only the agent's.

## Folders it watches

| Pattern | Framework |
| --- | --- |
| `.specs/` | TLC spec-driven |
| `.kiro/` | AWS Kiro |
| `.specify/`, `specs/` | GitHub Spec Kit |
| `openspec/` | OpenSpec |
| `.agent-os/`, `agent-os/` | Agent OS |
| `.taskmaster/` | Task Master AI |
| `.bmad-core/` | BMAD-METHOD |
| `.claude/specs/`, `.claude/plans/`, `plans/`, `docs/plans/`, `docs/specs/` | ad-hoc agent output |

`specs/` and `docs/specs/` are the loose ones — a repository can legitimately track OpenAPI or test specs there. If that is your repository, override the list:

```json
"env": { "SPEC_GUARD_PATTERNS": "^(\\.specs?|\\.kiro|openspec)/" }
```

An anchored ERE matched against paths relative to the repository root, trailing `/` included.

## Escape hatch

When the spec files genuinely belong in the PR, put the override in the command itself:

```
SPEC_GUARD=off git push
```

## Install

```
/plugin install spec-guard@henrique-plugins
```

Requires `sh`, `git` and `grep`; `jq` is used when present. No-ops outside a git repository, and on a branch with neither an upstream nor an `origin/HEAD`.
