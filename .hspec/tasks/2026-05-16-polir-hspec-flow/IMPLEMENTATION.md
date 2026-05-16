# IMPLEMENTATION: polir-hspec-flow

## Resumo

11 tasks planejadas, executadas em 4 waves de dependência. 9 commits no histórico (T-08 consolidado em T-07; ver desvio abaixo).

## Waves

| Wave | Tasks | Commits |
|------|-------|---------|
| 1 | T-01, T-02, T-03, T-06, T-07, T-08 | 5 (T-08 bundled into T-07) |
| 2 | T-04, T-09, T-10 | 3 |
| 3 | T-05 | 1 |
| 4 | T-11 | 1 |

## Commit range

`a185ec5..246bc10` (9 commits com prefixo `[hspec/2026-05-16-polir-hspec-flow]`).

Por task:

- T-01 → `a185ec5` — `.hspec/config.json` default + `read_profile` helper.
- T-02 → `4ba2b4f` — `hspec-state.sh`: hint canônico `/clear + próximo command` via `emit_next_step_hint`.
- T-03 → `65afc1d` — Remove `Status:` do template `TASK.md`.
- T-06 → `4aa154d` — `model_tier` no frontmatter de 7 agents + 5 skills.
- T-07 (+ T-08 content) → `1c024e8` — Rename `implementation.md` → `IMPLEMENTATION.md` (forward-only).
- T-04 → `47ee1a8` — Wrapper `dispatch-agent.sh` com tabela `profile×tier→model` + log canônico.
- T-09 → `f161c18` — `debriefing-narrative-judge`: rejeita DEBRIEFING com itens da deny-list.
- T-10 → `4a323eb` — `hspec-new-task`: bootstrap `.hspec/config.json` se ausente.
- T-05 → `e0865d0` — Integra `dispatch-agent.sh` nos 6 commands hspec.
- T-11 → `246bc10` — Smoke test end-to-end (`polir-flow-smoke.sh`).

## Desvios

### Minor: T-08 consolidado no commit de T-07

**Contexto.** T-07 (rename `implementation.md` → `IMPLEMENTATION.md`) e T-08 (deny-list em `DEBRIEFING-FORMAT.md`) tocavam o mesmo arquivo. Ambos rodaram em paralelo na wave 1; os Edits foram disjuntos (string replace vs. inserção de seção) e ambos sobreviveram no working tree. Ao stagear separadamente, o `git add` de T-07 já incluiu o conteúdo de T-08 — quando chegou a vez de T-08, não restavam mudanças.

**Verificação.** Conteúdo da deny-list está presente (`grep -ci "deny-list\|Proibido"` = 2). O smoke test T-11 sweep não exercita o DEBRIEFING-FORMAT diretamente, mas o T-09 (judge) referencia o arquivo como source of truth.

**Severidade.** Minor — semântica do plano preservada; impacto apenas no atom-per-task contract do `commit-task.sh`. Audit trail mantido via prefixo `[hspec/...]` em ambos commits.

### Minor: T-05 sem dispatch real em `hspec-archive.md`

**Contexto.** O critério "all 6 commands referenciam `dispatch-agent.sh`" foi atendido textualmente. Porém `hspec-archive` não despacha agent/skill — o executor escolheu documentar como Nota em vez de invocar o wrapper. Coerente com a realidade (archive é puro filesystem/state).

**Severidade.** Minor — preserva a regra "single dispatch path" sem forçar invocação artificial.

## Smoke test

`bash plugins/engineering/scripts/tests/polir-flow-smoke.sh` → exit 0, 5/5 cenários PASS:
1. dispatch sem config → balanced.
2. dispatch com `profile=power` → log + model corretos.
3. `transition` emite hint canônico com `/clear`.
4. `assert` em estado errado emite hint canônico.
5. Sweep `model_tier` em 12 arquivos (agents + skills) — todos válidos.

## Cobertura das 7 decisões locked

- **#1 DEBRIEFING contract** — T-08 (deny-list) + T-09 (judge enforcement).
- **#2 model_tier nomenclatura** — T-06 (frontmatter) + T-04 (tabela).
- **#3 Single dispatch path** — T-04 (wrapper) + T-05 (integração).
- **#4 Profile mutável sem comando** — T-01 (config) + T-10 (bootstrap).
- **#5 state.json é o oráculo** — T-03 (remove Status do TASK.md).
- **#6 Forward-only rename** — T-07 (IMPLEMENTATION.md).
- **#7 Frase canônica de próximo passo** — T-02 (`emit_next_step_hint`).
