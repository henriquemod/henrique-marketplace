# AUDIT: 2026-05-16-polir-hspec-flow

**Audited:** 2026-05-16
**Status:** audited
**Commits:** 11 (range: 2c58d9e..3488620)

## 1. Intent

**Raw Intent (TASK.md, verbatim):**

> I want to give a polish in this hspec flow, i just made my first task and archived at @.hspec/tasks/archived/2026-05-16-revisar-engineering-plugin/ , few things got my attention, the debreafing was still too revealing, i was not sure wich LLM were running the sugabents in any of the phases of the framework, lets see how GSD (~/.claude/) aproaches this, i know it asks wich LLM profile to choose, usually i go in `balanced`, and then kind of dinamicly determine wich LLM a subagent will use, other thing, eventought the task is finised, the @.hspec/tasks/archived/2026-05-16-revisar-engineering-plugin/TASK.md still has initialized status, indicating we dindt pay atention on the proper state sync, implementation.md in lowercase while the rest of the md files uses uppercase, at the implementation plan, when finished the agent asked to archive the task instead of suggesting the archive command, not only that but in gsd the suggested next command always have a previous instruction ot do a clean before the suggested command

**Goal summary:** polir o framework hspec após o primeiro uso real, atacando cinco rugosidades — (1) DEBRIEFING revelador demais; (2) ausência de visibilidade de LLM por subagent (inspirar em `balanced` do GSD); (3) state.json desincronizado do TASK.md; (4) inconsistência de case (`implementation.md`); (5) UX de próximo passo (sugerir comando concreto + `/clear`).

**Scope:** in/out deixados como "a definir durante o grill" no TASK.md — definidos via decisões #1–#7 e FINDINGS §2.

## 2. Grill phase

**Decisions locked:** 7 (see `decisions.json`, phase=grill)

- **#1**: DEBRIEFING.md é estritamente defesa de PR — proíbe contagem de commits/phases, narrativa cronológica de execução, menção a iterações de judges, telemetria do hspec. Seção "Se perguntarem" permanece.
- **#2**: Tiers de LLM por subagent herdam nomenclatura GSD (`opus`/`sonnet`/`haiku`), sem indireção semântica própria.
- **#3**: Profile em `.hspec/config.json` (`balanced`/`power`/`fast`); cada dispatch loga em stderr `[hspec] dispatching <agent> (<model>, profile=<profile>)`.
- **#4**: Profile é preferência de execução mutável — editar `config.json` direto vale, sem comando dedicado nem migração.
- **#5**: Eliminar campo `Status` do header do TASK.md — `state.json` é o oráculo único.
- **#6**: Renomear `implementation.md` → `IMPLEMENTATION.md`; todos os artefatos canônicos da task ficam UPPER.md.
- **#7**: Template único centralizado no `hspec-state.sh` para sugestão de próximo passo: `Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-<próximo>.`.

**Glossary deltas (CONTEXT.md):** no changes (não foi editado nesta task — termos `profile`, `model_tier`, `dispatch wrapper` introduzidos via decisões #2/#3/#4 e referenciáveis via `decisions.json`).

**ADRs created:** no ADRs created.

**Open-for-planner items deferred:** 5 (see FINDINGS.md §3 — local de emissão do log, mecanismo `model_tier` no frontmatter, migração de tasks archived, edição do FORMAT vs. agent file, template de mensagem do `hspec-state.sh transition`).

## 3. Planning phase

**Decisions locked:** 0 (planning phase did not capture new decisions in `decisions.json` — all 7 decisões são `phase=grill`).

**Plan mode:** single-plan (per `plan.md` frontmatter `mode: single-phase`).

**Iterations to PASS:** 2 (per `plan.md` frontmatter `iteration: 2`; ver `plan-reviews/iter-1/` e `plan-reviews/iter-2/`).

**Open-for-planner items resolved vs. still open:**

| Item (FINDINGS §3) | Resolução em plan.md |
|---|---|
| Onde o log de dispatch é emitido | Wrapper `dispatch-agent.sh` (T-04); commands chamam o wrapper (T-05). |
| Como subagents declaram `model_tier` | Campo YAML `model_tier:` no frontmatter (T-06). |
| Migração de tasks archived com `implementation.md` | Forward-only: archived permanece intocado (T-07). |
| `DEBRIEFING-FORMAT.md` vs. `debriefing-narrative-judge` | Edita o FORMAT (deny-list, T-08) + judge referencia FORMAT como source of truth (T-09). |
| Template em `hspec-state.sh transition` | `emit_next_step_hint` centralizado (T-02). |

Todos resolvidos no plano; nenhum item ficou aberto para implementação.

## 4. Implementation phase

**Decisions locked:** 0 explicitamente capturadas em `decisions.json` (`phase=implementation`); 2 desvios `Minor` recorded em `IMPLEMENTATION.md` (T-08 bundled em T-07; T-05 não despacha em `hspec-archive.md` por ausência de subagent real).

**Waves executed:** 4 (per `IMPLEMENTATION.md`).

| Wave | Tasks | Notas |
|---|---|---|
| 1 | T-01, T-02, T-03, T-06, T-07, T-08 | 5 commits (T-08 bundled em T-07). |
| 2 | T-04, T-09, T-10 | 3 commits; depende de T-01/T-08. |
| 3 | T-05 | 1 commit; depende de T-04. |
| 4 | T-11 | 1 commit; smoke test integrado. |

**Verifier findings:**

- **T-07 + T-08 bundled (Minor):** Ambos rodaram em paralelo na wave 1 e tocaram `DEBRIEFING-FORMAT.md`. Edits disjuntos (rename string vs. inserção de deny-list) sobreviveram no working tree; `git add` de T-07 já incluiu o conteúdo de T-08 — quando chegou a vez de T-08, não restavam mudanças. Conteúdo da deny-list verificado presente (`grep -ci "deny-list\|Proibido"` = 2).
- **T-05 sem dispatch real em `hspec-archive.md` (Minor):** O command foi documentado com Nota sobre não despachar agent — coerente com `hspec-archive` ser puro filesystem/state. Critério "all 6 commands referenciam `dispatch-agent.sh`" atendido textualmente.

Ambos foram Minor — sem paradas para input do usuário.

**Commits** (`git log --oneline --grep="^\[hspec/2026-05-16-polir-hspec-flow\]"`):

```
3488620 IMPLEMENTATION.md + state.json → implemented
246bc10 T-11 — smoke test: dispatch log + state hints + model_tier sweep
e0865d0 T-05 — integrate dispatch-agent.sh wrapper into all hspec commands
4a323eb T-10 — hspec-new-task: bootstrap .hspec/config.json if absent
f161c18 T-09 — debriefing-narrative-judge: reject DEBRIEFING containing deny-list items
47ee1a8 T-04 — dispatch-agent.sh wrapper
1c024e8 T-07 — rename implementation.md → IMPLEMENTATION.md
4aa154d T-06 — declare model_tier in frontmatter
65afc1d T-03 — remove Status field from TASK.md
4ba2b4f T-02 — hspec-state.sh: canonical hint
a185ec5 T-01 — .hspec/config.json default
2c58d9e checkpoint: planned state
```

## 5. Causal trace

| Code | Plan task | Planning open-item | Grill decision | Intent rugosidade |
|---|---|---|---|---|
| `.hspec/config.json`, `plugins/engineering/scripts/lib/hspec_common.sh` (`read_profile`) | T-01 | — | #3, #4 | rugosidade-2 (visibilidade de LLM) |
| `plugins/engineering/scripts/hspec-state.sh` (`emit_next_step_hint`) | T-02 | template `transition` | #7 | rugosidade-5 (UX próximo passo) |
| `plugins/engineering/skills/hspec-new-task/SKILL.md` (template TASK.md sem `Status:`) | T-03 | — | #5 | rugosidade-3 (state.json desincronizado) |
| `plugins/engineering/scripts/dispatch-agent.sh` (tabela `profile×tier→model` + log canônico) | T-04 | local do log de dispatch | #2, #3 | rugosidade-2 |
| 6 commands em `plugins/engineering/commands/hspec-*.md` (chamam wrapper) | T-05 | local do log de dispatch | #3 | rugosidade-2 |
| Frontmatter de 7 agents + 5 skills (`model_tier:`) | T-06 | mecanismo de declaração de tier | #2 | rugosidade-2 |
| Rename `implementation.md` → `IMPLEMENTATION.md` em consumers (forward-only) | T-07 | migração de archived | #6 | rugosidade-4 (case) |
| `DEBRIEFING-FORMAT.md` (seção "Proibido (deny-list)") | T-08 (bundled em T-07 commit) | FORMAT vs. judge | #1 | rugosidade-1 (DEBRIEFING revelador) |
| `plugins/engineering/agents/debriefing-narrative-judge.md` (regra de rejeição + ref ao FORMAT) | T-09 | FORMAT vs. judge | #1 | rugosidade-1 |
| `plugins/engineering/skills/hspec-new-task/SKILL.md` (bootstrap `config.json`) | T-10 | — | #3, #4 | rugosidade-2 |
| `plugins/engineering/scripts/tests/polir-flow-smoke.sh` (5 cenários) | T-11 | — | #2, #3, #5, #7 | verificação integrada |

**Chain breaks identified:** 1

- **Code without separate commit (T-08):** A edição da deny-list em `DEBRIEFING-FORMAT.md` foi entregue no commit `1c024e8` (T-07) em vez de um commit dedicado de T-08. O conteúdo do código rastreia limpo (decisão #1 → T-08 → arquivo editado), mas o atom-per-task contract do `commit-task.sh` foi violado. Já categorizado em `IMPLEMENTATION.md` como Minor — registrado aqui sob a categoria *Plan task without code* (T-08 não produziu diff próprio porque o diff vivia no commit anterior).

Nenhum item de intent ficou sem tradução em código; nenhum arquivo mudou fora do escopo das 7 decisões.

## 6. Debrief summary

Entregamos as 5 rugosidades originais com 7 decisões locked e 11 commits limpos sob o prefixo `[hspec/2026-05-16-polir-hspec-flow]`. O eixo de maior alcance foi a convergência com GSD: `model_tier` no frontmatter de todos os agents/skills, profile mutável em `.hspec/config.json`, wrapper `dispatch-agent.sh` com tabela `profile×tier→model` num único lugar, log canônico em stderr (`[hspec] dispatching <agent> (<model>, profile=<profile>)`) — resolvendo a queixa central de "não sabia qual LLM rodou cada subagent" sem inventar vocabulário próprio.

A surpresa do percurso foi a sobreposição entre T-07 e T-08 — duas tasks tocaram `DEBRIEFING-FORMAT.md` em paralelo na wave 1 e o staging acabou bundlando o conteúdo no commit de T-07. É um Minor (semântica preservada, deny-list verificada), mas expõe que o `commit-task.sh` não tem guarda contra cross-task content em waves paralelas tocando o mesmo arquivo. Possível seed para uma task futura: detectar quando uma task no manifest declara `files_to_touch` que já apareceram em outro commit da mesma wave.

O segundo aprendizado é cosmético-mas-real: o critério "all 6 commands referenciam `dispatch-agent.sh`" foi atendido em T-05 mesmo onde não fazia sentido despachar (em `hspec-archive.md`, que não invoca subagent). Documentamos como Nota; vale guardar o pattern de "critério textual ≠ critério semântico" para revisões de plan-vs-code-verifier futuras.

O hspec sai desta task mais convergente com o GSD, mais auto-consistente (UPPER.md em todos os artefatos, single source of truth no `hspec-state.sh` e no `dispatch-agent.sh`) e com um judge de DEBRIEFING que enxerga telemetria de processo como violação explícita. Bridge para `DEBRIEFING.md` (pt-BR) abaixo.
