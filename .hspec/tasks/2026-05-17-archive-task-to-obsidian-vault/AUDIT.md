# AUDIT: 2026-05-17-archive-task-to-obsidian-vault

**Audited:** 2026-05-17
**Status:** auditing
**Commits:** 14 task commits (range: `0295c15..a44890e`, mais 14 merges `--no-ff` agregando até `e135a92`)

## 1. Intent

**Raw Intent (TASK.md, verbatim):**

> Esta na hora de implementar uma baita feature, armazenamento do hspec no vailt do obsidian, isso vem para tratar o eixo final do fluxo, de ter os archives em um local do obsidian. de forma essa pasta seria copiada, essa feature é env gated, eu tenho no meu zsh uma env exportada, a SPEC_OBSIDIAN_VAULT, ela seta o path do meu vault do obsidian destinado para isso. Pq essa funcionalidade sera boa? Pq agora eu consigo, de forma organizada, centralizar as tasks arquivadas em um valt, qualquer projeto que eu uso essa spec eu vou armazenando la, ao longo do tempo eu terei um material rico para diversas coisas, algumas que eu consigo apontar: facil busca para achar coisas que eu fiz, facil visibilidade e atividades feitas, uma fonte unica de busca por acontecimentos e decisoes historicos, alem de que, posso metrificar melhor meu trabalho, gerar graficos, as possibilidades que ter esse vault me libera sao muitas, mas para isso precisamos focar nisso, uma outra coisa que eu acho valida é validar a consistencia do formato ddos arquivos presenter na task, e tambem fazer uma limpa em coisas que nao são relevantes, por exemplo, os rounds de verificacao de plano seriam apenas ruido, eles faziam sentido durante a execucao da atividade

**Goal:** estender o arquivamento do hspec para — quando `SPEC_OBSIDIAN_VAULT` estiver setada — transpilar a pasta da task arquivada para um vault Obsidian cross-projeto, com sanitização de ruído de processo. Feature env-gated; ausência da env preserva comportamento atual.

**Scope (TASK.md):** in/out deixados em aberto para o grill resolver.

## 2. Grill phase

**Decisions locked:** 10 (todas com `phase=grill`; ver `decisions.json`).

- #1: PreToolUse hook intercepta `mv`/`git mv` para `.hspec/tasks/archived/` — único ponto de verdade no boundary do FS, cobre script + SKILL inline + workarounds ad-hoc.
- #2: Operação chama-se "transpile", não "copy" — abre espaço para sanitização + futuras transformações (frontmatter, vetorização).
- #3: Sanitização por deny-list explícita — `.commit-bodies/`, artefatos de iteração de plano, verdicts de judges, lixo de edição, `.judge-cache/`.
- #4: Env ausente → warn pt-BR no stderr + libera `mv`. Comportamento atual intacto.
- #5: Layout `$VAULT/<owner>/<repo>/tasks/<slug>/`. `<owner>` parsado do remote `origin`; fallback `local/<basename>`.
- #6: CONTEXT.md e ADRs vão via scripts explícitos, não via hook eager. Dual-write local-sempre + vault-quando-env-setada.
- #7: Script único `grill_vault.py` em Python com subcomandos `context get/set` e `adr new/get/set-section`. Python escolhido sobre shell para hospedar SDKs futuros.
- #8: Leitura vault-first com fallback local + warn pt-BR.
- #9: Não validar shape dos artefatos no transpile — responsabilidade das skills produtoras.
- #10: Vault inacessível com env setada → warn + prossegue. Colisão de destino → sobrescreve. `$VAULT` root deve preexistir.

**Glossary deltas (CONTEXT.md):** nenhuma entrada nova durante o grill desta task (CONTEXT.md do repo permaneceu inalterado pelo grill — o conhecimento do vault ficou contido em `decisions.json` + FINDINGS.md).

**ADRs created:** nenhum ADR formal foi criado durante esta task; as decisões viraram entries em `decisions.json` apenas.

**Open-for-planner items deferred:** 7 (ver FINDINGS.md §3) — onde declarar o hook no plugin, linguagem do hook em si, mecânica concreta da deny-list, refactor do `hspec-grill` SKILL.md, parser surgical edit de ADR, caminho do `grill_vault.py`, política de backfill de tasks já arquivadas.

## 3. Planning phase

**Decisions locked:** 0 com `phase=planning` em `decisions.json` (todas as decisões formais foram capturadas no grill; o planner operou sobre constraints travadas).

**Plan mode:** multi-phase — 2 fases independentes (sem `depends_on` cruzado).

- Phase 01 — `archive-transpile-hook` (4 waves, 7 tasks).
- Phase 02 — `grill-vault-script-and-skill-refactor` (4 waves, 7 tasks).

**Iterations to PASS:** registro de iteração de plan-review não está persistido nesta task (artefatos `PLAN-REVIEW-iter-*.md`/`feasibility-verdict-*.json` cobertos pela deny-list de transpile e não preservados localmente). Plano final convergiu para PASS antes de virar `planned`.

**Open-for-planner items resolved vs. ainda em aberto:**

| Item (FINDINGS.md §3) | Status |
|---|---|
| Onde o hook é declarado | Resolvido — `plugins/engineering/hooks/hooks.json` + `plugin.json` |
| Linguagem do hook | Resolvido — Python (`archive_transpile.py`) |
| Mecânica da deny-list | Resolvido — walk recursivo em Python com pattern match (ver `archive_transpile.py`) |
| Refactor do `hspec-grill` SKILL.md | Resolvido — Phase 02 task P2-T-06 |
| Parser surgical edit de ADR | Resolvido — regex por seções fixas em `grill_vault.py` |
| Caminho do `grill_vault.py` | Resolvido — `plugins/engineering/scripts/grill_vault.py` |
| Migração de tasks já arquivadas (backfill) | **Ainda em aberto** — deliberadamente deixado fora desta entrega |

## 4. Implementation phase

**Decisions locked:** 0 com `phase=implementation` — nenhum desvio registrado (IMPLEMENTATION.md confirma: "A política de phase=implementation só registra decisions em desvios; o plano foi executado conforme escrito").

**Waves executed:** 8 no total (4 em cada phase).

| Phase | Wave | Tasks | Notas |
|---|---|---|---|
| 01 | 1 | T-01 | `_vault_paths.py` |
| 01 | 2 | T-02 | `archive_transpile.py` |
| 01 | 3 | T-03 | manifesto do plugin |
| 01 | 4 (paralelo) | T-04..T-07 | testes + README |
| 02 | 1 | P2-T-01 | skeleton argparse |
| 02 | 2 (paralelo) | P2-T-02, P2-T-07 | helpers + README |
| 02 | 3 (sequencial, overlap em `grill_vault.py`) | P2-T-03, P2-T-04 | context + adr handlers |
| 02 | 4 (paralelo) | P2-T-05, P2-T-06 | testes + refactor do hspec-grill SKILL.md |

**Verifier findings:** 14 tasks, todas com `severity: none`. Nenhuma deviation `minor`/`major`. Smoke tests dos hooks (T-04..T-06) e do `grill_vault` (P2-T-05) rodaram em worktree e retornaram `PASS`.

**Commits (range `0295c15..a44890e`, 14 task commits; ver `git log` filtrado):**

```
0295c15 feat(hooks): adicionar helper de paths do vault para owner/repo
c5d75b6 feat(hooks): adicionar PreToolUse archive_transpile para o vault
130cb9d feat(hooks): registrar archive_transpile no manifesto do plugin
323a5b2 test(hooks): smoke test e2e do archive_transpile com deny-list
c2d5bc0 test(hooks): caminhos negativos do archive_transpile (env ausente, vault inválido)
65d2f94 test(hooks): fallback local/<repo> quando origin ausente
676dee7 docs(hooks): registrar contrato de cobertura do archive_transpile
5ffe1ba feat(grill-vault): adicionar esqueleto argparse com context e adr
320118f feat(grill-vault): helpers de owner/repo e paths do vault
66af718 docs(grill-vault): documentar superfície, env-gate e follow-ups
a860298 feat(grill-vault): context get/set com dual-write e vault-first
a2ea1e9 feat(grill-vault): adr new/get/set-section com dual-write
61e44ac test(grill-vault): smoke e2e de context/adr com env on e off
bc9eaf4 refactor(hspec-grill): invocar grill_vault.py para context e ADR
e135a92 chore(archive-to-vault): fechar implementação do plano
```

**Worktree dance:** T-01 inicial rebaseou em `origin/main` (5 commits atrás do `main` local), gerando falsa deleção em `assert_no_unexpected_deletions`; corrigido com re-rebase no `main` local. Para as demais o prompt já apontou `main` local e o problema não voltou (ver IMPLEMENTATION.md).

## 5. Causal trace

Para cada task do plano, o mapping `código → task → decisão → intent`:

- `plugins/engineering/hooks/_vault_paths.py` (79 LOC) → T-01 → grill decisões #5 (layout `<owner>/<repo>/`) + #1 (single source of truth no boundary do FS) → intent: "centralizar as tasks arquivadas em um vault" com `<owner>` derivado do remote.
- `plugins/engineering/hooks/archive_transpile.py` (188 LOC) → T-02 → grill decisões #1 (PreToolUse hook), #2 (transpile, não copy), #3 (deny-list), #4 (env ausente → warn), #10 (vault inacessível → warn; colisão → sobrescreve) → intent: "essa pasta seria copiada" + "feature é env-gated" + "fazer uma limpa em coisas que nao são relevantes".
- `plugins/engineering/hooks/hooks.json` + `plugins/engineering/.claude-plugin/plugin.json` (10 + 3 LOC) → T-03 → grill decisão #1 (hook shippado pelo plugin engineering, não settings global) → intent: comportamento default disponível para qualquer projeto que use a spec.
- `plugins/engineering/scripts/tests/test_archive_transpile_hook.sh` (75 LOC) → T-04 → grill decisões #1 + #3 → garante que deny-list e transpile rodam em smoke e2e.
- `plugins/engineering/scripts/tests/test_archive_transpile_hook_negative.sh` (145 LOC) → T-05 → grill decisões #4 + #10 (env ausente, vault inválido) → cobre os failure modes pacíficos.
- `plugins/engineering/scripts/tests/test_archive_transpile_hook_local_fallback.sh` (76 LOC) → T-06 → grill decisão #5 (fallback `local/<basename>` quando não há `origin`) → cobre o caminho sem remote.
- `plugins/engineering/hooks/README.md` (34 LOC) → T-07 → grill decisões #1-#5 + #10 → registra contrato e superfície do hook para futuros mantenedores.
- `plugins/engineering/scripts/grill_vault.py` (672 LOC, distribuído pelas waves de Phase 02):
  - skeleton argparse → P2-T-01 → grill decisão #7 (script único multi-comando).
  - helpers de owner/repo + paths → P2-T-02 → grill decisão #5 (reuso do layout) + #7.
  - `context get/set` com dual-write → P2-T-03 → grill decisões #6 (scripts vs hook), #7 (subcomandos), #8 (vault-first read).
  - `adr new/get/set-section` com dual-write → P2-T-04 → grill decisões #6 + #7 + #8 (mesma mecânica).
- `plugins/engineering/scripts/grill_vault.README.md` (157 LOC) → P2-T-07 → grill decisão #7 (`--help` global + por subcomando complementado por README).
- `plugins/engineering/scripts/tests/test_grill_vault.sh` (139 LOC) → P2-T-05 → cobre dual-write/vault-first com env on e off (decisões #6 + #8).
- `plugins/engineering/skills/hspec-grill/SKILL.md` (delta 22 LOC) → P2-T-06 → grill decisão #6 (substitui Edit/Write direto pela invocação do script) → intent: vault como corpus canônico cross-projeto.

**Chain breaks identified:** 2

- **Intent unfulfilled — validação de consistência de formato dos artefatos.** O Raw Intent menciona explicitamente "validar a consistencia do formato dos arquivos presenter na task". O grill rejeitou via decisão #9 (responsabilidade das skills cerimoniais produtoras). Não houve código que cobrisse o aspecto de validação no momento do transpile. Categoria: *Decision unimplemented* (decisão consciente de não-fazer, mas vale registrar no DEBRIEFING para o revisor).
- **Decision unimplemented — backfill de tasks já arquivadas.** FINDINGS.md §3 lista explicitamente a pergunta aberta sobre migração retroativa. Nem o plan nem a implementação tocaram nisso — fica como follow-up explícito. Categoria: *Intent unfulfilled* parcial (a fonte única cross-projeto está incompleta enquanto tasks históricas não forem migradas).

Demais elementos do diff rastreiam limpo até decisões + intent. Nenhum *Code without decision* identificado.

## 6. Debrief summary

A entrega cobre o eixo principal do TASK.md: o arquivamento agora alimenta um vault Obsidian cross-projeto quando `SPEC_OBSIDIAN_VAULT` está setada, com sanitização por deny-list e failure modes pacíficos. A arquitetura ficou em dois canais: um hook PreToolUse no boundary do FS para a operação rara/uniforme de archive (decisão #1), e um script `grill_vault.py` para mutações granulares de CONTEXT/ADR durante o grill (decisão #6) — uma separação que evita o erro clássico de tentar resolver tudo com hook implícito. O termo "transpile" (decisão #2) registra que a operação é mais do que cp e abre espaço para evoluções futuras (frontmatter, vetorização) sem renomear o conceito.

Duas friction points para o revisor: (a) o intent original pedia validação de formato e essa parte foi conscientemente jogada fora pelo grill (decisão #9), com argumento defensável mas vale a discussão se algum dia aparecer artefato malformado no vault; (b) tasks já arquivadas antes da feature existir não foram migradas — fica como follow-up explícito. Vault como "fonte única cross-projeto" começa a valer só de agora em diante, exceto se rodarmos um backfill numa task dedicada.

Lições para próximos ciclos: o pivô do grill — começar pensando em hook universal e terminar separando em hook (archive) + script (grill mutations) — foi um caso bem-feito de adaptar mecanismo à frequência+granularidade da operação. Vale lembrar isso quando bater a tentação de uniformizar tudo com PreToolUse. Também: o problema do worktree rebaseando em `origin/main` em vez de `main` local apareceu uma vez em T-01 e foi corrigido instruindo o prompt — vale evoluir o orquestrador para fazer essa amarração por default em vez de depender do prompt da task.
