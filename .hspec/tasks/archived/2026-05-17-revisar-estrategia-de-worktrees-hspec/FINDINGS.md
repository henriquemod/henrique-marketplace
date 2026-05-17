# FINDINGS: 2026-05-17-revisar-estrategia-de-worktrees-hspec

**Generated:** 2026-05-17 | **Grilled decisions:** 7

## 1. Narrative thread

A dor reportada pelo usuário — "duas worktrees, a primeira faz merge OK, a segunda dá pau porque a árvore git mudou, e o agente sugere deletar o worktree e refazer local" — foi rastreada até uma decisão estética travada no task original `2026-05-16-add-worktree-support-to-hspec` (decisão #6 daquele task): usar `git cherry-pick target..branch` em vez de `git merge --no-ff` para preservar histórico linear. Cherry-pick não grava merge-base, então cada commit é re-aplicado contra um alvo móvel — a probabilidade de conflito compõe entre worktrees da mesma wave e o git perde a capacidade de resolver same-change automaticamente. Esta task reverte explicitamente aquela decisão (ver decisão #1 + decisão #6 desta task) e adota `git merge --no-ff --no-edit` por worktree, alinhando com o pipeline maduro do GSD (`~/.claude/get-shit-done/workflows/execute-phase.md` L770-820).

A troca de mecanismo de merge-back resolve o failure mode dominante, mas deixa em aberto o caso onde dois executores editaram a *mesma região* do mesmo arquivo de formas semanticamente incompatíveis. Para esse caso, transferimos a responsabilidade de reconciliação para o executor (decisão #2): antes de sinalizar "pronto", o executor faz `git fetch && git rebase <target-branch>` dentro do próprio worktree. Conflito durante o rebase é reportado de forma estruturada (arquivos + diff dos hunks) — o executor explicitamente NÃO faz self-recover via `git reset --hard target`, porque isso destruiria seu próprio trabalho. O orquestrador, ao receber esse reporte (decisão #7), aborta a wave imediatamente e preserva os worktrees no disco para inspeção humana — opções de downgrade automático ou re-dispatch com hint foram rejeitadas porque pressupõem reconciliação automática de uma colisão genuinamente semântica, abrindo porta para corrupção silenciosa.

Aproveitando a janela de mudança, importamos seis dos sete pre-merge guards maduros do GSD (decisão #4): block-on-file-deletions, bulk-delete revert com threshold parametrizado, backup/restore de arquivos compartilhados (orquestrador como único escritor de IMPLEMENTATION.md e state.json), drift check do orquestrador, wave contract estrito, e higiene per-worktree (`gc.auto=0`, proibir `git stash`, forçar `git worktree remove`). O resurrection guard (arquivos deletados em main re-aparecendo via merge, GSD #2501) foi explicitamente deferido por ser raro e custar mais para implementar/testar do que o valor agregado nesta janela.

A heurística pré-dispatch `detect_intra_wave_overlap` permanece intacta (decisão #3): com merge --no-ff + pre-merge rebase, ela deixa de ser corretiva e vira otimização de paralelismo. File-level declarado é conservador (falso-positivo, nunca falso-negativo no merge) — pior caso é serializar tasks que poderiam ter ido paralelo, o que é aceitável. Refinar para hunk-level ou para diff real é rabbit hole independente.

O escopo desta task (decisão #5) é estritamente o mecanismo de merge-back + guards correspondentes. Investimentos arquiteturais maiores que a pesquisa web abriu — adoção de `jj` (Jujutsu) como backing VCS, apertar disciplina de `files_to_touch` no `hspec-create-plan`, refinar overlap detection — são candidatos a tasks separadas. Backward compat é forward-only sem toggle (decisão #6 desta task): YAGNI mata flag proliferation; rollback se necessário sai por `git revert`.

## 2. Out of scope (for this task)

- **Adoção de `jj` (Jujutsu) como backing VCS.** A pesquisa web identificou conflict-as-data do jj como a solução arquitetural que elimina a classe inteira do failure mode. Fora desta janela — investimento médio-prazo, candidato a spike separado.
- **Apertar disciplina de `files_to_touch` no `hspec-create-plan`.** Buracos na declaração reduzem a eficácia de `detect_intra_wave_overlap`, mas o fix é em outro eixo (verifier do planner). Task separada.
- **Refinar `detect_intra_wave_overlap` para hunk-level ou para diff real.** Conservadorismo file-level é aceitável dado que conflito real agora é absorvido pelo executor. Rabbit hole para depois.
- **Lockfile/`flock` no merge-back do orquestrador.** Redundante com wave contract estrito (decisão #4 item f), que garante que só roda um merge por vez no orquestrador.
- **Self-recover criativo no executor** (resolver conflito sozinho via `git reset --hard target` ou similar). Decisão #2 trava reporte estruturado.
- **Mudanças no tratamento de submódulos.** `compute_submodule_paths` força sequential-on-main para tasks que tocam submódulos — permanece.
- **Resurrection guard do GSD (#2501).** Raro o suficiente para deferir; revisitar se ocorrer na prática.
- **Downgrade automático para sequential-on-main ou re-dispatch com hint** ao receber reporte de conflito (decisão #7 rejeita explicitamente).
- **Toggle `merge_strategy` em `hspec-config.sh`.** Toggle proliferation é vetor de complexidade; decisão é forward-only (decisão #6 desta task).
- **Edição retroativa de artifacts da task arquivada `2026-05-16-add-worktree-support-to-hspec`.** Imutabilidade de arquivados é princípio do hspec; cross-reference em FINDINGS + commit body é suficiente.

## 3. Open for planner

- **Formato exato do reporte estruturado de conflito** que o executor produz. Restrições já travadas: precisa conter (a) lista de arquivos em conflito, (b) diff dos hunks conflitantes, (c) sinal não-ambíguo de "rebase falhou" para o orquestrador decidir abort. Aberto: JSON em arquivo dedicado dentro do worktree, output stdout estruturado, ou anexo no state.json da task — planner escolhe o canal coerente com o que `Agent(isolation="worktree")` já entrega.
- **Onde set `gc.auto=0`** durante a execução de wave. Restrições: precisa estar em escopo per-worktree (não global no repo do usuário) e durar só enquanto a wave roda. Aberto: `git config` local no worktree no momento do spawn, env var passada ao executor, ou wrapper em `worktree-helpers.sh`. Planner escolhe baseado em onde a higiene fica auditável.
- **Threshold default e nome da env var** do bulk-delete revert (guard b). Restrições: GSD usa 5 e `ALLOW_BULK_DELETE=1`; o nosso threshold pode ser diferente. Aberto: copiar literalmente do GSD ou parametrizar via `hspec-config.sh`.
- **Como exatamente o `worktree-path-safety.md` deve ser atualizado** para refletir o novo passo de pre-merge rebase. Restrições: o documento já existe em `~/.claude/get-shit-done/references/` e é referenciado pelo executor prompt skeleton; precisa adicionar seção sobre rebase + reporte estruturado sem quebrar as três checagens existentes (HEAD assertion, cwd-drift, branch namespace).
- **Lista exata de arquivos que viram "single-writer do orquestrador"** (guard c). Travado: IMPLEMENTATION.md e per-task state.json. Aberto: planner precisa confirmar lendo `hspec-implement-plan/SKILL.md` se há outros artifacts compartilhados (decisions.json, FINDINGS.md de fases multi-phase, etc.).
- **Estratégia de teste** para `merge --no-ff` + pre-merge rebase. Restrições: já existe `test_commit_task_in_worktree.sh` e `test_worktree_helpers.sh`. Aberto: planner decide entre estender os existentes ou criar caso de teste novo para o conflito reportado estruturado.

## 4. Suggested entry points

- `plugins/engineering/scripts/worktree-helpers.sh:cherry_pick_worktree_branch` — função que precisa ser substituída por `merge_worktree_branch` (ou renomeada com nova lógica de `git merge --no-ff`).
- `plugins/engineering/scripts/worktree-helpers.sh:cleanup_worktree_silent` — permanece, mas só dispara após merge OK.
- `plugins/engineering/scripts/worktree-helpers.sh:detect_intra_wave_overlap` — sem mudança (decisão #3).
- `plugins/engineering/scripts/worktree-helpers.sh:compute_submodule_paths` — sem mudança (out of scope).
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` — seções `Step 2.4 — Commit + cherry-pick merge-back`, `Cherry-pick merge-back (orchestrator)` (L284-302), `Step 2.5 — Legacy sequential-on-main lane`, e `Executor subagent prompt skeleton` (L320+) precisam ser reescritas em torno do merge --no-ff e do pre-merge rebase no executor.
- `~/.claude/get-shit-done/workflows/execute-phase.md:770-820` — referência canônica do pipeline GSD que estamos importando (não edita, só consulta).
- `~/.claude/get-shit-done/references/worktree-path-safety.md` — adicionar seção sobre pre-merge rebase + reporte estruturado de conflito.
- `plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh`, `plugins/engineering/scripts/test_worktree_helpers.sh` — superfícies de teste para o novo mecanismo.
- `plugins/engineering/scripts/hspec-state.sh:upsert-worktree` — registro de stage do worktree; provavelmente precisa de novo stage `rebased` entre `committed` e `merged`.
