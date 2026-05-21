---
name: hspec-audit
description: WHAT — assemble AUDIT.md (6-section causal trace from intent through code) and DEBRIEFING.md (pt-BR PR defense doc validated by parallel judges) for an implemented hspec task. WHEN — active task in `implemented` state. Positive triggers (bilingual) — "rodar audit", "audit the task", "produce DEBRIEFING.md", "auditar implementação"; user validates the implemented task; user wants the debriefing document. Negative — NOT when state is not `implemented`; NOT to open a PR (use hspec-ship); NOT for a code review of arbitrary code (audit is task-scoped); NOT to re-audit an archived task.
<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/GATES.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/PRECONDITIONS.md
- plugins/engineering/shared/lib/research-schema.json
</required_reading>
---

> Language policy: see `plugins/engineering/shared/LANGUAGE-POLICY.md`.

## Pre-conditions and state transitions

Preconditions: see `plugins/engineering/shared/PRECONDITIONS.md`. Stage-specific gates for this skill:

1. **Validate state.** `hspec state assert --expect implemented,auditing`.
2. **Re-entry handling.** If status is already `auditing`, AskUserQuestion: "Continuar (regenera os dois docs) / Cancelar". Anything other than `implemented` or `auditing` → abort with next valid command.
3. **Transition to `auditing`.** `hspec state transition --to auditing`.

After both AUDIT.md and DEBRIEFING.md are written successfully, transition to `audited` via `hspec state transition --to audited` (see Step 3 below), then prompt via AskUserQuestion whether to archive immediately.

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

## Inputs to load

1. `TASK.md`, `decisions.json`, `FINDINGS.md`, `PLAN.md` (or `ROADMAP.md` + `phases/*/PLAN.md`), `IMPLEMENTATION.md`.
2. `hspec vault context dump` + `hspec vault adr dump-all` (vault-first, local fallback; empty stdout means absent corpus).
3. Git: a task-scoped commit list (for example, `git log --oneline -- .hspec/tasks/<slug>`) plus `git diff <first-sha>..<last-sha>` (or HEAD).

## Step 1 — Write AUDIT.md

Dispatch an audit subagent (use `general-purpose` or a dedicated one if available) with all inputs inlined and the `AUDIT-FORMAT.md` spec. The subagent writes `.hspec/tasks/<slug>/AUDIT.md`.

When the audit orchestrator (or the audit subagent it dispatches) needs to confirm where a decision landed in code, locate a chain break, or map a commit-range diff back to FINDINGS §5 entry points, dispatch the `codebase-analyst` subagent (`plugins/engineering/agents/codebase-analyst.md`) rather than scanning the codebase inline. Per decision #7, broad-scope skills like audit delegate exploratory work to the analyst; send rich prompts per decision #1 ("Locate where decision #14 — best-effort `morpheus sync` after every commit — was implemented, and identify the test that pins the load-bearing invariant. Return prose with `file:line` references."). The deterministic diff plumbing (`git log --oneline -- .hspec/tasks/<slug>`, `git diff <first-sha>..<last-sha>`) stays inline — that is retrieval, not exploration. The narrow auditor subagent `debriefing-code-judge` runs inline against the diff and gets its own direct-CLI rubric documented in `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.

The 6 sections (per [AUDIT-FORMAT.md](./AUDIT-FORMAT.md)):

1. **Intent** — verbatim from TASK.md.
2. **Grill phase** — decisions, CONTEXT.md/ADR deltas, deferred open-for-planner.
3. **Planning phase** — decisions, iterations to PASS, plan mode.
4. **Implementation phase** — decisions (deviations), waves, verifier findings, commits.
5. **Causal trace** — code → task → decision → intent, with **chain breaks** explicitly listed.
6. **Debrief summary** — bridge paragraph to DEBRIEFING.md.

## Step 2 — Write DEBRIEFING.md with judge loop

This mirrors the original pr-debrief loop, but with structured inputs instead of chat.

ANTES do dispatch da primeira iteração, o orquestrador lê:

```
audit_agent=$(plugins/engineering/scripts/hspec-config.sh get audit)
```

Default `claude`. Aceito léxico: `claude|codex|gemini` (gemini sem wiring). O valor decide qual code-judge é despachado em PARALELO com o `debriefing-narrative-judge` — o narrative-judge **continua em Claude em AMBOS os branches** (D8).

- `audit_agent == "claude"` (default) → dispatch `debriefing-code-judge` (subagent Claude/Sonnet, comportamento atual preservado).
- `audit_agent == "codex"` → dispatch `codex-auditor` via `codex exec --output-schema VERDICT-FORMAT.json` (ver `plugins/engineering/agents/codex-auditor.md`). Mesmos inputs (`<document>`, `<diff>`, `<commit-log>`, `<verdict-schema>`); mesmo output (verdict JSON validado por `hspec research verdict`).

```
For attempt N in 1..3:
  1. Generate DEBRIEFING.md per DEBRIEFING-FORMAT.md
  2. Dispatch <code-judge-of-audit_agent> + debriefing-narrative-judge IN PARALLEL
     - code-judge inputs: <document>, <diff>, <commit-log>, <verdict-schema>
     - narrative-judge inputs: <document>, <decisions-json>, <findings-md>,
       <task-md>, <audit-md>, <verdict-schema>
  3. Save verdicts to debriefing-reviews/iter-N/{code.json, narrative.json}
  4. Before trusting any judge verdict JSON, run
     `hspec research verdict <path-to-verdict.json>`
     on each file. If validate-verdict exits non-zero, the audit fails — stderr
     is propagated as-is (no swallowing, no retry on schema failure).
  5. If both PASS (and both passed validate-verdict) → exit ✓
  6. If any BLOCK → halt, surface to user (regeneration won't fix structural fabrication)
  7. Else regenerate with both verdicts' findings as input for next attempt
```

`<code-judge-of-audit_agent>` resolve para `debriefing-code-judge` ou `codex-auditor` conforme o reader; AUDIT-FORMAT.md permanece inalterado (consumer-side schema preservado — o verdict JSON tem o mesmo shape em ambos os branches).

After 3 attempts without PASS → AskUserQuestion: "3 tentativas sem aprovação. Aceitar versão atual / Tentar mais um round / Pular DEBRIEFING.md (mantém AUDIT.md apenas)".

### Step 2.codex — Telemetria quando `audit_agent == "codex"`

Quando o codex-auditor é despachado (uma vez por iteração N), o orquestrador também:

1. Captura stdout do `codex exec` em `.hspec/tasks/<slug>/logs/codex-auditor-<task-id>.log` (NÃO parseado — canal estruturado é o JSON verdict validado).
2. Append em `.hspec/tasks/<slug>/codex-runs.jsonl` (MESMO arquivo do executor de phase 02) com schema EXATO:

   ```json
   {"task_id": "...", "agent": "codex-auditor", "model": "gpt-5.5", "effort": "high", "exit_code": <int>, "duration_s": <int>, "attempt": 1}
   ```

3. `attempt` sempre `1` — o auditor NÃO tem escalation ladder (D3); cada iteração N do loop é uma dispatch independente.

Falhas do `codex exec` (auth, network, schema-mismatch) aparecem como exit-code não-zero e propagam imediatamente ao usuário (D9 — sem pre-flight auth).

O contrato espelho do lado do agente (modelo, effort, mecanismo via `codex exec --output-schema`) vive em `plugins/engineering/agents/codex-auditor.md`. Este SKILL.md documenta como o orquestrador despacha e registra; o agent file documenta o que o codex-auditor produz. Telemetria JSONL é a única fonte da verdade histórica — não há canal de retorno via stdout do `codex exec`.

## Step 3 — Audit commit

AFTER `AUDIT.md` is written (and BEFORE prompting the user about archiving), the audit MUST be committed via ``hspec commit run``. This is commit point #1 of two.

1. Compose a thematic subject of the form `docs(<thematic-scope>): <thematic-description>` derived from the audit verdict subject matter. The scope reflects the topic the audit covers; the description states the verdict in prose. NEVER use `audit <slug>`, NEVER include the slug, NEVER include the standalone word `audit` as a token.

   Concrete example (for a task about commit enforcement):

   ```
   docs(commits): record verdict on body enforcement
   ```

2. Author the commit body at `.hspec/tasks/<slug>/.commit-bodies/audit.md` using the new 0-3 bullet template. The previous structure (`## Verdict` + `## Findings` + `## Recommendations`) is collapsed into 1-3 prose bullets explaining the verdict, blockers, and follow-ups. Each bullet is prose — never a filename, never an H2 heading, never a PASS/FAIL list.

   Body shape (0 to 3 bullets max):

   ```
   - verdict X because Y
   - blocker Z (if any)
   - follow-up W (if any)
   ```

   Concrete example body:

   ```
   - PASS verdict because the causal chain from intent to code closes without chain breaks.
   - Blocker: the narrative judge flagged that section 5 omits decision D-04 and needs one more revision.
   - Follow-up: revisit the body-validation regex in a future cycle if the three-bullet cap proves too tight.
   ```

   A body of zero bullets is legal when the audit verdict is trivially PASS with nothing to add.

   Forbidden commit patterns: see `plugins/engineering/shared/COMMIT-FORBIDDEN.md`. Commit protocol: see `plugins/engineering/shared/COMMIT-PROTOCOL.md`.

3. **Transitionar o estado ANTES do commit** (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`) e stage o `state.json` para que o audit commit absorva a mutação atomicamente:

   ```
   hspec state transition --to audited
   git add .hspec/tasks/<slug>/state.json
   git add .hspec/tasks/<slug>/.commit-bodies/audit.md
   ```

   A inversão é deliberada: rodar `transition` DEPOIS do ``hspec commit run`` deixa o per-task `state.json` dirty no working tree, e o ``hspec tree assert-clean`` posterior falha. Transição antes + stage explícito faz o commit do audit absorver a mudança de status no mesmo objeto git.

4. Invoke ``hspec commit run`` with the new structured flags. Body source is either the file at `.commit-bodies/audit.md` (default) or an inline `--body` override:

   ```
   hspec commit run \
     --stage audit \
     --subject "docs(commits): record verdict on body enforcement" \
     --body-file .hspec/tasks/<slug>/.commit-bodies/audit.md
   ```

   Or with an inline body when no file is needed:

   ```
   hspec commit run \
     --stage audit \
     --subject "docs(commits): record verdict on body enforcement" \
     --body "- PASS verdict with no chain breaks."
   ```

   ``hspec commit run`` defaults `--type=docs` for the audit stage. `--stage audit` is consumed internally only — it selects the default type and drives the state transition; it is NEVER written into the commit message.

5. Capture the audit commit SHA: `AUDIT_SHA=$(git rev-parse HEAD)`. This is used as the pointer in the archive body.

6. Invoke `hspec tree assert-clean` como passo verdadeiramente final do Step 3. On non-zero exit, STOP — relay its diagnostic output and do not proceed to the archive prompt.

## Step 4 — Archive prompt

After Step 3 succeeds, AskUserQuestion:

> Audit completo. AUDIT.md e DEBRIEFING.md prontos na pasta da task. O que fazer?
>
> - Arquivar task agora (libera slot para nova task) — recomendado
> - Manter aberta para revisitar (você arquiva manualmente depois com `/engineering:hspec-archive`)

If "Manter aberta": output "Task `<slug>` permanece em estado `audited`. Use `/engineering:hspec-archive` quando estiver pronto." and stop.

If "Arquivar": proceed to Step 5.

## Step 5 — Archive commit (FINAL sequence)

The full B.1–B.6 archive-commit sub-procedure lives in the companion document [`ARCHIVE-COMMIT.md`](./ARCHIVE-COMMIT.md). Follow it end-to-end: capture SLUG, author the archive body, delegate the rename + state-clear to `hspec archive task --no-commit ${SLUG}` (the SDK does the filtered copy into the Obsidian vault and into `archived/<slug>/`, removes the SRC, and clears `active_task`), then stage the per-task `state.json` per the D2/D3 contract, commit via `hspec commit run` with EXPLICIT `--slug`, and finish with `hspec tree assert-clean` as the truly-final step of the entire hspec lifecycle. The `--no-commit` flag is what keeps the SDK from emitting its own terminal commit — the audit pipeline owns the commit at this stage.

## Hard rules

1. **AUDIT.md before DEBRIEFING.md.** The narrative-judge consumes AUDIT.md as one of its inputs.

2. **Judges run in parallel.** Halves wall-clock time.

3. **Source of truth precedence** (per DEBRIEFING-FORMAT.md): diff > decisions.json > FINDINGS.md > AUDIT.md > TASK.md. Never chat.

4. **No new decisions during audit.** Audits report, they don't decide.

5. **Section 5 of AUDIT.md (causal trace) must list chain breaks explicitly** — even if none, write "*Nenhum chain break identificado.*"

6. **DEBRIEFING.md regeneration is from scratch.** Don't edit a rejected version — discard and rebuild with judge findings as inputs.

7. **Never run `git commit` directly.** Both terminal commits in this skill — the **audit commit** (Step 3) and the **archive commit** (Step 5) — MUST go through `hspec commit run`. Direct `git commit` invocations are forbidden and bypass the type/scope/footer conventions enforced by phase 01. If ``hspec commit run`` rejects an invocation, ESCALATE to the user — do NOT fall back to `git commit`.

8. **``hspec tree assert-clean`` runs after BOTH commits.** Once after the audit commit (Step 3.3) and once as the truly-final step after the archive commit (Step 5 / B.6). A non-zero exit halts the lifecycle.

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
- ❌ Running `git commit` directly for the audit commit or the archive commit — both MUST go through ``hspec commit run``. No exceptions, no silent fallback.
- ❌ Skipping ``hspec tree assert-clean`` between the audit commit and the archive sequence — leaves uncommitted drift that contaminates the archive commit.
- ❌ Invoking ``hspec commit run`` for the archive stage without `--slug=${SLUG}` once `active_task` has been cleared — will fail; the correct response is to ESCALATE, not to bypass.

### External web research

When this phase needs facts that are not in the codebase or in the current conversation, delegate via the `web-research` skill. Web-research scope: see `plugins/engineering/shared/PRECONDITIONS.md` (Web-research scope disclaimer).

Útil no audit quando reconstruir a cadeia causal exige confirmar um fato externo citado em uma decisão.
