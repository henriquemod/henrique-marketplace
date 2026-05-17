# Worktrees do hspec: merge-back via `merge --no-ff` com pre-merge rebase

A gente tava batendo numa dor recorrente: com duas worktrees rodando em paralelo, a primeira mergeava ok, mas quando a segunda ia voltar pra branch o alvo já tinha andado, e o agente acabava sugerindo "deleta a worktree e refaz local". Tóxico — destrói trabalho do executor e queima tokens à toa.

A causa raiz tava no mecanismo de merge-back: cherry-pick contra alvo móvel não grava merge-base, então o git não consegue resolver same-change automaticamente e qualquer conflito vira manual. Trocamos por `git merge --no-ff --no-edit` (3-way merge real, igual ao GSD faz) e empurramos a reconciliação pra dentro do executor: antes de sinalizar pronto, o executor agora faz `git fetch && git rebase <target>` no próprio worktree. Conflito que sobreviva a esse rebase vira reporte estruturado (JSON com arquivos e hunks), o orquestrador aborta a wave e preserva os worktrees pra inspeção humana.

Junto disso entraram seis pre-merge guards que o GSD já tinha amadurecido: block-on-deletions, bulk-delete revert com threshold, single-writer pra `IMPLEMENTATION.md` e `state.json`, drift check da branch do orquestrador, wave contract estrito e higiene per-worktree (`gc.auto=0` local, `git stash` proibido, cleanup só via `git worktree remove`).

## O que pode pegar

### Trocar cherry-pick por `git merge --no-ff` no merge-back

Cherry-pick foi a escolha original (decisão #6 da task `2026-05-16-add-worktree-support-to-hspec`) por gosto de histórico linear. Na prática, com worktrees paralelas o alvo se move e cherry-pick reaplica commit por commit contra um HEAD diferente do que a worktree viu — same-change colide, semantic-change idem, e o git não consegue ajudar. Fomos com merge --no-ff porque grava merge-base de verdade, alinha com o pipeline do GSD (`~/.claude/get-shit-done/workflows/execute-phase.md` L770-820) e o custo é puramente cosmético: bubble no log, mitigável com `git log --first-parent`. Bonus: habilita `git revert -m 1` se precisar desfazer uma task inteira.

**Se perguntarem:**
- *"E o histórico linear que a gente tinha?"* — perdemos de propósito. O ganho em robustez (3-way merge real + proveniência por agente) vale o ruído visual; quem quer linha reta usa `--first-parent`.
- *"Por que não rebase-then-ff?"* — reescreve commits do agente, perde proveniência e ainda tem o mesmo risco de alvo móvel. Não resolve nada.

### Pre-merge rebase no executor, com reporte estruturado de conflito

A pergunta era quem reconcilia o worktree com o target antes do merge: o executor (ainda com o contexto da task fresco) ou o orquestrador (centralizado mas sem contexto). Fomos no executor — é o único agente que sabe *por que* fez o diff que fez, então é o melhor candidato pra absorver conflito. Trade-off importante: o executor NÃO faz self-recover (nada de `git reset --hard target` — destrói o próprio trabalho). Conflito vira JSON estruturado (lista de arquivos + diff dos hunks + sinal não-ambíguo de "rebase falhou") e devolve a bola pro orquestrador.

**Se perguntarem:**
- *"E se o executor errar e mergear coisa errada?"* — não merge nada; só rebase. O merge final é sempre do orquestrador.
- *"Por que não serializar tudo com `flock`?"* — não resolve conflito real, só race. Wave contract estrito já garante que só um merge roda por vez no orquestrador.

### Orquestrador faz abort-wave imediato em conflito

Quando o reporte de conflito chega, o orquestrador encerra a wave inteira, preserva os worktrees no disco e imprime o comando literal de cleanup manual via `print_manual_cleanup_cmd`. Consideramos duas alternativas mais espertas — downgrade automático da task pra sequential-on-main, ou re-dispatch com o diff do conflito como hint — e rejeitamos as duas. Ambas pressupõem reconciliação automática de uma colisão semântica que já sobreviveu ao pre-merge rebase. Aí não é mais mecânico, é decisão humana; automatizar abre porta pra corrupção silenciosa.

**Se perguntarem:**
- *"E não fica caro pra dev se conflitar?"* — fica, mas é raro. O pre-merge rebase no executor absorve a maioria; o orquestrador só vê os genuínos.
- *"Quando volta o downgrade automático?"* — fica como evolução futura se atrito real aparecer. Por enquanto, human-in-the-loop é o default seguro.

### Importar guards GSD em bloco, pulando resurrection

Levamos seis guards do GSD: block-on-deletions, bulk-delete revert (threshold 5 + escape via `HSPEC_ALLOW_BULK_DELETE=1`; threshold copiado do GSD, prefixo `HSPEC_` adicionado pra não colidir no shell do usuário), backup/restore de `IMPLEMENTATION.md` e `state.json` (orquestrador como único escritor), drift check (`ORCH_BRANCH == EXPECTED_BRANCH` antes do merge), wave contract estrito e higiene per-worktree. Cada um tem failure mode documentado lá (#2384 bulk-delete, #3174 drift). Pulamos o resurrection guard (#2501) — caso raro o suficiente pra deferir, e custa mais pra implementar/testar do que rende agora.

**Se perguntarem:**
- *"Por que não criar nossos guards do zero em vez de copiar?"* — reinventa roda. GSD pagou o preço de descobrir esses failure modes em produção.
- *"E o resurrection guard, vai ficar de fora pra sempre?"* — não, revisita se ocorrer na prática.

### Forward-only, sem toggle de migração

Não tem flag `merge_strategy` em `hspec-config.sh`. Não tem migração de histórico. A reversão da decisão #6 da task anterior fica documentada em FINDINGS, no commit body, e em cross-reference — artifacts da task arquivada de 2026-05-16 ficam imutáveis. Rollback, se precisar, sai por `git revert`.

**Se perguntarem:**
- *"E se quebrar?"* — não tem task em vôo, então não tem migração ao vivo. Pior caso é `git revert` da janela inteira.
- *"Não deveria ter ADR pra reversão?"* — overkill. Duas decisões em `decisions.json` (uma na task antiga, outra aqui) com link explícito já bastam.

### Manter `detect_intra_wave_overlap` declarativo e file-level

A pergunta era se a gente aproveitava pra apertar a heurística — refinar pra hunk-level, ou trocar `files_to_touch` declarado por diff real. Não fomos por aí. Com merge --no-ff + pre-merge rebase, overlap detection deixa de ser corretiva e vira otimização de paralelismo: pior caso é serializar tasks que poderiam ter rodado em paralelo, o que é aceitável. Diff real não existe pré-dispatch, e hunk-level é rabbit hole com ganho marginal.

**Se perguntarem:**
- *"Mas e se `files_to_touch` tiver buraco?"* — vira task separada (apertar disciplina no `hspec-create-plan`). Não mistura eixos aqui.

## Ficou em aberto

- **jj (Jujutsu) como backing VCS.** A pesquisa web apontou conflict-as-data do jj como a solução arquitetural que elimina a classe inteira do problema. Fora desta janela; spike separado, médio-prazo.
- **Tightening de `files_to_touch` no planner.** Buraco na declaração reduz eficácia do overlap detection, mas o fix é em outro eixo (verifier do `hspec-create-plan`).
- **Resurrection guard (GSD #2501).** Raro, deferido.

## O agente decidiu sozinho

- **Execução em modo sequencial-on-main para esta própria task.** A task modifica a máquina de worktrees, então rodar via isolation criaria divergência entre a máquina sendo trocada e a máquina sendo usada. Bootstrap conservador, documentado em `IMPLEMENTATION.md`.
- **Proibição de `git stash` ficou como soft-guard.** Comentário inline no helper e no prompt skeleton do executor, sem enforcement programático. Coerente com a decisão de forward-only sem toggles, mas vale o leitor saber que é convenção, não trava.
