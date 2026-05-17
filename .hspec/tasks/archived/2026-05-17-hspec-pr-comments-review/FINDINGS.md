# FINDINGS: 2026-05-17-hspec-pr-comments-review

**Generated:** 2026-05-17 | **Grilled decisions:** 9

## 1. Narrative thread

A nova skill `engineering:hspec-pr-comments-review` ocupa um lugar deliberado e estreito no fluxo hspec: entre `hspec-ship` (que abre o PR) e `hspec-archive` (que fecha a task). Travamos que ela **não introduz status novo no state-machine** (decisão #1): roda em `shipped`, pode ser invocada quantas vezes for preciso (uma por rodada de review), e archive permanece completamente alheio à sua existência (decisão #6). Isso preserva o requisito do TASK.md de "opcional e não-bloqueante" em sua forma mais limpa — archive segue determinístico e offline-friendly, e PRs aprovados de cara nunca precisam tocar a skill.

A pré-condição é `state == shipped` (decisão #3), porque não faz sentido revisar comentários de um PR que ainda não existe. O `pr_url` que `hspec-ship` já persiste em `state.json` (via `hspec-state.sh set-ship-fields`) é a fonte canônica de owner/repo/número; nenhum campo novo de state é necessário.

A trilha auditória — o coração do pedido — vive em `.hspec/tasks/<slug>/pr-review/round-NN.md`, um arquivo por rodada (decisão #4). O schema é rígido: PR url, commits base/final, threads (com verdict, ação, porquê obrigatório, rebuttal literal se aplicável) e um resumo. O "porquê" em cada thread (inclusive em skips) é a coluna vertebral da auditoria pós-archive que o TASK.md exige.

Mecânica de commit: introduzimos o **stage `pr-review`** no `commit-task.sh` e em `lib/hspec_commit.sh` (decisão #5). Cada thread HIGH-CONFIDENCE corrigido vira um commit individual (`--stage pr-review --type fix|refactor|chore`, scope temático); ao final da rodada, um commit terminal único (`--stage pr-review --type docs`) sela o `round-NN.md` com todos os hashes já resolvidos. Push para o remote acontece com `AskUserQuestion` de confirmação (decisão #7) — auto-push puro foi rejeitado por ser side-effect de rede sem consentimento explícito.

Idempotência é primeira-classe: invocação num PR sem threads não-resolvidos reporta e sai sem commit, sem arquivo, sem mudança de estado (decisão #8). E o cut com a skill antiga é limpo nesta mesma task — `pr-review-resolver/scripts/fetch_unresolved_threads.py` migra pra dentro do plugin, o `SKILL.md` raiz e o resto do diretório `pr-review-resolver/` somem (decisão #9).

## 2. Out of scope (for this task)

- **Novo status no state-machine** (decisão #1 explicitamente rejeitou). Não criar `review-resolved` ou variantes.
- **Gate/aviso em `hspec-archive`** sobre threads abertos (decisão #6). Archive não passa a depender de `gh`/rede.
- **Cache local do estado de threads entre invocações.** Cada rodada faz fetch fresco da GraphQL — simplicidade > otimização.
- **Auto-push sem confirmação** (decisão #7 explicitamente exigiu prompt). Não implementar fast-path silencioso.
- **Criação de `round-NN.md` "no-op"** em PRs sem threads (decisão #8). Sem registro defensivo.
- **Manter `pr-review-resolver/` no projeto após esta task** (decisão #9). Coexistência rejeitada.
- **Integração com Jira / `hspec-update-ticket`** pós-review. Cada rodada de review não atualiza ticket — ticket update já é canal próprio do `hspec-update-ticket` pós-ship.

## 3. Open for planner

- **Investigation agents do `pr-review-resolver` original** (`codebase-analyzer`, `thoughts-locator`, `web-search-researcher`). Constraint travado: subsumir o conteúdo da skill (decisão #2). Pendente verificar se esses tipos de subagent existem no marketplace deste repo; se não, decidir entre (a) usar `Agent` genérico com prompts equivalentes, (b) usar `Explore` (subagent de busca read-only que existe no harness), ou (c) declarar dependência externa. Esta é decisão de planning porque exige leitura da definição de subagents disponíveis.
- **Mapeamento exato `--type` default para o stage `pr-review`** em `hspec_stage_default_type`. Constraint: commit terminal do artefato usa `docs`; code-fixes usam `--type` override (`fix`/`refactor`/`chore`/`perf`). Planner decide se o default é `docs` (mais comum em volume de commits? só 1 por rodada vs N) ou ausente (forçando `--type` explícito sempre).
- **Inclusão de `pr-review` na leak-guard regex** de `hspec_validate_subject` em `lib/hspec_commit.sh` (linha 148). Constraint: stage não pode vazar como token whitespace-delim no subject (consistente com `grill|plan|audit|...`).
- **Body obrigatório do commit terminal `pr-review`?** Constraint: o artefato `round-NN.md` já carrega o porquê de cada thread; body do commit terminal pode ser opcional (lista curta de hashes incluídos) ou empty. Planner decide via `hspec_stage_requires_body`.
- **Confirmação granular por ação vs. confirmação em bloco.** Original `pr-review-resolver` apresenta um relatório consolidado e pede aprovação em bloco. Constraint: manter UX no estilo subsume (decisão #2). Planner decide se mantém bloco único ou quebra (ex.: confirmar fixes em bloco mas rebuttals individualmente — replies pt-BR são públicas).
- **Detecção do número da rodada.** Constraint: arquivos sob `pr-review/` no formato `round-NN.md`. Planner escolhe entre (a) contar arquivos existentes + 1, (b) ler maior NN existente + 1, (c) flag `--round=N` para override. Mecânico mas precisa de regra explícita pra colisão.
- **Estratégia em caso de rebase/force-push do branch entre rodadas.** O `pr-review-resolver` original valida sync com remote no Step 0. Planner decide se a nova skill aborta em branch divergente, faz `git pull --rebase` automático com confirmação, ou simplesmente exige tree limpa.
- **Comportamento quando `state.json.pr_url` está ausente ou inválido** (ex.: PR foi fechado manualmente fora do fluxo hspec). Constraint: pré-condição é `shipped`, mas robustez exige checar `pr_url` antes de bater na API.

## 4. Suggested entry points

- `pr-review-resolver/SKILL.md` — conteúdo base que vai ser subsumido (decisão #2); referência para o workflow, confidence tiers, e mandato pt-BR de replies.
- `pr-review-resolver/scripts/fetch_unresolved_threads.py` — script a ser movido para `plugins/engineering/skills/hspec-pr-comments-review/scripts/` (decisão #9).
- `plugins/engineering/skills/hspec-ship/SKILL.md` — modelo de skill cerimonial com pré-condição de estado e persistência via `hspec-state.sh`; também documenta `set-ship-fields` (linha 94) que persiste `pr_url`.
- `plugins/engineering/skills/hspec-audit/SKILL.md` — modelo para skill multi-stage com commits em pontos canônicos via `commit-task.sh`.
- `plugins/engineering/commands/hspec-archive.md` — exemplo de orquestração determinística e referência do que NÃO mudar (decisão #6).
- `plugins/engineering/scripts/commit-task.sh:151,156` — enum de stages a ser estendido com `pr-review`.
- `plugins/engineering/scripts/lib/hspec_commit.sh:28-50` — `hspec_stage_default_type` e `hspec_stage_requires_body` a serem estendidos; linha 148 carrega a leak-guard regex.
- `plugins/engineering/scripts/hspec-state.sh` — fonte das mensagens canônicas pt-BR de assert/transition; reutilizada na pré-condição de `shipped`.
