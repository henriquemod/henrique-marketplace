# AUDIT: 2026-05-16-revisar-engineering-plugin

**Audited:** 2026-05-16
**Status:** audited
**Commits:** 25 (range: `0a3d07e..5e8e143`)

## 1. Intent

> Precisamos revisar o plugin engineering, anteriormente conduzi a conversa @chat.txt que originou essas mudanças, precisamo identificar se sobrou alguma area turva a ser conversada, se algo ficou faltando, e se o resultado final esta satisfatorio ou precisamos ajustar also, outro ponto é que, ter scripts deterministicos é bom, nos criamos apenas um, o @plugins/engineering/scripts/add-decision.sh, sera que não podemos ganhar mais segurança nos processos que precisam ser deterministicos? estou aberto a usar tanto bash quanto python os js scripts

**Goal:** revisão retroativa do plugin `engineering` em duas frentes — (1) auditar a entrega contra a conversa original e identificar áreas turvas/gaps, (2) reforçar determinismo mapeando processos hoje dependentes de raciocínio do agente que poderiam ser scripts.

**Scope:**
- **In:** auditoria do plugin `engineering/`, identificação de gaps, mapeamento de scripts determinísticos a criar, proposta de linguagem (bash/python/js).
- **Out:** definido durante grill — `new-adr.sh` (frequência marginal), mudanças no `add-decision.sh`, novos ADRs/CONTEXT.md, migração de artefatos antigos.

## 2. Grill phase

**Decisions locked:** 6 (see `decisions.json`, phase=grill)

- #1: `plan.md` único com YAML frontmatter + blocos `<task>` XML, extraído por `extract-plan.sh` para JSON canônico — elimina regex frágil sobre prosa markdown.
- #2: `hspec-state.sh` único com subcomandos `get`/`assert`/`transition` e tabela de transições embutida — colapsa o gate replicado em 6 commands.
- #3: o próprio `hspec-state.sh` emite a mensagem pt-BR canônica; skills só propagam stderr — vai além do GSD na centralização do wording.
- #4: matriz de transições forward-linear com um único backward `planning→grilled`; archive é operação ortogonal (script separado), não estado da máquina; `transition` é estrita (nunca idempotente).
- #5: 8 scripts novos no escopo (`extract-plan`, `compute-waves`, `hspec-state`, `archive-task`, `init-hspec`, `gen-slug`, `validate-verdict`, `commit-task`); `new-adr.sh` fica fora.
- #6: linguagem híbrida — bash+jq para os 6 simples (precedente do `add-decision.sh`), Python+PyYAML para os 2 pesados (`extract-plan`, `compute-waves`) onde bash viraria pesadelo de regex.

**Glossary deltas (CONTEXT.md):** nenhuma — `CONTEXT.md` não existe neste repo, e nenhum termo novo do grill atravessou o bar de glossário.

**ADRs created:** nenhum — diretório `docs/adr/` não existe e nenhuma decisão atravessou o bar de ADR (são internas ao framework hspec, não ao projeto-host).

**Open-for-planner items deferred:** 5 (ver `FINDINGS.md` seção 3) — schema interno dos blocos `<task>`, shape exato do JSON do `extract-plan.sh`, pontos de chamada `assert`/`transition` por skill, organização da tabela `status → próximo-comando`, estratégia de colisão do `archive-task.sh`.

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, phase=planning)

*Nenhuma decisão registrada como entrada de `decisions.json` na fase de planning.* Os cinco open-for-planner items do grill foram resolvidos dentro dos próprios planos das fases (formato canônico final do `<task>`, shape do JSON do `extract-plan`, pontos de transição por skill, função-tabela dentro do `hspec-state.sh`, flags `--suffix=ts`/`--force` no `archive-task.sh`).

**Plan mode:** multi-phase (3 phases) — Phase 01 `scripts-core` (3 scripts fundacionais), Phase 02 `scripts-utils-and-format` (5 scripts utilitários + reescrita do `PLAN-FORMAT.md`), Phase 03 `integration-commands-skills-agents` (cabeamento em 6 commands + 4 skills + 3 agents).

**Iterations to PASS:** 1 de 3 para cada uma das 3 fases (todas em iter-1; ver `phases/<phase>/plan-reviews/iter-1/{feasibility,alignment}.json`, todos `verdict: "PASS"`).

**Open-for-planner items resolved vs. still open:**

| Item                                                    | Resolvido onde                                           |
|---------------------------------------------------------|----------------------------------------------------------|
| Schema interno dos blocos `<task>`                      | Phase 02 T-06 (reescrita do `PLAN-FORMAT.md`)            |
| Formato de saída do `extract-plan.sh` (JSON shape)      | Phase 01 T-02                                            |
| Pontos `assert`/`transition` por skill                  | Phase 03 T-07..T-10 (skills)                             |
| Onde vive a tabela `status → próximo-comando`           | Phase 01 T-04 (`hspec-state.sh`)                         |
| Tratamento de colisão em `archive-task.sh`              | Phase 02 T-03 (flags `--suffix=ts` / `--force`)          |

Nenhum item ficou em aberto pós-planning.

## 4. Implementation phase

**Decisions locked:** 0 (see `decisions.json`, phase=implementation)

Duas adaptações de executor dentro de tolerância do plano, **não** registradas como `decisions.json` (não exigiram adjudicação do usuário):

- `gen-slug.sh` (P02 T-01) — strip de marcas diacríticas pra contornar warning do `iconv` macOS no TRANSLIT.
- `extract-plan.sh` (P01 T-02) — `default=str` no `json.dump` pra serializar `datetime.date` do PyYAML.

**Waves executed:** 8 (Phase 01: 4 waves; Phase 02: 3 waves; Phase 03: 1 wave dispatched em 3 batches paralelos).

| Phase | Wave | Tasks                                            | Subagent              |
|-------|------|--------------------------------------------------|------------------------|
| 01    | 1    | T-01 lib + tests skeleton                        | general-purpose        |
| 01    | 2    | T-02 `extract-plan.sh` ‖ T-04 `hspec-state.sh`   | general-purpose ×2     |
| 01    | 3    | T-03 `compute-waves.sh`                          | general-purpose        |
| 01    | 4    | T-05 `scripts/README.md`                         | general-purpose        |
| 02    | 1    | T-01 `gen-slug` ‖ T-02 `init-hspec` ‖ T-04 `validate-verdict` ‖ T-06 `PLAN-FORMAT.md` | general-purpose ×4 |
| 02    | 2    | T-03 `archive-task` ‖ T-05 `commit-task`         | general-purpose ×2     |
| 02    | 3    | T-07 `scripts/README.md` update                  | general-purpose        |
| 03    | 1    | T-01..T-13 (commands ×6, skills ×4, agents ×3) — batches 6+4+3 | general-purpose ×13 |

**Verifier findings:** todas as 25 tasks passaram inline pelo `plan-vs-code-verifier` antes do commit; nenhum desvio `major` registrado. As duas adaptações `minor` (acima) foram anotadas em `implementation.md` mas não migraram pra `decisions.json` porque não alteraram contrato nem schema.

**Commits:** 25 commits sob o prefixo `[hspec/2026-05-16-revisar-engineering-plugin]`, do `0a3d07e` ao `5e8e143`. Lista completa via `git log --oneline --grep="^\[hspec/2026-05-16-revisar-engineering-plugin\]"`.

## 5. Causal trace

Mapeamento `código → task → decisão (grill) → intent`:

- `plugins/engineering/scripts/lib/hspec_common.{py,sh}` + `tests/` → P01 T-01 → estrutura compartilhada para o resto dos scripts → intent "mais determinismo".
- `plugins/engineering/scripts/extract-plan.sh` → P01 T-02 → grill #1 (plan canônico YAML+XML) + #6 (Python) → intent "scripts deterministicos".
- `plugins/engineering/scripts/hspec-state.sh` → P01 T-04 → grill #2 (script único com subcomandos) + #3 (mensagens pt-BR no próprio script) + #4 (matriz de transições) + #6 (bash+jq) → intent "scripts deterministicos".
- `plugins/engineering/scripts/compute-waves.sh` → P01 T-03 → grill #1 (consome JSON do `extract-plan.sh`) + #6 (Python) → intent "scripts deterministicos".
- `plugins/engineering/scripts/README.md` → P01 T-05 e P02 T-07 → indexar deps e exit codes (engenharia de suporte) → intent "satisfação do resultado".
- `plugins/engineering/scripts/gen-slug.sh` → P02 T-01 → grill #5 (escopo) + #6 (bash) → intent "scripts deterministicos".
- `plugins/engineering/scripts/init-hspec.sh` → P02 T-02 → grill #5 → intent "scripts deterministicos".
- `plugins/engineering/scripts/validate-verdict.sh` → P02 T-04 → grill #5 → intent "scripts deterministicos".
- `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` → P02 T-06 → grill #1 (YAML frontmatter + `<task>` XML como canônico) → intent "areas turvas" (formato em prosa era turvo).
- `plugins/engineering/scripts/archive-task.sh` → P02 T-03 → grill #5 + #4 (archive ortogonal à máquina) → intent "scripts deterministicos".
- `plugins/engineering/scripts/commit-task.sh` → P02 T-05 → grill #5 (auto-prefix `[hspec/<slug>]`) → intent "scripts deterministicos".
- `plugins/engineering/commands/hspec-new-task.md` → P03 T-01 → invoca `init-hspec.sh` + `gen-slug.sh` (grill #5) → intent "remover raciocínio replicado".
- `plugins/engineering/commands/hspec-grill.md` → P03 T-02 → invoca `hspec-state.sh assert/transition` (grill #2-4) → idem.
- `plugins/engineering/commands/hspec-create-plan.md` → P03 T-03 → idem → idem.
- `plugins/engineering/commands/hspec-implement-plan.md` → P03 T-04 → idem → idem.
- `plugins/engineering/commands/hspec-audit.md` → P03 T-05 → idem → idem.
- `plugins/engineering/commands/hspec-archive.md` → P03 T-06 → invoca `archive-task.sh` (grill #4 + #5) → idem.
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` → P03 T-07 → state transitions + validate-verdict cabeados (grill #2-5) → intent "areas turvas" (parsing manual em prosa).
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` → P03 T-08 → `extract-plan.sh` + `compute-waves.sh` + `commit-task.sh` cabeados (grill #1, #5) → idem.
- `plugins/engineering/skills/hspec-new-task/SKILL.md` → P03 T-09 → `gen-slug.sh` + `init-hspec.sh` (grill #5) → idem.
- `plugins/engineering/skills/hspec-audit/SKILL.md` → P03 T-10 → state transitions + `validate-verdict.sh` (grill #2-5) → idem.
- `plugins/engineering/agents/plan-builder.md` → P03 T-11 → emite formato canônico YAML+XML (grill #1) → intent "areas turvas".
- `plugins/engineering/agents/plan-feasibility-judge.md` → P03 T-12 → audita JSON canônico via `extract-plan.sh` (grill #1) → idem.
- `plugins/engineering/agents/plan-alignment-judge.md` → P03 T-13 → lê `files_to_touch`/`depends_on` via `extract-plan.sh` (grill #1) → idem.

**Chain breaks identified:** 1

- **Decision unimplemented (parcial) — grill #5 `new-adr.sh`:** o item está explicitamente fora do escopo (decisão consciente do usuário). É um chain break por construção, não por falha — registrado aqui pra honestidade da rastreabilidade, não como findings acionável.

*Nenhum outro chain break identificado.* Todo task no plano produziu diff, todo arquivo tocado se conecta a uma decisão de grill, e todo eixo do intent (auditar + reforçar determinismo) virou código.

## 6. Debrief summary

O que foi entregue casa com a intenção original em ambas as frentes. A frente de "auditoria/áreas turvas" produziu um achado estrutural — o `plan.md` em prosa markdown era o ponto onde o framework dependia de regex frágil — e ele virou o eixo da Phase 02 (reescrita do `PLAN-FORMAT.md`) e da Phase 03 (re-cabeamento de plan-builder, plan-feasibility-judge e plan-alignment-judge). A frente de "determinismo" produziu 8 scripts novos cobrindo desde gates de estado (`hspec-state.sh`) até cabeamento operacional (`commit-task.sh`, `archive-task.sh`).

A surpresa de design foi o grau de centralização possível no `hspec-state.sh` (decisão #3): o próprio script emite a mensagem pt-BR canônica, então as skills só propagam stderr — o que vai *além* do padrão GSD e elimina uma classe inteira de drift de wording entre commands. A outra surpresa foi o split de linguagem (decisão #6): bash+jq nos 6 simples, Python+PyYAML nos 2 pesados (`extract-plan.sh`, `compute-waves.sh`); aceitar duas linguagens foi o que tornou os scripts pesados implementáveis em poucas dezenas de linhas, em vez de pesadelos de `yq + xmlstarlet`.

Lição pra próximas tasks no hspec: o padrão "auditar + endurecer com scripts" funcionou bem como decomposição em multi-phase, com phase 01 entregando o ferramental crítico, phase 02 completando a toolbox e o formato canônico, e phase 03 fazendo o cabeamento. Todos os 3 planos passaram nos judges em iter-1, o que indica que o grill foi denso o suficiente pra resolver os open-for-planner items dentro dos próprios planos sem precisar de novas rodadas de decisão. O risco residual está em `new-adr.sh` ficar fora — se ADRs começarem a ser oferecidos com mais frequência, esse pequeno chain break pode ser reaberto numa task futura.

Bridge para `DEBRIEFING.md`: a defesa em pt-BR foca em três trade-offs reais — (a) `plan.md` único com sintaxe formal vs. dois arquivos espelho; (b) `hspec-state.sh` emitindo mensagens vs. skills formatando; (c) split bash/Python vs. uma linguagem só.
