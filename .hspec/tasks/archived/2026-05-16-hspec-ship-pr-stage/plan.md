---
plan_id: 2026-05-16-hspec-ship-pr-stage
task_slug: 2026-05-16-hspec-ship-pr-stage
mode: single-plan
generated: 2026-05-16
iteration: 2
---

# PLAN: hspec-ship-pr-stage

## Summary

Introduce a `shipped` state between `audited` and `archived` and deliver a `hspec-ship` skill that opens a PR derived from hspec artifacts. The plan covers state-machine plumbing (decision #1), deterministic PR body composition with sentinel-driven LLM slots (decisions #2 and #3), plumbing defaults that hide the framework from the PR (decision #4), idempotent reentrancy via `gh pr list` detection (decision #5), and zero-code Jira hooks (`ticket` field + body slot + optional title prefix — decision #6). Every "Open for planner" item from FINDINGS §3 is resolved by a concrete task below.

## Tasks

<task id="T-01">
  <name>Extend state machine with shipped state</name>
  <description><![CDATA[
Add the `shipped` state to `hspec-state.sh`: append `shipped` to the legal states enum, add `audited → shipped` and `shipped → archived` to `legal_transitions`, and register `next_command_for` mappings `audited → hspec-ship` and `shipped → hspec-archive`. Do not remove or rename any existing transition; `audited → archived` stays valid as an escape hatch (no-PR path). Realizes decision #1 and the FINDINGS §3 constraint "não quebrar transições existentes".
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `grep -q 'shipped' plugins/engineering/scripts/hspec-state.sh`
    - `bash plugins/engineering/scripts/hspec-state.sh legal-transitions audited` lists `shipped`
    - `bash plugins/engineering/scripts/hspec-state.sh next-command audited` returns `hspec-ship`
    - `bash plugins/engineering/scripts/hspec-state.sh next-command shipped` returns `hspec-archive`
    - Pre-existing transition `audited → archived` is still listed (escape hatch preserved)
  ]]></verification_criteria>
  <notes>Decision #1. FINDINGS §3 bullet "Update do enum em hspec-state.sh".</notes>
</task>

<task id="T-02">
  <name>Extend state.json shape with pr_url and ticket</name>
  <description><![CDATA[
Document and implement the new shape of `.hspec/tasks/<slug>/state.json` after ship: required fields `state: "shipped"`, `pr_url: <string>`, `shipped_at: <ISO8601>`, `shipped_commit_sha: <string>`, plus the always-optional `ticket: <string|null>`. The `ticket` field is created at task bootstrap (T-09) and remains untouched here. The `shipped_commit_sha` records the branch HEAD at ship time so reentrancy can detect a stale `pr_url` vs. new commits. Realizes FINDINGS §3 "Shape do state.json da task após ship".
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
    - .hspec/state.json
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - `hspec-state.sh` exposes a helper (e.g. `set_ship_fields <slug> <pr_url> <sha>`) that writes `pr_url`, `shipped_at`, `shipped_commit_sha` atomically via `jq`
    - The helper refuses to write unless current state is `audited` (or already `shipped` for idempotent overwrite)
    - Calling the helper twice with same args is a no-op (idempotent)
  ]]></verification_criteria>
  <notes>Decision #5 (pr_url as source of truth). Mirror the atomic-write pattern of `add-decision.sh`.</notes>
</task>

<task id="T-03">
  <name>hspec-config helper: language + ticket_prefix</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/hspec-config.sh` that reads `.hspec/config.json` (creating it empty if missing) and exposes getters: `get_pr_language` (returns `pt`/`en`/...; empty if unset → caller falls back to detection) and `get_ticket_prefix_template` (returns e.g. `"[%s] "` or empty). Single-responsibility helper following the `add-decision.sh` pattern. Resolves FINDINGS §3 bullets about language override and ticket prefix config.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-config.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `bash plugins/engineering/scripts/hspec-config.sh get_pr_language` returns empty string when key absent (exit 0)
    - `bash plugins/engineering/scripts/hspec-config.sh get_ticket_prefix_template` returns empty when absent
    - Script is `chmod +x` and starts with `#!/usr/bin/env bash` + `set -euo pipefail`
  ]]></verification_criteria>
  <notes>Decisions #4 (language override) and #6 (ticket_prefix). No new keys outside these two for now.</notes>
</task>

<task id="T-04">
  <name>Language detector script for PR body</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/detect-pr-language.sh <base-branch>` that returns a two-letter code (`pt`, `en`, ...). Heuristic (locked here so the LLM has no latitude): (1) if `hspec-config.sh get_pr_language` is non-empty, return it; (2) else run `git log <base-branch>..HEAD --pretty=%s%n%b` and count occurrences of a fixed pt-BR stopword set (`não, são, está, isso, esse, essa, com, para, fazer, então, porque`) vs. en stopword set (`the, and, with, this, that, from, into, should, because`); (3) pt wins iff pt-count >= 2 and pt-count > en-count, else `en`. Output a single line. Resolves FINDINGS §3 "Detecção de idioma".
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/detect-pr-language.sh
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria><![CDATA[
    - Running the script on the current repo prints either `pt` or `en` (exit 0)
    - With `.hspec/config.json` containing `{"pr":{"language":"pt"}}`, script prints `pt` regardless of git log
    - Script is executable and uses `set -euo pipefail`
  ]]></verification_criteria>
</task>

<task id="T-05">
  <name>Sentinel registry for HSPEC:FILL slots</name>
  <description><![CDATA[
Create `plugins/engineering/skills/hspec-ship/SENTINELS.md` enumerating every legal `<!-- HSPEC:FILL <slot> -->` slot the LLM may encounter, with the exact wording the LLM should produce, its language behavior, and a max-paragraph budget. Initial slots: `summary` (only prose slot in the default body, 1–2 short paragraphs, reviewer-facing tone, language per detector), `summary-translated` (reserved for future use, currently unused), `risk-notes` (optional, only emitted when the template contains it). The script in T-07 must reject any unknown sentinel. Resolves FINDINGS §3 "Formato exato dos sentinelas".
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SENTINELS.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - File exists and contains a markdown table with columns: `slot`, `purpose`, `max_paragraphs`, `language`
    - File explicitly lists at least the `summary` slot
    - `grep -E 'HSPEC:FILL' plugins/engineering/skills/hspec-ship/SENTINELS.md` returns at least one match
  ]]></verification_criteria>
  <notes>Decision #2. The LLM step inside the skill consults this file to know which slots to fill.</notes>
</task>

<task id="T-06">
  <name>PR body format spec (hspec-default 5 sections)</name>
  <description><![CDATA[
Create `plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md` documenting the fallback body used when no repo template is found. Five sections in fixed order — exactly as locked in decision #3: (1) Summary with `<!-- HSPEC:FILL summary -->`; (2) Changes from `git diff --stat <base>..HEAD`; (3) Key Decisions, filtered to entries where `phase != "grill"` from `decisions.json`, each linking to `.hspec/tasks/<slug>/AUDIT.md`; (4) Verification with audit status + AUDIT.md section checklist; (5) Trace with relative links to TASK/FINDINGS/plan/AUDIT/DEBRIEFING. The header carries `Ticket: <value or blank>` from decision #6.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md
  </files_to_touch>
  <depends_on>T-05</depends_on>
  <verification_criteria><![CDATA[
    - File contains the five section headings in fixed order: Summary, Changes, Key Decisions, Verification, Trace
    - File documents the `Ticket:` header slot
    - File explicitly states that decisions with `phase == "grill"` are filtered out
    - `grep -q 'HSPEC:FILL summary' plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md`
  ]]></verification_criteria>
  <notes>Decision #3. Source of truth consumed by the build-pr-body script.</notes>
</task>

<task id="T-07">
  <name>build-pr-body.sh: deterministic body assembler</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/build-pr-body.sh <slug>` that emits the PR body to stdout. Behavior: (a) detect repo template in order `.github/PULL_REQUEST_TEMPLATE.md`, `.github/pull_request_template.md`, `.github/PULL_REQUEST_TEMPLATE/*.md`, `docs/PULL_REQUEST_TEMPLATE.md` — first match wins; if multiple files exist under `.github/PULL_REQUEST_TEMPLATE/`, exit non-zero with a marker line `HSPEC_MULTI_TEMPLATE:<paths>` so the skill can call `AskUserQuestion`; (b) if no template, render the 5-section default per `PR-BODY-FORMAT.md`; (c) fill deterministic slots (title, branch, base, diff stat, filtered decisions, audit status, trace links, `Ticket:` header from `state.json.ticket`); (d) leave `<!-- HSPEC:FILL <slot> -->` sentinels untouched for the LLM step. The script must NOT call any LLM and must NOT emit text containing `hspec`, `framework`, or `[hspec]` in the user-visible body sections.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/build-pr-body.sh
  </files_to_touch>
  <depends_on>T-02, T-06</depends_on>
  <verification_criteria><![CDATA[
    - With a fake template at `.github/pull_request_template.md` the script's stdout contains that template's literal text
    - Without any template, stdout contains the five section headings from `PR-BODY-FORMAT.md`
    - `bash plugins/engineering/scripts/build-pr-body.sh <slug> | grep -ci 'hspec'` returns 0 for user-visible sections (Trace section may contain `.hspec/tasks/...` paths — verify by excluding lines starting with `-` under Trace)
    - Decisions output filters out entries with `phase == "grill"` (verified by piping `decisions.json` fixture containing both grill and planning entries)
    - When multiple templates exist under `.github/PULL_REQUEST_TEMPLATE/`, script exits non-zero with stderr line beginning `HSPEC_MULTI_TEMPLATE:`
  ]]></verification_criteria>
  <notes>Decision #2 implementation. The "no mention of framework" rule from decision #4 is enforced here for the body; T-08 enforces it for the title.</notes>
</task>

<task id="T-08">
  <name>build-pr-title.sh: title derivation</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/build-pr-title.sh <slug>` that prints the PR title to stdout. Logic: (a) extract the `## Goal (agent interpretation)` paragraph from `TASK.md`; (b) collapse whitespace and truncate to ~70 chars on a word boundary (never mid-word); (c) prepend the optional ticket prefix from `hspec-config.sh get_ticket_prefix_template` if `state.json.ticket` is non-empty (e.g. `[DEVX-123] `); (d) strictly reject any output containing the substrings `hspec`, `[hspec]`, or `framework` (exit non-zero with an explanatory stderr message — the Goal text would have to be sanitized by the user).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/build-pr-title.sh
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria><![CDATA[
    - Running on this task's slug emits a title <= 72 chars without the substring `hspec`
    - With `state.json.ticket = "DEVX-123"` and config `pr.ticket_prefix = "[%s] "`, output starts with `[DEVX-123] `
    - With ticket empty, output has no leading `[...]` prefix
    - Script exits non-zero when the derived title would contain `hspec`
  ]]></verification_criteria>
  <notes>Decision #4 (title rules) + decision #6 (optional ticket prefix).</notes>
</task>

<task id="T-09">
  <name>Bootstrap --ticket flag in hspec-new-task</name>
  <description><![CDATA[
Locate the new-task bootstrap (skill `hspec-new-task` per recent commits) and add an optional `--ticket DEVX-123` flag that, when passed, writes `ticket: "<value>"` into the task's `state.json`. When the flag is omitted, the field is absent (or explicitly `null`) so downstream scripts read it as empty. Document the flag in the skill's SKILL.md. No Jira API call, no validation beyond a non-empty string.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria><![CDATA[
    - `grep -q -- '--ticket' plugins/engineering/skills/hspec-new-task/SKILL.md`
    - SKILL.md documents that `ticket` is a free-form string with no validation
    - SKILL.md explicitly states no remote/API call is made for the ticket value
  ]]></verification_criteria>
  <notes>Decision #6. Surface only — no integration.</notes>
</task>

<task id="T-10">
  <name>Pre-flight checks script</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/hspec-ship-preflight.sh <slug>` that runs all checks (no fail-fast — collect all errors then exit non-zero if any failed, so the user sees the full list in one shot). Checks, in order: (1) `git status --porcelain` is empty (working tree clean); (2) current branch != base branch (base via `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`, fallback `main`); (3) `gh auth status` succeeds; (4) state.json state == `audited` OR (state == `shipped` AND a `pr_url` is present — allowed for re-entry). Error messages are pt-BR canonical strings defined in the script header as constants, so they can be grep'd.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-ship-preflight.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - Script defines pt-BR error message constants near the top (grep for `ERRO_` or similar prefix)
    - Running with a dirty working tree exits non-zero and prints the working-tree pt-BR message
    - All four checks run even when the first fails (verified by dirtying tree AND being on base branch: both errors appear)
    - Script is executable with `set -euo pipefail`
  ]]></verification_criteria>
  <notes>Decision #4 (pre-flight). FINDINGS §3 "Pre-flight checks concretos" — collect-then-fail chosen over fail-fast so user fixes everything in one round-trip.</notes>
</task>

<task id="T-11">
  <name>hspec-ship SKILL.md orchestration</name>
  <description><![CDATA[
Create `plugins/engineering/skills/hspec-ship/SKILL.md` mirroring the orchestration style of `hspec-audit/SKILL.md`. Flow: (1) call preflight (T-10); (2) detect existing PR via `gh pr list --head <branch> --state open --json url,number` — if found and state == `audited`, sync state via T-02 helper, report "PR adotado", exit; (3) build title (T-08) and body (T-07), handle multi-template via `AskUserQuestion`; (4) detect language (T-04) and invoke LLM step to fill `<!-- HSPEC:FILL ... -->` slots per `SENTINELS.md` — explicitly forbid the LLM from editing any text outside sentinels; (5) preview rendering — if `body length > 4000 chars` write to `.hspec/tasks/<slug>/.ship-preview.md` and reference the path in `AskUserQuestion`, otherwise inline; (6) on user confirmation run `gh pr create` (with `--draft` only if explicit flag passed; ready by default); (7) auto-push branch with `--set-upstream` if upstream missing; (8) on success persist `pr_url`/`shipped_commit_sha` via T-02 helper and transition `audited → shipped`; (9) on failure do NOT transition. If PR already exists and state == `shipped`, present `AskUserQuestion` with three options: `atualizar body via gh pr edit`, `não fazer nada`, `cancelar`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SKILL.md
  </files_to_touch>
  <depends_on>T-04, T-05, T-07, T-08, T-10</depends_on>
  <verification_criteria><![CDATA[
    - SKILL.md references each helper script by path: `hspec-ship-preflight.sh`, `build-pr-title.sh`, `build-pr-body.sh`, `detect-pr-language.sh`
    - SKILL.md documents the four reentrancy branches (no PR + audited; PR exists + audited; PR exists + shipped; create fails)
    - SKILL.md explicitly states the LLM must only touch text inside `<!-- HSPEC:FILL ... -->` regions
    - SKILL.md documents the long-body preview fallback to `.hspec/tasks/<slug>/.ship-preview.md`
    - SKILL.md states draft mode is opt-in only
  ]]></verification_criteria>
  <notes>Decisions #2, #4, #5. Resolves FINDINGS §3 "Estrutura de arquivos da skill" and "Como o AskUserQuestion de preview renderiza body longo".</notes>
</task>

<task id="T-12">
  <name>Update hspec-archive to accept shipped (escape hatch preserved)</name>
  <description><![CDATA[
Update `plugins/engineering/skills/hspec-archive/SKILL.md` so the archive flow accepts both `shipped` and `audited` as entry states. From `shipped`: archive transitions `shipped → archived` and preserves `pr_url` and `ticket` in the archived state. From `audited` (escape hatch documented for ship-less archives, e.g. spike tasks not meant to PR): same archive behavior, no pr_url required. Document why both entry points exist.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-archive/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - SKILL.md states both `audited` and `shipped` are valid entry states for archive
    - SKILL.md documents the escape-hatch rationale (no-PR archives) explicitly
    - SKILL.md states `pr_url` and `ticket` are preserved through archive when present
  ]]></verification_criteria>
  <notes>FINDINGS §3 "Update do hspec-archive". Mechanical consequence of decision #1 — both entry points kept per planner decision.</notes>
</task>

<task id="T-13">
  <name>Wire hspec-ship into the engineering plugin command surface</name>
  <description><![CDATA[
Expose `/engineering:hspec-ship` so the slash command resolves to the new skill. Follow the same pattern the recent commit "delete five hspec command-wrappers (keep hspec-archive)" established — i.e. rely on automatic skill resolution from `plugins/engineering/skills/hspec-ship/SKILL.md` rather than creating a wrapper. Verify by smoke-testing slash-resolution as the prior task did. Resolves the mapping needed by decision #1 (`audited → hspec-ship`).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SKILL.md
  </files_to_touch>
  <depends_on>T-11</depends_on>
  <verification_criteria><![CDATA[
    - The skill directory `plugins/engineering/skills/hspec-ship/` exists with `SKILL.md` at its root
    - `bash plugins/engineering/scripts/hspec-state.sh next-command audited` returns `hspec-ship` (consistency with T-01)
    - No wrapper file is created under `plugins/engineering/commands/` (mirrors the recent cleanup pattern)
  ]]></verification_criteria>
  <notes>Confirms the surface contract matches the state machine. If future smoke-test scripting exists, run it here.</notes>
</task>
