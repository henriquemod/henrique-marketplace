# FINDINGS — 2026-05-16-skills-to-commands

## 1. Shared understanding

A task nasceu de uma percepção do usuário de que o GSD "usa apenas commands", contrastada com o plugin `engineering` (framework hspec) que tem skills e commands lado a lado. Auditoria empírica em `~/.claude/` derrubou a premissa: GSD tem 78 skills e 14 commands — não é command-only. A filosofia real do GSD é **sem duplicação entre superfícies**: cada capability vive em exatamente uma das duas (skill **ou** command), e a escolha segue um padrão observável:

- **Skill** = workflow com state-gating de fase, multi-step, com verification loop. Ex.: `gsd-plan-phase`, `gsd-execute-phase`, `gsd-discuss-phase`.
- **Command** = ação one-shot, explícita, sem ciclo. Ex.: `commit`, `open_pr`, `debug`.

O hspec hoje viola esse padrão: todas as 5 fases (`hspec-grill`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit`, `hspec-new-task`) existem **duas vezes** — uma skill com o trabalho real e um command file que é wrapper fino de ~30 linhas chamando a skill. Além de redundante, as descriptions das skills estão em estilo gatilho-contextual (`"Use when an hspec task is in 'X' state..."`), o que convida o agente a auto-ativar pela leitura de contexto — risco que o usuário ainda não observou no hspec por imaturidade do framework, mas já viu acontecer em skills de outros plugins.

A reestruturação consiste em **colapsar a duplicação para o lado das skills** (que é onde workflows com state-gating moram pelo padrão GSD), absorvendo a lógica de assert/transition do command para dentro de cada SKILL.md e reescrevendo as descriptions em estilo GSD action-oriented (`"Run the hspec grill phase — relentless one-question interview..."`) para reduzir auto-ativação. `hspec-archive` é a única exceção legítima: é one-shot, ortogonal à state machine, e por isso permanece como command — alinhado com `commit`/`open_pr` do GSD. Como invocação via slash no Claude Code resolve em skill quando o command file não existe, a UX do usuário (`/engineering:hspec-grill`, etc.) é preservada bit-a-bit, e nenhuma das ~20 mensagens "Próximo passo: `/engineering:hspec-*`" espalhadas pelo codebase precisa ser reescrita.

## 2. Locked decisions (resumo)

1. **Motivação** — Risco preventivo + alinhamento filosófico com GSD (não há incidente observado no hspec, mas há paralelo em outros plugins e desejo de fidelidade ao framework de inspiração).
2. **Alvo arquitetural** — Skill-only para os 5 fluxos hspec, com lógica de gating absorvida pela skill; eliminar os 5 command-wrappers correspondentes.
3. **Heurística de tie-breaker** — "Esse seria o jeito que o GSD faria?" como princípio operacional para decisões ambíguas durante o trabalho.
4. **`hspec-archive`** — Permanece como command (one-shot, sem state gating). Resultado final do plugin: 5 skills hspec-* + 1 command hspec-archive.
5. **Localização do gating** — Inline no topo de cada SKILL.md, em seção dedicada (não em `shared/`, não no `hspec-state.sh`).

Consequências derivadas que **não** precisaram de pergunta separada:

- Descriptions migram literalmente do command (já em estilo GSD) para o frontmatter da skill correspondente. Sem trabalho de redação.
- Refs a `/engineering:hspec-*` em hints de `hspec-state.sh`, smoke test (`polir-flow-smoke.sh`), agent `plan-decomposer`, mensagens "Próximo passo" — todos sobrevivem sem rewrite, porque o slash resolve na skill após deletar o command file.
- `plugins/engineering/skills/shared/VERDICT-FORMAT.md` é ortogonal (contrato de juízes) e fica intocado.

## 3. Open questions for the planner

Nenhuma trava conceitual restante. Pontos que viram ramos do plan-phase mas não bloqueiam:

- **Ordem de migração** — todas as 5 skills num único commit ou uma-por-vez? (Plan-phase decide; ambas viáveis.)
- **Critério de aceite operacional** — como provar que a migração funcionou? Sugestão: rodar `polir-flow-smoke.sh` (que já valida o fluxo end-to-end via `dispatch-agent.sh` e mensagens de hint) sem regressão, e checar manualmente que `/engineering:hspec-grill` resolve direto na skill após o delete.
- **Limpeza opcional** — após migração, vale revisitar a description das skills resultantes para ver se a redação action-style ficou tão sucinta quanto a do GSD ou ainda carrega gordura herdada do command file.

## 4. Anti-scope (explicitamente fora)

- **Mexer em `hspec-archive`** — fica como está (command), por decisão #4.
- **Mexer em `plugins/engineering/skills/shared/VERDICT-FORMAT.md`** — ortogonal.
- **Reescrever as ~20 strings `/engineering:hspec-*` no codebase** — não são necessárias; o slash continua resolvendo.
- **Tocar nos scripts `plugins/engineering/scripts/*.sh`** — `hspec-state.sh`, `add-decision.sh`, `archive-task.sh`, `dispatch-agent.sh`, `extract-plan.sh` ficam intocados; a lógica de gating é absorvida pelas skills via chamada aos scripts, não por edição deles.
- **Refatorar os agents em `plugins/engineering/agents/`** — fora de escopo (são chamados pelas skills, não duplicados em commands).
- **Estabelecer regra geral para futuras skills do plugin** — embora a heurística "esse seria o jeito que o GSD faria?" tenha sido travada, sua aplicação a casos hipotéticos futuros é trabalho do momento em que surgirem, não desta task.
