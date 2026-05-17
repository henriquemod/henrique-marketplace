---
name: hspec-implement-plan
description: Use when an hspec task is in 'planned' state and ready for execution. Builds a dependency-ordered wave plan from depends_on fields, dispatches executor subagents in parallel per wave, runs plan-vs-code-verifier inline per task, handles deviations by severity, and commits atomically per task.
---

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

## Bootstrap caveat

The worktree-aware dispatch documented below was itself bootstrapped by the task
`2026-05-16-add-worktree-support-to-hspec`. That task was executed WITHOUT
worktree isolation by design (the feature did not exist yet at execution time).
All subsequent tasks executed by this skill — once `use_worktrees=true` is
respected — follow the worktree-aware flow described here.

## Pre-conditions and state transitions

This section absorbs the state-gating and orchestration guarantees previously enforced by the `/engineering:hspec-implement-plan` command wrapper. The skill MUST perform these checks itself before any wave dispatch.

### State assertion

Run:

```bash
plugins/engineering/scripts/hspec-state.sh assert --expect planned,implementing
```

The script reads `.hspec/state.json`, resolves the active task, and confirms its status is in the expected set (`planned` or `implementing` for re-entry). If the assertion fails, abort and relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) — it already contains the actionable next command. Do not re-implement validation prose here.

### Git state validation

Before dispatching any executor:

1. Confirm we are inside a git repository (`git rev-parse --is-inside-work-tree`). Otherwise abort: "hspec-implement-plan requires a git repository — commits are part of the contract."
2. Warn the user if there are uncommitted changes on the working tree. The skill commits atomically per task, and mixing pre-existing dirty state with hspec commits will pollute the audit. AskUserQuestion: "Working tree has uncommitted changes. Stash and continue / Continue anyway / Abort."

### State transitions owned by the skill

- Transition to `implementing` via `plugins/engineering/scripts/hspec-state.sh transition --to implementing` before Step 1.
- Transition to `implemented` via `plugins/engineering/scripts/hspec-state.sh transition --to implemented` after `IMPLEMENTATION.md` is written.
- stderr from `hspec-state.sh` is propagated as-is and aborts the skill on non-zero exit.

### Post-conditions to confirm

After the last wave and state transition:

1. Verify `IMPLEMENTATION.md` exists with wave summary.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "implemented", ...}`.
3. Verify at least one commit with `[hspec/<slug>]` prefix exists in `git log`.

Final output to user:

> Implementação concluída. N commits registrados. Próximo passo: `/engineering:hspec-audit`.

# hspec-implement-plan

## Overview

This skill is the executor orchestrator. It does NOT write code itself — it dispatches subagents wave by wave. The critical invariants:

- **Wave-based parallelism** — independent tasks run together, computed by `compute-waves.sh`.
- **Verifier inline** — each task is checked against its plan spec immediately after the executor finishes.
- **Hybrid deviation policy** — `minor` deviations auto-record as decisions; `major` deviations pause for user.
- **Atomic commits per task** — performed exclusively via `plugins/engineering/scripts/commit-task.sh`.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `planned` OR `implementing` (re-entry).
   - Anything else → abort with next valid command.
   - Re-entry on `planned` with existing `IMPLEMENTATION.md` → AskUserQuestion: "Continuar (retoma waves não executadas) / Recomeçar do zero / Cancelar".
3. Transition state machine:
   ```
   plugins/engineering/scripts/hspec-state.sh transition --to implementing
   ```
   relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and aborts the skill on non-zero exit.

4. **Worktree toggle gate.** Read the global toggle:
   ```
   plugins/engineering/scripts/hspec-config.sh get use_worktrees
   ```
   - `false` → skip ALL worktree logic in Step 2. Run sequential-on-main as the
     legacy flow. Do not present the worktree AskUserQuestion (Q1).
   - `true` (default when absent) → call
     `detect_worktree_runtime_capability` from
     `plugins/engineering/scripts/worktree-helpers.sh`. If it fails (non-CC
     runtime, `Agent(isolation="worktree")` unavailable), ABORT with a clear
     message instructing the user to set `use_worktrees=false` in
     `.hspec/config.json` and re-run. This is the fail-closed contract from
     decision #9 8a.

5. **Re-entry inspection of in-flight worktrees.** Run:
   ```
   plugins/engineering/scripts/hspec-state.sh read-implementation
   ```
   to load the persisted `implementation` object (current_wave, total_waves,
   worktrees[]). Cross-check each recorded `path` against
   `git worktree list --porcelain`. Discrepancies (recorded path missing on
   disk, or vice-versa) MUST be surfaced via AskUserQuestion that describes
   the real state per task before proceeding. Never prune orphans
   automatically — emit `print_manual_cleanup_cmd` for the user instead.

## Inputs to load

1. Single-plan: `PLAN.md`.
2. Multi-phase: `ROADMAP.md` and each phase's `PLAN.md`.

## Step 1 — Build wave plan

The skill MUST NOT parse `PLAN.md` itself — no regex, no manual frontmatter/XML reading. The canonical sequence is:

1. Run:
   ```
   plugins/engineering/scripts/extract-plan.sh <PLAN.md>
   ```
   This emits canonical JSON to stdout. Pipe it into:
   ```
   plugins/engineering/scripts/compute-waves.sh
   ```
   which prints the wave-ordered task plan as JSON.

2. Single-call shortcut (equivalent, preferred when no intermediate JSON is needed):
   ```
   plugins/engineering/scripts/compute-waves.sh --from-plan <PLAN.md>
   ```

3. **Error propagation.** stderr from `extract-plan.sh` and `compute-waves.sh` — including cycle detection, invalid `depends_on` reference, broken YAML frontmatter, malformed `<task>` blocks — is propagated as-is to the user and aborts implementation. The skill never attempts to recover or re-parse.

For multi-phase: phases also have `depends_on`. Process phases in order; within a phase, run the canonical sequence above. Cross-phase parallelism is allowed only when phases declare no `depends_on` between them.

## Step 2 — Execute waves (worktree-aware dispatch)

> **Reversão da decisão #6.** A task arquivada
> `2026-05-16-add-worktree-support-to-hspec` consagrou cherry-pick + histórico
> linear como mecanismo de merge-back. Esta seção reverte aquela decisão: o
> merge-back agora é `git merge --no-ff` precedido por pre-merge rebase no
> próprio worktree do executor. Toda menção residual a "cherry-pick" abaixo
> existe apenas como nota histórica/cross-ref.

### Wave contract

Wave N deve estar **totalmente merged-back e com worktrees removidos** antes de
qualquer dispatch de wave N+1. Cross-wave parallelism é proibido — é a guard
(f) consagrada pela decisão #4. O orquestrador valida isso via
`hspec-state.sh read-implementation` (stage de todas as tasks da wave N
== `merged` ou `failed`) antes de chamar `compute-waves.sh` para a próxima.

### Single-writer do orquestrador

Os arquivos abaixo SÓ podem ser escritos pelo orquestrador. O executor pode
ler livremente, mas qualquer `git add`/edição direta a partir do worktree é
violação de contrato:

- `.hspec/tasks/<slug>/IMPLEMENTATION.md`
- `.hspec/tasks/<slug>/state.json` (per-task)
- `.hspec/tasks/<slug>/decisions.json`
- Qualquer `PLAN.md` de multi-phase (incluindo `phases/*/PLAN.md`)

O executor escreve apenas: arquivos sob `files_to_touch`, o body file em
`.hspec/tasks/<slug>/.commit-bodies/T-XX.md`, e — em caso de conflito de
rebase — o `<worktree-root>/.hspec-rebase-conflict.json`.

All helpers below live in
`plugins/engineering/scripts/worktree-helpers.sh`. The orchestrator MUST source
or shell out to that script; it MUST NOT re-implement overlap/merge-back/
cleanup logic inline.

### Step 2.0 — Mode question (Q1), calibrated by plan complexity

Skip this entire sub-step if `use_worktrees` is `false` — go straight to the
legacy sequential-on-main flow at Step 2.5.

Compute the complexity signal once per execution:

```
plugins/engineering/scripts/worktree-helpers.sh compute_max_wave_width <canonical-json>
```

Then AskUserQuestion in pt-BR matching the tone of other hspec skills:

- **`max_wave_width < 2`** (no parallelism available):

  > Esta task tem waves estritamente sequenciais. Como executar?
  >
  > - Direto na branch atual (sem worktree)
  > - Em worktree isolada por task-executora

- **`max_wave_width >= 2`** (real parallelism on the table):

  > Esta task tem waves paralelizáveis (até N tasks simultâneas). Como executar?
  >
  > - Paralelo com worktree por task-executora (recomendado)
  > - Sequencial sem worktree

The user's answer determines whether subsequent waves go through the worktree
path (Step 2.1–2.4) or the legacy path (Step 2.5).

### Step 2.1 — Pre-dispatch safety nets per wave

For each wave, BEFORE spawning anything:

1. **Intra-wave overlap check.** Call:
   ```
   plugins/engineering/scripts/worktree-helpers.sh detect_intra_wave_overlap <canonical-json> <wave-index>
   ```
   If stdout begins with `OVERLAP:`, downgrade the ENTIRE wave to
   sequential-without-worktree (merge --no-ff não resolve overlapping
   files_to_touch sem conflito determinístico). Emit an informative message to the user — this does NOT
   block; other waves are unaffected.

2. **Submodule check.** Compute once per execution:
   ```
   plugins/engineering/scripts/worktree-helpers.sh compute_submodule_paths > /tmp/hspec-submodules
   ```
   Then per task in the wave call
   `task_touches_submodule <task-json> /tmp/hspec-submodules`. If true, that
   specific executor runs sequential-without-worktree on the main tree (the
   commit protocol does not work inside a worktree for a submódulo path).
   Other tasks in the same wave still get worktrees.

### Step 2.2 — Dispatch executors via `Agent(isolation="worktree")`

For every task that survived 2.1 in the worktree lane:

1. Spawn the executor with `isolation="worktree"`. The Claude Code harness
   creates the branch in the `worktree-agent-<id>` namespace and returns
   `{path, branch}`. The skill consumes those values — it MUST NOT call
   `git worktree add` manually.

2. Record the dispatch in state.json atomically:
   ```
   plugins/engineering/scripts/hspec-state.sh upsert-worktree \
     --task-id <T-XX> --branch worktree-agent-<id> --path <path> \
     --stage dispatched
   ```

3. The executor prompt MUST inherit the path-safety protections documented at
   `~/.claude/get-shit-done/references/worktree-path-safety.md`. Reference
   that doc verbatim inside the prompt so cwd-drift, HEAD assertion, and
   absolute-path guards apply.

Stage transitions follow the enum from T-01: `dispatched` →
`executor-finished-verifier-pending` → `verifier-passed` /
`verifier-flagged-minor` / `verifier-flagged-major` → `committed` → `merged`
(or `failed`). Update via `hspec-state.sh set-worktree-stage` after each
transition.

### Step 2.3 — Verifier inline + hybrid deviation policy

After each executor finishes, dispatch `plan-vs-code-verifier` against the
worktree path. Apply the same hybrid policy as before:

- **`severity: "none"`** → continue to commit step (inside the worktree).
- **`severity: "minor"`** → record via `add-decision.sh` (phase auto-set to
  implementation), then commit inside the worktree.
- **`severity: "major"`** → STOP the wave. AskUserQuestion:

  > Código divergiu do plano em `<task-id>`: <discrepancy>. O que fazer?
  >
  > - Aceitar desvio (registra como decisão e segue)
  > - Reverter task (descarta worktree, re-dispatcha executor)
  > - Refazer task (descarta worktree, dispatcha executor de novo com hint)

  Reverter/Refazer → `cleanup_worktree_silent <path> <branch>`.

### Step 2.4 — Commit + pre-merge rebase + merge-back

The executor — running inside its isolated worktree — performs the per-task
commit procedure, then does a **pre-merge rebase** against the target branch
inside the worktree, and only then the orchestrator does `git merge --no-ff`
back to the main hspec branch. `commit-task.sh` resolves `.hspec/` via
`find_hspec_root` walking up, so it works correctly inside any worktree of
the same repo.

Sequência canônica (executor → orquestrador):

1. **Executor commita** no branch da task (`worktree-agent-<id>`) dentro do
   worktree via o procedimento `commit-task.sh` documentado abaixo.
2. **Executor faz pre-merge rebase** dentro do worktree:
   ```
   git fetch origin <target>
   git rebase origin/<target>
   ```
3. **Rebase OK** → executor sinaliza stage=`rebased` e termina.
4. **Rebase falha** → executor escreve
   `<worktree-root>/.hspec-rebase-conflict.json` conforme o schema documentado
   em `~/.claude/get-shit-done/references/rebase-conflict-report.md`. O
   executor **NÃO** roda `git rebase --abort`, **NÃO** roda `git stash`,
   **NÃO** roda `git reset --hard`. Sai com código não-zero deixando o
   worktree no estado de conflito para inspeção.
5. **Orquestrador**, ao receber o controle:
   - Se existir `<worktree-root>/.hspec-rebase-conflict.json` → aplica a
     **política de abort wave** da decisão #7 (T-08) e NÃO faz merge. Em
     detalhe, ao terminar CADA executor o orquestrador checa o arquivo e,
     se presente:
     a. **Abort wave** imediatamente — encerra a wave em curso e NÃO
        dispatcha nenhuma das tasks restantes da wave (nem da próxima).
     b. NÃO chama `cleanup_worktree_silent` em NENHUM worktree da wave
        (nem no que falhou, nem nos demais ainda em disco) — todos os
        worktrees são preservados para forensics.
     c. Emite em stderr (i) o conteúdo do JSON em formato legível
        (resumo: branch, target, conflict_files, head_sha, target_sha) e
        (ii) a string literal de cleanup manual, uma por worktree
        preservado, via `plugins/engineering/scripts/worktree-helpers.sh print_manual_cleanup_cmd <path> <branch>`.
     d. Marca a task no state como stage=`blocked_on_rebase_conflict` via
        `hspec-state.sh set-worktree-stage --task-id <id> --stage blocked_on_rebase_conflict --rebase-conflict-report-path <abs-path-do-json>`.
        O campo `rebase_conflict_report_path` é OBRIGATÓRIO nessa
        transição — `hspec-state.sh` rejeita a chamada se ausente.
     Sem downgrade automático para a lane sequencial e sem re-dispatch
     do executor com hint. O usuário resolve fora-de-banda e re-entra
     manualmente; o estado do disco (worktree + JSON + stage) é a fonte
     da verdade.
   - Se não existir (rebase OK) → executa, em ordem estrita:
     1. `assert_orchestrator_branch` (guard a/b/c de T-03).
     2. `assert_no_unexpected_deletions` (guard d).
     3. `merge_worktree_branch <worktree-agent-id-branch> <target-branch>`
        (T-01 — internamente faz `git merge --no-ff --no-edit`).
     4. `revert_bulk_deletions_if_threshold` (guard e — pós-merge).
     5. `cleanup_worktree_silent <path> <branch>` (happy-path silencioso).

#### Per-task commit procedure (inside the worktree)

The body file is REQUIRED (decision 3). Procedure:

   a. **Author the body source** at `.hspec/tasks/<slug>/.commit-bodies/T-XX.md` using the 0-3 bullet, prose-only template. Each bullet explains WHY the change matters — never a file path, never an H2 heading, never a PASS/FAIL list, never a "Wave summary" block. Bodies of 0 bullets (empty) are valid when the subject alone carries the rationale.

      Template (Markdown source):

      ```
      - <one prose sentence explaining the change's intent and why it matters; traces to FINDINGS / decisions if relevant>
      - <optional second bullet: integration consequence or follow-up worth recording>
      - <optional third bullet: WHY this approach over alternatives>
      ```

      Concrete example for a task that consolidates body validation:

      ```
      - Centraliza a validação de body em `lib/commit-body-validate.sh` para eliminar a duplicação entre stages.
      - Remove o caminho-feliz silencioso onde bodies inválidos passavam por falta de chamada explícita ao validador.
      - Escolhido refactor (não feat) porque o contrato externo do `commit-task.sh` permanece idêntico.
      ```

   b. **Subject form.** The subject MUST be `<type>(<thematic-scope>): <thematic-description>` where `<type>` is the Conventional Commits type that best matches the change. The subject NEVER includes the task slug, and NEVER includes the standalone word `implement` or `implement-plan` (those are stage names, not subject content). Example: `refactor(commits): consolidate body validation in lib`.

   c. **Pick the Conventional Commits type** for the task from the set `feat|fix|refactor|test|docs|chore|perf` — pure tests → `test`; pure refactor → `refactor`; new behavior → `feat`; bug fix → `fix`; perf optimization → `perf`; doc-only change → `docs`; mechanical bookkeeping (configs, lockfiles, scaffolding) → `chore`. If the orchestrator cannot confidently pick a type, it MUST AskUserQuestion before instructing the executor — never guess.

   d. **Invoke** (the executor runs this inside its worktree):

      ```
      plugins/engineering/scripts/commit-task.sh \
        --stage implement-plan \
        --type <conv-type> \
        --subject "<type>(<thematic-scope>): <thematic-description>" \
        --body-file .hspec/tasks/<slug>/.commit-bodies/T-XX.md \
        --plan-task T-XX
      ```

      The script owns the canonical commit-message prefix and slug resolution — the skill MUST NOT format the prefix itself. If the script rejects a `--type` or `--stage` value, re-invoke with the correction; do NOT fall back to `git commit`.

   e. **Assert clean tree** after the commit (still inside the worktree):

      ```
      plugins/engineering/scripts/assert-clean-tree.sh
      ```

      On non-zero exit, relay its diagnostic output to the user — scripts emit en-US; translate when surfacing it to the user (see [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) and STOP the wave — do not dispatch the next task.

**There is NO separate wave-summary commit, and NO `## Wave summary` H2 block in any commit body.** The wave recap lives in `IMPLEMENTATION.md` (canonical location). If a per-task commit body needs to acknowledge cross-task context, fold it into a single prose bullet — never as an H2 section, never as a bulleted list of task IDs with PASS/FAIL outcomes. Do NOT invoke `commit-task.sh` a second time after the last per-task commit just to record a summary.

#### Merge-back (orchestrator)

Once stage is `rebased` (executor terminou pre-merge rebase com sucesso),
o orquestrador executa, em ordem estrita, **sem reorder e sem skip**:

```
plugins/engineering/scripts/worktree-helpers.sh assert_orchestrator_branch <target-branch>
plugins/engineering/scripts/worktree-helpers.sh assert_no_unexpected_deletions <worktree-agent-id-branch>
plugins/engineering/scripts/worktree-helpers.sh merge_worktree_branch <worktree-agent-id-branch> <target-branch>
plugins/engineering/scripts/worktree-helpers.sh revert_bulk_deletions_if_threshold
plugins/engineering/scripts/worktree-helpers.sh cleanup_worktree_silent <path> <branch>
```

`merge_worktree_branch` (T-01) internamente faz `git merge --no-ff --no-edit`
no target — o merge commit é parte do contrato e substitui o cherry-pick
linear que vinha da decisão #6.

- **Merge OK** → após `revert_bulk_deletions_if_threshold` e
  `cleanup_worktree_silent`, set stage=`merged`.
- **Merge conflict** ou guard fail (a/b/c/d/e) → ABORT a wave, deixa o
  worktree em disco, emite `print_manual_cleanup_cmd` literal. Stage
  permanece no último passo bem-sucedido; usuário resolve manualmente antes
  de re-entrar.
- **`.hspec-rebase-conflict.json` presente no worktree** → **abort wave**
  antes mesmo de chamar qualquer guard (política da decisão #7, detalhes
  em T-08): preserva TODOS os worktrees da wave (sem
  `cleanup_worktree_silent`), emite o resumo do JSON + `print_manual_cleanup_cmd`
  para cada worktree preservado, e marca a task como
  `blocked_on_rebase_conflict` com `rebase_conflict_report_path` populado.

### Step 2.5 — Legacy sequential-on-main lane

Reached when `use_worktrees=false`, when the user picked the non-worktree
answer in Q1, when a wave was downgraded by overlap, or for a specific
task that touches a submodule. Behavior is identical to the pre-worktree
skill: dispatch in-process, verifier inline, then the **orchestrator**
performs the per-task commit procedure from Step 2.4 (steps a–e: body
file, subject form, type selection, `commit-task.sh --stage implement-plan ...`,
`assert-clean-tree.sh`) directly on the main hspec branch — no worktree.
Não há merge nesta lane porque a task já está no branch alvo; o `git merge --no-ff`
descrito em Step 2.4 só se aplica à lane com worktree. The wave recap lives in
`IMPLEMENTATION.md`, not in any commit body H2.

### Executor subagent prompt skeleton

Executors are NOT specialized hspec agents — use the generic `general-purpose`
subagent (or project-specific equivalent), dispatched with
`isolation="worktree"` when applicable:

```
You are implementing one task from an hspec plan. Read the task spec
inlined below, implement exactly what it specifies, and stop.

You are running INSIDE an isolated git worktree. Follow the path-safety
contract documented at
~/.claude/get-shit-done/references/worktree-path-safety.md — do NOT cd out
of the worktree, do NOT touch absolute paths outside it, and assert HEAD
before any git operation.

Commit your work via the per-task commit procedure documented in Step 2.4
of the orchestrator skill:

  plugins/engineering/scripts/commit-task.sh \
    --stage implement-plan \
    --type <conv-type> \
    --subject "<type>(<thematic-scope>): <thematic-description>" \
    --body-file .hspec/tasks/<slug>/.commit-bodies/T-XX.md \
    --plan-task T-XX

inside this worktree only. The orchestrator provides the body file path,
the Conventional Commits type, and the subject — do NOT pick a type
yourself, do NOT include the slug or the word `implement`/`implement-plan`
in the subject, and do NOT fall back to `git commit` or
`commit-task.sh -m "..."`. After the
commit, run plugins/engineering/scripts/assert-clean-tree.sh to confirm
no residue.

After `assert-clean-tree.sh` passes, you MUST perform a pre-merge rebase
inside this same worktree against the target branch. Run literally:

  git fetch && git rebase <target>

(o orquestrador injeta `<target>` no prompt). FORBIDDEN dentro do worktree,
sem exceção:

  - `git stash` (qualquer subcomando)
  - `git reset --hard`
  - `git rebase --abort` em caso de conflito (deixe o estado para inspeção)
  - `cd` para fora do worktree (ver worktree-path-safety abaixo)

Se o rebase tiver conflitos, NÃO tente resolver, NÃO faça abort. Escreva um
arquivo `<worktree-root>/.hspec-rebase-conflict.json` conforme o schema
documentado em
~/.claude/get-shit-done/references/rebase-conflict-report.md
(campos: task_id, branch, target, conflicted_paths[], rebase_head, message),
e saia com código não-zero. O orquestrador aplica a política de aborto e
NÃO faz merge.

Se o rebase passou limpo, sinalize `rebased` e termine — o orquestrador
fará `git merge --no-ff` a partir do branch da task e removerá o worktree.

Path-safety completo (cwd-drift, HEAD assertion, absolute-path guards) está
em ~/.claude/get-shit-done/references/worktree-path-safety.md — siga
literal. Do NOT touch files outside files_to_touch unless the task
description explicitly requires it.

<task-spec>...</task-spec>
<context>PLAN.md path: ..., decisions.json path: ..., adrs: ...</context>
```

## Step 3 — Conclusion

After the last wave completes, fechar o stage com um commit terminal dedicado ao `IMPLEMENTATION.md` + transição (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`). A ordem é obrigatória e espelha o padrão de hspec-audit Step 3:

1. Write `IMPLEMENTATION.md` summarizing:
   - Number of waves and tasks executed.
   - Per-wave timing (optional).
   - All deviations recorded (with link to decisions.json ids).
   - Final commit range (`<first-sha>..<last-sha>`).

2. **Transitionar o estado ANTES do commit terminal** e stage tanto `IMPLEMENTATION.md` quanto o per-task `state.json`:

   ```bash
   plugins/engineering/scripts/hspec-state.sh transition --to implemented
   git add .hspec/tasks/<slug>/IMPLEMENTATION.md .hspec/tasks/<slug>/state.json
   ```

3. **Invocar o commit terminal** via `commit-task.sh --stage implement-plan`. Este commit é deliberadamente análogo ao audit commit do Step 3 de hspec-audit — ele NÃO é um wave-summary (Hard rule #8 continua valendo: nada de `## Wave summary` no body). O subject é temático, o body é 0-3 bullets em prosa explicando o porquê:

   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage implement-plan \
     --type chore \
     --subject "chore(<thematic-scope>): fechar implementação do plano" \
     --body-file .hspec/tasks/<slug>/.commit-bodies/implementation.md
   ```

4. **Truly-final clean-tree assertion**:

   ```bash
   plugins/engineering/scripts/assert-clean-tree.sh
   ```

   relatar a diagnóstico do script ao usuário — scripts emitem em en-US; o agente traduz ao surfacing (ver [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) em qualquer falha.

5. Suggest: `Próximo passo: /engineering:hspec-audit`.

## Hard rules

1. **Hard invariant (literal):** `executors commit only inside their isolated worktree`; merge-back is the orchestrator's responsibility. When `use_worktrees=true` and the worktree lane is active, the executor invokes `commit-task.sh` inside its own `worktree-agent-<id>` branch — never on the main hspec branch. The orchestrator owns the `git merge --no-ff` to the target branch (preceded por pre-merge rebase no worktree do executor) e só então marca stage=`merged`. In the legacy sequential-on-main lane (Step 2.5), the orchestrator commits after verifier approval as before. Either way, no "broken" commits land on the main hspec branch when a verifier catches a major deviation.

2. **Verifier runs inline.** Never batch all verifications at the end — the whole point of inline verification is catching deviations before they cascade.

3. **`major` deviation halts the wave.** Other tasks in the wave continue to completion (they were already dispatched), but the next wave does not start until the user resolves the deviation.

4. **Wave boundaries respect `depends_on`.** Trust the output of `compute-waves.sh` — never dispatch a task whose dependencies are not yet committed.

5. **Commit prefix is owned by `commit-task.sh`.** Do not hand-craft commit messages with literal prefixes; always go through the script.

6. **No silent file modifications outside `files_to_touch`.** The executor prompt enforces this; the verifier flags violations.

7. **No manual plan parsing.** Only `extract-plan.sh` / `compute-waves.sh` may read `PLAN.md`. Their stderr aborts the skill.

8. **Never run `git commit` directly during implement-plan.** Each plan task ends with `commit-task.sh --stage implement-plan --type <conv-type> --plan-task T-XX`. There is NO wave-summary commit and NO `## Wave summary` H2 block in any commit body — the wave recap lives in `IMPLEMENTATION.md`. If `commit-task.sh` rejects a type or stage, re-invoke with the correction — do NOT use `git commit` as a fallback.

## File outputs

After execution:

```
.hspec/tasks/<slug>/
├── PLAN.md (or phases/*)
├── decisions.json (updated with phase=implementation entries)
├── IMPLEMENTATION.md
└── state.json (status: implemented)
```

Git history has N commits produced by `commit-task.sh`, one per task.

## Anti-patterns

- ❌ Parsing `PLAN.md` with regex/grep inside the skill — use `extract-plan.sh`.
- ❌ Recomputing wave ordering by hand — use `compute-waves.sh`.
- ❌ Running all tasks in sequence even when `depends_on` is empty — wastes parallelism.
- ❌ Letting the executor commit before the verifier runs, or anywhere other than inside its isolated worktree — both break the verifier-then-merge-back gate. In the legacy lane (Step 2.5), the orchestrator commits; in the worktree lane, the executor commits inside the worktree only.
- ❌ Rodar `git stash`, `git reset --hard` ou `git rebase --abort` dentro do worktree do executor — viola o contrato de pre-merge rebase de Step 2.4 e descarta evidência de conflito.
- ❌ Hand-formatting commit prefixes — bypasses `commit-task.sh` and breaks audit's `git log` filter.
- ❌ Skipping the verifier on "obvious" tasks — that's exactly where bugs hide.
- ❌ Auto-accepting `major` deviations to "keep things moving" — destroys the audit trail.
- ❌ Cross-wave parallelism — violates dependency contract.
- ❌ Running `git commit` directly during implement-plan — bypasses `commit-task.sh` validation and audit trail.
- ❌ Emitting a separate wave-summary commit — there is no such commit; the wave recap lives in `IMPLEMENTATION.md`.
- ❌ Picking a Conventional Commits type outside `feat|fix|refactor|test|docs|chore|perf` for a per-task commit — ask the user if unsure.
- ❌ Skipping `assert-clean-tree.sh` after a per-task commit — uncommitted residue contaminates the next task's diff.

## Forbidden in commit bodies and subjects

The migration to `commit-task.sh --stage implement-plan` enforces a strict 0-3 bullet, prose-only body. The following are forbidden:

- ❌ `## Wave summary` H2 section anywhere in the body — the wave recap lives in `IMPLEMENTATION.md`, never in a commit body.
- ❌ `## Files touched` H2 section or any bulleted list of file paths — `git show --stat` already surfaces touched files.
- ❌ Any other H2 section in the body (`## Plan task`, `## Intent`, `## Acceptance / verification`, `## Outcome`, `## Decisions`, `## Findings`, `## Recommendations`) — bodies are prose bullets, not structured sub-documents.
- ❌ PASS / FAIL lists of verification criteria — verifier output already lives in state and IMPLEMENTATION.md.
- ❌ Trailers of the form `Spec-Task:`, `Spec-Stage:`, `Spec-Plan-Task:` — these are no longer part of the contract; `commit-task.sh` owns prefixing.
- ❌ Subjects containing the task slug (e.g. `2026-05-17-...`) — the prefix from `commit-task.sh` already carries the slug.
- ❌ Subjects containing the standalone word `implement` or `implement-plan` — those are stage names, not subject content.
- ❌ Subjects of the form `implement-plan T-XX: ...` — use `<type>(<thematic-scope>): <thematic-description>`.
