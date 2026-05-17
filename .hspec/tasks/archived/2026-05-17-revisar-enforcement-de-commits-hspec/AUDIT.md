# AUDIT: 2026-05-17-revisar-enforcement-de-commits-hspec

**Audited:** 2026-05-17
**Status:** audited
**Commits:** 11 (range: f7aecfc..81a3be5; implementation range 958f4db..bb9fb6c)

## 1. Intent

**Raw Intent (from TASK.md):**

> Previso dar uma revisão como estamos enforçando os commits apos cada etapa e o conteudo desses commits, atualmente estao gerando commits body enormes e com muita referencia desnecessaria

**Goal (agent interpretation):** Revisar o enforcement de commits ao final de cada etapa do fluxo hspec (`commit-task.sh`, `assert-clean-tree.sh`, templates por skill) e ajustar o conteúdo gerado para evitar bodies excessivamente longos e referências desnecessárias.

**Scope:** In/out a definir no grill (deixado aberto deliberadamente).

## 2. Grill phase

**Decisions locked:** 7 (see `decisions.json`, phase=grill)

- #1: invariantes Conventional Commits + "why" body — ancorada em pesquisa externa Gemini (2024-2026).
- #2: bodies não referenciam `.hspec/` — esse diretório pode estar gitignored em repos consumidores.
- #3: estrutura GSD ("commit outcomes, not process"), 0-3 bullets, sem H2 — mantém cadência hspec por stage porque stages produzem outcomes semânticos distintos.
- #4: trailers `Spec-*` removidos integralmente — não expor framework no histórico público.
- #5: slug datado sai do escopo do subject — escopo vira área temática do código.
- #6: nome do stage hspec nunca aparece no subject/body — stage é gatilho interno.
- #7: `commit-task.sh` aplica enforcement mecânico via regex — agentes deslizam entre sessões sem freio.

**Glossary deltas (CONTEXT.md):** *Nenhuma alteração registrada — task não modificou CONTEXT.md.*

**ADRs created:** *Nenhum ADR criado.*

**Open-for-planner items deferred:** 6 (ver `FINDINGS.md` seção 3 — entrega de subject pelas skills, localização da regex, fate dos `.commit-bodies`, migração de templates cross-skill, remoção de modos legados, limites exatos do regex anti-arquivo).

## 3. Planning phase

**Decisions locked:** 0 (no `phase=planning` entries em `decisions.json` — planner resolveu os 6 open-for-planner inline em `plan.md` como PR1..PR6, sem registrar como decisões formais).

**Plan mode:** single-plan (9 tasks T-01..T-09).

**Iterations to PASS:** 1 (plan-reviews em `plan-reviews/` — uma iteração; ambos judges aprovaram na primeira passada).

**Open-for-planner items resolved vs. still open:**

| FINDINGS §3 item | Resolução no plan.md |
| --- | --- |
| Subject delivery | PR1 — skills passam `--subject` temático |
| Regex location | PR2 — `lib/hspec_commit.sh` (testabilidade) |
| `.commit-bodies` fate | PR3 — mantido como canal primário + `--body` inline |
| Template migration cross-skill | PR4 — T-05..T-08, um por skill |
| Legacy modes | PR5 — `-m` e `-F --no-task` removidos |
| Regex limits | PR6 — hard cap 5 bullets, warn >3, anti-path/anti-extension |

Todos os 6 itens foram resolvidos no plano; nenhum ficou em aberto.

## 4. Implementation phase

**Decisions locked:** 3 (see `decisions.json`, phase=implementation — todas desvios registrados durante execução).

**Waves executed:** 4

- **Wave 1+2 (bundled):** T-01 + T-02 commit atômico (decisão #8 — evitar estado intermediário onde `commit-task.sh` antigo sourceia `hspec_commit.sh` novo com assinaturas mismatch).
- **Wave 2:** T-04 unit tests dos novos validators.
- **Wave 3:** T-03 integration test + T-05/T-06/T-07/T-08 migração de templates de skill (dois bundles concorrentes — decisões #9 e #10).
- **Wave 4:** T-09 sweep cross-cutting removendo 3 artefatos órfãos (`INTEGRATION-WALKTHROUGH.md`, `test_hspec_commit_lib.sh`, `test_commit_task.sh`).

**Verifier findings:**

- **Decisão #8 (T-01+T-02 bundle)** — desvio major surfaçado antes de dispatch, usuário escolheu bundle.
- **Decisão #9 (T-07+T-08 bundle)** — staging concorrente, verificador já tinha aprovado ambos independentemente.
- **Decisão #10 (T-05+T-06 bundle)** — meta-irônico: o subject escolhido pelo orquestrador (`migrate grill SKILL body template`) foi rejeitado pelo próprio `hspec_validate_subject` que essa task introduziu (token `grill` standalone — guard de decisão #6). Aceito como evidência de que o contrato morde.

**Commits:**

```
958f4db refactor(commits): drop legacy trailers and centralize subject/body validation   [T-01, T-02]
9b220ef test(commits): unit tests for hspec_validate_subject and hspec_validate_body     [T-04]
15ec782 test(commits): worktree integration test for structured commit-task CLI         [T-03]
874d2d3 docs(commits): migrate create-plan SKILL body template to bullet prose          [T-05, T-06]
e2e7a95 docs(commits): migrate hspec-audit ceremony body template to bullet prose       [T-07, T-08]
bb9fb6c chore(commits): remove obsolete artifacts pinned to the legacy trailer contract [T-09]
81a3be5 docs(commits): record IMPLEMENTATION summary for enforcement refactor           [IMPLEMENTATION.md]
```

Plus 4 ceremony commits anteriores (`f7aecfc` scaffold, `4ccd551` grill, `bd5d8a9` plan, `223473e` planned-mark).

## 5. Causal trace

- `plugins/engineering/scripts/lib/hspec_commit.sh` (`hspec_validate_subject`, `hspec_validate_body`, removal de `hspec_build_trailers`) → T-01 → PR2 + decisões #4, #5, #6, #7 → intent "evitar bodies enormes e referência desnecessária".
- `plugins/engineering/scripts/commit-task.sh` (single structured path, `--stage`/`--subject`/`--body|--body-file`, sem trailers) → T-02 → PR1 + PR3 + PR5 + decisões #4, #5, #6 → intent.
- `plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` (assertivas estruturadas, sem `-m`/`--no-task`) → T-03 → PR5 → decisão #7.
- `plugins/engineering/scripts/tests/test_hspec_commit_validators.sh` (46 casos, novo arquivo) → T-04 → PR2 + PR6 → decisão #7.
- `plugins/engineering/skills/hspec-grill/SKILL.md` (template migrado, anti-pattern list) → T-05 → PR4 → decisões #3, #4, #5, #6.
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` → T-06 → PR4 → mesmas decisões.
- `plugins/engineering/skills/hspec-audit/SKILL.md` → T-07 → PR4 → mesmas decisões.
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` → T-08 → PR4 → mesmas decisões.
- Remoção de `INTEGRATION-WALKTHROUGH.md`, `test_hspec_commit_lib.sh`, `test_commit_task.sh` → T-09 → PR5 → decisões #4, #7 (sweep para impedir re-emergência do contrato legado).

**Chain breaks identified:** 1

- **Code without decision (minor)** — Os 4 commits ceremoniais bundlados (#8, #9, #10) produziram um histórico com 6 commits efetivos cobrindo 9 plan tasks (T-01..T-09). Nenhuma plan task ficou sem código, mas a granularidade de commit por task — invariante implícita do hspec-implement-plan — não foi mantida. Registrado em `decisions.json` como desvios aceitos, não há ação corretiva pendente.

## 6. Debrief summary

O que foi entregue casa com o intent original: bodies de commit hspec agora seguem Conventional Commits puro, sem trailers `Spec-*`, sem slug no escopo, sem nome do stage no subject, e com body de 0-3 bullets em prosa — exatamente o oposto do que o usuário reclamou ("bodies enormes com referência desnecessária"). O enforcement não é só guideline: `hspec_validate_subject` e `hspec_validate_body` em `lib/hspec_commit.sh` rejeitam mecanicamente os anti-patterns, e essa rede pegou um deslize do próprio orquestrador durante a execução (decisão #10) — sinal forte de que o freio funciona.

A surpresa principal foi a auto-validação do contrato durante a execução. Três das 10 decisões registradas são desvios de implementação (phase=implementation): dois bundles por staging concorrente (#9, #10) e um bundle deliberado por ordering bug no plano (#8). O verificador aprovou todas as tasks individualmente; o que se perdeu foi a granularidade de commit-por-task — uma invariante implícita do hspec-implement-plan que merece consideração em tasks futuras (se for elevada a invariante explícita, o dispatcher de waves precisa serializar staging).

Lição que vale exportar: quando uma refator atinge uma ferramenta usada pelo próprio fluxo de implementação (aqui, `commit-task.sh`), bundling proativo de tasks que mudam contrato + tasks que consomem contrato é mais seguro que sequência estrita — o intermediário "novo lib + script antigo" é inerentemente quebrado. Decisão #8 documenta esse caso e serve de referência.
