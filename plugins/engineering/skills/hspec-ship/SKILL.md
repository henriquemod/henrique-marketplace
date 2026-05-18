---
name: hspec-ship
description: Open the PR for an audited hspec task — pre-flight, build title/body from hspec artifacts (honoring repo PR templates and `HSPEC:FILL` sentinels), confirm preview, open via gh; persists pr_url + commit sha. Idempotent. Use when active task is `audited` and user says "abrir PR", "ship the task", "rodar ship", "open the pull request", "submit for review", or wants gh to create the PR. NOT when state ≠ `audited`; NOT for PR review comments (use hspec-pr-comments-review); NOT to update Jira (use hspec-update-ticket); NOT to push commits without a PR.
---

<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/GATES.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/COMMIT-PROTOCOL.md
- plugins/engineering/shared/PRECONDITIONS.md
</required_reading>

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

## Pre-conditions and state transitions

Before doing any ship work, validate state. This skill is the orchestrator previously gated by `/engineering:hspec-ship`.

1. **Validate state.** Run `hspec state assert --expect audited,shipped`. If the script exits non-zero, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and abort. The script handles the active-task check and produces canonical en-US error messages — the agent translates them when relaying; no prose validation is duplicated here.
2. **Re-entry handling.** If status is already `shipped`, fall through to the PR-detection step (Step 2) — see the four reentrancy branches in `## Reentrancy`. Anything other than `audited` or `shipped` → abort with next valid command.
3. **No transition yet.** Unlike audit, `hspec-ship` does **not** flip state to an intermediate "shipping" status. State only advances `audited → shipped` after `gh pr create` succeeds (Step 10). A failed ship leaves state on `audited` so the user can retry without manual surgery.

# hspec-ship

## Overview

`hspec-ship` is the final mechanical phase of an hspec task: it turns the audited artifacts into an open pull request on GitHub. It is deterministic where possible (title, body skeleton, decisions, trace links) and only delegates a single, narrow prose slot to the LLM via sentinel-bounded fills.

The skill is idempotent: re-running after a PR already exists adopts that PR rather than creating a duplicate.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `audited` OR `shipped` (re-entry).
   - Anything else → abort with next valid command.
3. The user must have `gh` available and authenticated. Pre-flight (Step 1) verifies this.

## Inputs to load

1. `TASK.md`, `decisions.json`, `FINDINGS.md`, `PLAN.md` (or `ROADMAP.md` + `phases/*/PLAN.md`), `IMPLEMENTATION.md`, `AUDIT.md`, `DEBRIEFING.md`.
2. `.hspec/state.json` and `.hspec/tasks/<slug>/state.json`.
3. Repo PR templates if present (`.github/PULL_REQUEST_TEMPLATE.md`, `.github/pull_request_template.md`, `docs/pull_request_template.md`, or any file under `.github/PULL_REQUEST_TEMPLATE/`).
4. Current branch name and merge-base with the target branch (typically `origin/main`).

## Step 1 — Pre-flight

Run `plugins/engineering/scripts/hspec-ship-preflight.sh <slug>`. This script checks: `gh` installed + authenticated, a remote exists, the working tree is clean (or only contains `.hspec/` churn the user expects), the current branch is not the default branch, and at least one commit exists ahead of the base. Preconditions: see `plugins/engineering/shared/PRECONDITIONS.md`.

Surface its pt-BR errors verbatim on non-zero exit and **abort**. Do not attempt to recover.

## Step 2 — Detect existing PR

Run `gh pr list --head <branch> --state open --json url,number`. Decide based on result × current state:

See `## Reentrancy` for the full branch matrix. If an open PR is found and current state is `audited`, persist its `url` and the current commit sha via `hspec state set-ship-fields <pr_url> <commit_sha>`, transition `audited → shipped` (`hspec-state.sh transition --to shipped`), report **"PR adotado"** with the URL, and exit successfully — do not run title/body builders, do not call `gh pr create`.

## Step 3 — Build title

Run `plugins/engineering/scripts/build-pr-title.sh <slug>`. Capture stdout as the PR title. Relay the diagnostic output to the user (scripts emit en-US; translate when surfacing) on non-zero exit and abort.

## Step 4 — Build body

Run `plugins/engineering/scripts/build-pr-body.sh <slug>`. Capture stdout as the PR body skeleton.

**Multi-template handling.** If stderr contains a line of the form `HSPEC_MULTI_TEMPLATE:<comma-separated paths>`, the repo has multiple PR templates and the script could not pick one unambiguously. Parse the paths and AskUserQuestion, presenting each path as a discrete option. Re-invoke `build-pr-body.sh --template <chosen-path> <slug>` with the user's choice.

The body skeleton conforms to [`PR-BODY-FORMAT.md`](./PR-BODY-FORMAT.md) when no repo template is present, or to the repo template otherwise. Both cases may contain `<!-- HSPEC:FILL <slot> -->` sentinels.

## Step 5 — Detect language

Run `plugins/engineering/scripts/detect-pr-language.sh <base>`. It inspects recent PRs / repo signals and returns `en` or `pt-BR` on stdout. Use this language for every sentinel fill in Step 6.

## Step 6 — Fill sentinels (LLM step)

This is the **only** generative step. Read [`SENTINELS.md`](./SENTINELS.md) for the authoritative slot registry.

**Hard rule.** The LLM may **only** replace text inside `<!-- HSPEC:FILL <slot> -->` regions. Every other byte of the body — headers, code fences, mechanical sections (Changes, Key Decisions, Verification, Trace), repo-template prose, ticket header — is **frozen** and must pass through unchanged. The sentinel comment itself is consumed (replaced in-place).

Unknown sentinel slots (not in `SENTINELS.md`) → surface as an error, do not invent content.

## Step 7 — Preview and confirm

If the filled body is ≤ 4000 characters, inline it in an AskUserQuestion preview ("Aprovar e abrir PR / Cancelar / Editar título").

If the filled body is > 4000 characters, write it to `.hspec/tasks/<slug>/.ship-preview.md` and reference that path in the AskUserQuestion instead of inlining. The preview file is throwaway — overwrite on subsequent runs, do not commit.

Only proceed if the user approves.

## Step 8 — Push branch

If the branch has no upstream, push with `git push --set-upstream origin <branch>`. Otherwise `git push`. On failure, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and abort — do not call `gh pr create` against an unpushed branch.

## Step 9 — Create PR

Run `gh pr create --title <title> --body <body>`. **Ready by default.** `--draft` is **opt-in only**: pass it exclusively when the user explicitly requested draft mode (e.g. via a `--draft` flag on the originating slash command, or an explicit "open as draft" instruction). Never infer draft.

## Step 10 — Persist and transition

On `gh pr create` success:

1. Parse the PR URL from stdout.
2. Capture current commit sha (`git rev-parse HEAD`).
3. Run `hspec state set-ship-fields <pr_url> <commit_sha>`.
4. Run `hspec state transition --to shipped`.
5. Output: `PR aberto: <pr_url>`.
6. **Jira follow-up suggestion (informational only).** Re-read `.hspec/tasks/<slug>/state.json` and inspect `jira.ticket`. If `jira.ticket != null` (suppressed when the field is null or absent), emit one additional pt-BR line immediately after the `PR aberto:` line, formatted EXACTLY as:

   `Próximo passo sugerido: /engineering:hspec-update-ticket (atualizar ticket TICKET com síntese pós-PR)`

   where `TICKET` is the literal ticket key read from `jira.ticket`. This suggestion is non-blocking: it does not gate ship success, does not alter `gh pr create` behavior, and does not change state. **Scope:** emitted only in the reentrancy branches that just transitioned to `shipped` — specifically branch 2 (task just transitioned `audited → shipped` after this step's successful `gh pr create`). Do not emit in branch 3 (already `shipped`, body-update path) or branch 4 (failure).

### Gap consciente: ship não comita (D2)

Por decisão consciente (D2 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`), `hspec-ship` **NÃO** possui commit terminal próprio. As mutações de `set-ship-fields` (passo 3) e `transition --to shipped` (passo 4) ficam no working tree SEM commit até o próximo skill rodar. Quem absorve essa dirt é o archive commit em `hspec-audit` Step 5/B.3, que faz `git add` explícito do per-task `state.json` (D3) depois do `git mv` — é por isso que aquele stage explícito existe lá. Não há invocação de script de commit terminal nem de assert de árvore limpa aqui: ship é deliberadamente um stage sem commit próprio, e a contrapartida vive em hspec-audit.

On `gh pr create` failure:

1. **Do not transition.** State stays on `audited`.
2. Relay `gh`'s diagnostic output to the user (scripts emit en-US; translate when surfacing).
3. Suggest re-running the skill once the user resolves the underlying issue.

## Reentrancy

Four branches the orchestrator must handle:

1. **No open PR + state `audited`** → normal path: Steps 3–10.
2. **Open PR exists + state `audited`** → adopt the PR (Step 2): persist `pr_url` + commit sha, transition to `shipped`, report "PR adotado". Do not regenerate body.
3. **Open PR exists + state `shipped`** → AskUserQuestion: "atualizar body via `gh pr edit` / não fazer nada / cancelar". If "atualizar", run Steps 3–7, then `gh pr edit <number> --body <body>` (not `pr create`). If "não fazer nada", exit reporting current PR URL. Do not re-persist or re-transition.
4. **`gh pr create` fails** (Step 9) → no transition, no `set-ship-fields`, relay `gh`'s diagnostic output to the user (translate to pt-BR when surfacing), exit non-zero.

## Hard rules

1. **The LLM only edits text inside `<!-- HSPEC:FILL <slot> -->` regions.** Every other byte is frozen. See `SENTINELS.md` for the authoritative slot list.

2. **No state transition before `gh pr create` succeeds.** `audited → shipped` is the success signal; failures leave state untouched so retries are safe.

3. **Draft mode is opt-in only.** Default is ready-for-review. Never infer draft from heuristics.

4. **Pre-flight is non-negotiable.** Any non-zero exit from `hspec-ship-preflight.sh` aborts the skill — relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)).

5. **Long-body preview falls back to `.hspec/tasks/<slug>/.ship-preview.md`.** Never spam the chat with a > 4000-char body inline.

6. **Idempotent.** Re-running with an existing open PR adopts it (branch 2) or offers a body update (branch 3) — never creates a duplicate.

7. **Diagnostic-output relay.** Every helper script emits its diagnostics in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). The agent translates them into the user's chat language when surfacing — never silently swallowing the message.

## File outputs

```
.hspec/tasks/<slug>/
├── state.json              # updated with pr_url + shipped_commit_sha
└── .ship-preview.md        # only when body > 4000 chars; throwaway
```

State.json after success:

```json
{
  "status": "shipped",
  "pr_url": "https://github.com/<owner>/<repo>/pull/<n>",
  "shipped_commit_sha": "<sha>"
}
```

## Anti-patterns

- ❌ Editing mechanical sections (Changes, Key Decisions, Verification, Trace) — they are deterministically generated. If wrong, fix the generator, not the output.
- ❌ Inventing sentinel slots not in `SENTINELS.md` — surface as an error instead.
- ❌ Transitioning to `shipped` before `gh pr create` returns 0 — strands state on failure.
- ❌ Opening as draft by default — draft is explicit user intent, not a fallback.
- ❌ Inlining a > 4000-char body in chat — write to `.ship-preview.md` and reference it.
- ❌ Re-creating a PR when one already exists for the branch — adopt or update, never duplicate.
