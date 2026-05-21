---
name: hspec-implement-plan
description: Execute the active hspec task's PLAN.md — build a dependency-ordered wave plan from depends_on, dispatch executor subagents per wave, verify plan-vs-code per task, and commit atomically. Use when active task is in 'planned' state. Triggers (bilingual) include "executar plano", "implement the plan", "rodar implement-plan", "kickoff implementation", "start executing the waves", or user dispatching executors for PLAN.md. Do NOT use when state is not 'planned'; NOT to create the plan (use hspec-create-plan); NOT to audit results (use hspec-audit); NOT to retry a single failed task in isolation.
---

<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/GATES.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/COMMIT-PROTOCOL.md
- plugins/engineering/shared/COMMIT-FORBIDDEN.md
- plugins/engineering/shared/PRECONDITIONS.md
</required_reading>

> Language policy: see `plugins/engineering/shared/LANGUAGE-POLICY.md`.

## Pre-conditions and state transitions

This section absorbs the state-gating and orchestration guarantees previously enforced by the `/engineering:hspec-implement-plan` command wrapper. The skill MUST perform these checks itself before any wave dispatch.

### State assertion

Run:

```bash
hspec state assert --expect planned,implementing
```

The script reads `.hspec/state.json`, resolves the active task, and confirms its status is in the expected set (`planned` or `implementing` for re-entry). If the assertion fails, abort and relay its diagnostic output — it already contains the actionable next command. Do not re-implement validation prose here.

### Git state validation

Before dispatching any executor:

1. Confirm we are inside a git repository (`git rev-parse --is-inside-work-tree`). Otherwise abort: "hspec-implement-plan requires a git repository — commits are part of the contract."
2. Warn the user if there are uncommitted changes on the working tree. The skill commits atomically per task, and mixing pre-existing dirty state with hspec commits will pollute the audit. AskUserQuestion: "Working tree has uncommitted changes. Stash and continue / Continue anyway / Abort."

### State transitions owned by the skill

- Transition to `implementing` via `hspec state transition --to implementing` before Step 1.
- Transition to `implemented` via `hspec state transition --to implemented` after `IMPLEMENTATION.md` is written.
- stderr from ``hspec state`` is propagated as-is and aborts the skill on non-zero exit.

### Post-conditions to confirm

After the last wave and state transition:

1. Verify `IMPLEMENTATION.md` exists with wave summary.
2. Verify `.hspec/tasks/<active>/state.json` is `{"status": "implemented", ...}`.
3. Verify at least one task-scoped commit exists in git history (for example, `git log --oneline -- .hspec/tasks/<slug>`).

Final output to user:

> Implementação concluída. N commits registrados. Próximo passo: `/engineering:hspec-audit`.

# hspec-implement-plan

## Overview

This skill is the executor orchestrator. It does NOT write code itself — it dispatches subagents wave by wave. The critical invariants:

- **Wave-based parallelism** — independent tasks run together, computed by ``hspec plan waves``.
- **Verifier inline** — each task is checked against its plan spec immediately after the executor finishes.
- **Hybrid deviation policy** — `minor` deviations auto-record as decisions; `major` deviations pause for user.
- **Atomic commits per task** — performed exclusively via `hspec commit run`.

## Pre-conditions

1. Read `.hspec/state.json` → `active_task` must be non-null.
2. Read `.hspec/tasks/<slug>/state.json`. Status must be `planned` OR `implementing` (re-entry).
   - Anything else → abort with next valid command.
   - Re-entry on `planned` with existing `IMPLEMENTATION.md` → AskUserQuestion: "Continuar (retoma waves não executadas) / Recomeçar do zero / Cancelar".
3. **Read executor selection.** ANTES de dispatch da primeira wave, ler:
   ```
   executor=$(plugins/engineering/scripts/hspec-config.sh get implement_plan_executor)
   ```
   Default `claude`. Aceito léxico: `claude|codex|gemini` (gemini sem wiring). Registrar no log do skill qual executor foi selecionado (importa para auditoria histórica via `codex-runs.jsonl` quando `executor == "codex"`).
4. Transition state machine:
   ```
   hspec state transition --to implementing
   ```
   Relay its diagnostic output and abort the skill on non-zero exit.

4. **Worktree toggle gate.** Read the global toggle:
   ```
   plugins/engineering/scripts/hspec-config.sh get use_worktrees
   ```
   - `false` → skip ALL worktree logic in Step 2. Run sequential-on-main as the
     legacy flow. Do not present the worktree AskUserQuestion (Q1).
   - `true` (default when absent) → run `hspec worktree doctor`.
     If it fails because the project runtime marker is missing, run
     `hspec worktree setup` once. If setup/doctor still fails, run
     `hspec worktree disable`, surface the diagnostic, and fall back to the
     legacy sequential-on-main lane for this execution. This keeps worktrees
     opt-in recoverable without leaving the user stuck on a missing
     `.claude/agent-runtime` marker.

5. **Re-entry inspection of in-flight worktrees.** Run:
   ```
   hspec state read-implementation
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

Whenever the orchestrator needs to anchor the wave plan in real symbols — locating an entry point named only abstractly in PLAN.md, scoping what `files_to_touch` actually exercises today, or sanity-checking that a target file still exists at the expected path — dispatch the `codebase-analyst` subagent (`plugins/engineering/agents/codebase-analyst.md`) rather than scanning the codebase inline. Per decision #7, broad-scope orchestrators delegate exploratory code lookups to the analyst; send rich prompts per decision #1 ("Confirm `cmd_doctor_main` is the entry point for the doctor namespace and list every test that exercises it. Return prose with `file:line` references."). This delegate is for **code** lookups only — the `hspec plan extract` / `hspec plan waves` invariant (Hard rule #7 — "No manual plan parsing") is untouched. The narrow verifier subagent `plan-vs-code-verifier` runs inline per the verifier-runs-inline rule and gets its own direct-CLI rubric documented in `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.

## Step 1 — Build wave plan

The skill MUST NOT parse `PLAN.md` itself — no regex, no manual frontmatter/XML reading. The canonical sequence is:

1. Run:
   ```
   hspec plan extract <PLAN.md>
   ```
   This emits canonical JSON to stdout. Pipe it into:
   ```
   hspec plan waves
   ```
   which prints the wave-ordered task plan as JSON.

2. Single-call shortcut (equivalent, preferred when no intermediate JSON is needed):
   ```
   hspec plan waves --from-plan <PLAN.md>
   ```

3. **Error propagation.** stderr from ``hspec plan extract`` and ``hspec plan waves`` — including cycle detection, invalid `depends_on` reference, broken YAML frontmatter, malformed `<task>` blocks — is propagated as-is to the user and aborts implementation. The skill never attempts to recover or re-parse.

For multi-phase: phases also have `depends_on`. Process phases in order; within a phase, run the canonical sequence above. Cross-phase parallelism is allowed only when phases declare no `depends_on` between them.

## Step 2 — Execute waves

The execution loop is split across two co-located companions. Pick the lane based on the `use_worktrees` toggle and the Q1 answer described below.

- **Worktree lane** — see `WORKTREE-LANE.md` next to this SKILL.md. That companion covers the wave contract and single-writer invariants, the Q1 mode question calibrated by `max_wave_width`, the intra-wave overlap and submodule gating in Step 2.1, the `Agent(isolation="worktree")` dispatch and stage-tracking in Step 2.2, the verifier-inline + hybrid (none/minor/major) deviation policy in Step 2.3, and the full commit + pre-merge rebase + merge-back sequence in Step 2.4 (including the `.hspec-rebase-conflict.json` abort-wave policy and the per-task commit procedure executed inside the worktree).

- **Legacy sequential-on-main lane** — see `LEGACY-LANE.md` next to this SKILL.md. That companion documents Step 2.5: the no-worktree fallback reached when `use_worktrees=false`, when the user picks sequential in Q1, when a wave is downgraded by overlap, or when a task touches a submodule. The orchestrator runs the per-task commit procedure directly on the main hspec branch with no merge-back.

### Executor subagent prompt

The verbatim prompt skeleton injected into each executor subagent — including the path-safety contract, the `hspec commit run --stage implement-plan` invocation, the pre-merge rebase contract with its FORBIDDEN list (`git stash`, `git reset --hard`, `git rebase --abort`, `cd` out of the worktree), and the `.hspec-rebase-conflict.json` schema reference — lives in `EXECUTOR-PROMPT.md` next to this SKILL.md (caminho Claude, dispatch via `Agent(isolation="worktree")`).

Quando `agents.implement_plan_executor == "codex"`, o prompt alternativo co-localizado é `CODEX-EXECUTOR-PROMPT.md` — espelha 1:1 o contrato do EXECUTOR-PROMPT.md mas é consumido por `codex exec --cd <worktree>` ao invés do subagent genérico Claude. Lazy-load o companion correspondente ao `executor` selecionado em pre-conditions; nunca inline-rewrite.


## Step 3 — Conclusion

After the last wave completes, fechar o stage com um commit terminal dedicado ao `IMPLEMENTATION.md` + transição (D1 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`). A ordem é obrigatória e espelha o padrão de hspec-audit Step 3:

1. Write `IMPLEMENTATION.md` summarizing:
   - Number of waves and tasks executed.
   - Per-wave timing (optional).
   - All deviations recorded (with link to decisions.json ids).
   - Final commit range (`<first-sha>..<last-sha>`).

2. **Transitionar o estado ANTES do commit terminal** e stage tanto `IMPLEMENTATION.md` quanto o per-task `state.json`:

   ```bash
   hspec state transition --to implemented
   git add .hspec/tasks/<slug>/IMPLEMENTATION.md .hspec/tasks/<slug>/state.json
   ```

3. **Invocar o commit terminal** via ``hspec commit run` --stage implement-plan`. Este commit é deliberadamente análogo ao audit commit do Step 3 de hspec-audit — ele NÃO é um wave-summary (Hard rule #8 continua valendo: nada de `## Wave summary` no body). O subject é temático, o body é 0-3 bullets em prosa explicando o porquê:

   ```bash
   hspec commit run \
     --stage implement-plan \
     --type chore \
     --subject "chore(<thematic-scope>): fechar implementação do plano" \
     --body-file .hspec/tasks/<slug>/.commit-bodies/implementation.md
   ```

4. **Truly-final clean-tree assertion**:

   ```bash
   hspec tree assert-clean
   ```

   Relatar a diagnóstico do script ao usuário em qualquer falha.

5. Suggest: `Próximo passo: /engineering:hspec-audit`.

## Hard rules

1. **Hard invariant (literal):** `executors commit only inside their isolated worktree`; merge-back is the orchestrator's responsibility. When `use_worktrees=true` and the worktree lane is active, the executor invokes ``hspec commit run`` inside its own `worktree-agent-<id>` branch — never on the main hspec branch. The orchestrator owns the `git merge --no-ff` to the target branch (preceded por pre-merge rebase no worktree do executor) e só então marca stage=`merged`. In the legacy sequential-on-main lane (Step 2.5), the orchestrator commits after verifier approval as before. Either way, no "broken" commits land on the main hspec branch when a verifier catches a major deviation.

2. **Verifier runs inline.** Never batch all verifications at the end — the whole point of inline verification is catching deviations before they cascade.

3. **`major` deviation halts the wave.** Other tasks in the wave continue to completion (they were already dispatched), but the next wave does not start until the user resolves the deviation.

4. **Wave boundaries respect `depends_on`.** Trust the output of ``hspec plan waves`` — never dispatch a task whose dependencies are not yet committed.

5. **Commit prefix is owned by ``hspec commit run``.** Do not hand-craft commit messages with literal prefixes; always go through the script.

6. **No silent file modifications outside `files_to_touch`.** The executor prompt enforces this; the verifier flags violations.

7. **No manual plan parsing.** Only ``hspec plan extract`` / ``hspec plan waves`` may read `PLAN.md`. Their stderr aborts the skill.

8. **Never run `git commit` directly during implement-plan.** Each plan task ends with ``hspec commit run` --stage implement-plan --type <conv-type> --plan-task T-XX`. There is NO wave-summary commit and NO `## Wave summary` H2 block in any commit body — the wave recap lives in `IMPLEMENTATION.md`. If ``hspec commit run`` rejects a type or stage, re-invoke with the correction — do NOT use `git commit` as a fallback.

9. **Worktree ownership é sempre do orquestrador.** `git worktree add` e `git worktree remove` são responsabilidade exclusiva do orquestrador, independente do executor selecionado (`claude` ou `codex`). O codex-executor opera apenas dentro do `cwd` recebido via `codex exec --cd`; o subagent Claude opera dentro do path retornado por `Agent(isolation="worktree")`. Nenhum executor cria ou remove worktree por conta própria.

## File outputs

After execution:

```
.hspec/tasks/<slug>/
├── PLAN.md (or phases/*)
├── decisions.json (updated with phase=implementation entries)
├── IMPLEMENTATION.md
└── state.json (status: implemented)
```

Quando `executor == "codex"`, também são produzidos (e versionados — D7):

```
.hspec/tasks/<slug>/
├── codex-runs.jsonl              (telemetria JSONL append-only, uma linha por dispatch)
└── logs/codex-executor-T-XX.log  (stdout/stderr do `codex exec`, NÃO parseado)
```

Git history has N commits produced by ``hspec commit run``, one per task.

## Anti-patterns

- ❌ Parsing `PLAN.md` with regex/grep inside the skill — use ``hspec plan extract``.
- ❌ Recomputing wave ordering by hand — use ``hspec plan waves``.
- ❌ Running all tasks in sequence even when `depends_on` is empty — wastes parallelism.
- ❌ Letting the executor commit before the verifier runs, or anywhere other than inside its isolated worktree — both break the verifier-then-merge-back gate. In the legacy lane (Step 2.5), the orchestrator commits; in the worktree lane, the executor commits inside the worktree only.
- ❌ Rodar `git stash`, `git reset --hard` ou `git rebase --abort` dentro do worktree do executor — viola o contrato de pre-merge rebase de Step 2.4 e descarta evidência de conflito.
- ❌ Hand-formatting commit prefixes — bypasses ``hspec commit run`` and breaks audit's `git log` filter.
- ❌ Skipping the verifier on "obvious" tasks — that's exactly where bugs hide.
- ❌ Auto-accepting `major` deviations to "keep things moving" — destroys the audit trail.
- ❌ Cross-wave parallelism — violates dependency contract.
- ❌ Running `git commit` directly during implement-plan — bypasses ``hspec commit run`` validation and audit trail.
- ❌ Emitting a separate wave-summary commit — there is no such commit; the wave recap lives in `IMPLEMENTATION.md`.
- ❌ Deixar o codex-executor criar ou remover worktree por conta própria — ownership é sempre do orquestrador (Hard rule 9).
- ❌ Parsear stdout do `codex exec` — o canal estruturado é exit-code + sinais on-disk (`.hspec-rebase-conflict.json`, commit no branch da task). O log em `logs/codex-executor-*.log` é só forensics humana.
- ❌ Picking a Conventional Commits type outside `feat|fix|refactor|test|docs|chore|perf` for a per-task commit — ask the user if unsure.
- ❌ Skipping ``hspec tree assert-clean`` after a per-task commit — uncommitted residue contaminates the next task's diff.

## Forbidden in commit bodies and subjects

Forbidden commit patterns: see `plugins/engineering/shared/COMMIT-FORBIDDEN.md`. The catalogue covers H2 sections in bodies, `## Wave summary` specifically (the wave recap lives in `IMPLEMENTATION.md`, never in a commit body), filename bullets, PASS/FAIL lists, the abolished `Spec-*` trailer family, slug-in-subject, and stage-name-in-subject — all of which apply to per-task commits this skill emits via `hspec commit run --stage implement-plan`.
