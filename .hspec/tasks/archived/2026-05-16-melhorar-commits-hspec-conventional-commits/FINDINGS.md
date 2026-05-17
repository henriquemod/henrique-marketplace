# FINDINGS: melhorar-commits-hspec-conventional-commits

**Generated:** 2026-05-16 | **Grilled decisions:** 11

## 1. Narrative thread

A dor relatada tem duas faces que se reforçam: etapas do fluxo hspec terminando com working tree sujo (archive é o caso emblemático — o `archive-task.sh` move pasta e zera `active_task` mas nunca comita), e mensagens de commit sem padrão reconhecido (`[hspec/<slug>] T-02 — …` é convenção interna que não conversa com tooling de mercado). Resolvemos as duas em paralelo com uma regra uniforme: **toda etapa que muta o working tree termina com commit** (decisão #1), e esse commit segue Conventional Commits canônico, `<type>(<slug>): <description>`, com o slug da task como scope e zero prefixo legado (decisão #2). Os types são derivados por etapa via matriz fixa, exceto em `implement-plan` onde o agent escolhe entre `feat|fix|refactor|test|perf` por task — sem fallback genérico.

O commit ganhou peso: além do subject, body obrigatório nas etapas onde reconstrução de "porquê" importa pra AUDIT.md (grill, plan, implement por task, wave summary, audit, update-ticket), opcional em new-task e archive (decisão #3). Metadados parseáveis vão como trailers Git no rodapé do body, com prefixo `Spec-` (não `Hspec-`) — desacoplado do nome atual do framework, sobrevive a um futuro rename (decisão #3). Os body sources ficam versionados em `.hspec/tasks/<slug>/.commit-bodies/<step>.md` (decisão #8), acompanhando a task até `archived/`, virando insumo direto pra reconstrução de auditoria em vez de parse de `git log`.

Sobre enforcement, fizemos um ciclo completo: a decisão #4 chegou a aprovar deny rule `Bash(git commit *)` em `.claude/settings.json` do projeto, com base na doc Anthropic confirmando que deny rules são impostas pelo Claude Code (não pelo modelo), que subagents herdam, e que scripts rodam `git commit` como subprocesso fora do alcance da regra. Mas o usuário rejeitou no segundo round: deny incondicional quebraria workflows não-hspec no mesmo checkout (hotfix admin, outros fluxos). A decisão #5 substitui pela abordagem soft — instruções claras em cada skill + entrada explícita em DON'Ts proibindo `git commit` direto — aceitando o risco de bypass ocasional como custo da convivência com outros workflows. A lacuna do bypass é mitigada pelas mensagens de erro do próprio `commit-task.sh`, projetadas como prompt-injection corretiva: cada falha de validação em pt-BR explica o erro, mostra o comando corrigido pronto, e reforça "NÃO faça fallback para `git commit` direto" (decisão #6).

A divisão de trabalho ficou: skill/orquestrador é o responsável por invocar `commit-task.sh` ao final de cada etapa; scripts mecânicos (`archive-task.sh`, `init-hspec.sh`) permanecem ortogonais e não comitam (decisão #6). A API nova do commit-task é por flags estruturadas — `--stage`, `--type`, `--subject`, `--body-file`, `--plan-task` — com o script como única fonte de verdade do formato final (decisão #7). O modo legado `-m`/`-F` sobrevive para commits fora do fluxo hspec. Dois checks finais garantem completude: um helper `assert-clean-tree.sh` invocado no último passo de cada skill (mesmo padrão pedagogical-stderr) e um check interno pós-commit dentro do próprio `commit-task.sh` que detecta o caso "comitei parcial, esqueci o resto" (decisão #10).

A migração é cliff edge (decisão #9): a partir do commit que introduz o novo formato, escrita é exclusivamente Conventional Commits + trailers Spec-*; histórico antigo `[hspec/...]` permanece intacto; ferramentas de leitura retroativa toleram ambos formatos, escrita não. Limites de formato são pragmáticos: subject cap soft 100 chars / hard 200, sem ponto final, imperativo via instrução não-validada, body sem wrap forçado (decisão #11).

## 2. Out of scope (for this task)

- **Deny rule em settings.json bloqueando `git commit` direto** — considerado e aprovado em #4, depois rejeitado em #5; quebra workflows paralelos no mesmo repo.
- **PreToolUse hooks validando o comando antes de rodar** — rejeitado explicitamente pelo usuário ("geram comportamentos fora do domínio da spec").
- **Rebase/back-fill de histórico antigo para Conventional Commits** — cliff edge (#9); commits antigos `[hspec/...]` permanecem imutáveis.
- **Período de grace aceitando ambos formatos na escrita** — descartado em #9 por dobrar caminhos de código indefinidamente.
- **Validação gramatical do imperativo presente no subject** — heurística frágil, falsos positivos prováveis (#11).
- **Wrap automático de 72 chars no body** — folclore pré-widescreen, complexidade sem ganho (#11).
- **Mecanismo de auto-injeção da regra em repos que adotem o plugin** — não há mais regra a injetar depois de #5; init-hspec.sh permanece como está.
- **Rename global do framework de "hspec" para outro nome** — mencionado como motivação dos trailers `Spec-*` (#3), mas o rename em si é tarefa separada.

## 3. Open for planner

- **Conteúdo exato do body por etapa.** A matriz da Pergunta 3 do grill cobre o "o quê em alto nível" (lista de decisões locked, judge verdicts, plan summary, intent + acceptance + arquivos tocados, etc.); o planner precisa decidir o template literal de cada body (markdown estrutura, ordem das seções, headers). Constraint: trailers `Spec-Task` / `Spec-Stage` / `Spec-Plan-Task` vão no rodapé, injetados pelo script (#3, #7).

- **Conjunto exato de types válidos no regex de validação.** Decisão #2 nomeia `feat|fix|chore|docs|refactor|test|perf` como universo para implement-plan; planner precisa confirmar se `build|ci|style|revert` (do conventional-changelog canônico) também entram ou se ficam fora explicitamente.

- **Tabela de stages reconhecidas por `--stage` e seu type-default associado.** Constraint do grill: `grill|create-plan|audit` → `docs`; `new-task|archive|update-ticket` → `chore`; `implement-plan` → escolha do agent. Planner detalha enum exato e mensagens de erro quando stage desconhecida.

- **Quais skills precisam de update e em que ordem.** Skills afetadas (todas em `plugins/engineering/skills/`): hspec-new-task, hspec-grill, hspec-create-plan, hspec-implement-plan, hspec-audit, hspec-archive (se existir como skill separada — confirmar), hspec-update-ticket. Constraint: cada uma ganha (a) step final de invocação `commit-task.sh --stage=…`, (b) step de `assert-clean-tree.sh`, (c) entrada em Hard rules / Anti-patterns proibindo `git commit` direto.

- **Testes para `commit-task.sh` evoluído.** Já existe diretório `plugins/engineering/scripts/tests/` (confirmar conteúdo). Planner precisa especificar casos: validação de regex de type, scope obrigatório, body obrigatório por stage, injeção de trailers, modo `--no-task`, mensagens de erro pedagógicas em pt-BR, comportamento pós-commit (status --porcelain).

- **Comportamento exato do modo legado `-m` / `-F`.** Decisão #7 mantém para "commits fora do fluxo hspec"; planner precisa decidir se `-m` ainda injeta prefixo `[hspec/<slug>]` quando há `active_task`, ou se passa raw, ou se é flag-exclusiva com `--no-task`.

- **Conteúdo dos stderr pedagógicos do script (decisão #6) e do `assert-clean-tree.sh` (decisão #10).** Strings pt-BR exatas precisam ser escritas, validadas em testes, e idealmente extraídas para um helper compartilhado em `plugins/engineering/scripts/lib/`.

## 4. Suggested entry points

- `plugins/engineering/scripts/commit-task.sh` — ponto principal de evolução: ganha flags estruturadas, validação Conventional Commits, injeção de trailers Spec-*, mensagens pedagógicas, check pós-commit. Hoje só aceita `-m`/`-F` e prefixa `[hspec/<slug>]`.
- `plugins/engineering/scripts/archive-task.sh` — script mecânico que hoje move pasta + zera state sem comitar; permanece ortogonal por #6, mas é o caso emblemático que deu origem à task — a fix vem na skill `hspec-archive`, não no script.
- `plugins/engineering/scripts/lib/hspec_common.sh` — biblioteca compartilhada onde provavelmente cabem novos helpers (resolução de slug, builder de subject, builder de trailers, lookup de matriz por stage).
- `plugins/engineering/scripts/` (novo) `assert-clean-tree.sh` — helper a ser criado conforme decisão #10.
- `plugins/engineering/skills/hspec-grill/` (e demais skills hspec-*) — cada `SKILL.md` (ou nome equivalente) ganha step final padronizado de commit + check de tree limpo, e entrada em Hard rules.
- `plugins/engineering/scripts/tests/` — onde os testes do `commit-task.sh` evoluído entram.
- `.hspec/tasks/<slug>/.commit-bodies/` — novo subdir convencional onde body sources ficam versionados (#8).
- `plugins/engineering/scripts/init-hspec.sh` — confirmar que **não** precisa de mudança (consequência direta de #5 ter descartado deny rule).
