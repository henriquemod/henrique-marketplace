# AUDIT: 2026-05-18-offload-execucao-codex-gemini

**Audited:** 2026-05-18
**Status:** audited
**Commits:** 22 (range: `4b5b926..1d5f31f`)

## 1. Intent

> Vamos trocar uma ideia sobre expandir o uso do codex e do gemini aqui, hoje usamos eles em alguns momentos especificos, mas eu acho que podemos aliviar o uso da minha subscription da Anthropic, por exemplo, temos uma etapa de implementação onde geralmente quebramos em fases ou waves, qual era a minha ideia, para executar uma fase, ou seja, quando ja temos a especificação muito bem definida, ao inves de subir um agente usando o claude, vamos criar um agente especifico para o codex, algo como `Codex Coding Agent` e esse casa vai disparar um codex com gpt-5.3-codex, outra estrategia, temos 3 loops entre implementacao e validação, minha ideia, primeira itaracao do executor poderia ser com low effort, se o validator recusar, a segunda execucao vai com o medium effort, e se ainda assim falar, vamos com high effort, isso faria um offload tremendo, e o 5.3-codex é bom para esse tipo de atividade, para revisor podemos ter um "Codex Audit Agent" que vai fazer o review do que foi feito, aqui subirmos um codex com gpt.5-5 com medium effort

**Goal summary:** introduce a `Codex Coding Agent` (gpt-5.3-codex) for hspec per-task execution with a progressive effort ladder (low → medium → high) and a `Codex Audit Agent` (gpt-5.5) replacing the hspec-audit code-judge, to offload Anthropic subscription consumption.

**Scope (recorded in TASK.md):** resolved during grill — see FINDINGS.md §2.

## 2. Grill phase

**Decisions locked:** 11 (see `decisions.json`, phase=grill, ids #1–#11)

- #1: scope limited to `codex-executor` + `codex-auditor`; other agents stay on Claude.
- #2: extend `.hspec/config.json` with `agents.{implement_plan_executor, audit}`; defaults to `"claude"`.
- #3: effort ladder `low→medium→high` driven by human "Refazer task" path; auditor fixed.
- #4: models locked — coding `gpt-5.3-codex`, audit `gpt-5.5`; effort via `-c model_reasoning_effort=`.
- #5: name agents by CLI binary — `codex-executor`, `codex-auditor`.
- #6: orchestrator keeps worktree ownership; mirror prompt into `CODEX-EXECUTOR-PROMPT.md`.
- #7: stdout to log file (not parsed); structured signals stay on disk; exit code is the gate.
- #8: substitute only `debriefing-code-judge`; `debriefing-narrative-judge` stays on Claude.
- #9: no pre-flight `codex login` check — user responsibility.
- #10: Gemini OUT-OF-SCOPE; schema accepts `"gemini"` for forward-compat only.
- #11: append-only JSONL telemetry at `.hspec/tasks/<slug>/codex-runs.jsonl`.

**Glossary deltas (CONTEXT.md):** no changes.

**ADRs created:** no ADRs created.

**Open-for-planner items deferred:** 5 (see `FINDINGS.md` §4 — agent file location; `codex review` vs `codex exec`; no-op detection; log rotation; JSONL enforcement).

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, phase=planning — none recorded; load-bearing decisions stayed in grill).

**Plan mode:** multi-phase (3 phases — see `ROADMAP.md`).

**Iterations to PASS:**

| Phase | Iterations to PASS | Notes |
|---|---|---|
| 01-config-schema-foundation | 1/3 | feasibility + alignment both PASS at iter-1; no blockers, no concerns. |
| 02-codex-executor-integration | 2/3 | iter-1 PASS on both judges (alignment summary was null/empty — re-ran for completeness); iter-2 both PASS with explicit coverage of D3/D4/D5/D6/D7/D9/D11. |
| 03-codex-auditor-integration | 1/3 | feasibility + alignment both PASS at iter-1; alignment explicitly notes the `codex review` vs `codex exec` open question was deferred to implementation under a documented constraint. |

No judge ever returned BLOCK; no HIGH concerns surfaced.

**Open-for-planner items resolution:**

| FINDINGS §4 item | Resolved in | How |
|---|---|---|
| Agent file location | Phase 02/03 plans | `plugins/engineering/agents/codex-executor.md` and `codex-auditor.md`. |
| `codex review` vs `codex exec` | Phase 03 impl (#15) | `codex exec --output-schema VERDICT-FORMAT.json`. |
| No-op detection on worktree | Phase 02 plan | `git log worktree-agent-<id>` count check (dispatch helper). |
| Log file format | Phase 02 plan | one file per task `codex-executor-<task-id>.log`, appended across attempts. |
| JSONL enforcement | Phase 02/03 plans | informal append + bats coverage; no separate JSON Schema file. |

## 4. Implementation phase

**Decisions locked:** 5 (see `decisions.json`, phase=implementation, ids #12–#16).

**Waves executed:** 9 across 3 phases (Phase 01: 2 waves / 4 tasks; Phase 02: 3 waves / 8 tasks; Phase 03: 4 waves / 4 tasks). Lane: `sequential-on-main` (legacy); worktrees toggle was on but not exercised here per user Q1 at kickoff.

**Verifier findings:**

- Phase 02 T-03 → minor deviation #12 (`--cd` instead of `--cwd`; intent preserved).
- Phase 02 T-08 → major-pre-approved deviation #13 (bats co-located under `plugins/engineering/tests/`); minor #14 (drop `bash -n` criterion in favor of bats runner pass).
- Phase 03 T-01 → planner-resolved #15 (`codex exec --output-schema` over `codex review`).
- Phase 03 T-04 → major-pre-approved deviation #16 (bats co-located under `plugins/engineering/tests/`, same justification as #13).

No deviation paused for fresh user input mid-wave; all majors were pre-approved by the user during the planning/clarification handshake captured in IMPLEMENTATION.md.

**Commits:**

```
1d5f31f chore(codex-offload): fechar implementação do offload codex
ea7cf1d test(engineering): bats para o branch codex em hspec-audit
90b86c0 docs(codex-auditor): cruzar contratos de produtor e consumidor da telemetria
20688ce feat(hspec-audit): ramificar code-judge por agents.audit
4c53710 feat(agents): adicionar codex-auditor como contraparte do code-judge
85d6f99 test(engineering): bats para integração do codex executor
c4a2927 docs(hspec-implement-plan): integrar caminho codex no SKILL
e21ef8f feat(hspec-implement-plan): wirear caminho codex em WORKTREE-LANE
e79071d feat(scripts): ladder de effort do codex executor
71e8a88 feat(scripts): telemetria JSONL e bump de state para o codex executor
ffbcf5f feat(scripts): helper de dispatch do codex executor
17eca66 feat(hspec-implement-plan): adicionar prompt skeleton do codex executor
eed935d feat(agents): adicionar codex-executor para offload do executor
838eedb docs(engineering): documentar superfície de config do plugin
08055a6 test(hspec-config): cobrir getters do bloco agents
70b4eac feat(hspec-config): adicionar getters do bloco agents
4789d7c chore(hspec-init): semear bloco agents no template de config
8736a93 docs(audit): plano de offload do code-judge para codex-auditor
cde6183 docs(implement-plan): plano de offload do executor para codex
76a5ed7 docs(config): schema agents.* em .hspec/config.json com defaults retrocompat
d61cf79 docs(codex-offload): travar escopo, modelos e config surface
4b5b926 chore(task): scaffold intake artifacts
```

22 commits total: 5 framework/scaffold (`4b5b926`, `d61cf79`, `76a5ed7`, `cde6183`, `8736a93`), 16 per-task implementation (`4789d7c..ea7cf1d`), 1 closing recap (`1d5f31f`).

## 5. Causal trace

Each row maps a delivered file change → plan task → governing decisions → intent fragment.

**Phase 01 — config schema foundation:**

- `plugins/engineering/scripts/init-hspec.sh` (commit `4789d7c`) → P01-T-01 → #2 (config surface) → intent "aliviar uso da subscription Anthropic" via opt-in switch.
- `plugins/engineering/scripts/hspec-config.sh` (commit `70b4eac`) → P01-T-02 → #2, #3 (`executor_effort_ladder` getter) → same.
- `plugins/engineering/scripts/test_hspec_config_agents.sh` (commit `08055a6`) → P01-T-03 → #2, #3 → coverage of the config switch.
- `plugins/engineering/docs/CONFIG-SURFACE.md` (commit `838eedb`) → P01-T-04 → #2, #10 (documents `"gemini"` as forward-compat literal) → documentation of the opt-in.

**Phase 02 — codex-executor integration:**

- `plugins/engineering/agents/codex-executor.md` (commit `eed935d`) → P02-T-01 → #5 (naming), #4 (model) → intent "criar um agente especifico para o codex" (Codex Coding Agent).
- `plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md` (commit `17eca66`) → P02-T-02 → #6 (mirror prompt with path-safety + rebase contract) → intent "executar uma fase ... ao invés de subir um agente usando o claude".
- `plugins/engineering/scripts/codex-executor-dispatch.sh` (commit `ffbcf5f`) → P02-T-03 → #4 (`-c model_reasoning_effort`), #6 (orchestrator-owned worktree, `--cd`), #7 (exit-code gate + log capture), #9 (no auth pre-flight), and inline impl decision #12 (`--cd` vs `--cwd`) → intent "disparar um codex com gpt-5.3-codex".
- `plugins/engineering/scripts/codex-executor-telemetry.sh` (commit `71e8a88`) → P02-T-04 → #11 (JSONL schema) → measurement substrate for "isso faria um offload tremendo".
- `plugins/engineering/scripts/codex-effort-ladder.sh` (commit `e79071d`) → P02-T-05 → #3 (ladder driven by human "Refazer"), #4 (effort tier values) → intent "primeira iteração ... low effort, ... medium ... high".
- `plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md` (commit `e21ef8f`) → P02-T-06 → #6, #7 → orchestrator wiring of the codex path.
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (commit `c4a2927`) → P02-T-07 → #2 (reads `agents.implement_plan_executor`), #6 → user-facing skill documentation.
- `plugins/engineering/tests/codex-executor-integration.bats` + fixtures (commit `85d6f99`) → P02-T-08 → all of #3/#4/#6/#7/#11, plus impl decisions #13 (test location) and #14 (drop `bash -n` criterion) → coverage gate for the executor branch.

**Phase 03 — codex-auditor integration:**

- `plugins/engineering/agents/codex-auditor.md` (commit `4c53710`, extended in `90b86c0`) → P03-T-01, P03-T-03 → #4 (gpt-5.5 + effort high), #5 (naming), #8 (substitutes only code-judge), and impl decision #15 (`codex exec --output-schema`) → intent "para revisor podemos ter um Codex Audit Agent ... com gpt.5-5".
- `plugins/engineering/skills/hspec-audit/SKILL.md` (commit `20688ce`, doc cross-link in `90b86c0`) → P03-T-02 → #2 (reads `agents.audit`), #8 (parallel dispatch with narrative-judge on Claude) → wiring of audit branch.
- `plugins/engineering/tests/codex-auditor-branch.bats` (commit `ea7cf1d`) → P03-T-04 → #4/#5/#8/#11, plus impl decision #16 (test location) → coverage gate for the auditor branch.

**Chain breaks identified:** 2

- **Decision unimplemented — #10 (Gemini):** `"gemini"` is accepted as a forward-compat literal in the config schema (decision intentionally chose to *not* wire it), so this is a valid non-implementation by design rather than a defect. Flagged per AUDIT-FORMAT rule to call out decisions whose lack of code is intentional.
- **Intent partially unfulfilled — original "3 loops" framing:** TASK.md describes "3 loops entre implementacao e validação" with each iteration auto-escalating effort. Decision #3 reframed this into a human-gated ladder (escalation only on user-chosen "Refazer"), and the implementation followed that reframing — there is no automatic 3-attempt loop in the delivered code. The original verbatim phrasing is not implemented; the reframed contract is. Worth noting in DEBRIEFING because the user's mental model from TASK.md may not match the shipped behavior.

No "Code without decision" or "Plan task without code" chain breaks were identified — every commit traces to a plan task, and every plan task produced diff.

## 6. Debrief summary

What was delivered matches the reframed intent end-to-end: two opt-in Codex agents (`codex-executor` for per-task execution in `hspec-implement-plan`, `codex-auditor` substituting the code-judge in `hspec-audit`), gated behind `agents.implement_plan_executor` / `agents.audit` in `.hspec/config.json` with `"claude"` as the backward-compatible default. Models, effort tiers, worktree ownership, telemetry surface, and prompt contracts are all wired and covered by 16 config asserts + 11 executor bats + 11 auditor bats — all green. The Gemini door is open in the schema but not wired (decision #10, by design).

The interesting surprise is the gap between TASK.md's original "3 automatic loops with escalation" framing and the human-gated ladder that decision #3 locked in. The grilled rationale (the real `hspec-implement-plan` flow is 1-dispatch + verifier-inline + AskUserQuestion, not a 3-tier auto-retry) is sound, and the delivered ladder respects it — but the user's verbatim intent and the shipped contract diverge on this point. Future tasks should expect grill to reshape "loop"-style framings against the actual orchestrator topology. A second smaller surprise: two test paths in the planner (`tests/engineering/...`, `tests/hspec-audit/...`) didn't exist in the repo and were both relocated to `plugins/engineering/tests/` during implementation — a precedent worth bottling so future plans don't repeat the lookup miss.

For DEBRIEFING.md (pt-BR), the load-bearing points to translate forward are: (1) the offload is opt-in and additive, so no existing task is mutated; (2) the auditor sits at effort `high` (not `medium` as originally proposed) because OpenAI docs position code-review at the high/xhigh tier; (3) telemetry is committed inside the task folder so the next migration decision can be data-driven instead of speculative.
