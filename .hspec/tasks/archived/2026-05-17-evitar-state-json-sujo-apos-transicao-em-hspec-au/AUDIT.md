# AUDIT: 2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au

**Audited:** 2026-05-17
**Status:** audited
**Commits:** 11 (range: b106db0..e3cc1fd)

## 1. Intent

> I am facing an issue in the hspec, i feel that i most related to the @plugins/engineering/scripts/assert-clean-tree.sh, something in my flow are making the agent doesnt comment the state.json and it is making the branch dirty and making errors, see the chat history to get more context

Goal: fechar a brecha em que a transição de estado feita **depois** do `commit-task.sh` terminal deixa `.hspec/tasks/<slug>/state.json` modificado fora de qualquer commit, fazendo `assert-clean-tree.sh` falhar em etapas downstream. Correção esperada: reordenar as chamadas dentro dos SKILL.md, mantendo `assert-clean-tree.sh` intacto como canário.

Scope (TASK.md): hspec-audit, hspec-ship SKILL.md como targets primários; assert-clean-tree.sh, commit-task.sh e hspec-state.sh explicitamente out-of-scope.

## 2. Grill phase

**Decisions locked:** 3 (see decisions.json, phase=grill)

- #1: padrão D1 — transition `--to <next>` ANTES do `commit-task.sh` em todos os stages com commit terminal; `state.json` staged junto dos artefatos. Atômico, mantém `assert-clean-tree.sh` inalterado.
- #2: hspec-ship é gap consciente — não ganha commit terminal nesta task; dirt de `set-ship-fields` + `--to shipped` fica para o próximo skill absorver.
- #3: archive commit precisa de `git add` EXPLÍCITO do per-task `state.json` após `git mv`, porque rename preserva modificações unstaged. Contrapartida de D2.

**Glossary deltas (CONTEXT.md):** nenhuma — task é refactor de fluxo, sem novos termos de domínio.

**ADRs created:** nenhum — decisões são locais a SKILL.md, não atravessam fronteiras arquiteturais.

**Open-for-planner items deferred:** 4 (FINDINGS.md §"Open for planner") — auditoria stage-a-stage de grill/create-plan/implement-plan; confirmação de standalone hspec-archive; lint estático de regressão (explicitamente NÃO vira task); forma idiomática de `git add` per-task state.json.

## 3. Planning phase

**Decisions locked:** 0 (see decisions.json, phase=planning) — `*Nenhuma decisão registrada na fase de planejamento.*`

**Plan mode:** single-plan

**Iterations to PASS:** 2 (de 3) — iter-1 levantou gap sobre cobertura do standalone hspec-archive (plan-alignment-judge); iter-2 endereçou via T-08 (nota documental em `hspec-archive.md` justificando por que D3 não se aplica mecanicamente ao standalone).

**Open-for-planner items resolved vs. still open:**
- Resolvidos: auditoria de grill (T-03), create-plan (T-04), implement-plan (T-05); standalone archive (T-08).
- Ainda abertos: lint estático de regressão — explicitamente fora de escopo.

## 4. Implementation phase

**Decisions locked:** 0 (see decisions.json, phase=implementation) — `*Nenhum desvio durante a execução.*`

**Waves executed:** 2
- Wave 1 (T-01..T-06 + T-08): executada sequencialmente em lane única sem worktree por escolha do usuário (T-01/T-02 colidem no mesmo arquivo; demais são doc-edits curtos). Subagent: executor sequencial inline.
- Wave 2 (T-07): gate de verificação inline via `grep -n` — sem commit próprio.

**Verifier findings:** nenhum desvio minor/major; todas as tasks passaram inline. T-07 documentado em IMPLEMENTATION.md com os números de linha verificados por skill.

**Commits:**
```
b106db0 refactor(hspec-lifecycle): transitionar status antes do commit terminal       # T-01
d7a8a10 refactor(hspec-lifecycle): stage explícito de state.json no archive           # T-02
392bf49 refactor(hspec-lifecycle): stage explícito de state.json na fase de entrevista # T-03
c6e12df refactor(hspec-lifecycle): transitionar planned antes do commit               # T-04
9f98bf5 refactor(hspec-lifecycle): commit terminal absorve IMPLEMENTATION.md          # T-05
08d0151 docs(hspec-lifecycle): documentar gap consciente em ship (D2)                 # T-06
707b0f6 docs(hspec-lifecycle): nota sobre D3 no standalone (sem commit)               # T-08
e3cc1fd chore(hspec-lifecycle): fechar implementação do plano                         # IMPLEMENTATION.md + transition --to implemented
```

## 5. Causal trace

- `plugins/engineering/skills/hspec-audit/SKILL.md` (Step 3 reordenado) → T-01 → D1 → intent "transição antes do commit terminal"
- `plugins/engineering/skills/hspec-audit/SKILL.md` (Step 5/B.3 com `git add` explícito) → T-02 → D3 → intent "archive absorve dirt herdada de ship"
- `plugins/engineering/skills/hspec-grill/SKILL.md` (Step 4 com `git add` explícito) → T-03 → D1 → intent (uniformidade)
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` (transition movida para dentro do Step 3) → T-04 → D1 → intent
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (novo commit terminal absorvendo IMPLEMENTATION.md + transition) → T-05 → D1 → intent
- `plugins/engineering/skills/hspec-ship/SKILL.md` (nota explícita do gap, sem mudança de comportamento) → T-06 → D2 → intent "documentar gap consciente"
- `plugins/engineering/commands/hspec-archive.md` (nota sobre standalone não comitar) → T-08 → D3 → FINDINGS open-for-planner #2
- `.hspec/tasks/<slug>/IMPLEMENTATION.md` → commit terminal `e3cc1fd` → T-05 design → D1

**Chain breaks identified:** 1

- **Decision unimplemented (intencional):** D2 explicitamente decide NÃO adicionar commit em hspec-ship. T-06 só documenta — não há código de comportamento ligado. Categoria: "decision was to *not* do something". Flagged here por transparência; não é defeito.

`assert-clean-tree.sh`, `commit-task.sh`, `hspec-state.sh` e `archive-task.sh` permanecem intactos — confirmado por inspeção do diff stat (não aparecem na lista).

## 6. Debrief summary

A task entregou exatamente o que o intent pedia: a brecha estava na ordem das chamadas dentro dos SKILL.md, não no `assert-clean-tree.sh`. A correção uniforme (D1) foi aplicada nos quatro stages com commit terminal próprio (grill, create-plan, implement-plan, audit), e o caso especial do archive recebeu o `git add` explícito previsto em D3. O gap consciente em ship (D2) ficou registrado em prosa, sem mudança de comportamento.

Surpresa de execução: o hspec-implement-plan **não** tinha commit terminal próprio — cada task commitava seu pedaço e `IMPLEMENTATION.md` + transição ficavam órfãos. T-05 introduziu o commit terminal análogo ao do audit, fechando uma simetria que o usuário e o planner não tinham visto na fase de grill.

Lição transferível: a invariante "transition antes do commit terminal" agora vale uniformemente em todo stage com commit próprio. Uma futura extensão do `hspec-archive` standalone com commit terminal precisa aplicar D3 também — a nota em T-08 deixa esse contrato visível para quem mexer no standalone depois.
