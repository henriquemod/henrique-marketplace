# AUDIT: 2026-05-16-hspec-ship-pr-stage

**Audited:** 2026-05-16
**Status:** audited
**Commits:** 14 (range: `36de1a7..821607e`)

## 1. Intent

> Minha hspec spec framwork (totalmente insperada no GSD, mais info im ~/.claude) chegou em um ponto onde preciso fazer algo que o gsd não faz... parte do fluxo de engenharia é abrir o PR, quando fazemos uma task ela, em ultima analise, se tornara um PR. Disso isso precisamos agora comportar essa etapa do framework, quando terminamos a auditoria da atividade e confirmamos sua aprovação, tecnicamente não existe nada a ser feito alem de passar ela para frente em forma de PR.

**Goal (agent interpretation):** estender o hspec com uma etapa pós-audit que transforma a task aprovada em PR — desenhar onde a etapa se encaixa no state machine, decidir que artefatos compõem o body, e entregar a skill correspondente. `branch-to-pr` serve como referência conceitual; integração Jira fica fora.

**Scope (TASK.md):**
- In: desenho do estado, conteúdo do PR body a partir dos artefatos, implementação da skill, estudo de `branch-to-pr` + pattern GSD.
- Out: integração Jira/ticket runtime, reuso direto da skill `branch-to-pr`.

## 2. Grill phase

**Decisions locked:** 6 (decisions.json #1–#6, `phase=grill`)

- **#1** — Novo estado `shipped` entre `audited` e `archived`. Forçado por dependência física (archive move a pasta cujos artefatos compõem o PR body).
- **#2** — PR body por script determinístico + template-do-repo-vence + sentinelas `<!-- HSPEC:FILL ... -->` para slots de prosa.
- **#3** — Fallback de 5 seções fixas quando não há template (Summary, Changes, Key Decisions filtrando `phase != "grill"`, Verification, Trace).
- **#4** — Bloco de plumbing: título sem menção ao framework (~70 chars), idioma detectado, ready-por-default, base via `gh repo view`, auto-push, preview via AskUserQuestion, pre-flight (working tree limpo + branch != base + `gh auth` + state == audited).
- **#5** — Idempotência por `gh pr list --head <branch>`; adopta PR pré-existente; persiste `pr_url` em `state.json`; falha em `gh pr create` não transiciona.
- **#6** — Carrega-campo-zero-código para Jira: `ticket` opcional no state.json, slot textual no header, prefixo opcional via config. Sem chamada de API.

**Glossary deltas (CONTEXT.md):** sem mudanças (nenhum CONTEXT.md tocado).

**ADRs created:** nenhum.

**Open-for-planner items deferred:** 8 itens (ver FINDINGS.md §3) — estrutura da skill, formato dos sentinelas, heurística de idioma, shape do state.json pós-ship, update do enum `hspec-state.sh`, update do `hspec-archive`, pre-flight concretos, preview de body longo. Todos resolvidos no plano.

## 3. Planning phase

**Decisions locked:** 0 (`phase=planning` vazio — todas as decisões pré-existentes foram travadas no grill; planner apenas as resolveu mecanicamente).

**Plan mode:** single-plan (13 tasks).

**Iterations to PASS:** 2 (de 3 máximo).

- **iter-1:** alignment PASS, feasibility REVISE — `extract-plan.sh` quebrou em XML mal-formado num bloco `<task>` (caractere não-escapado dentro de atributo/CDATA na linha 4, coluna 239). Plano regenerado envolvendo descrições em `CDATA` para validar.
- **iter-2:** alignment PASS, feasibility PASS — loop encerrou.

**Open-for-planner items resolved vs. still open:** todos 8 resolvidos (mapeados em tasks T-01..T-13). Nenhum still open.

## 4. Implementation phase

**Decisions locked:** 4 (decisions.json #7–#10, `phase=implementation` — todas deviations).

**Waves executed:** 5 (+ wave 0 = planning snapshot).

| Wave | Tasks | Commits |
|------|-------|---------|
| 0 | — | `36de1a7` (planning snapshot) |
| 1 | T-01, T-03, T-05 | `c31218b`, `ea5d63f`, `641ccd1` |
| 2 | T-02, T-04, T-06, T-08, T-10, T-12 | `4dc4ea6`, `6897e4a`, `0ea62d7`, `09f4252`, `ab5d830`, `1663cb9` |
| 3 | T-07, T-09 | `1516812`, `0eeca72` |
| 4 | T-11 | `ac33cd7` |
| 5 | T-13 | — (verification-only, ver #10) |

Final wave commit: `821607e` (IMPLEMENTATION.md + deviations consolidadas).

**Verifier findings:**

- **T-08 / Decision #7** — verification (1) inalcançável para esta task meta-referencial: rule (d) do `build-pr-title.sh` rejeita títulos contendo `hspec`/`framework`, mas o Goal desta task contém ambos. Script correto; cenário de verificação que era impossível pro slug. Classificação: minor.
- **T-12 / Decision #8** — caminho do plano (`skills/hspec-archive/SKILL.md`) divergia da realidade (`commands/hspec-archive.md`, cf. commit `7e63d86`). Editou o caminho real. Classificação: minor.
- **T-07 / Decision #9** — verification (3) com `grep -ci hspec` retornou 46 matches, mas todos vindos de conteúdo interpolado inevitável (sentinela `HSPEC:FILL`, branch `feat/hspec`, paths `.hspec/...` do diff stat, texto de decisões que cita o framework). Script em si não emite boilerplate. Classificação: minor.
- **T-13 / Decision #10** — task verification-only; nada a escrever. Tree pós-T-11 já satisfaz contrato de surface (skill dir + SKILL.md, `next-command audited → hspec-ship`, sem wrapper em `commands/`). Sem commit dedicado. Classificação: minor.

Nenhum deviation **major**; nenhuma wave halt'ou; nenhum input do usuário pedido durante execução.

**Commits:**

```
821607e IMPLEMENTATION complete — wave summary + deviation decisions
ac33cd7 T-11 — hspec-ship SKILL.md orchestration
0eeca72 T-09 — --ticket flag in hspec-new-task bootstrap
1516812 T-07 — build-pr-body.sh (template detection + 5-section fallback + deterministic slots)
1663cb9 T-12 — hspec-archive accepts shipped + audited entry states
ab5d830 T-10 — hspec-ship-preflight.sh
09f4252 T-08 — build-pr-title.sh
0ea62d7 T-06 — PR-BODY-FORMAT.md (5-section fallback)
6897e4a T-04 — detect-pr-language.sh
4dc4ea6 T-02 — set-ship-fields helper
641ccd1 T-05 — sentinel registry for HSPEC:FILL slots
ea5d63f T-03 — hspec-config helper (language + ticket_prefix)
c31218b T-01 — extend state machine with shipped
36de1a7 planning artifacts — TASK, FINDINGS, decisions, plan
```

## 5. Causal trace

- `plugins/engineering/scripts/hspec-state.sh` (state enum + transitions + `set_ship_fields` helper) → T-01 + T-02 → grill decisions #1, #5 → intent ("desenhar onde a etapa se encaixa no state machine").
- `plugins/engineering/scripts/hspec-config.sh` → T-03 → grill decisions #4 (language override) + #6 (ticket prefix) → intent ("preparar pra futura integração Jira sem fazer trabalho agora").
- `plugins/engineering/scripts/detect-pr-language.sh` → T-04 → grill decision #4 (idioma detectado, fallback en) → intent (PR body em idioma certo).
- `plugins/engineering/skills/hspec-ship/SENTINELS.md` → T-05 → grill decision #2 (LLM só toca slots marcados) → intent (PR body determinístico).
- `plugins/engineering/skills/hspec-ship/PR-BODY-FORMAT.md` → T-06 → grill decision #3 (5 seções fixas, filtro `phase != "grill"`) → intent (artefatos hspec viram body).
- `plugins/engineering/scripts/build-pr-body.sh` → T-07 (+ deviation #9) → grill decisions #2 + #3 + #4 → intent (geração determinística do body).
- `plugins/engineering/scripts/build-pr-title.sh` → T-08 (+ deviation #7) → grill decisions #4 (título sem framework) + #6 (prefixo de ticket) → intent (publicar PR sem vazar a ferramenta).
- `plugins/engineering/skills/hspec-new-task/SKILL.md` (`--ticket`) → T-09 → grill decision #6 → intent (ponto de extensão Jira).
- `plugins/engineering/scripts/hspec-ship-preflight.sh` → T-10 → grill decision #4 (pre-flight) → intent (proteger ação irreversível).
- `plugins/engineering/skills/hspec-ship/SKILL.md` → T-11 → grill decisions #2, #4, #5 → intent (entregar a skill/comando).
- `plugins/engineering/commands/hspec-archive.md` (aceita `shipped` + `audited`) → T-12 (+ deviation #8 corrigindo path) → grill decision #1 (archive precisa rodar depois) → intent (ciclo de vida hspec coerente).
- Surface contract `/engineering:hspec-ship` (resolução automática sem wrapper) → T-13 (verification-only, ver #10) → grill decision #1 (mapeamento `audited → hspec-ship`) → intent ("um estado = um próximo comando").

**Chain breaks identified:** 1

- **Code without decision** — `.hspec/config.json` foi criado/modificado no diff stat (1 linha). Não há task no plano que mande criar esse arquivo; foi byproduct da execução do `hspec-config.sh` (que cria `.hspec/config.json` vazio se ausente). Inofensivo — comportamento documentado no T-03 (`creating it empty if missing`), mas o arquivo em si não traceia para uma decisão explícita de "commitar config vazio". Vale flag em revisão pra confirmar se o repo deveria carregar esse stub ou se `.hspec/config.json` deveria estar no `.gitignore`.

Nenhum *Intent unfulfilled* — todos os bullets de scope foram entregues. Nenhum *Decision unimplemented* — as 10 decisões traceam para código ou para a ausência deliberada dele (#6 explicitamente "zero código de integração"). Nenhum *Plan task without code* — T-13 é o caso-fronteira mas foi declarado verification-only no Decision #10.

## 6. Debrief summary

A task entregou exatamente o que o Goal pediu: um novo estado `shipped`, uma skill `hspec-ship`, e a infraestrutura determinística (scripts de body, título, idioma, preflight, sentinelas, config) que transforma os artefatos da pasta `.hspec/tasks/<slug>/` num PR pronto pra revisão — sem vazar a existência do framework no PR resultante. O design preservou o invariante "um estado = um próximo comando" e abriu um ponto de extensão para Jira sem custo de integração.

A fricção real apareceu na natureza meta-referencial desta task: as três deviations #7, #8 e #9 são todas consequência do fato de estarmos *implementando* a superfície que proíbe a palavra `hspec` no PR — naturalmente o próprio código, paths e branch name disparam os guards. Decision #10 (T-13 sem commit) é também sintoma disso: o cleanup recente que removeu wrappers em `commands/` tornou T-13 redundante mas o plano foi escrito antes da consequência ficar óbvia. Nenhum deviation foi major; nenhuma decisão de grill precisou ser revista durante implementação.

A única lição de processo é que tasks meta (que modificam o próprio hspec) precisam aceitar que seus próprios verifications vão bater no self-reference — vale documentar isso como caveat conhecido em vez de tratar como ruído. Para o leitor do PR (`DEBRIEFING.md` em pt-BR, vizinho deste arquivo), o que importa é o desenho do `shipped`, a escolha por geração determinística, e a estratégia de "carrega campo, zero código" para Jira.
