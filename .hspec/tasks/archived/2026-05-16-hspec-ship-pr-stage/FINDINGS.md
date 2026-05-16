# FINDINGS: 2026-05-16-hspec-ship-pr-stage

**Generated:** 2026-05-16 | **Grilled decisions:** 6

## 1. Narrative thread

A etapa de ship encaixa como um novo estado `shipped` entre `audited` e o archive (decisão #1). Essa posição é forçada por uma dependência física: o PR body consome artefatos de `.hspec/tasks/<slug>/`, e o archive move essa pasta — ship antes do archive é a única ordem que não quebra paths. Como side-effect, preserva-se um checkpoint humano entre "auditoria aprovada" e "PR publicado", e mantém-se o invariante hspec de "um estado = um próximo comando".

A composição do PR body é o ponto onde o hspec se diferencia do GSD (decisão #2). O GSD precisa sintetizar artefatos no momento do ship porque não tem um DEBRIEFING; o hspec já tem — mas DEBRIEFING é defesa pessoal em pt-BR, tom errado pra revisor. A regra que sai disso é determinística-por-script-com-slots: script detecta template do repo (que sempre vence), preenche tudo que é fato (título, branch, links, decisões, diff stat), e a LLM só toca prosa em sentinelas explícitos `<!-- HSPEC:FILL ... -->`. DEBRIEFING enviesa o conteúdo, não o tom.

Quando o repo não tem template, o fallback é uma estrutura de 5 seções fixas (decisão #3): Summary (único slot de prosa), Changes (de `git diff --stat`), Key Decisions (filtrando `phase != "grill"` — interessam ao revisor apenas planning + implementation, conforme o enum atual de `decisions.json`), Verification (status do audit), e Trace (links relativos). Decisões de grill ficam fora porque são contextuais — quem revisa quer ver desvios de plano e decisões de implementação, não o histórico de pensamento do autor.

Plumbing operacional foi travado em bloco (decisão #4) com uma restrição explícita do usuário: **o PR não menciona o framework**. Título vem do Goal do TASK.md em ~70 chars, sem prefixo `[hspec]`; idioma do body é detectado do `git log`; PR é sempre ready (audit já passou); confirmação humana mostra preview antes do `gh pr create`. Pre-flight bloqueia em working tree sujo, branch igual à base, `gh` não autenticado, ou state inconsistente.

Reentrância (decisão #5) é resolvida por detecção: o ship começa com `gh pr list --head <branch>` e adota PRs existentes — cobre crash pós-create, dupla execução, e PR aberto manualmente pelo humano. O `pr_url` é persistido em `state.json` como fonte de verdade, e falhas em `gh pr create` deliberadamente não transicionam pra `shipped`, garantindo idempotência.

Por fim, o desenho carrega um único ponto de extensão pra Jira (decisão #6): campo `ticket` opcional em `state.json`, slot no header do PR body, e prefixo opcional no título via config. Zero código de integração agora — apenas string de referência. A task futura de Jira só preenche o campo, sem mexer em state machine nem em shape de body.

## 2. Out of scope (for this task)

- **Integração runtime com Jira/acli/MCP** — explicitamente vetado pelo usuário; ticket é só string de referência hoje (decisão #6).
- **Reuso da skill `branch-to-pr` como dependência** — explicitamente out por TASK.md; serve apenas como referência conceitual.
- **Code review automatizado pós-PR** (análogo ao `workflow.code_review_command` do GSD) — usuário já tem `/ultrareview` e fluxos próprios; não duplicar.
- **Atualização do `hspec-archive` pra aceitar transição de `shipped → archived`** — é consequência mecânica da decisão #1; vive no plano, não merece grilling.
- **Sub-task: code review automatizado pós-PR no estilo do GSD** — `gsd-ship` tem `workflow.code_review_command` opcional; deliberadamente fora porque colide com fluxos de review já existentes do usuário.

## 3. Open for planner

- **Estrutura de arquivos da skill `hspec-ship`**: seguir o padrão das skills existentes (`SKILL.md` + format docs em arquivos auxiliares). Constraint: deve viver em `plugins/engineering/skills/hspec-ship/`.
- **Formato exato dos sentinelas `<!-- HSPEC:FILL <slot> -->`**: a LLM precisa saber quais slots existem; planner decide se isso é doc por slot, enum num arquivo único, ou comentário inline no script.
- **Detecção de idioma do body via `git log`**: planner decide a heurística concreta (últimos N commits? análise de stopwords? config explícita prevalece?). Constraint: fallback en, override via `.hspec/config.json`.
- **Shape do `state.json` da task após ship**: precisa carregar `pr_url`, `ticket`, e o status `shipped`. Planner decide se há mais campos (timestamp do ship, commit SHA da branch no momento do ship, etc.) — constraint: o mínimo necessário pra reentrância idempotente.
- **Update do enum em `hspec-state.sh`**: adicionar `shipped` em `legal_transitions` (após `audited`) e `next_command_for` (`shipped → hspec-archive`, `audited → hspec-ship`). Constraint: não quebrar transições existentes.
- **Update do `hspec-archive` pra aceitar `shipped` além de `audited`**: planner decide se mantém ambos os pontos de entrada (escape hatch sem PR) ou força via `shipped`.
- **Pre-flight checks concretos**: planner decide ordem, mensagens pt-BR canônicas, e se rodam todos antes ou fail-fast.
- **Como o `AskUserQuestion` de preview renderiza body longo**: title+body completos podem estourar UI; planner decide truncar ou usar arquivo temporário pra revisão.

## 4. Suggested entry points

- `plugins/engineering/scripts/hspec-state.sh` — adicionar `shipped` em `legal_transitions` e `next_command_for`.
- `plugins/engineering/skills/hspec-audit/SKILL.md` — referência de orquestração de skill com judges/scripts; padrão a replicar.
- `plugins/engineering/skills/hspec-audit/DEBRIEFING-FORMAT.md` — fonte autoritativa do conteúdo que enviesa o PR body.
- `plugins/engineering/skills/hspec-grill/DECISIONS-FORMAT.md` — schema de `decisions.json`, confirma o enum `grill|planning|implementation` que justifica o filtro de Key Decisions.
- `plugins/engineering/scripts/add-decision.sh` — referência de script auxiliar atômico (padrão de design pra os scripts do ship).
- `~/.claude/get-shit-done/workflows/ship.md` — referência conceitual GSD; pattern de pre-flight, push, PR body generation, base branch detection.
- `~/.claude/skills/branch-to-pr/` — referência conceitual de skill que abre PR (não dependência).
- `.github/PULL_REQUEST_TEMPLATE.md` e variantes — primeiro ponto de detecção do script; precedência sobre o body default do hspec.
