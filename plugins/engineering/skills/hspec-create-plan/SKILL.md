---
name: hspec-create-plan
description: Generate an executable plan for a grilled hspec task. Auto-detects single vs multi-phase; runs a 3-iteration revision loop with parallel feasibility + alignment judges. Requires an active task in 'grilled' state.
---

## Pre-conditions and state transitions

Before doing any planning work, validate state and transition into `planning`:

1. **Assert the gate.** Invoke:

   ```bash
   plugins/engineering/scripts/hspec-state.sh assert --expect grilled,planning
   ```

   The script reads `.hspec/state.json` to locate the active task and validates its status; re-entry from a prior `planning` session is allowed. If no task is active or status is unexpected, it exits non-zero. Propagate its stderr to the user as-is (pt-BR messages are canonical inside the script) and abort.

2. **Transition the task state to `planning` at skill start** by invoking:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planning
   ```

   stderr from the script is propagated as-is; abort the skill on non-zero exit.

3. **Re-entry on `grilled` with existing `PLAN.md`** → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva PLAN.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".

4. **Backward edge.** The only legal regression from `planning` is `transition --to grilled` (on user abort or BLOCK acceptance to re-grill):

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to grilled
   ```

5. **Forward edge.** On success (both judges PASS or user-forced acceptance), transition to `planned`:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planned
   ```

   stderr propagated as-is on failure.

# hspec-create-plan

## Overview

This skill is the orchestrator for the planning phase. It does not write plans itself — it dispatches subagents and runs the revision loop. Plans are emitted in the canonical format documented in [PLAN-FORMAT.md](./PLAN-FORMAT.md) (YAML frontmatter at the top + `<task>` XML blocks under `## Tasks`). The output is one of:

- **Single-plan mode:** `.hspec/tasks/<slug>/PLAN.md` plus `plan-reviews/iter-N/`.
- **Multi-phase mode:** `.hspec/tasks/<slug>/ROADMAP.md` plus `phases/NN-<slug>/PLAN.md` and `phases/NN-<slug>/plan-reviews/iter-N/` per phase.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. The command (`/engineering:hspec-create-plan`) already ran `plugins/engineering/scripts/hspec-state.sh assert --expect grilled,planning` at Step 1; if you arrive here the gate has passed. stderr from the script is propagated as-is to the user on failure (no manual whitelist enumeration).
3. If re-entry on `grilled` with existing `PLAN.md` → AskUserQuestion: "Continuar (aditivo) / Recomeçar do zero (arquiva PLAN.md atual em plan-reviews/iter-0-pre-rerun.md) / Cancelar".
4. **Transition the task state to `planning` at skill start** by invoking:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planning
   ```

   stderr from the script is propagated as-is; abort the skill on non-zero exit.

## Inputs to load

1. `TASK.md`, `decisions.json`, `FINDINGS.md` from the task folder.
2. `CONTEXT.md` at repo root.
3. `docs/adr/*.md`.

## Step 1 — Decomposition

Dispatch the `plan-decomposer` subagent with all inputs inlined. It returns:

```json
{
  "decomposition": "single" | "multi",
  "rationale": "...",
  "phases": [...]
}
```

Show the user the proposed shape via AskUserQuestion:

> Detectei N fase(s): [resumo]. O que fazer?
>
> - Confirmar
> - Forçar single-plan
> - Editar fases

If "Editar fases" → fall back to a short conversation to adjust, then proceed.

If multi-phase confirmed: write `ROADMAP.md` per the multi-phase variant in [PLAN-FORMAT.md](./PLAN-FORMAT.md).

## Step 1.5 — Research gate (pre-planning)

Antes de dispatchar o `plan-builder`, a skill executa um gate de research orientado a Codex que materializa `RESEARCH.md` como insumo de planning. O gate roda entre o Step 1 (decomposicao) e o Step 2 (loop de revisao), e NUNCA muta `decisions.json` — research e advisory para o planner; mudanca de decisao volta para o grill via backward edge legal.

Distincao semantica importante: a skill `web-research` (`plugins/engineering/skills/web-research/SKILL.md`) permanece intocada e tem proposito distinto — Q&A ad-hoc multi-backend disparado sob demanda durante qualquer fase. Este gate aqui e Codex-only, pre-plan, deterministico e fixo no contrato de briefing.

### Parametros da skill

A skill aceita duas flags de comando que controlam o gate:

- `--research`: forca re-execucao mesmo que `RESEARCH.md` ja exista. Antes de sobrescrever, faz backup local em `RESEARCH.md.bak.<UTC-ISO>` (nao commitado).
- `--skip-research`: bypass total do gate, independente de marker em FINDINGS.md ou de `RESEARCH.md` existente.

### Algoritmo

1. **Reuso por default.** Se `.hspec/tasks/<slug>/RESEARCH.md` ja existe e nenhuma flag foi passada, reusa o arquivo e segue para o Step 2. Garante que `state.json` tem `research.status: completed` (escreve se ainda nao estiver).

2. **Bypass explicito.** Se `--skip-research` foi passada, persiste o bloco `research` em `state.json` com `status: skipped` e `skipped_reason: flag`, e segue para o Step 2.

3. **Auto-deteccao de marker em FINDINGS.md.** Caso contrario, faz parsing do `FINDINGS.md` da task procurando a sub-secao `### Needs external research` aninhada sob `## Open for planner` (tolerar variacao `## 3. Open for planner`). Pseudocodigo de extracao via awk:

   ```
   awk '
     /^## ([0-9]+\. )?Open for planner/ { in_section=1; next }
     in_section && /^### Needs external research/ { in_block=1; next }
     in_block && /^(### |## )/ { in_block=0 }
     in_block { print }
   ' FINDINGS.md
   ```

   Se o bloco esta ausente ou vazio (e `--research` NAO foi forcada), persiste `status: not-needed`, `skipped_reason: no-marker-in-findings`, segue para Step 2.

4. **Briefing JSON para o dispatcher.** Se o bloco esta presente e nao-vazio (ou `--research` foi forcada), monta o briefing conforme schema de `research-dispatch.sh`:

   - `question` + `sub_questions`: conteudo literal extraido da sub-secao `### Needs external research`.
   - `context`: o arquivo `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` (criado para este gate) concatenado com os arquivos de briefing abaixo.
   - `success_criteria` + `output_schema`: conforme contrato do dispatcher.

   **Lista deterministica de arquivos de briefing** (fixa, NAO negociada por execucao):

   - `.hspec/tasks/<slug>/TASK.md`
   - `.hspec/tasks/<slug>/FINDINGS.md`
   - `.hspec/tasks/<slug>/decisions.json`
   - `.hspec/CONTEXT.md` (se existir)
   - **Todos os arquivos `docs/adr/*.md` se o diretorio existir** (escolha travada — ver paragrafo de racional abaixo)

   **Racional travado (ADRs).** Avaliamos duas alternativas: (A) glob de `docs/adr/*.md` (todos) versus (B) subset linkado via `decisions.links_to`. Escolha: **(A) todos os ADRs sob `docs/adr/` quando o diretorio existir; se nao existir, skip silencioso**. Razao: simplicidade > heuristica de selecao; Codex com effort medium digere volume tipico de ADRs (~dezena maxima); selecao via link arrisca omitir ADRs transversais nao linkados explicitamente. Repositorio atual nao tem `docs/adr/`; logica e defensiva ("se dir existir, glob; senao, skip").

5. **Invocacao do dispatcher.** Chama:

   ```
   plugins/engineering/scripts/research-dispatch.sh codex <briefing.json> --reasoning-effort medium
   ```

   `--service-tier` permanece no default ate que medicao empirica justifique alteracao.

   **Restricao de modo nao-interativo.** O gate NAO PODE pedir confirmacao interativa por execucao. Se `codex exec` exigir tal prompt, a invocacao deve usar a flag de sandbox registrada em `research-dispatch.sh` (validada empiricamente; ver comentarios no proprio script). A garantia de leitura nao-interativa do workdir e pre-requisito do gate.

   **Backup antes de sobrescrever.** Se `RESEARCH.md` ja existe e `--research` foi passada, renomeia para `RESEARCH.md.bak.<UTC-ISO>` antes de sobrescrever. Backup e local — nao entra em commit.

### Contrato de saida do Codex (RESEARCH.md)

O `RESEARCH.md` produzido deve conter exatamente **4 secoes fixas**:

1. **Contexto externo** — fatos, APIs, comportamentos de bibliotecas, refs documentais.
2. **Pegadinhas e armadilhas** — edge cases, deprecations, incompatibilidades.
3. **Analise de codebase** — pontos do repo afetados, dependencias internas relevantes.
4. **Recomendacoes para o planner** — acoes concretas que o `plan-builder` deve considerar.

Cada afirmacao factual carrega tag de proveniencia: `[VERIFIED]` (checado em fonte primaria), `[CITED]` (citado de doc/spec linkada), `[ASSUMED]` (inferencia do modelo, nao verificada).

Se o research divergir de decisoes ja registradas em FINDINGS.md, escreve uma sub-secao adicional `Recomendacoes para revisitar no grill` — o usuario decide se volta para grill ou segue. **Research NUNCA muta `decisions.json`**; divergencias sao input para o backward edge legal `planning → grilled`.

### Tratamento de falha

Se o `research-dispatch.sh codex` retorna exit nao-zero, timeout, ou output malformado, a skill apresenta AskUserQuestion em pt-BR com 3 opcoes:

- **Reexecutar** — nova tentativa do dispatcher com o mesmo briefing.
- **Seguir sem research** — equivalente a `--skip-research`, persiste `state.json` com `status: skipped` e `skipped_reason: user-aborted-after-failure`.
- **Abortar create-plan** — sai da skill sem transicionar para `planning` (default-safe). Nao executa backward edge — apenas exit; `hspec-state.sh` mantem o estado anterior.

Default-safe da pergunta: **Abortar**.

### Persistencia em state.json

Apos o gate (qualquer caminho — completed, skipped, failed, not-needed), persiste o bloco `research` em `.hspec/tasks/<slug>/state.json` com 6 campos:

- `status`: `completed` | `skipped` | `failed` | `not-needed`
- `ran_at`: UTC ISO timestamp ou `null`
- `backend`: `codex` ou `null`
- `model`: `gpt-5.4` ou `null`
- `reasoning_effort`: `medium` ou `null`
- `skipped_reason`: `flag` | `no-marker-in-findings` | `user-aborted-after-failure` ou `null`

## Step 2 — Per-plan revision loop

For single-plan mode, this loop runs once on `PLAN.md`.
For multi-phase mode, this loop runs once per phase, writing to `phases/NN-<slug>/PLAN.md`.

Each plan emitted by `plan-builder` MUST conform to [PLAN-FORMAT.md](./PLAN-FORMAT.md): a YAML frontmatter block (`plan_id`, `task_slug`, `mode`, `phase` when applicable, `generated`, `iteration`) followed by `## Tasks` containing one `<task id="T-NN">` block per task with `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>`, and optional `<notes>`.

```
For iteration N in 1..3:
  1. Dispatch plan-builder with all inputs + previous-findings (if N > 1)
  2. Save the plan to <output-path>
  3. XML self-validation gate (pre-judge):
       plugins/engineering/scripts/extract-plan.sh --validate-only <output-path>
     - On exit 0: proceed to sub-step 4 (dispatch judges) normally.
     - On non-zero exit: SKIP dispatching BOTH judges this iteration. Capture stderr
       and write a SYNTHETIC REVISE verdict to plan-reviews/iter-N/feasibility.json
       with canonical shape (identical to a real LLM verdict so validate-verdict.sh
       and next-iteration previous-findings consume it unchanged):

         {
           "verdict": "REVISE",
           "summary": "<first line of stderr>",
           "issues": [
             {
               "severity": "major",
               "problem": "<full stderr>\n\nSuggestion: wrap prose fields (description, notes, verification_criteria) in CDATA sections (e.g. <description><![CDATA[ ... ]]></description>) so raw &, <, > characters do not break XML parsing."
             }
           ]
         }

       Do NOT write a synthetic alignment.json — the loop's existing logic treats a
       single REVISE as REVISE. This iteration still counts toward the cap of 3.
       Skip directly to sub-step 7 (inspect verdicts) for this iteration.
  4. Dispatch plan-feasibility-judge + plan-alignment-judge IN PARALLEL
  5. Save both verdicts to plan-reviews/iter-N/{feasibility.json, alignment.json}
  6. For EACH verdict JSON received, validate it BEFORE trusting it:
       plugins/engineering/scripts/validate-verdict.sh plan-reviews/iter-N/feasibility.json
       plugins/engineering/scripts/validate-verdict.sh plan-reviews/iter-N/alignment.json
     If validate-verdict.sh exits non-zero, propagate its stderr as-is and treat that
     judge's verdict as REVISE for the purposes of loop control (do NOT trust the raw JSON).
  7. Inspect validated verdicts:
       - If both PASS → exit loop ✓
       - If any BLOCK → exit loop ✗ (surface to user)
       - Else (some REVISE) → next iteration
```

### After iteration 3 without PASS

AskUserQuestion:

> 3 iterações sem aprovação. Findings ativos: [bullets]. O que fazer?
>
> - Continuar mesmo assim (aceita findings pendentes — registra como decisão phase=planning)
> - Abortar planejamento (estado volta para `grilled`)
> - Fazer mais 1 round manual (eu te conto o que ajustar)

If the user picks "Abortar planejamento", run:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilled
```

This is the **only legal backward edge** from `planning`. stderr is propagated as-is.

### After BLOCK

Surface the blocker to the user with the verdict's evidence. AskUserQuestion:

> Judge identificou um BLOCK fundamental: [issue]. O que fazer?
>
> - Voltar para grill (reverter status → grilled, re-grillar essa decisão)
> - Aceitar mesmo assim (registra como override em decisions.json)
> - Cancelar planejamento

If the user picks "Voltar para grill" or "Cancelar planejamento", run:

```bash
plugins/engineering/scripts/hspec-state.sh transition --to grilled
```

(Same backward edge as above; the only legal one out of `planning`.)

## Step 3 — Commit the plan(s)

Immediately after the per-plan revision loop concludes with PASS (or user-forced acceptance) — and BEFORE the final `planned` state transition — the skill MUST commit the plan artifact(s) using `commit-task.sh`. Never run `git commit` directly.

### Single-plan mode

After `PLAN.md` is written and both judges return PASS (or user-forced acceptance):

1. **Compose a thematic subject.** Subject MUST follow `docs(<thematic-scope>): <thematic-description>`. The scope is drawn from the plan's topic (NOT the slug, NOT the word `plan`). The description summarizes the approach in prose. Example: `docs(commits): plano para enforcement mecânico do template de body`.

2. **Author the body source** at `.hspec/tasks/<slug>/.commit-bodies/PLAN.md`. The body is optional (0 bullets is legal) and capped at 3 prose bullets that explain WHY the approach was chosen. Never include H2 sections, never list filenames, never list tasks by ID, never include PASS/REVISE/BLOCK verdict lists, never include legacy `Spec-*` trailers (the old `Spec-{Task,Stage,Plan-Task}` lines are dead).

   Concrete example body (2-3 bullets):

   ```markdown
   - Escolhemos validar subject + body no próprio commit-task.sh porque qualquer enforcement em camada de skill é facilmente contornado.
   - Mantemos `.commit-bodies/<stage>.md` como canal primário para preservar a DX dos prompts atuais; `--body` inline é override pontual.
   - Cap mecânico de 5 bullets evita que o body volte a virar relatório de auditoria com o tempo.
   ```

3. **Invoke `commit-task.sh`** with the thematic subject and either the body file or an inline `--body`:

   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage plan \
     --subject "docs(<thematic-scope>): <thematic-description>" \
     [--body "<inline prose>" | --body-file .hspec/tasks/<slug>/.commit-bodies/PLAN.md]
   ```

   Propagate stderr as-is on non-zero exit and stop.

3. **Truly-final step — assert clean tree:**

   ```bash
   plugins/engineering/scripts/assert-clean-tree.sh
   ```

   On non-zero exit, surface stderr and stop.

### Multi-phase mode

Commit **ONCE PER PHASE PLAN** written in this invocation, sequentially. Each phase plan that completes its revision loop with PASS gets its own commit, and each commit ends with `assert-clean-tree.sh` BEFORE the next phase's revision loop begins. Do NOT batch multiple phase plans into a single commit.

For each phase NN whose `phases/NN-<slug>/PLAN.md` has just passed:

1. **Author** `.hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md` following the same 0-3 prose-bullet contract described in single-plan mode (no H2 sections, no filename bullets, no verdict lists, no trailers). Bullets explain WHY this phase's approach was chosen, not what files it touches.

2. **Invoke `commit-task.sh`** with a thematic subject that references the phase's substantive scope (NOT the slug, NOT the word `plan`, NOT the phase number standalone — phase context belongs in the description prose):

   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage plan \
     --subject "docs(<thematic-scope>): <thematic-description for phase NN>" \
     [--body "<inline prose>" | --body-file .hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md]
   ```

3. **Truly-final step for this phase — assert clean tree:**

   ```bash
   plugins/engineering/scripts/assert-clean-tree.sh
   ```

   On non-zero exit, surface stderr and stop (do NOT proceed to the next phase).

## Step 4 — Conclusion

After every plan artifact has been committed and its post-commit `assert-clean-tree.sh` returned clean:

1. Transition the task state to `planned`:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to planned
   ```

   stderr propagated as-is on failure.
2. Show one-line summary: `Plano aprovado na iteração N. Ajustes: [comma-separated findings addressed]. M tasks no plano.`
3. Suggest: `Próximo passo: /engineering:hspec-implement-plan`.

## Hard rules

1. **Judges run in parallel.** Never sequence them — they are independent and parallelizing halves wall-clock time.

2. **Plan-builder reads previous findings.** On iterations 2 and 3, you MUST pass the prior verdict JSONs to plan-builder as `<previous-findings>`. Otherwise it has no way to know what to fix.

3. **Cap at 3 iterations per judge.** No silent 4th attempt. If iteration 3 fails, surface to user.

4. **BLOCK exits immediately.** Don't try one more iteration "just in case" — BLOCK means the issue is structural, another round won't fix it.

5. **Always validate verdict JSONs.** Every verdict produced by `plan-feasibility-judge` and `plan-alignment-judge` MUST pass `validate-verdict.sh` before the loop trusts its `verdict` field. An invalid JSON is treated as REVISE (never as PASS).

6. **Multi-phase iteration is per-phase.** A phase failing iteration 3 does not stop other phases that already passed — but it does block their downstream phases if `depends_on` chains exist.

7. **No code edits.** The planner produces `PLAN.md` only. Touching real source files is `hspec-implement-plan`'s job. Parsing the plan into a JSON shape or ordering tasks into waves is also `hspec-implement-plan`'s responsibility — this skill never inspects task ordering.

8. **Only one backward state edge.** From `planning`, the only legal regression is `transition --to grilled` (on user abort or BLOCK acceptance to re-grill). Forward edge is `planning → planned` after both judges PASS.

9. **Never run git commit directly.** All commits for plan artifacts MUST go through `plugins/engineering/scripts/commit-task.sh --stage plan` with a thematic `--subject` (form: `docs(<scope>): <description>`) and either `--body` inline or `--body-file .hspec/tasks/<slug>/.commit-bodies/plan*.md`. The truly-final step after every commit is `plugins/engineering/scripts/assert-clean-tree.sh`.

### Forbidden / Anti-patterns for the commit message

The following are hard-forbidden in the subject and body the skill emits — `commit-task.sh` rejects them mechanically and the skill must not try to produce them:

- ❌ Subject of the form `plan <slug>` or any subject containing the task slug as a substring.
- ❌ Subject containing the standalone token `plan` as the operation (e.g. `docs(plan): ...`). The scope must be thematic, not the stage name.
- ❌ Any other stage name as a standalone subject token: `grill`, `audit`, `implement-plan`, `implement`, `debrief`.
- ❌ H2 section headings in the body: `## Outcome`, `## Plan summary`, `## Task list`, `## Judge verdicts`, `## Artifacts written`, `## Files touched`, `## Wave summary`, `## Decisions`, or any other `^## `.
- ❌ Bulleted filename lists (`- src/foo.ts`, `- script.sh`) or path-with-slash bullets (`- plugins/engineering/...`).
- ❌ PASS / REVISE / BLOCK verdict lists in the body.
- ❌ Legacy `Spec-*` trailers (Spec dash Task, Spec dash Stage, Spec dash Plan dash Task) — they are dead and never reappear; the commit-task script rejects them mechanically.

10. **Multi-phase commits are per-phase, not batched.** In multi-phase mode commit ONCE PER PHASE PLAN, sequentially, each followed by `assert-clean-tree.sh` before the next phase's revision loop begins.

## File outputs

Single-plan mode:

```
.hspec/tasks/<slug>/
├── PLAN.md
└── plan-reviews/
    ├── iter-1/
    │   ├── feasibility.json
    │   └── alignment.json
    ├── iter-2/
    └── iter-3/
```

Multi-phase mode:

```
.hspec/tasks/<slug>/
├── ROADMAP.md
└── phases/
    ├── 01-<slug>/
    │   ├── PLAN.md
    │   └── plan-reviews/iter-N/
    ├── 02-<slug>/
    └── ...
```

## Anti-patterns

- ❌ Skipping the decomposer step and writing a multi-phase plan directly — the user must confirm the shape.
- ❌ Running judges sequentially — wastes time, no correctness benefit.
- ❌ Trusting a verdict JSON without running `validate-verdict.sh` on it first.
- ❌ Ignoring BLOCK and looping anyway — wastes tokens, doesn't fix anything.
- ❌ Writing the plan yourself instead of dispatching `plan-builder` — defeats the purpose of having a planner subagent.
- ❌ Parsing `PLAN.md` here or ordering tasks by dependencies — that lives in `hspec-implement-plan` via `extract-plan.sh` + `compute-waves.sh`.
- ❌ Running `git commit` (or `git add` + `git commit`) directly to record the plan — always go through `commit-task.sh --stage plan`.
- ❌ Emitting a subject like `plan <slug>` or `docs(plan): ...` — see the Forbidden list above; subjects must be thematic.
- ❌ Writing the body as H2 sections (`## Plan summary`, `## Task list`, `## Judge verdicts`, `## Artifacts written`) or filename bullets — the body is 0-3 prose bullets explaining WHY.
- ❌ Batching multiple phase plans into a single commit in multi-phase mode — commit per phase, sequentially, each followed by `assert-clean-tree.sh`.
- ❌ Forgetting the truly-final `assert-clean-tree.sh` after each commit — it is the gate that proves no stray files leaked.

### External web research

Existem dois caminhos distintos para trazer fatos externos para o planning, e eles NAO se substituem:

1. **Research gate pre-plan (Step 1.5).** Codex-only, deterministico, disparado automaticamente quando `FINDINGS.md` tem a sub-secao `### Needs external research` sob `## Open for planner`. Produz `RESEARCH.md` (4 secoes fixas: Contexto externo, Pegadinhas e armadilhas, Analise de codebase, Recomendacoes para o planner; com tags `[VERIFIED]`/`[CITED]`/`[ASSUMED]`). Controlado pelas flags `--research` e `--skip-research`. Gate roda UMA vez por invocacao da skill, antes do loop de revisao.

2. **Skill `web-research` ad-hoc.** Multi-backend (Codex / Gemini / fallback interno), disparada sob demanda em qualquer fase para Q&A pontual cuja resposta nao esta no codebase nem na conversa atual. Ver `plugins/engineering/skills/web-research/SKILL.md`. Util no plan-phase quando a viabilidade de uma task isolada depende de uma API ou biblioteca externa cuja documentacao nao esta em contexto, mas o caso nao foi capturado em `### Needs external research`.

A skill `web-research` permanece intocada por esta mudanca; o gate de Step 1.5 nao chama nem substitui ela.
