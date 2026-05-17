# AUDIT: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co

**Audited:** 2026-05-17
**Status:** auditing
**Commits:** 21 in range `fa75af6..2ab0ad2` (19 implementation commits + IMPLEMENTATION summary + status-mark commit)

## 1. Intent

**Raw Intent (TASK.md, verbatim):**

> Baseado no GSD (olhe os arquivos do GSD em ~/.claude/) eu quero trazer o conceito de fase UI que ele tem para o hspec, porem com uma pegada um pouco diferente, eu ja portei o reseach, agora tbm quero quer, ao terminar um grill, se o usuario tentar fazer um planning e for detectado que a task vai envolver tocar em elementos de frontend, que seja disparado o gate de ui research, igual o GSD faz, dando ao usuario a chagne de rodar se o quiser, se o usuario executar, dai que as coisas mudam um pouco, vamos portar o UI research mas vamos trazer o conceito de companheiro visual que o `superpower` traz, dado que estamos em uma faze de pesquisa de UI, nos vamos ramificar em 2 tarefas dintintas, para pegar os dados de UI, padroes de frontend, etc, parte programatica, nos vamos subir um codex com gpt-5-4 low effort em fast mode, e para ajudar nas decisoes visuais que irao decidir como a tela ou component sera montado, usamos o proprio claude code e rodamos o visual companion, ainda digo mais, podemos deixar o processo do codex rodando em background enquanto o usuario passa pelos questionarios do visual companion, para ajudar eu pouxe toda a skill do brainstorming do susperpower para poderem pegar apenas o que interessa para nosso fluxo, mais info em @brainstorming/SKILL.md

**Goal (TASK.md):** portar a "fase UI" do GSD para o hspec como gate opcional entre grill e planning, ramificando em Codex programático (background) + visual companion (foreground).

**Scope (TASK.md):** in/out deixados como "a definir durante o grill" — fechados via decisions 1–12.

## 2. Grill phase

**Decisions locked:** 12 (see `decisions.json`, phase=grill, ids 1–12)

- #1: skill irmã standalone `/engineering:hspec-ui-research` + gatekeeper bloqueante em `hspec-create-plan`; mesmo refactor aplicado retroativamente ao research gate.
- #2: detecção híbrida — heurística no grill grava flag em `state.json`; `hspec-create-plan` lê só a flag.
- #3: schema flat top-level `state.json.{ui,research} = {required: bool}`, espelhando bloco `jira`; "completed" inferido por presença do artefato; skip é flag runtime.
- #4: synthesis-check no grill com termos-âncora travados; AskUserQuestion por sinal positivo; escape hatch manual.
- #5: paralelismo Codex (background, `research-dispatch.sh`) + visual companion (foreground); síntese final em `UI-RESEARCH.md` único.
- #6: subset cirúrgico do `brainstorming/SKILL.md` (etapas 2–4) + `visual-companion.md` integral materializados em `VISUAL-COMPANION.md` auxiliar.
- #7: sync por stamp file + polling com timeout escalonado 60s + AskUserQuestion 3-opções.
- #8: portar `brainstorming/scripts/*` integralmente para `plugins/engineering/skills/hspec-ui-research/scripts/`.
- #9: retrofit do research gate inline para `/engineering:hspec-research` na mesma task.
- #10: único denominador comum é `check-gates.sh` declarativo; sem herança entre skills.
- #11: skills de gate NÃO transicionam status — task fica `grilled` durante execução.
- #12: flags CLI individuais `--skip-ui-phase` / `--skip-research`.

**Glossary deltas (CONTEXT.md):** *Sem CONTEXT.md ativo nesta task; nenhum delta registrado.*

**ADRs created:** *Nenhum ADR criado.*

**Open-for-planner items deferred:** 7 (ver FINDINGS.md seção 3).

## 3. Planning phase

**Decisions locked:** 0 (todas as decisões da `decisions.json` estão `phase=grill`; planner não precisou abrir decisões novas).

**Plan mode:** multi-phase (3 phases — `01-extract-research-gate-to-sibling-skill`, `02-build-hspec-ui-research-skill`, `03-wire-gatekeeper-and-grill-heuristics`).

**Iterations to PASS:** 1 por phase (cada phase tem `plan-reviews/iter-1/{feasibility,alignment}.json` + `smoke.md`; nenhum REVISE registrado em iter-2/iter-3).

**Open-for-planner items resolved vs. still open:**

| Item (FINDINGS §3) | Status |
|---|---|
| Heurística textual UI (D4) | Resolvido — lista de termos-âncora travada no PLAN da phase 03 e em `hspec-grill/SKILL.md`. |
| Estrutura do `UI-RESEARCH-PROMPT.md` (D5) | Resolvido — phase 02 T-07. |
| Polling do stamp file (D7) | Resolvido — `SKILL.md` da `hspec-ui-research` define formato e 3-opções. |
| Forma de invocação `check-gates.sh` (D10) | Resolvido — JSON stdout com `any_blocking` + exit codes (phase 03 T-02). |
| Migração suave do research gate (D9) | Resolvido — cut-over atômico via phase 01 (extract + stub Step 1.5). |
| Schema migration para tasks existentes (D3) | Resolvido — lazy default `// {required:false}` em `hspec-create-plan` (phase 03 T-03). |
| `hspec-ui-research` rodado manual com `required:false` | Resolvido — skill não exige flag; escape hatch documentado. |

## 4. Implementation phase

**Decisions locked:** 0 (sem deviations de severidade `major` ou `minor`; verifier inline rodou em 100% das tarefas e retornou `severity: none` ou checagens grep PASS — ver IMPLEMENTATION.md).

**Waves executed:** ver IMPLEMENTATION.md por phase. Phase 01: 4 waves (4 tasks). Phase 02: 3 waves (max width 6, 9 tasks). Phase 03: 4 waves (6 tasks). Modo mudou de worktree-paralelo para sequential-on-main (Step 2.5) após T-03 da phase 01 por stale-base bug do harness.

**Verifier findings:** nenhuma deviation gravada em `decisions.json`. Phase 01 T-01 teve um redo por `assert-clean-tree.sh` falhando no worktree inicial; phase 01 T-04 foi descartada e re-rodada após o switch para sequential.

**Commits (19 hspec commits, range `fa75af6..6cfd66d`):**

```
fa75af6 docs(gate-wiring): plano para check-gates.sh, heurística pre-commit e bloqueio em create-plan
0d412c1 docs(hspec-research): plano para extrair research gate em skill irmã
f9691d5 docs(hspec-ui-research): plano para skill com Codex paralelo + visual companion
718e2f5 refactor(hspec-research): move RESEARCH-PROMPT.md
d501311 feat(hspec-research): author standalone SKILL.md
2d4a7ed refactor(hspec-create-plan): stub Step 1.5 to sibling skill
ea9ecf8 docs(hspec-research): smoke verification of phase 01 extraction
2fd3a0e chore(hspec-ui-research): scaffold skill directory
9006652 feat(hspec-ui-research): port server.cjs with SIGINT/SIGTERM handlers
dce3062 feat(hspec-ui-research): port helper.js and frame-template.html
cb99928 feat(hspec-ui-research): port start-server.sh with hspec namespace
92c2e6c feat(hspec-ui-research): port stop-server.sh
1c21557 feat(hspec-ui-research): port VISUAL-COMPANION.md integral
e353e52 feat(hspec-ui-research): author UI-RESEARCH-PROMPT.md
3ead184 feat(hspec-ui-research): author orchestrator SKILL.md
ce7215b docs(hspec-ui-research): smoke test of ported bundle
b11912b docs(hspec-state): document ui schema block
b5a9854 feat(check-gates): declarative gate checker for hspec-create-plan
34c2675 docs(hspec-create-plan): document lazy schema migration
d6d9041 feat(hspec-grill): add synthesis-check for gate-required flags
b0d304e feat(hspec-create-plan): gatekeeper consuming check-gates.sh
6cfd66d docs(hspec-gates): phase 03 wiring smoke verification
683ad32 docs(hspec-ui-research-gate): IMPLEMENTATION summary
2ab0ad2 chore(hspec): mark task implemented
```

## 5. Causal trace

- `plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md` (move) → phase 01 T-01 (`718e2f5`) → decision #9 → intent "research gate inline vira skill standalone".
- `plugins/engineering/skills/hspec-research/SKILL.md` → phase 01 T-02 (`d501311`) → decisions #9, #11 → intent "research gate uniforme com UI gate".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` Step 1.5 stub → phase 01 T-03 (`2d4a7ed`) → decision #9 → intent "extrair gate inline".
- `plugins/engineering/skills/hspec-ui-research/scripts/server.cjs` (+ SIGINT/SIGTERM) → phase 02 T-02 (`9006652`) → decision #8 → intent "subir servidor do visual companion".
- `plugins/engineering/skills/hspec-ui-research/scripts/{helper.js,frame-template.html}` → phase 02 T-03 (`dce3062`) → decision #8.
- `plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` (namespace `.hspec/ui-research-sessions/`) → phase 02 T-04 (`cb99928`) → decisions #6, #8.
- `plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh` → phase 02 T-05 (`92c2e6c`) → decision #8.
- `plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` → phase 02 T-06 (`1c21557`) → decision #6 → intent "trazer o companheiro visual do superpower".
- `plugins/engineering/skills/hspec-ui-research/UI-RESEARCH-PROMPT.md` → phase 02 T-07 (`e353e52`) → decision #5 → intent "Codex programático em background".
- `plugins/engineering/skills/hspec-ui-research/SKILL.md` orquestrador → phase 02 T-08 (`3ead184`) → decisions #1, #5, #7, #11 → intent "duas tarefas distintas convergindo em UI-RESEARCH.md".
- `plugins/engineering/scripts/hspec-state.sh` (schema `ui`) → phase 03 T-01 (`b11912b`) → decision #3 → intent "flag determinística".
- `plugins/engineering/scripts/check-gates.sh` → phase 03 T-02 (`b5a9854`) → decisions #2, #10 → intent "gate-by-block uniforme".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` lazy migration → phase 03 T-03 (`34c2675`) → decision #3 → cobre tasks pre-existentes sem bloco `ui`.
- `plugins/engineering/skills/hspec-grill/SKILL.md` synthesis-check → phase 03 T-04 (`d6d9041`) → decisões #2, #4 → intent "detectar UI ao fim do grill".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` Step 1.5 Gatekeeper + flags → phase 03 T-05 (`b0d304e`) → decisões #1, #10, #12 → intent "bloqueio antes do plan".

**Chain breaks identified:** 0

- *Nenhum chain break identificado.* Cada decisão dos grill linka a pelo menos uma task implementada; cada arquivo alterado linka a uma decisão. Open-for-planner items (FINDINGS §3) foram todos resolvidos. Itens "Out of scope" (FINDINGS §2) permanecem fora — comportamento correto, não chain break.

## 6. Debrief summary

A task entregou exatamente o que o TASK.md pediu — gate opcional entre grill e planning, com Codex programático em background e visual companion em foreground convergindo num `UI-RESEARCH.md` único — e também o retrofit oportunístico do research gate inline (decision #9) que padronizou os dois gates pre-plan sob o mesmo gatekeeper (`check-gates.sh`). O resultado é arquitetura uniforme: `hspec-create-plan` virou gatekeeper burro consultando flags em `state.json.{ui,research}.required`, skills irmãs fazem o trabalho real, e `hspec-grill` ganhou um synthesis-check determinístico que grava as flags ao final.

A surpresa de processo foi o stale-base bug do harness de worktrees, que forçou o switch para sequential-on-main na phase 01 — sem impacto no produto final, mas custou um redo (T-01) e um descarte (T-04). Lição para futuras tasks multi-phase: validar `git rev-parse HEAD` do worktree antes de assumir paralelismo. A surpresa de design foi a clareza com que o GSD `ui-phase.md` resolveu D11 (gates não transicionam status) — investigação direta do código de referência fechou ambiguidade que o grill tinha deixado aberta.

Próximo passo é o DEBRIEFING.md em pt-BR para defender a PR; foco vai estar nas 3-7 decisões mais questionáveis (provavelmente #1, #3, #5, #6, #9, #11 — as estruturais que mudaram arquitetura).
