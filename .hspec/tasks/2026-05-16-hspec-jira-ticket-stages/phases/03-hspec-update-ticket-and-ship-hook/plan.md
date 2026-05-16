---
plan_id: phase-03-hspec-update-ticket-and-ship-hook
task_slug: 2026-05-16-hspec-jira-ticket-stages
mode: multi-phase
phase: "03-hspec-update-ticket-and-ship-hook"
generated: 2026-05-16
iteration: 2
---

# PLAN: hspec-update-ticket-and-ship-hook (Phase 03)

Builds the `/engineering:hspec-update-ticket` skill (pós-ship Jira comment + transition, append-only audit log, idempotent) and injects a conditional suggestion at the end of `hspec-ship` output. Depends on phase 01 having landed `plugins/engineering/scripts/lib/jira_common.py`, `jira-add-comment.py`, `jira-list-transitions.py`, and `jira-transition.py`.

## Tasks

<task id="T-01">
  <name>Author hspec-update-ticket SKILL.md scaffold (frontmatter + overview + pre-conditions)</name>
  <description>
Create the new skill directory and `SKILL.md` with: YAML frontmatter (`name: hspec-update-ticket`, pt-BR `description` summarizing the pós-ship Jira comment + transition with append-only audit log and idempotência), an `## Overview` section describing the skill as a deterministic post-ship hook that translates DEBRIEFING.md from arquivos para capacidades into a 4-section pt-BR Jira comment plus a status transition, and a `## Pre-conditions` block that explicitly requires:
  - `.hspec/state.json` active_task non-null;
  - `.hspec/tasks/SLUG/state.json.status == "shipped"` (abort with pt-BR error pointing to next valid command otherwise);
  - `.hspec/tasks/SLUG/state.json.jira.ticket != null` (abort with pt-BR error explaining the task has no Jira ticket attached);
  - env vars `JIRA_API_TOKEN`, `JIRA_USERNAME`, `JIRA_URL` exported (validated indirectly by the phase-01 scripts; do not duplicate that check here — surface the script's stderr verbatim).
This task only writes the scaffold and pre-conditions; later tasks add the step-by-step body. Mirror the orchestration tone and section ordering of `plugins/engineering/skills/hspec-ship/SKILL.md`.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `head -5 plugins/engineering/skills/hspec-update-ticket/SKILL.md | grep -q '^name: hspec-update-ticket$'`
    - `grep -q 'status == "shipped"' plugins/engineering/skills/hspec-update-ticket/SKILL.md` OR equivalent literal check on the shipped pre-condition
    - `grep -q 'jira.ticket' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q -E 'JIRA_API_TOKEN.*JIRA_USERNAME.*JIRA_URL|JIRA_URL.*JIRA_USERNAME.*JIRA_API_TOKEN' plugins/engineering/skills/hspec-update-ticket/SKILL.md` (all three env vars referenced)
    - `## Overview` and `## Pre-conditions` headings present
  </verification_criteria>
  <notes>Anchors D1 (skill exists as standalone command), D9 (status linear inalterado; gating é por status + jira block). Append-only contract (D6) documented in T-04.</notes>
</task>

<task id="T-02">
  <name>Document Step 1 — Idempotency guard (jira.updates history + AskUserQuestion)</name>
  <description>
Append a `## Step 1 — Verificar histórico de updates (idempotência)` section to `SKILL.md`. The step must instruct the agent to:
  - Read `.hspec/tasks/SLUG/state.json` and inspect `jira.updates` array (default empty array if absent).
  - Filter entries where `entry.kind == "comment"` (the kind used by this skill; D6 explicitly allows future kinds like `update-pr`).
  - If at least one matching entry exists: render a pt-BR history table (columns: `ts`, `comment_id`, `triggered_by`, `sha`) and dispatch `AskUserQuestion` with exactly two options — `Cancelar` (default, safe) and `Adicionar novo comentário`. If `Cancelar` then exit 0 silently. If `Adicionar novo comentário` then proceed.
  - Additional warning: capture `git rev-parse HEAD` and compare with the `sha` of the most recent matching entry. If equal, prepend a pt-BR warning line to the AskUserQuestion preface stating that HEAD não mudou desde o último update (rerun provavelmente acidental). The warning is decorative — it does not change the option set or the default.
  - If `updates` array has no matching entry then skip the prompt and continue.
Never edit existing comments (append-only contract per D6).
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q '## Step 1' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'jira.updates' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q -i 'AskUserQuestion' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q -i 'cancelar' plugins/engineering/skills/hspec-update-ticket/SKILL.md` AND default-cancelar wording is present
    - `grep -q 'rev-parse HEAD\|HEAD.*sha\|sha.*HEAD' plugins/engineering/skills/hspec-update-ticket/SKILL.md` (sha-unchanged warning documented)
    - File explicitly states "append-only" OR "nunca edita comentário"
  </verification_criteria>
  <notes>Anchor D6 (idempotência via state.jira.updates; AskUserQuestion-antes-do-draft com cancelar-default; warning extra quando HEAD sha não mudou; nunca edita).</notes>
</task>

<task id="T-03">
  <name>Document Step 2 — Build 4-section pt-BR comment draft from DEBRIEFING.md + TASK.md</name>
  <description>
Append a `## Step 2 — Construir draft do comentário (4 seções pt-BR)` section that locks the template. Exactly four sections in fixed order: **Resumo**, **O que mudou**, **Como testar**, **Links**. Rules:
  - **Resumo** and **O que mudou** are synthesized at runtime from `.hspec/tasks/SLUG/DEBRIEFING.md`, traduzidos de arquivos/módulos/scripts/task IDs do plan para capacidades observáveis. The SKILL.md must explicitly forbid mentioning: paths (`plugins/...`, `.hspec/...`), nomes de scripts internos, IDs de task do plano (`T-NN`), nomes de funções/classes, ou qualquer ref ao framework hspec.
  - **Como testar** is synthesized at runtime from `TASK.md` (critérios de aceite originais / Goal) + acceptance signals do plano (`plan.md` ou `phases/*/plan.md`). Linguagem instrutiva orientada a QA/gestão, sem comandos internos do dev.
  - **Links** is deterministic: `state.pr_url` (rotulado "PR") and, opcionalmente, `state.jira.ticket` rendered as `JIRA_URL/browse/TICKET` (rotulado "Ticket"). Both required when present; abort with pt-BR error if `pr_url` is missing from state (would indicate a corrupted shipped state).
  - The draft is rendered to the user via AskUserQuestion with three options: `Postar`, `Editar` (regenera após instrução do usuário), `Cancelar` (default). Only `Postar` advances to Step 3.
The SKILL.md must also state that the body is plain text pt-BR (Markdown leve aceito); ADF conversion is the script's responsibility.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `grep -q '## Step 2' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - All four section labels present literally: `grep -q 'Resumo' &amp;&amp; grep -q 'O que mudou' &amp;&amp; grep -q 'Como testar' &amp;&amp; grep -q 'Links'` against the file
    - File explicitly forbids mentioning paths/scripts/task IDs (grep for `não cita\|não mencionar\|forbidden\|proibido` near the rules block)
    - `grep -q 'DEBRIEFING.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'TASK.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'pr_url' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - Three AskUserQuestion options documented (Postar / Editar / Cancelar) with Cancelar as default
  </verification_criteria>
  <notes>Anchor D6 (template fixo 4 seções; Resumo + O que mudou derivados de DEBRIEFING traduzidos para capacidades observáveis; Como testar = síntese runtime de critérios + acceptance; Links inclui PR URL). Pt-BR alinhado com tom do hspec-ship.</notes>
</task>

<task id="T-04">
  <name>Document Step 3 — POST comment via jira-add-comment.py + append to jira.updates</name>
  <description>
Append a `## Step 3 — Postar comentário e registrar update` section. Instructions:
  - Invoke `python3 plugins/engineering/scripts/jira-add-comment.py --ticket KEY --body-file TEMPFILE` (or stdin, whichever the phase-01 script contracts; SKILL.md must reference the exact invocation phase-01 ships). Pass the approved draft via a temp file under `.hspec/tasks/SLUG/.update-ticket-comment.txt` (throwaway, overwrite on rerun, do not commit).
  - Parse the script's single-line stdout JSON `{ok, comment_id}` (per D10). On `ok:false` or non-zero exit, surface stderr JSON verbatim and abort — do not append to `updates` array.
  - On success, append a new entry to `.hspec/tasks/SLUG/state.json` path `jira.updates` array with shape `{ts, kind, comment_id, triggered_by, sha}` where:
    - `ts` = ISO8601 UTC now;
    - `kind` = `"comment"` (string literal; extensible per D6);
    - `comment_id` from script output;
    - `triggered_by` = `"hspec-update-ticket"`;
    - `sha` = `git rev-parse HEAD`.
  - The state mutation uses `jq` atomically (read, mutate, write to temp, mv), mirroring the pattern of `hspec-state.sh set-ship-fields`. Never edit existing entries — append-only.
  - On state-write failure after a successful POST: surface a loud pt-BR warning naming the orphan `comment_id` so the user can manually reconcile. Do not retry the POST.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - `grep -q '## Step 3' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'jira-add-comment.py' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - All five audit-log fields present in the file: `grep -q '"ts"' &amp;&amp; grep -q '"kind"' &amp;&amp; grep -q '"comment_id"' &amp;&amp; grep -q '"triggered_by"' &amp;&amp; grep -q '"sha"'`
    - `grep -q '"kind": *"comment"\|kind = "comment"\|kind.*comment' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - File documents append-only state mutation (no edits to existing entries)
    - File documents the orphan-comment_id failure mode
  </verification_criteria>
  <notes>Anchor D6 (audit log shape: ts, kind, comment_id, triggered_by, sha; kind extensível). D10 (JSON contract dos scripts Python).</notes>
</task>

<task id="T-05">
  <name>Document Step 4 — Transition resolution via jira-list-transitions.py + LLM inference + cache</name>
  <description>
Append a `## Step 4 — Transição Jira (pós-PR)` section governing the move to "Ready to Test" (ou equivalente). Logic:
  - If the skill was invoked with `--no-transition`, skip this step entirely and proceed to Step 5. Document the flag in the skill's `## Inputs` or `## Flags` block.
  - Read `state.jira.transitions_resolved` (object keyed by `intent`, e.g. `{"post-pr": {"transition_id": "31", "to_status": "Ready to Test", "resolved_at": "...", "ticket_key": "AIP-1234"}}`). If a cached entry for intent `"post-pr"` exists AND its `ticket_key` matches the current ticket then use the cached `transition_id` directly, skip inference.
  - If no cache: invoke `python3 plugins/engineering/scripts/jira-list-transitions.py --ticket KEY`. Parse single-line JSON `{ok, transitions:[{id, name, to_status}]}` per D10.
  - Semantically infer (LLM step, not regex) the transition whose `to_status` represents "PR aberto / aguardando teste" (e.g. "Ready to Test", "Em Teste", "QA", "In Review"). The SKILL.md must list this as the **only** generative step in this skill and forbid LLM creativity outside it.
  - **Ambiguity handling:** if zero or multiple candidates score high, dispatch `AskUserQuestion` listing each transition as a discrete option plus a `Cancelar` default. The user's choice becomes the resolved transition.
  - Persist the resolution to `state.jira.transitions_resolved["post-pr"]` (jq atomic write) before executing.
  - **Idempotent no-op:** before invoking `jira-transition.py`, compare the resolved `to_status` with `state.jira.transitioned_to`. If equal then emit a silent pt-BR line "Transição já aplicada (no-op)" and skip the call.
  - Otherwise invoke `python3 plugins/engineering/scripts/jira-transition.py --ticket KEY --transition-id ID`. Parse `{ok, transition_id, from, to}`. On success, persist `state.jira.transitioned_to = to` (jq atomic write). On failure, surface stderr verbatim and abort the step — comment was already posted; do not retry.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - `grep -q '## Step 4' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q -- '--no-transition' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'jira-list-transitions.py' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'jira-transition.py' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'transitions_resolved' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q 'transitioned_to' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - File documents the no-op condition when `transitioned_to` already equals destination
    - File documents AskUserQuestion fallback for ambiguity
    - File names "Ready to Test" or equivalent as the canonical destination intent
  </verification_criteria>
  <notes>Anchor D3 (transições resolvidas via jira-list-transitions.py + inferência semântica da LLM; cache em state; AskUserQuestion em ambiguidade real; flag --no-transition). D6 (transition é no-op se transitioned_to já bate).</notes>
</task>

<task id="T-06">
  <name>Document Step 5 — Final output and Hard rules + Anti-patterns + File outputs</name>
  <description>
Append the closing sections to `SKILL.md`:
  - `## Step 5 — Output final`: a pt-BR success line listing the ticket key, the posted `comment_id`, and the applied transition (or "(transição pulada)" se `--no-transition`). Format mirrors `hspec-ship`'s "PR aberto: URL" terse style.
  - `## Hard rules`: at minimum (1) status deve ser `shipped` antes de tudo (D9), (2) `jira.ticket` obrigatório, (3) append-only — nunca editar comentário (D6), (4) state.jira.updates é a fonte de verdade da idempotência, (5) inferência semântica de transição é o único passo gerativo, (6) `--no-transition` desliga apenas Step 4, nunca Steps 1–3, (7) stderr dos scripts Python é propagado verbatim.
  - `## File outputs`: documenta `.hspec/tasks/SLUG/state.json` ganhando entradas em `jira.updates`, possível mutação de `jira.transitions_resolved` e `jira.transitioned_to`, e o tempfile throwaway `.hspec/tasks/SLUG/.update-ticket-comment.txt`.
  - `## Anti-patterns`: lista negativa (editar comentário existente; pular AskUserQuestion-antes-do-draft quando há histórico; inventar conteúdo fora do template de 4 seções; mencionar paths/scripts/task IDs no corpo; transicionar sem postar comentário primeiro; hardcode de transition_id sem cache).
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-05</depends_on>
  <verification_criteria>
    - `grep -q '## Step 5' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q '## Hard rules' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q '## File outputs' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - `grep -q '## Anti-patterns' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - Anti-patterns list has at least 4 bullets
    - Hard rules block enumerates the append-only rule and the shipped pre-condition rule
  </verification_criteria>
  <notes>Mirrors structural parity with hspec-ship/SKILL.md so the marketplace stays homogeneous. Anchors D6 + D9.</notes>
</task>

<task id="T-07">
  <name>Inject conditional Jira suggestion line at end of hspec-ship SKILL.md output</name>
  <description>
Modify `plugins/engineering/skills/hspec-ship/SKILL.md` Step 10 ("Persist and transition") so that, **after** the existing `PR aberto: PR_URL` success line, the skill reads `.hspec/tasks/SLUG/state.json` and, if `jira.ticket != null`, emits an additional pt-BR suggestion line of the exact form:

  `Próximo passo sugerido: /engineering:hspec-update-ticket (atualizar ticket TICKET com síntese pós-PR)`

The suggestion is informational only — it does not gate the success, does not change `gh pr create` behavior, and does not run on the adopt-PR branch (Reentrancy branch 2/3 only if state was just transitioned to `shipped`; safest is to also emit it in branch 2 since the task did just reach `shipped`). The suggestion is suppressed when `jira.ticket` is null/absent. Do not add any new state field; do not modify `hspec-state.sh`.

Also update the `## Anti-patterns` and/or `## Hard rules` of `hspec-ship/SKILL.md` only minimally (one bullet noting the suggestion is non-blocking and does not affect ship semantics) — keep the change surgical.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q '/engineering:hspec-update-ticket' plugins/engineering/skills/hspec-ship/SKILL.md`
    - `grep -q 'jira.ticket' plugins/engineering/skills/hspec-ship/SKILL.md`
    - The suggestion is documented as conditional on `jira.ticket != null` (grep for `!= null` OR `não-nulo` OR `non-null` near the suggestion clause)
    - `grep -q 'hspec-state.sh' plugins/engineering/skills/hspec-ship/SKILL.md` still passes (no accidental deletion of existing references)
    - The existing "PR aberto:" output line is still present
    - No new file is created under `plugins/engineering/scripts/` for this hook (verified by absence of new helper script tasks in this plan)
  </verification_criteria>
  <notes>Anchor D9 (output do hspec-ship ganha linha condicional quando jira.ticket != null; máquina de estado inalterada — suggestion é informativa). Cirúrgico: tocar só Step 10 + um bullet em Hard rules/Anti-patterns.</notes>
</task>

<task id="T-08">
  <name>Smoke integration walkthrough section in SKILL.md (orchestration flow recap)</name>
  <description>
Append a short `## Orchestration recap` section near the top of `plugins/engineering/skills/hspec-update-ticket/SKILL.md` (after `## Overview`, before `## Pre-conditions`) that lists the five steps in one numbered block so a reader sees the full flow without scrolling:
  1. Verificar histórico (idempotência + sha-unchanged warning).
  2. Construir draft 4-seções pt-BR + AskUserQuestion (Postar/Editar/Cancelar).
  3. POST via jira-add-comment.py + append em `jira.updates`.
  4. Resolver transição (cache, inferência LLM, AskUserQuestion em ambiguidade) + executar `jira-transition.py` (skip se `--no-transition` ou se `transitioned_to` já bate).
  5. Linha de sucesso pt-BR.

This is purely documentation — it duplicates structure already in Steps 1–5 but serves as a quick-scan TOC. Mirrors the role of `## Overview` flow recaps used elsewhere in `plugins/engineering/skills/`.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-06</depends_on>
  <verification_criteria>
    - `grep -q '## Orchestration recap' plugins/engineering/skills/hspec-update-ticket/SKILL.md`
    - The recap section contains exactly 5 numbered items (verified by `grep -cE '^[[:space:]]*[1-5]\.' ` against the recap region returning 5)
    - The recap mentions all four file/script anchors: `jira-add-comment.py`, `jira-list-transitions.py`, `jira-transition.py`, `jira.updates`
  </verification_criteria>
  <notes>Pure DX/discoverability. No behavioral impact.</notes>
</task>
