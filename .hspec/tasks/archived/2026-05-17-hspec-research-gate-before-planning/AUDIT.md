# AUDIT: 2026-05-17-hspec-research-gate-before-planning

**Audited:** 2026-05-17
**Status:** audited
**Commits:** 13 (range: 8fd4465..9f48e64)

## 1. Intent

> Agora que nos ja temos um norte quanto ao uso do gemini e do codex, existe um elemento importante no GSD que eu gosto que acho que é totalmente valido de trazer, olhe como o  GSD é estruturado em ~/.claude/ para mais detalhes, mas basicamente ao termino de uma fase de discussãõ, quando o usuario roda o comando para criar o plano de ação, o GSD valida se a etapa de reseach foi executada, e se nãõ, valida a necessidade de tal, (o GSD pode precisar de alguma busca na web ou analise de codebase e nuancias dela), aqui eu quero propor o mesmo para quando saimos do grill e tentamos entrar na etapa de planejamento, o pulo do gato é que vamos usar o codex para isso, isso pq eu tenho o plano pro e quero tirar proveito disso, para essa research vamos usar o gpt-5.4 com effort medio

**Goal summary:** Trazer ao hspec o gate de research que o GSD pratica entre discussão e planejamento, executado via Codex CLI (`gpt-5.4`, effort `medium`), reusando a infra de `research-dispatch.sh`.

**Scope (TASK.md):** In/Out a definir durante o grill (escopo foi fechado ao longo das 9 decisões grilled).

## 2. Grill phase

**Decisions locked:** 9 (see decisions.json, phase=grill)

- #1: Gate inline em `hspec-create-plan` — zero cerimônia extra, paridade com GSD plan-phase.
- #2: Detecção automática por marcador explícito no FINDINGS.md (`### Needs external research`) — determinístico, sem NLP.
- #3: Flags `--reasoning-effort` e `--service-tier` no `research-dispatch.sh` — cada call-site calibra seu trade-off.
- #4: Backend Codex CLI único e fixo, sem fallback — espelha `gsd-phase-researcher` e respeita o plano Pro.
- #5: Schema enxuto de 4 seções com tags `[VERIFIED]/[CITED]/[ASSUMED]`; research nunca muta `decisions.json`.
- #6: Falha do Codex dispara prompt humano com 3 opções; default-safe = Abortar.
- #7: Marcador é sub-seção markdown `### Needs external research` aninhada em `## Open for planner`.
- #8: Artefato em `.hspec/tasks/<slug>/RESEARCH.md` (top-level); `--research` faz backup `.bak.<UTC>`.
- #9: Bloco `research` em `state.json` com 6 campos (status, ran_at, backend, model, reasoning_effort, skipped_reason).

**Glossary deltas (CONTEXT.md):** n/a (não existe CONTEXT.md neste repositório).

**ADRs created:** no ADRs created (não existe `docs/adr/` neste repositório).

**Open-for-planner items deferred:** 7 (ver FINDINGS.md §3 — sandbox/permissões do `codex exec`, system prompt exato, lista determinística do briefing, mecânica de backup, posição do gate no flow, update no FINDINGS-FORMAT.md, smoke para medium).

## 3. Planning phase

**Decisions locked:** 0 em `decisions.json` (todas as decisões viveram em grill; planning materializou em tasks).

**Plan mode:** single-plan (8 tasks: T-01..T-08, sem T-?? extra).

**Iterations to PASS:** 2 (de no máximo 3).

- **Iter 1 → Iter 2:** alignment-judge apontou 3 lacunas — (a) sandbox/permissões do `codex exec` não validado empiricamente, (b) conteúdo do system prompt não redigido, (c) escolha "ADRs = todos sob docs/adr/" não travada com rationale. Iter 2 fechou: T-07 (validação empírica + smoke case), T-08 (RESEARCH-PROMPT.md dedicado com regras de procedência literais), e travamento da escolha (A) no corpo de T-04.

**Open-for-planner items resolved vs. still open:**

| Open-for-planner | Status | Resolvido em |
|---|---|---|
| Sandbox/permissões `codex exec` | resolved | T-07 |
| System prompt exato | resolved | T-08 |
| Lista determinística do briefing (ADRs?) | resolved | T-04 (todos sob `docs/adr/` se existir) |
| Mecânica de backup `.bak.<UTC>` | resolved | T-04 |
| Posição do gate no flow | resolved | T-04 (Step 1.5) |
| Update FINDINGS-FORMAT.md | resolved | T-03 |
| Smoke para `medium` | resolved | T-02 |

## 4. Implementation phase

**Decisions locked:** 0 em `decisions.json` (sem deviations major; minor deviation registrada apenas em IMPLEMENTATION.md).

**Waves executed:** 5

| Wave | Tasks | Modo | Resultado |
|---|---|---|---|
| 1 | T-01, T-03, T-08 | worktree paralelo | OK |
| 2 | T-02 | worktree | OK |
| 3 | T-07 | sequencial-on-main | OK |
| 4 | T-04 | sequencial-on-main | OK |
| 5 | T-05, T-06 | sequencial-on-main | OK |

**Verifier findings:**

- T-02: minor deviation registrada — smoke usa env-overrides (`CODEX_REASONING_EFFORT=medium CODEX_SERVICE_TIER=default`) em vez das flags CLI literais. Plano admite "ou equivalente"; verification grep continua passando via comentário literal. Sem pausa.
- Operacional (não afeta artefatos): worktrees das waves 1-2 partiram de base atrasada (pré-`f313b08`), exigindo restaurar `active_task` em `state.json` antes de cada commit. A partir da wave 3 o dispatcher passou a sequencial-on-main.
- Nenhum desvio `major`; nenhum AskUserQuestion disparado.

**Commits:**

```
5d29b82 feat(research-dispatch): aceitar --reasoning-effort e --service-tier ... [T-01]
69db11d docs(findings-format): registrar sub-secao Needs external research      [T-03]
4b39516 docs(hspec-create-plan): adicionar RESEARCH-PROMPT.md para o gate Codex [T-08]
6d70b07 test(research-dispatch): adicionar caso de smoke codex-medium           [T-02]
04c64a5 test(research-dispatch): validar leitura nao-interativa do workdir...   [T-07]
4e02a7b feat(hspec-create-plan): gate de research pre-plan via Codex            [T-04]
07e33d5 docs(web-research): distinguir Q&A ad-hoc do gate pre-plan              [T-05]
51e96df docs(hspec-state): documentar bloco research no schema do state.json    [T-06]
```

Commits cerimoniais adicionais no range total: `8fd4465` (decisions), `25a463f` (plan), `f313b08` (state planned), `9efc144` (IMPLEMENTATION.md), `9f48e64` (status=implemented).

## 5. Causal trace

- `plugins/engineering/scripts/research-dispatch.sh` (flags `--reasoning-effort`/`--service-tier` + override de `invoke_codex`) → task `T-01` → grill decision #3 → intent "vamos usar o gpt-5.4 com effort medio".
- `plugins/engineering/scripts/tests/research-dispatch-smoke.sh` (caso `codex-medium`) → task `T-02` → grill decision #3 + Open-for-planner §3 (smoke para medium) → intent "tirar proveito do plano Pro".
- `plugins/engineering/scripts/tests/research-dispatch-smoke.sh` (caso `codex-read-workdir` + comentário "validated") e `research-dispatch.sh::invoke_codex` (registro do veredito empírico) → task `T-07` → Open-for-planner §3 (sandbox/permissões) → intent "analise de codebase e nuancias dela".
- `plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md` (sub-seção `### Needs external research`) → task `T-03` → grill decision #7 + #2 → intent "valida a necessidade de tal".
- `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` (4 seções + tags VERIFIED/CITED/ASSUMED + regra WebSearch/npm view + pt-BR) → task `T-08` → grill decisions #4 e #5 + Open-for-planner §3 (system prompt) → intent "research = web + análise de codebase".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` (Step 1.5 "Research gate", parsing do FINDINGS, briefing determinístico com ADRs glob, invocação `--reasoning-effort medium`, política de reuse + `.bak.<UTC>`, fallback humano 3-opções, persistência do bloco `research` em state.json, 4 status, menção a web-research como animal separado) → task `T-04` → grill decisions #1, #2, #4, #5, #6, #8, #9 + todos os Open-for-planner remanescentes → intente "ao termino da discussão... valida se a etapa de research foi executada... pré-plan".
- `plugins/engineering/skills/web-research/SKILL.md` (nota de distinção semântica apontando para `hspec-create-plan`) → task `T-05` → grill decision #4 → intent (preservação do canal Q&A multi-backend já existente).
- `plugins/engineering/scripts/hspec-state.sh` (documentação do shape do bloco `research` no cabeçalho) → task `T-06` → grill decision #9 → intent (rastreabilidade pós-research para audit).

**Chain breaks identified:** 0

*Nenhum chain break identificado.* Todas as 9 decisões grilled produziram código/documentação; todos os 7 Open-for-planner foram resolvidos em tasks rastreáveis; nenhum arquivo tocado nos commits em escopo carece de decisão linkável.

## 6. Debrief summary

O que foi entregue casa com a intenção bruta: hspec ganhou um gate de research pré-plan inline em `hspec-create-plan`, executado por Codex CLI em `gpt-5.4` effort `medium`, com detecção automática via marcador no FINDINGS, artefato `RESEARCH.md` de schema enxuto e procedência rastreada, fallback humano em falha e trilha completa em `state.json`. A escolha de não criar um quarto comando (`hspec-research`) preservou a cerimônia de três passos (`grill → create-plan → implement-plan`) e colou o gate exatamente em quem consome os fatos — o planner.

Duas surpresas operacionais valem nota para tarefas futuras: (1) o iter-2 do plan-review fechou três Open-for-planner que poderiam ter ficado abertos (sandbox empírico, system prompt redigido, escolha de ADRs travada com rationale) — o investimento em uma iteração extra paga em audibilidade; (2) worktrees criados a partir de base atrasada exigem `active_task` restaurado antes do commit, e a partir da wave 3 o dispatcher caiu para sequencial-on-main como mitigação — vale considerar elevar o checkpoint de base do worktree para o HEAD do estado `planned` real, não o do início do plan.

A lição que viaja: marcadores explícitos no FINDINGS (escritos pelo grill, lidos pelo gate) substituem heurísticas frágeis e produzem um contrato claro entre fases — o briefing enviado ao Codex é literalmente o conteúdo da sub-seção, sem transformação. Esse padrão "grill escreve, gate executa, planner consome" é replicável para outros gates futuros do hspec. A ponte para o `DEBRIEFING.md` (pt-BR, audiência de PR review) é direta: defender o gate é defender a paridade com GSD + a aposta no Codex Pro + a determinismo do marcador.
