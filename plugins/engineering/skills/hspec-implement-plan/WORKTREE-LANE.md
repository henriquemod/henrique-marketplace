# Worktree lane

## Step 2 — Execute waves (worktree-aware dispatch)

### Wave contract

Wave N deve estar **totalmente merged-back e com worktrees removidos** antes de
qualquer dispatch de wave N+1. Cross-wave parallelism é proibido — é a guard
(f) consagrada pela decisão #4. O orquestrador valida isso via
``hspec state` read-implementation` (stage de todas as tasks da wave N
== `removed` ou `failed`) antes de chamar ``hspec plan waves`` para a próxima.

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
   hspec state upsert-worktree \
     --task-id <T-XX> --branch worktree-agent-<id> --path <path> \
     --stage spawned
   ```

3. The executor prompt MUST inherit the path-safety protections documented at
   `~/.claude/get-shit-done/references/worktree-path-safety.md`. Reference
   that doc verbatim inside the prompt so cwd-drift, HEAD assertion, and
   absolute-path guards apply.

#### Step 2.2.codex — Codex branch (`agents.implement_plan_executor == "codex"`)

ANTES de invocar `Agent(isolation="worktree")` (que é o caminho Claude
default), o orquestrador lê:

```
executor=$(plugins/engineering/scripts/hspec-config.sh get implement_plan_executor)
```

Default `claude`. Quando `executor == "claude"` → comportamento atual
(items 1-3 acima), nada muda. Quando `executor == "codex"`:

1. **Ownership do worktree continua com o orquestrador.** O orquestrador
   roda `git worktree add` ANTES da dispatch e `git worktree remove`
   DEPOIS do merge-back. O codex-executor NÃO cria nem remove worktree —
   opera estritamente dentro do `cwd` recebido via `codex exec --cd`.

2. **Render do prompt da task.** Injetar o `<task-spec>` no template de
   `plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`
   e gravar em `.hspec/tasks/<slug>/.prompts/codex-T-XX.md`.

3. **Determinar effort.**
   - Primeira dispatch desta task:
     ```
     effort=$(bash plugins/engineering/scripts/codex-effort-ladder.sh; initial_effort)
     ```
   - Re-dispatch via caminho humano "Refazer task" (Step 2.3 major path):
     ler `last_effort[T-XX]` de `state.json` e:
     ```
     effort=$(source plugins/engineering/scripts/codex-effort-ladder.sh; next_effort "$last")
     ```
     Se `next_effort` retornar exit-code 2 (teto `high` atingido), NÃO
     redispatchar; reportar ao usuário "ceiling de effort atingido —
     intervenção manual necessária" e parar a wave.

4. **Dispatch.** Invocar o helper:
   ```
   plugins/engineering/scripts/codex-executor-dispatch.sh \
     --task-id T-XX --worktree <path> --effort <tier> --slug <slug> \
     --prompt-file .hspec/tasks/<slug>/.prompts/codex-T-XX.md \
     --attempt <n>
   ```
   O helper devolve em stdout uma linha JSON com `exit_code`, `duration_s`,
   `log_path`, `model`, `effort`, `attempt`.

5. **Telemetria + state bump.** Imediatamente após o retorno do dispatch:
   ```
   plugins/engineering/scripts/codex-executor-telemetry.sh record-run \
     --slug <slug> --task-id T-XX --model <model> --effort <tier> \
     --exit-code <exit> --duration-s <dur> --attempt <n>
   plugins/engineering/scripts/codex-executor-telemetry.sh bump-state \
     --slug <slug> --task-id T-XX --effort <tier>
   ```

6. **No-op detection.** Após exit-code zero do dispatch, validar que houve
   commit novo sobre o `<base>`:
   ```
   git -C <worktree> log <base>..HEAD --oneline | wc -l
   ```
   Se **zero commits**, tratar como **falha silenciosa**: reportar como
   desvio major e abortar a wave (mesmo path do verifier major em
   Step 2.3). Exit-code não-zero do dispatch também é tratado como falha
   de executor (mesmo path major).

7. **Sinais on-disk continuam canônicos.** Conflito de rebase aparece como
   `<worktree-root>/.hspec-rebase-conflict.json` exatamente como no caminho
   Claude (Step 2.4); a política de abort wave da decisão #7 vale igual.

Nota: stdout do `codex exec` é capturado em
`.hspec/tasks/<slug>/logs/codex-executor-T-XX.log` mas **NÃO é parseado**.
O canal estruturado é exit-code + sinais on-disk (D11).

Stage transitions follow the canonical chain documented at
`plugins/engineering/scripts/hspec-state-impl.sh:32-39` (source of truth):
spawned → committed → rebased → merged → removed. `failed` and
`blocked_on_rebase_conflict` are terminal error stages reachable from any
upstream stage. Update via ``hspec state` set-worktree-stage` after each
transition.

Worktree stage transitions: see `plugins/engineering/shared/COMMIT-PROTOCOL.md` (Worktree stage transitions).

### Step 2.3 — Verifier inline + hybrid deviation policy

After each executor finishes, dispatch `plan-vs-code-verifier` against the
worktree path. Apply the same hybrid policy as before:

- **`severity: "none"`** → continue to commit step (inside the worktree).
- **`severity: "minor"`** → record via ``hspec decision add`` (phase auto-set to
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
back to the main hspec branch. ``hspec commit run`` resolves `.hspec/` via
`find_hspec_root` walking up, so it works correctly inside any worktree of
the same repo.

Sequência canônica (executor → orquestrador):

1. **Executor commita** no branch da task (`worktree-agent-<id>`) dentro do
   worktree via o procedimento ``hspec commit run`` documentado abaixo. Ao
   retornar com commit novo e `hspec tree assert-clean` limpo, o orquestrador
   marca `stage=committed`.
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
        ``hspec state` set-worktree-stage --task-id <id> --stage blocked_on_rebase_conflict --rebase-conflict-report-path <abs-path-do-json>`.
        O campo `rebase_conflict_report_path` é OBRIGATÓRIO nessa
        transição — ``hspec state`` rejeita a chamada se ausente.
     Sem downgrade automático para a lane sequencial e sem re-dispatch
     do executor com hint. O usuário resolve fora-de-banda e re-entra
     manualmente; o estado do disco (worktree + JSON + stage) é a fonte
     da verdade.
   - Se não existir (rebase OK) → executa, em ordem estrita:
     1. `assert_orchestrator_branch` (guard a/b/c de T-03).
     2. `assert_no_unexpected_deletions <path> <target-branch>` (guard d).
     3. `merge_worktree_branch <worktree-agent-id-branch> <target-branch>`
        (T-01 — internamente faz `git merge --no-ff --no-edit`).
     4. `MERGE_SHA=$(git rev-parse HEAD)` e
        `revert_bulk_deletions_if_threshold "$MERGE_SHA" 5 HSPEC_ALLOW_BULK_DELETE`
        (guard e — pós-merge).
     5. Marcar `stage=merged`.
     6. `cleanup_worktree_silent <path> <branch>` (happy-path silencioso).
     7. Marcar `stage=removed`.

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
      - Escolhido refactor (não feat) porque o contrato externo do ``hspec commit run`` permanece idêntico.
      ```

   b. **Subject form.** The subject MUST be `<type>(<thematic-scope>): <thematic-description>` where `<type>` is the Conventional Commits type that best matches the change. The subject NEVER includes the task slug, and NEVER includes the standalone word `implement` or `implement-plan` (those are stage names, not subject content). Example: `refactor(commits): consolidate body validation in lib`.

   c. **Pick the Conventional Commits type** for the task from the set `feat|fix|refactor|test|docs|chore|perf` — pure tests → `test`; pure refactor → `refactor`; new behavior → `feat`; bug fix → `fix`; perf optimization → `perf`; doc-only change → `docs`; mechanical bookkeeping (configs, lockfiles, scaffolding) → `chore`. If the orchestrator cannot confidently pick a type, it MUST AskUserQuestion before instructing the executor — never guess.

   d. **Invoke** (the executor runs this inside its worktree):

      ```
      hspec commit run \
        --stage implement-plan \
        --type <conv-type> \
        --subject "<type>(<thematic-scope>): <thematic-description>" \
        --body-file .hspec/tasks/<slug>/.commit-bodies/T-XX.md \
        --plan-task T-XX
      ```

      The script owns the canonical commit-message prefix and slug resolution — the skill MUST NOT format the prefix itself. If the script rejects a `--type` or `--stage` value, re-invoke with the correction; do NOT fall back to `git commit`.

   e. **Assert clean tree** after the commit (still inside the worktree):

      ```
      hspec tree assert-clean
      ```

      On non-zero exit, relay its diagnostic output and STOP the wave — do not dispatch the next task.

**There is NO separate wave-summary commit, and NO `## Wave summary` H2 block in any commit body.** The wave recap lives in `IMPLEMENTATION.md` (canonical location). If a per-task commit body needs to acknowledge cross-task context, fold it into a single prose bullet — never as an H2 section, never as a bulleted list of task IDs with PASS/FAIL outcomes. Do NOT invoke ``hspec commit run`` a second time after the last per-task commit just to record a summary.

#### Merge-back (orchestrator)

Once stage is `rebased` (executor terminou pre-merge rebase com sucesso),
o orquestrador executa, em ordem estrita, **sem reorder e sem skip**:

```
plugins/engineering/scripts/worktree-helpers.sh assert_orchestrator_branch <target-branch>
plugins/engineering/scripts/worktree-helpers.sh assert_no_unexpected_deletions <path> <target-branch>
plugins/engineering/scripts/worktree-helpers.sh merge_worktree_branch <worktree-agent-id-branch> <target-branch>
MERGE_SHA=$(git rev-parse HEAD)
plugins/engineering/scripts/worktree-helpers.sh revert_bulk_deletions_if_threshold "$MERGE_SHA" 5 HSPEC_ALLOW_BULK_DELETE
plugins/engineering/scripts/worktree-helpers.sh cleanup_worktree_silent <path> <branch>
```

`merge_worktree_branch` (T-01) internamente faz `git merge --no-ff -m`
no target — o merge commit é parte do contrato e substitui o cherry-pick
linear que vinha da decisão #6.

- **Merge OK** → após `revert_bulk_deletions_if_threshold` e
  `cleanup_worktree_silent`, avance `merged → removed`.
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
