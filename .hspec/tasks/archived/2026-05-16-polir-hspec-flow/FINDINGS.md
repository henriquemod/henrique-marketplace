# FINDINGS: 2026-05-16-polir-hspec-flow

**Generated:** 2026-05-16 | **Grilled decisions:** 7

## 1. Narrative thread

A task ataca cinco rugosidades observadas no primeiro uso real do hspec, mas todas convergem em dois eixos: **eliminar fontes-duplicadas-de-verdade** e **convergir UX com o GSD**. No eixo "single source of truth", a decisão #5 elimina o campo Status do TASK.md (state.json passa a ser o único oráculo), a decisão #7 centraliza no `hspec-state.sh` a sugestão de próximo comando (commands e skills só propagam stderr, não inventam wording), e a decisão #1 corta do DEBRIEFING.md a telemetria de processo (commits/phases/iterações de judges) que duplicava o que `decisions.json` + `AUDIT.md` já cobrem com mais rigor.

No eixo "convergência GSD", a decisão #2 herda a nomenclatura de tiers do GSD (opus/sonnet/haiku, sem nomes semânticos próprios) e a decisão #3 espelha o modelo de profile (`balanced`/`power`/`fast` em `.hspec/config.json`) com log de dispatch em stderr — resolvendo a queixa original de não saber qual LLM rodou cada subagent. A decisão #4 confirma que profile é preferência de execução mutável, não decisão de design imutável: editar `config.json` mid-task vale, sem comando dedicado nem migração.

A decisão #6 é cosmética isolada (`implementation.md` → `IMPLEMENTATION.md`) mas se encaixa no princípio implícito de que artefatos canônicos da task são UPPER.md — qualquer divergência futura vira inconsistência detectável.

O ponto crítico que amarra tudo: o `hspec-state.sh` já é o centralizador de mensagens canônicas pt-BR (estabelecido na task anterior `revisar-engineering-plugin`). Esta task expande seu papel para emitir também a sugestão "rode /clear e depois `/engineering:hspec-<próximo>`", mantendo o invariante de que adicionar/mudar um estado é editar uma tabela num lugar só.

## 2. Out of scope (for this task)

- **Hook que reescreve TASK.md em cada transição** — alternativa explicitamente rejeitada em #5; eliminar duplicação é mais barato que sincronizar.
- **Tiers semânticos próprios (reasoning/balanced/fast)** — rejeitado em #2; convergir com GSD vale mais que a indireção.
- **Comando dedicado `hspec-set-profile`** — rejeitado em #4; profile é config corrente, não evento da task.
- **Padronizar nomes de artefatos em lower (task.md, findings.md…)** — rejeitado em #6 como mais trabalho sem ganho; UPPER já é o padrão estabelecido.
- **Manter seção "Se perguntarem" no DEBRIEFING** — confirmado em #1 que permanece (é defesa antecipada, não retro de processo).

## 3. Open for planner

- **Onde exatamente o log de dispatch é emitido** — a decisão #3 lock-a o formato (`[hspec] dispatching <agent> (<model>, profile=<profile>)`) e o destino (stderr), mas o planner precisa decidir se é um wrapper script `dispatch-agent.sh` que orchestrator chama, ou se cada command emite a linha inline antes do Skill/Agent call. Constraint: o lookup `profile → modelo por tier` precisa ficar num lugar só.
- **Como subagents declaram `model_tier`** — decisão #2 cravou os valores (opus/sonnet/haiku) mas não o mecanismo. Frontmatter YAML do agent .md (campo novo `model_tier:`) é o caminho natural dado o pattern atual de frontmatter, mas o planner confirma lendo o estado dos agents em `plugins/engineering/agents/` e skills em `plugins/engineering/skills/`.
- **Migração de tasks já existentes com `implementation.md`** — a task arquivada `2026-05-16-revisar-engineering-plugin` tem `implementation.md` lower. Renomear retroativamente em archived/ ou deixar como está como artefato histórico? Constraint da #6: o padrão UPPER vale daqui pra frente; archived é decisão do planner.
- **DEBRIEFING-FORMAT.md vs debriefing-narrative-judge** — #1 exige que ambos reflitam o contrato novo (proibir telemetria de processo). O planner decide se é uma edição no FORMAT.md + nova regra no judge, ou se cria uma checklist deny-list compartilhada.
- **Template de mensagem do `hspec-state.sh transition`** — a frase canônica de #7 ("Próximo passo: rode `/clear` para limpar o contexto, depois `/engineering:hspec-<próximo>`.") precisa caber no formato atual de stderr do script. Planner valida lendo o script.

## 4. Suggested entry points

- `plugins/engineering/scripts/hspec-state.sh` — centralizador das mensagens canônicas; alvo das decisões #5 (remover sync de Status) e #7 (incluir sugestão de próximo passo com /clear).
- `plugins/engineering/skills/hspec-new-task/` — emite o template inicial de TASK.md; remover linha "Status:" (#5).
- `plugins/engineering/skills/hspec-audit/` + `DEBRIEFING-FORMAT.md` — contrato novo do DEBRIEFING (#1).
- `plugins/engineering/agents/debriefing-narrative-judge.md` (ou equivalente) — adicionar regra de rejeição por telemetria de processo (#1).
- `plugins/engineering/skills/hspec-implement-plan/` — produz `implementation.md`; renomear (#6).
- `plugins/engineering/agents/*.md` + `plugins/engineering/skills/*/SKILL.md` — declarar `model_tier` no frontmatter (#2).
- `.hspec/config.json` — arquivo novo com `{"profile": "balanced"}`; criar default em `hspec-new-task` se ausente (#3).
- `.hspec/tasks/archived/2026-05-16-revisar-engineering-plugin/` — referência viva da rugosidade: TASK.md com Status desincronizado, DEBRIEFING.md com telemetria de processo, `implementation.md` lower.
