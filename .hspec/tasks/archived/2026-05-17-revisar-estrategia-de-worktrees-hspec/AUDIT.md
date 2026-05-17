# AUDIT: 2026-05-17-revisar-estrategia-de-worktrees-hspec

**Audited:** 2026-05-17
**Status:** audited
**Commits:** 16 (range: e7d8248..d2855e4)

## 1. Intent

> "Vamos fazer uma revisão de como funciona a implemtação atravez de worktrees, hoje eu ja notei alguns problemas, em especial na hora que o agente orquestrador tenta mergear a worktree de volta na branch, uma coisa que eu de fato notei foi, se eu tiver 2 worktrees, dai uma termina, e eh mergeada, quando a segunda termina e tenta mergear a arvore git mudou, i dai tem toda uma dor de cabecá, as vezes o agente sugere reletar a worktree e refazer o trabalho localmente, terrivel, desperdicio de tempo e tokens, para essa atividade eu recomendo uma boa analise da web para entender melhor as nuancias dessa estratedia e analisar minuciosamente como o GSD (arquivos disponiveis em ~/.claude/), framework que o hspec se inspira"

**Goal (agent interpretation):** Revisar criticamente a estratégia de merge-back de worktrees do hspec quando múltiplas worktrees rodam em paralelo, eliminando a sugestão tóxica "deletar worktree e refazer local", apoiada em pesquisa web e análise do GSD.

**Scope (TASK.md):** In/Out a definir durante o grill — travado posteriormente na decisão #5.

## 2. Grill phase

**Decisions locked:** 7 (see decisions.json, phase=grill)

- #1: Adotar `git merge --no-ff --no-edit` por worktree — cherry-pick não grava merge-base, falha contra alvo móvel; GSD usa merge --no-ff.
- #2: Pre-merge rebase obrigatório no executor com reporte estruturado de conflito — executor é o único com contexto fresco da task; sem self-recover destrutivo.
- #3: Manter `detect_intra_wave_overlap` intacto — com #1+#2, overlap detection vira otimização de paralelismo, não corretivo.
- #4: Importar guards GSD (a,b,c,d,f,g); pular (e) resurrection — guards baratos com failure modes documentados.
- #5: Escopo travado em mecanismo de merge-back + guards correspondentes — jj, files_to_touch tightening, hunk-level overlap ficam out.
- #6: Forward-only sem toggle `merge_strategy` — YAGNI; rollback via `git revert`; artifacts da task arquivada 2026-05-16 não são editados.
- #7: Abort wave imediato no orquestrador ao receber reporte de conflito — preserva worktrees para inspeção humana; sem downgrade automático nem re-dispatch com hint.

**Glossary deltas (CONTEXT.md):** sem mudanças (CONTEXT.md não foi tocado nesta task).

**ADRs created:** nenhum (decisão #6 rejeita ADR dedicado para a reversão; decisions.json basta).

**Open-for-planner items deferred:** 6 (FINDINGS.md §3) — formato exato do reporte JSON, escopo do `gc.auto=0`, threshold e env var do bulk-delete, edição de `worktree-path-safety.md`, lista de single-writer files, estratégia de teste.

## 3. Planning phase

**Decisions locked:** 0 (todas as decisões fecharam no grill; planner consumiu open-for-planner sem registrar decisões novas em `decisions.json`).

**Plan mode:** single-plan (10 tasks, 5 waves declaradas no PLAN.md).

**Iterations to PASS:** 1 (de máx 3) — judges paralelos (feasibility + alignment) aprovaram primeira tentativa; ver `plan-reviews/iter-1/`.

**Open-for-planner items resolved:**

| Item (FINDINGS §3) | Resolução no PLAN |
|---|---|
| Formato do reporte estruturado | T-04 (campo `rebase_conflict_report_path` em state) + T-05 (contrato JSON em SKILL.md) |
| Escopo de `gc.auto=0` | T-02: `git -C <wt> config --local gc.auto 0` per-worktree |
| Threshold do bulk-delete | T-03: literal do GSD (5 + `ALLOW_BULK_DELETE=1`) |
| Atualização de `worktree-path-safety.md` | T-07: edição externa em `~/.claude/...` |
| Single-writer files | T-03: IMPLEMENTATION.md e per-task state.json (lista travada) |
| Estratégia de teste | T-09 estende `test_worktree_helpers.sh`, T-10 estende `test_commit_task_in_worktree.sh` |

## 4. Implementation phase

**Decisions locked:** 0 (verificador inline passou todas as 10 tasks na primeira tentativa; nenhum desvio `major`, nenhum `minor` registrado como decisão).

**Waves executed:** 5, modo **sequencial-on-main** (bootstrap deliberado — a task modifica a própria máquina de worktrees, isolation criaria divergência entre máquina-em-troca e máquina-em-uso; IMPLEMENTATION.md documenta).

| Wave | Tasks | Modo |
|------|-------|------|
| 1 | T-01, T-04 | paralelo (arquivos disjuntos) |
| 2 | T-02, T-05 paralelo · T-03 serializado (mesmo arquivo de T-02) | misto |
| 3 | T-06, T-07 | paralelo |
| 4 | T-08 | single |
| 5 | T-09, T-10 | paralelo |

**Verifier findings:** nenhum desvio. Observação operacional (não-desvio): T-07 edita arquivo fora do repo (`~/.claude/get-shit-done/references/worktree-path-safety.md`) — commit dedicado só carrega body file de trilha; documentado no body de T-07.

**Commits (10 de implementação + 6 de housekeeping):**

```
9856b81 refactor(worktrees): trocar cherry-pick por merge --no-ff no merge-back   [T-01]
4811f13 feat(state): adicionar stage rebased e campo rebase_conflict_report_path  [T-04]
d01c36b feat(worktrees): higiene per-worktree com gc.auto=0 e proibicao de stash  [T-02]
a9d1e61 docs(implement-plan): contrato do reporte estruturado de conflito         [T-05]
2d71626 feat(worktrees): pre-merge guards (deletions, bulk-delete, branch drift)  [T-03]
d3026ef docs(implement-plan): reescrever skill em torno de merge --no-ff + rebase [T-06]
c623d27 docs(path-safety): trilha da edicao externa em worktree-path-safety.md    [T-07]
4aac455 feat(implement-plan): abort-wave policy em conflito de rebase             [T-08]
f676aef test(worktrees): cobrir merge --no-ff e pre-merge guards                  [T-09]
4ac89c2 test(implement-plan): cobrir pre-merge rebase e conflito estruturado      [T-10]
d2855e4 chore(worktree-merge-back): fechar implementacao do plano                 [close]
```

## 5. Causal trace

- `plugins/engineering/scripts/worktree-helpers.sh` (merge_worktree_branch + helpers) → T-01, T-02, T-03 → grill #1, #2, #4 → intent "árvore git mudou entre duas worktrees / sugestão tóxica de deletar e refazer local".
- `plugins/engineering/scripts/hspec-state.sh` (stage `rebased`, `rebase_conflict_report_path`) → T-04 → grill #2 (reporte estruturado) → intent (preservar auditabilidade do conflito).
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (executor prompt skeleton + abort-wave + contrato JSON) → T-05, T-06, T-08 → grill #2, #7 → intent.
- `~/.claude/get-shit-done/references/worktree-path-safety.md` (seção pre-merge rebase + reporte) → T-07 → grill #2 → intent (alinhamento com GSD pedido pelo usuário).
- `plugins/engineering/scripts/test_worktree_helpers.sh` → T-09 → grill #1, #4 → intent (regressão coberta).
- `plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` → T-10 → grill #2, #7 → intent.

**Chain breaks identified:** 1

- **Decision unimplemented (válida):** decisão #4 (g) menciona "proibir `git stash` no executor"; a proibição é documentada em comentário no helper e no prompt skeleton (T-02, T-06), mas não há enforcement programático. Coerente com #6 (forward-only sem toggles) — chamada como soft-guard intencional, não como gap. Resurrection guard (#4 item e) também ficou intencionalmente fora — listado em FINDINGS §2 como deferral, não chain break.

Demais decisões grill (#1–#7) traçam para código/docs sem buraco.

## 6. Debrief summary

A task entregou o que o intent pediu: substituir o mecanismo de merge-back frágil (cherry-pick contra alvo móvel) por `git merge --no-ff` com pre-merge rebase no executor, importar seis guards maduros do GSD, e travar política de abort-wave preservando worktrees para inspeção humana. A sugestão tóxica "deletar worktree e refazer local" deixa de ser o caminho default — o executor agora reporta conflito de forma estruturada e o orquestrador escala para o humano em vez de improvisar.

A surpresa veio do escopo da pesquisa web: jj (Jujutsu) apareceu como a solução arquitetural que elimina a classe inteira do problema (conflict-as-data), mas foi deliberadamente excluído (decisão #5) como spike separado. Mantida disciplina de não-misturar eixos: tightening de `files_to_touch` e refinamento de overlap detection também viraram candidatos a tasks futuras.

Lição para tasks seguintes: bootstrap em modo sequencial-on-main quando a task modifica a própria máquina de execução é a escolha conservadora correta — IMPLEMENTATION.md documenta o porquê. Verificador inline aprovou todas as 10 tasks na primeira tentativa, sinal de que o PLAN tinha verification_criteria objetivas e adequadamente granulares.
