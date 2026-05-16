# AUDIT: 2026-05-16-skills-to-commands

**Audited:** 2026-05-16
**Status:** audited
**Commits:** 9 (range: 9def0f4..13af0de)

## 1. Intent

> o plugin engineering hoje basicamente é meu framework, ele é fortemente insperado no GSD porem com uma abordagem um pouco mais simples, dito isso, vejo que acabei ficando com algumas skills e alguns camandos, o analisar melhor os arquivos do GSD (olhe ~/.claude que vc ver esses arquivos também) notei que eles utilizam apenas comandos, o que de certa forma é uma forma inteligente de lidar com a situaçãõ ao meu ver, isso evita ativações de uma determinada skill so pq o agente analisou o contexto da conversa e achou pertinente ativar ela, é possivel fazer isso nesse projeto também?

**Goal (agent-interpreted):** reestruturar o plugin `engineering` para seguir o padrão GSD na ponta de entrada, reduzindo risco de auto-ativação por inferência de contexto.

**Scope (per TASK.md):** in/out a definir no grill — efetivamente preenchido pelas decisões #2 e #4 (skill-only para os 5 fluxos com state-gating; `hspec-archive` permanece command).

## 2. Grill phase

**Decisions locked:** 5 (see `decisions.json`, phase=grill)

- #1: motivação é risco preventivo + alinhamento filosófico com GSD — usuário ainda não viu o sintoma no hspec mas já observou em outros plugins.
- #2: skill-only para os 5 fluxos hspec, com gating absorvido pela skill — derruba a premissa inicial de "GSD é command-only" e abraça o padrão real (sem duplicação entre superfícies).
- #3: tie-breaker operacional "esse seria o jeito que o GSD faria?" — princípio para decisões ambíguas, futuras inclusive.
- #4: `hspec-archive` fica como command — one-shot, ortogonal à state machine, alinhado com `commit`/`open_pr` do GSD.
- #5: localização do gating é inline no topo de cada SKILL.md — auto-contido, sem `shared/`, sem mover lógica pra `hspec-state.sh`.

**Glossary deltas (CONTEXT.md):** no changes.

**ADRs created:** no ADRs created.

**Open-for-planner items deferred:** 3 — ordem de migração, critério de aceite operacional (smoke + slash-resolution), limpeza opcional pós-migração das descriptions. Ver FINDINGS.md §3.

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, phase=planning)

**Plan mode:** single-plan.

**Iterations to PASS:** 2 (of max 3).

- Iter-1: alignment=PASS, feasibility=REVISE — `extract-plan.sh` falhou com exit 2 por XML mal-formado em um `<task>` block (não well-formed em linha 3, col 245). Regeneração para iter-2 corrigiu a sintaxe XML.
- Iter-2: alignment=PASS, feasibility=PASS — plano aprovado por ambos os juízes.

**Open-for-planner items resolved vs. still open:**

| Item | Resolução |
|---|---|
| Ordem de migração | Resolvido — uma task por skill (T-01..T-05) seguidas de delete em massa (T-06), commits atômicos por task. |
| Critério de aceite operacional | Resolvido — T-07 roda `polir-flow-smoke.sh` + check manual de slash-resolution. |
| Limpeza opcional das descriptions | Endereçado no enunciado de cada task de absorção: copia description do command para a skill *só se* for mais action-oriented que a atual. |

## 4. Implementation phase

**Decisions locked:** 0 (see `decisions.json`, phase=implementation)

**Waves executed:** 3.

| Wave | Tasks | Subagent |
|---|---|---|
| 1 | T-01, T-02, T-03, T-04, T-05 | executor por task |
| 2 | T-06 | executor |
| 3 | T-07 | executor |

**Verifier findings:** sem deviations registradas — nenhum minor auto-recorded, nenhum major escalado para o usuário.

**Commits:**

```
13af0de IMPLEMENTATION complete — state → implemented
9e449a3 T-07 — smoke test passes + slash-resolution confirmed
7e63d86 T-06 — delete five hspec command-wrappers (keep hspec-archive)
9b8709f T-05 — absorb hspec-new-task bootstrap into skill
cf51b86 T-04 — absorb hspec-audit state-gating into skill
eef8d11 T-03 — absorb hspec-implement-plan state-gating into skill
10c4160 T-02 — absorb hspec-create-plan state-gating into skill
8dc0aec T-01 — absorb hspec-grill state-gating into skill
9def0f4 planning artifacts (TASK, FINDINGS, decisions, plan)
```

## 5. Causal trace

- `plugins/engineering/skills/hspec-grill/SKILL.md` (+61 linhas, nova seção "Pre-conditions and state transitions") → task T-01 → decisão grill #2 (skill-only) + #5 (gating inline no topo) → intent "reduzir auto-ativação adotando o padrão GSD".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` (+38) → task T-02 → decisões #2 + #5 → intent.
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (+39) → task T-03 → decisões #2 + #5 → intent.
- `plugins/engineering/skills/hspec-audit/SKILL.md` (+17) → task T-04 → decisões #2 + #5 → intent.
- `plugins/engineering/skills/hspec-new-task/SKILL.md` (+45) → task T-05 → decisões #2 + #5 → intent (bootstrap absorvido em vez de assert porque é entry point).
- Deleção de `plugins/engineering/commands/hspec-{grill,create-plan,implement-plan,audit,new-task}.md` (−247) → task T-06 → decisão #2 (colapsar duplicação) → intent.
- Preservação de `plugins/engineering/commands/hspec-archive.md` → não-mudança rastreada à decisão #4 → intent (manter o que é one-shot fora da state machine).
- `IMPLEMENTATION.md` (+43, registro do smoke + slash-resolution) → task T-07 → critério de aceite operacional aberto em FINDINGS.md §3 → intent.

**Chain breaks identified:** 0

*Nenhum chain break identificado.* Todo arquivo modificado rastreia a uma task do plano, que rastreia a uma decisão lockada, que responde ao intent. Itens de anti-scope em FINDINGS.md §4 (scripts `hspec-state.sh`, agents, refs `/engineering:hspec-*` espalhadas, `VERDICT-FORMAT.md`) permaneceram intocados como previsto.

## 6. Debrief summary

A entrega colapsou a duplicação entre commands e skills para as cinco fases com state-gating do hspec, deixando a superfície de entrada com cinco skills auto-contidas mais um único command (`hspec-archive`) para a operação one-shot que não tem ciclo. O atalho `/engineering:hspec-*` continua resolvendo bit-a-bit, agora direto na skill, então nenhuma das mensagens de hint espalhadas no codebase precisou ser reescrita.

A surpresa do grill foi descobrir, por auditoria empírica em `~/.claude/`, que a premissa inicial ("GSD é command-only") estava errada — GSD tem 78 skills e 14 commands. A filosofia real é "sem duplicação entre superfícies", e essa releitura é o que destravou o desenho da task. A heurística "esse seria o jeito que o GSD faria?" (decisão #3) foi capturada como princípio operacional para decisões ambíguas futuras dentro do plugin.

Lições para próximas tasks: (a) auditar a premissa antes de aceitá-la — o grill validou a base empírica do framework de inspiração e mudou o alvo; (b) quando há gating de fase, gating mora *junto* da skill, não num shared/ nem no shell script — preservar auto-contenção é parte do que torna o padrão GSD legível.
