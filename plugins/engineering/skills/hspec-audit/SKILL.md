---
name: hspec-audit
description: Use when an hspec task is in 'implemented' state and needs audit + debriefing. Assembles AUDIT.md (6-section causal trace from intent through code) and DEBRIEFING.md (pt-BR PR defense doc validated by parallel judges), then asks whether to archive.
---

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

## Pre-conditions and state transitions

Before doing any audit work, validate state and transition the task into `auditing`. This section absorbs the orchestration logic previously gated by `/engineering:hspec-audit`.

1. **Validate state.** Run `plugins/engineering/scripts/hspec-state.sh assert --expect implemented,auditing`. If the script exits non-zero, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and abort. The script handles the active-task check and produces canonical en-US error messages — the agent translates them when relaying; no prose validation is duplicated here.
2. **Re-entry handling.** If status is already `auditing`, AskUserQuestion: "Continuar (regenera os dois docs) / Cancelar". Anything other than `implemented` or `auditing` → abort with next valid command.
3. **Transition to `auditing`.** Invoke `plugins/engineering/scripts/hspec-state.sh transition --to auditing` to set status. relatar a diagnóstico do script ao usuário — scripts emitem em en-US; o agente traduz ao surfacing (ver [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)).

After both AUDIT.md and DEBRIEFING.md are written successfully, transition to `audited` via `plugins/engineering/scripts/hspec-state.sh transition --to audited` (see Step 3 below), then prompt via AskUserQuestion whether to archive immediately.

Confirmation after orchestration completes:

- Verify both `AUDIT.md` and `DEBRIEFING.md` exist in the task folder (or in `archived/<slug>/` if archived).
- Verify state is `audited` (or task is gone, meaning archived — check `.hspec/state.json` for `active_task: null`).
- If archived: output "Task arquivada. Você pode iniciar uma nova task com `/engineering:hspec-new-task`."
- If kept open: output "Audit completo. Use `/engineering:hspec-archive` quando quiser fechar a task."

# hspec-audit

## Overview

The audit is the closing phase of an hspec task. It produces two complementary documents:

- **`AUDIT.md`** — formal technical trail for future reference. Six sections, structured, links to artifacts. Audience: future-you, future engineers.
- **`DEBRIEFING.md`** — pt-BR narrative for defending the PR. Adapted from the original pr-debrief; the judges run against the structured artifacts (not raw chat).

At conclusion, asks via AskUserQuestion whether to archive the task immediately.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `implemented` OR `auditing` (re-entry).
   - Anything else → abort with next valid command.
   - Re-entry → AskUserQuestion: "Continuar (regenera os dois docs) / Cancelar".
3. Invoke `plugins/engineering/scripts/hspec-state.sh transition --to auditing` to set status. relatar a diagnóstico do script ao usuário — scripts emitem em en-US; o agente traduz ao surfacing (ver [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)).

## Inputs to load

1. `TASK.md`, `decisions.json`, `FINDINGS.md`, `PLAN.md` (or `ROADMAP.md` + `phases/*/PLAN.md`), `IMPLEMENTATION.md`.
2. `CONTEXT.md` + `docs/adr/`.
3. Git: `git log --oneline --grep="^\[hspec/<slug>\]"` + `git diff <first-sha>..<last-sha>` (or HEAD).

## Step 1 — Write AUDIT.md

Dispatch an audit subagent (use `general-purpose` or a dedicated one if available) with all inputs inlined and the `AUDIT-FORMAT.md` spec. The subagent writes `.hspec/tasks/<slug>/AUDIT.md`.

The 6 sections (per [AUDIT-FORMAT.md](./AUDIT-FORMAT.md)):

1. **Intent** — verbatim from TASK.md.
2. **Grill phase** — decisions, CONTEXT.md/ADR deltas, deferred open-for-planner.
3. **Planning phase** — decisions, iterations to PASS, plan mode.
4. **Implementation phase** — decisions (deviations), waves, verifier findings, commits.
5. **Causal trace** — code → task → decision → intent, with **chain breaks** explicitly listed.
6. **Debrief summary** — bridge paragraph to DEBRIEFING.md.

## Step 2 — Write DEBRIEFING.md with judge loop

This mirrors the original pr-debrief loop, but with structured inputs instead of chat:

```
For attempt N in 1..3:
  1. Generate DEBRIEFING.md per DEBRIEFING-FORMAT.md
  2. Dispatch debriefing-code-judge + debriefing-narrative-judge IN PARALLEL
     - code-judge inputs: <document>, <diff>, <commit-log>, <verdict-schema>
     - narrative-judge inputs: <document>, <decisions-json>, <findings-md>,
       <task-md>, <audit-md>, <verdict-schema>
  3. Save verdicts to debriefing-reviews/iter-N/{code.json, narrative.json}
  4. Before trusting any judge verdict JSON, run
     `plugins/engineering/scripts/validate-verdict.sh <path-to-verdict.json>`
     on each file. If validate-verdict exits non-zero, the audit fails — stderr
     is propagated as-is (no swallowing, no retry on schema failure).
  5. If both PASS (and both passed validate-verdict) → exit ✓
  6. If any BLOCK → halt, surface to user (regeneration won't fix structural fabrication)
  7. Else regenerate with both verdicts' findings as input for next attempt
```

After 3 attempts without PASS → AskUserQuestion: "3 tentativas sem aprovação. Aceitar versão atual / Tentar mais um round / Pular DEBRIEFING.md (mantém AUDIT.md apenas)".

## Step 3 — Audit commit

AFTER `AUDIT.md` is written (and BEFORE prompting the user about archiving), the audit MUST be committed via `commit-task.sh`. This is commit point #1 of two.

1. Compose a thematic subject of the form `docs(<thematic-scope>): <thematic-description>` derived from the audit verdict subject matter. The scope reflects the topic the audit covers; the description states the verdict in prose. NEVER use `audit <slug>`, NEVER include the slug, NEVER include the standalone word `audit` as a token.

   Concrete example (for a task about commit enforcement):

   ```
   docs(commits): registrar veredito do audit sobre enforcement de bodies
   ```

2. Author the commit body at `.hspec/tasks/<slug>/.commit-bodies/audit.md` using the new 0-3 bullet template. The previous structure (`## Verdict` + `## Findings` + `## Recommendations`) is collapsed into 1-3 prose bullets explaining the verdict, blockers, and follow-ups. Each bullet is prose — never a filename, never an H2 heading, never a PASS/FAIL list.

   Body shape (0 to 3 bullets max):

   ```
   - veredito X porque Y
   - blocker Z (se houver)
   - follow-up W (se houver)
   ```

   Concrete example body:

   ```
   - veredito PASS: cadeia causal entre intent → decisões → código fechada sem chain breaks
   - blocker: judge narrativa apontou que a seção 5 do AUDIT.md omite a decisão D-04 — reabrir antes de arquivar
   - follow-up: revisitar o regex de validação de body num próximo ciclo se o cap de 3 bullets gerar fricção
   ```

   A body of zero bullets is legal when the audit verdict is trivially PASS with nothing to add.

   **Forbidden in the audit commit body and subject:**
   - `## Verdict`, `## Findings`, `## Recommendations`, `## Outcome`, `## Decisions revisited`, `## Verification trail`, `## Follow-ups`, or any other `^## ` H2 heading.
   - Bulleted file lists (`- src/foo.ts`, `- path/with/slashes`, bare `- script.sh`).
   - PASS/FAIL trail lists (`- plan task T-01: PASS`).
   - Any `Spec-*` trailer (the legacy `Spec-…Task`, `Spec-…Stage`, `Spec-…Plan` family is abolished — no `Spec-` lines of any kind).
   - Slug-in-scope (`docs(2026-05-17-...): ...`) — scope must be thematic.
   - Stage-name-in-subject — the standalone token `audit` MUST NOT appear in the subject.

3. **Transitionar o estado ANTES do commit** (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`) e stage o `state.json` para que o audit commit absorva a mutação atomicamente:

   ```
   plugins/engineering/scripts/hspec-state.sh transition --to audited
   git add .hspec/tasks/<slug>/state.json
   ```

   A inversão é deliberada: rodar `transition` DEPOIS do `commit-task.sh` deixa o per-task `state.json` dirty no working tree, e o `assert-clean-tree.sh` posterior falha. Transição antes + stage explícito faz o commit do audit absorver a mudança de status no mesmo objeto git.

4. Invoke `commit-task.sh` with the new structured flags. Body source is either the file at `.commit-bodies/audit.md` (default) or an inline `--body` override:

   ```
   plugins/engineering/scripts/commit-task.sh \
     --stage audit \
     --subject "docs(commits): registrar veredito do audit sobre enforcement de bodies" \
     --body-file .hspec/tasks/<slug>/.commit-bodies/audit.md
   ```

   Or with an inline body when no file is needed:

   ```
   plugins/engineering/scripts/commit-task.sh \
     --stage audit \
     --subject "docs(commits): registrar veredito do audit sobre enforcement de bodies" \
     --body "- veredito PASS sem chain breaks"
   ```

   `commit-task.sh` defaults `--type=docs` for the audit stage. `--stage audit` is consumed internally only — it selects the default type and drives the state transition; it is NEVER written into the commit message.

5. Capture the audit commit SHA: `AUDIT_SHA=$(git rev-parse HEAD)`. This is used as the pointer in the archive body.

6. Invoke `plugins/engineering/scripts/assert-clean-tree.sh` como passo verdadeiramente final do Step 3. On non-zero exit, STOP — relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and do not proceed to the archive prompt.

## Step 4 — Archive prompt

After Step 3 succeeds, AskUserQuestion:

> Audit completo. AUDIT.md e DEBRIEFING.md prontos na pasta da task. O que fazer?
>
> - Arquivar task agora (libera slot para nova task) — recomendado
> - Manter aberta para revisitar (você arquiva manualmente depois com `/engineering:hspec-archive`)

If "Manter aberta": output "Task `<slug>` permanece em estado `audited`. Use `/engineering:hspec-archive` quando estiver pronto." and stop.

If "Arquivar": proceed to Step 5.

## Step 5 — Archive commit (FINAL sequence)

This is commit point #2 of two. The sequence is intentionally ordered so the rename + state-clear is staged BEFORE the commit, and the commit is invoked AFTER `active_task` has been cleared — which is why an EXPLICIT `--slug` flag is required on `commit-task.sh`.

**B.1 — Capture SLUG.** Before any tree or state mutation, capture the slug from `.hspec/state.json` into a shell variable:

```
SLUG=$(jq -r .active_task .hspec/state.json)
```

**B.2 — Author archive body at the pre-archive path.** Write `.hspec/tasks/${SLUG}/.commit-bodies/archive.md` using this template:

```
# archive: ${SLUG}

## Final disposition
- moved from .hspec/tasks/${SLUG}/ to .hspec/tasks/archived/${SLUG}/
- cleared active_task in .hspec/state.json

## Pointer
- audit commit SHA: <AUDIT_SHA captured in Step 3.5>
```

**B.3 — Perform the rename inline and clear active_task.** Equivalent to what `archive-task.sh` does (and per phase 01 decision #6, `archive-task.sh` does NOT commit), so the SKILL.md performs these mutations directly:

```
git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}
# edit .hspec/state.json to set active_task to null:
jq '.active_task = null' .hspec/state.json > .hspec/state.json.tmp && mv .hspec/state.json.tmp .hspec/state.json
git add .hspec/state.json
# absorve a dirt herdada do hspec-ship (D2/D3 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`):
# ship roda `set-ship-fields` + `transition --to shipped` SEM commit terminal próprio, então o per-task state.json
# chega ao archive com mutações unstaged. `git mv` preserva essas modificações como dirt no novo path; o `git add`
# explícito abaixo é o que garante que o archive commit absorva tudo e o `assert-clean-tree.sh` final passe.
git add .hspec/tasks/archived/${SLUG}/state.json
```

Do NOT invoke `archive-task.sh` separately if it would duplicate this work. The point is that the `git mv` + root `state.json` edit + per-task `state.json` stage são todos STAGED no working tree antes do commit do archive. Não usar `git add -A` (arrasta lixo não relacionado).

**B.4 — Body file path has moved.** After B.3, the archive body now lives at `.hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md` (it moved with the rename). `active_task` in `.hspec/state.json` is now empty.

**B.5 — Commit via `commit-task.sh` with EXPLICIT `--slug`.** Because `active_task` is no longer set, `commit-task.sh`'s normal slug resolution from state.json will fail. The slug MUST be passed explicitly via the `--slug` flag, which bypasses the `active_task` lookup:

```
plugins/engineering/scripts/commit-task.sh --stage=archive --subject="chore(<scope>): archive task" --body-file=.hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md --slug=${SLUG}
```

Note: the subject MUST NOT contain `${SLUG}` — the validator's leak guard (`hspec_validate_subject`) rejects subjects that include the active slug substring. Use a slug-free Conventional Commits header (e.g., `chore(<task-scope>): archive task`).

If `commit-task.sh` rejects `--slug` (older checkout without the flag), **ESCALATE to the user immediately**. Do NOT silently fall back to `git commit`.

**B.6 — Final clean-tree assertion.** Invoke `plugins/engineering/scripts/assert-clean-tree.sh` as the truly-final step of the entire hspec lifecycle. Output: "Task arquivada. `.hspec/tasks/archived/${SLUG}/` contém todos os artefatos. Você pode iniciar uma nova task com `/engineering:hspec-new-task`."

## Hard rules

1. **AUDIT.md before DEBRIEFING.md.** The narrative-judge consumes AUDIT.md as one of its inputs.

2. **Judges run in parallel.** Halves wall-clock time.

3. **Source of truth precedence** (per DEBRIEFING-FORMAT.md): diff > decisions.json > FINDINGS.md > AUDIT.md > TASK.md. Never chat.

4. **No new decisions during audit.** Audits report, they don't decide.

5. **Section 5 of AUDIT.md (causal trace) must list chain breaks explicitly** — even if none, write "*Nenhum chain break identificado.*"

6. **DEBRIEFING.md regeneration is from scratch.** Don't edit a rejected version — discard and rebuild with judge findings as inputs.

7. **Never run `git commit` directly.** Both terminal commits in this skill — the **audit commit** (Step 3) and the **archive commit** (Step 5) — MUST go through `plugins/engineering/scripts/commit-task.sh`. Direct `git commit` invocations are forbidden and bypass the type/scope/footer conventions enforced by phase 01. If `commit-task.sh` rejects an invocation, ESCALATE to the user — do NOT fall back to `git commit`.

8. **`assert-clean-tree.sh` runs after BOTH commits.** Once after the audit commit (Step 3.3) and once as the truly-final step after the archive commit (Step 5 / B.6). A non-zero exit halts the lifecycle.

## File outputs

```
.hspec/tasks/<slug>/
├── AUDIT.md
├── DEBRIEFING.md
└── debriefing-reviews/iter-N/{code.json, narrative.json}
```

After "Arquivar":

```
.hspec/tasks/archived/<slug>/
└── (all of the above)
```

## Anti-patterns

- ❌ Writing DEBRIEFING.md first — narrative-judge needs AUDIT.md to validate chain-break callouts.
- ❌ Using raw chat as input — hspec doesn't preserve chat; structured artifacts are the truth.
- ❌ Skipping the archive prompt — leaves orphan tasks in `.hspec/tasks/` blocking future `hspec-new-task`.
- ❌ Editing AUDIT.md or DEBRIEFING.md by hand — invalidates the audit signal. If something's wrong, regenerate.
- ❌ Running `git commit` directly for the audit commit or the archive commit — both MUST go through `commit-task.sh`. No exceptions, no silent fallback.
- ❌ Skipping `assert-clean-tree.sh` between the audit commit and the archive sequence — leaves uncommitted drift that contaminates the archive commit.
- ❌ Invoking `commit-task.sh` for the archive stage without `--slug=${SLUG}` once `active_task` has been cleared — will fail; the correct response is to ESCALATE, not to bypass.

## Notes — known architectural ambiguity

Phase 01 of the "melhorar-commits-hspec-conventional-commits" task ships `commit-task.sh` with slug resolution via `.hspec/state.json`'s `active_task` field ONLY — it does NOT accept a `--slug` flag in its current form. This SKILL.md encodes the FINAL sequence (Step 5 / B.1–B.6) as specified by the plan, which requires `commit-task.sh --slug=${SLUG}` for the archive commit because by B.5 `active_task` has already been cleared.

**Until the `--slug` flag is added to `commit-task.sh` in a follow-up task, Step 5 / B.5 WILL fail.** When that happens, the skill MUST stop and surface the error to the user (per Hard rule #7 — no silent fallback to `git commit`). This is an intentional escalation point flagged here so the implementer of phase 01 can close the gap in a follow-up.

### External web research

When this phase needs facts that are not in the codebase or in the current conversation, do not search the web inline. Delegate via the shared skill: see `plugins/engineering/skills/web-research/SKILL.md`.

Util no audit quando reconstruir a cadeia causal exige confirmar um fato externo citado em uma decisao.
