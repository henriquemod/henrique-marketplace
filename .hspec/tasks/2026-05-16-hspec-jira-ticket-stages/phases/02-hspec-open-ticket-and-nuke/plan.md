---
plan_id: 2026-05-16-hspec-jira-ticket-stages/phase-02-hspec-open-ticket-and-nuke
task_slug: 2026-05-16-hspec-jira-ticket-stages
mode: multi-phase
phase: 02-hspec-open-ticket-and-nuke
generated: 2026-05-16
iteration: 3
---

# PLAN: phase 02 — hspec-open-ticket and hspec-nuke

## Summary

Land two new skills (`hspec-open-ticket`, `hspec-nuke`), one deterministic helper script that builds the 4-section pt-BR Jira issue body from `TASK.md`, and a conditional suggestion line at the end of `hspec-grill`'s output. Foundation from phase 01 (`jira_common.py`, `jira-create-issue.py`, `jira` state block, `--ticket` flag with the "criar depois" option) is assumed already shipped. No changes to `hspec-state.sh` (D9).

## Tasks

<task id="T-01">
  <name>Helper script build-jira-issue-body.py</name>
  <description>
Create a deterministic Python helper that reads `.hspec/tasks/SLUG/TASK.md` (where SLUG is provided via the `--slug` argument) and emits a 4-section pt-BR Jira issue body to stdout, used by the `hspec-open-ticket` skill in step "build draft". Sections, in fixed order: `Contexto` (derived from `## Raw Intent`), `Objetivo` (derived from `## Goal (agent interpretation)`, stripped of any implementation refs), `Escopo de investigação` (derived from `## Open Questions (for grill)`), `Critérios de aceite` (derived from `## Scope` In-bullets + DoD implícito). Hard rule: MUST NOT emit the strings `FINDINGS.md`, `decisions.json`, `grill`, `plan.md`, `IMPLEMENTATION.md`, `AUDIT.md`, `DEBRIEFING.md`, nor any path under `.hspec/` or `plugins/`. Output format: plain markdown (ADF conversion deferred to phase 03 if needed; the script in phase 01 `jira-create-issue.py` already accepts a body string). Output to stdout; on missing TASK.md / unreadable, emit a single-line JSON object with keys `ok` (false), `code`, `msg` to stderr and exit non-zero per D10. Args: `--slug SLUG` (required). Realizes D5 (template fixo de 4 seções, derivado de TASK.md, sem refs ao grill).
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/build-jira-issue-body.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - File `plugins/engineering/scripts/build-jira-issue-body.py` exists and is executable (`test -x`).
    - `python3 plugins/engineering/scripts/build-jira-issue-body.py --slug 2026-05-16-hspec-jira-ticket-stages` exits 0 and stdout contains the four literal headings `Contexto`, `Objetivo`, `Escopo de investigação`, `Critérios de aceite` (in that order).
    - Stdout from the same invocation contains none of the substrings `FINDINGS.md`, `decisions.json`, `plan.md`, `IMPLEMENTATION.md`, `AUDIT.md`, `DEBRIEFING.md`, `grill` (case-insensitive grep returns 0 matches).
    - Running with a non-existent slug exits non-zero and writes a single-line JSON object to stderr with key `ok` set to `false` and a `code` field.
    - Shebang line is `#!/usr/bin/env python3`.
  </verification_criteria>
  <notes>D5, D10. Deterministic helper — no LLM round-trip. Skill in T-02 calls this and shows the user the draft for confirmation.</notes>
</task>

<task id="T-02">
  <name>hspec-open-ticket SKILL.md</name>
  <description>
Create `plugins/engineering/skills/hspec-open-ticket/SKILL.md` mirroring the orchestration shape of `hspec-ship/SKILL.md` (preflight, then build, then AskUserQuestion confirm, then POST, then persist, then commit). Required flag: `--project KEY` (no default). Pre-conditions block must state: (a) `active_task` non-null in `.hspec/state.json`; (b) per-task `state.json.status` is one of `grilled`, `planned`, `implemented`, `audited`, `shipped`; (c) `state.json.jira.origin == null` (refuse with pt-BR if already set, citing the existing ticket and `jira.origin`); (d) `git status --porcelain` is empty (refuse with pt-BR pedindo commit/stash, since folder rename will fail on dirty tree per D4 cenário B). Steps: (1) preflight all four checks (collect-then-fail, pt-BR canonical messages); (2) call `build-jira-issue-body.py --slug SLUG` to produce the draft body, prepend the implicit `summary` derived from TASK.md `## Goal` (truncated ~120 chars); (3) show draft + AskUserQuestion with three options `Criar` / `Editar` / `Cancelar` — Cancelar is the default-safe option; on `Editar`, accept user edits to summary/body and re-show until `Criar` or `Cancelar`; (4) on `Criar`, invoke `plugins/engineering/scripts/jira-create-issue.py --project KEY --summary SUMMARY --body-file TMPFILE` (assumed available from phase 01) and parse the JSON object with keys `ok`, `ticket`, `url` from stdout per D10; on `ok:false`, surface the `code` mapped to pt-BR and abort without state mutation; (5) on success persist into per-task `state.json` the keys `jira.ticket` (the ticket KEY), `jira.summary` (the summary string), `jira.origin = "created-by-open-ticket"` via `jq` atomic write (NOT through `hspec-state.sh` — D9 forbids state machine changes); (6) folder rename per D4 cenário B: compute new path `TICKET-slug-without-date-prefix`, run `git mv` from the old `.hspec/tasks/OLD/` to the new `.hspec/tasks/NEW/`, update `.hspec/state.json` `active_task` to the new directory name via `jq` atomic write, then create dedicated commit `[hspec/TICKET-slug] rename folder to ticket key` (use HEREDOC body); (7) report success line `Ticket criado: URL` + reminder of the next valid command based on current status (call `hspec-state.sh next-command STATUS` and surface). On step-4 failure: no state mutation, no rename, no commit. On step-6 failure (e.g. git mv conflict): persist state from step 5 is already done — surface error and instruct manual rename. SKILL.md must contain a `## Hard rules` section documenting Cancel-as-default, the pre-condition allowlist, the dirty-tree refusal, and the no-state-machine-change rule (D9). Output frontmatter `name: hspec-open-ticket` and a descriptive one-liner matching `hspec-ship` style.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - File `plugins/engineering/skills/hspec-open-ticket/SKILL.md` exists.
    - File starts with YAML frontmatter containing `name: hspec-open-ticket`.
    - `grep -q -- '--project' plugins/engineering/skills/hspec-open-ticket/SKILL.md`.
    - `grep -qE 'grilled.*planned.*implemented.*audited.*shipped' plugins/engineering/skills/hspec-open-ticket/SKILL.md` (status allowlist documented).
    - `grep -q 'jira.origin == null' plugins/engineering/skills/hspec-open-ticket/SKILL.md` (pre-condition documented).
    - `grep -q 'created-by-open-ticket' plugins/engineering/skills/hspec-open-ticket/SKILL.md`.
    - `grep -q 'git mv' plugins/engineering/skills/hspec-open-ticket/SKILL.md` and `grep -q 'rename folder to ticket key' plugins/engineering/skills/hspec-open-ticket/SKILL.md`.
    - `grep -qi 'Cancelar' plugins/engineering/skills/hspec-open-ticket/SKILL.md` and contains text identifying it as the default-safe option.
    - `grep -q 'build-jira-issue-body.py' plugins/engineering/skills/hspec-open-ticket/SKILL.md`.
    - `grep -q 'jira-create-issue.py' plugins/engineering/skills/hspec-open-ticket/SKILL.md`.
    - `grep -qi 'git status' plugins/engineering/skills/hspec-open-ticket/SKILL.md` (dirty-tree precondition documented).
    - SKILL.md contains a `## Hard rules` section (`grep -q '^## Hard rules' ...`).
  </verification_criteria>
  <notes>D1, D4 cenário B, D5, D9. Pre-conditions checked by command logic, NOT by `hspec-state.sh` (D9 forbids new states). The skill writes `jira.*` keys via direct `jq` to per-task `state.json`.</notes>
</task>

<task id="T-03">
  <name>hspec-nuke SKILL.md</name>
  <description>
Create `plugins/engineering/skills/hspec-nuke/SKILL.md` per D7. Required pre-conditions: (a) `active_task` non-null; (b) per-task `state.json.status` is one of `initialized`, `grilling`, `grilled`, `planned` — refuse with pt-BR if status is one of `implementing`, `implemented`, `auditing`, `audited`, `shipped`, `archived` and suggest archive or manual intervention; (c) `git status --porcelain` clean (refuse with pt-BR pedindo commit/stash; nuke commits, so dirty tree mixes unrelated changes). Steps: (1) read slug + current status; (2) AskUserQuestion confirmatório showing literally `Slug: SLUG` and `Status: STATUS`, with options `Cancelar` (default) and `Nukear` (destructive). On `Cancelar` exit reporting no-op; (3) on `Nukear`: run `git rm -rf .hspec/tasks/SLUG/`; (4) atomically set `.hspec/state.json` `active_task = null` via `jq`; (5) `git add .hspec/state.json`; (6) create commit `[hspec/SLUG] nuke` via HEREDOC body. SKILL.md frontmatter `name: hspec-nuke`. Document recovery path (git history; commit not force-pushed) in an explicit `## Recovery` section. `## Hard rules` must include: status allowlist enforcement, Cancelar-as-default, no captura de motivo (D7 — sem NUKE-REASON.md, sem cemitério nuked/).
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-nuke/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - File `plugins/engineering/skills/hspec-nuke/SKILL.md` exists with YAML frontmatter `name: hspec-nuke`.
    - `grep -qE 'initialized.*grilling.*grilled.*planned' plugins/engineering/skills/hspec-nuke/SKILL.md` (allowlist documented).
    - `grep -qE 'implemented|audited|shipped' plugins/engineering/skills/hspec-nuke/SKILL.md` AND such block clearly marks them as refused (e.g. mentions "recusa" / "bloqueado" / "refuse").
    - `grep -q 'git rm -rf .hspec/tasks/' plugins/engineering/skills/hspec-nuke/SKILL.md`.
    - `grep -q '\[hspec/' plugins/engineering/skills/hspec-nuke/SKILL.md` and `grep -q 'nuke' plugins/engineering/skills/hspec-nuke/SKILL.md` (commit template documented).
    - `grep -q 'active_task' plugins/engineering/skills/hspec-nuke/SKILL.md` (state.json mutation documented).
    - `grep -qi 'Cancelar' plugins/engineering/skills/hspec-nuke/SKILL.md` AND identifies Cancelar as the default option.
    - `grep -qi 'Nukear' plugins/engineering/skills/hspec-nuke/SKILL.md` (destructive option named).
    - SKILL.md does NOT mention `NUKE-REASON.md`, `nuked/`, or any "cemitério" path (verified by `! grep -q 'NUKE-REASON\|nuked/' plugins/engineering/skills/hspec-nuke/SKILL.md`).
    - `grep -q '^## Hard rules' plugins/engineering/skills/hspec-nuke/SKILL.md` and `grep -q '^## Recovery' plugins/engineering/skills/hspec-nuke/SKILL.md`.
  </verification_criteria>
  <notes>D7. No state-machine entry needed — nuke is terminal and removes the task itself, including its `state.json`. D9 unchanged.</notes>
</task>

<task id="T-04">
  <name>Inject conditional hspec-open-ticket suggestion into hspec-grill SKILL.md</name>
  <description>
Edit `plugins/engineering/skills/hspec-grill/SKILL.md` to append a conditional pt-BR suggestion line at the end of the skill's closing output (currently `Grill concluído. N decisões registradas. Próximo passo: /engineering:hspec-create-plan.`). New behavior: after the existing line, check (via `jq` on per-task `state.json`) whether `.jira.origin == null` AND `.jira.suggest_open_after_grill == true`. The boolean sibling field `jira.suggest_open_after_grill` is owned and written by phase 01 at new-task time when the user picks the "criar depois" option (option b); phase 02 only READS it here. This keeps `jira.origin` as the closed enum defined in D8 (`provided-at-new-task` | `created-by-open-ticket` | `null`) — no new enum value is introduced. If both conditions hold, also emit a second pt-BR line: `Você também pode abrir o ticket Jira agora com /engineering:hspec-open-ticket --project KEY.` Do NOT modify `hspec-state.sh`, do NOT add new statuses (D9), do NOT mutate `jira.origin` here. The injection point is the closing block (`### Step 3 — Confirm` / `When the user picks "Concluir"`) in `SKILL.md`. Document the condition check explicitly so a reader knows the suggestion is conditional. The suggestion is ADDITIVE — the existing `hspec-create-plan` suggestion stays.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `grep -q 'hspec-open-ticket' plugins/engineering/skills/hspec-grill/SKILL.md`.
    - `grep -q 'hspec-create-plan' plugins/engineering/skills/hspec-grill/SKILL.md` (existing suggestion preserved).
    - `grep -qE 'jira\.origin' plugins/engineering/skills/hspec-grill/SKILL.md` (conditional check documented).
    - `grep -q 'suggest_open_after_grill' plugins/engineering/skills/hspec-grill/SKILL.md` (new sibling boolean field referenced).
    - `! grep -q 'pending-at-new-task' plugins/engineering/skills/hspec-grill/SKILL.md` (no new enum value added to `jira.origin` — D8 enum stays closed).
    - `! grep -q 'transition --to ticket' plugins/engineering/skills/hspec-grill/SKILL.md` (no new state introduced — D9).
    - File still contains the existing closing line text `Grill concluído` (`grep -q 'Grill concluído' plugins/engineering/skills/hspec-grill/SKILL.md`).
  </verification_criteria>
  <notes>D8, D9. Fix from iter-2 alignment BLOCK: previous draft introduced `jira.origin = "pending-at-new-task"`, which would have (a) violated D8's closed enum `{provided-at-new-task, created-by-open-ticket, null}` and (b) collided with T-02's `jira.origin == null` precondition, making open-ticket unreachable in the exact scenario the suggestion targets. The fix is to read a new SIBLING boolean `jira.suggest_open_after_grill` instead of overloading `origin`. Phase 01 iter-3 owns persisting this field at new-task time; phase 02 only reads it. T-02's precondition `jira.origin == null` is unchanged.</notes>
</task>
