# FINDINGS: 2026-05-16-revisar-engineering-plugin

**Generated:** 2026-05-16 | **Grilled decisions:** 6

## 1. Narrative thread

A auditoria do plugin `engineering` levantou um único hotspot estrutural e uma família de fragilidades de raciocínio repetido. O hotspot é o `plan.md`: hoje os campos canônicos (`id`, `depends_on`, `files_to_touch`, `verification_criteria`) vivem em prosa markdown, forçando o `hspec-implement-plan` a fazer regex em texto livre para computar waves e empurrando para o `plan-feasibility-judge` a tarefa de auditar mera presença de campos. A decisão #1 fecha isso espelhando o padrão do GSD — um único `plan.md` com YAML frontmatter + blocos `<task>` XML-like — com um script `extract-plan.sh` que produz JSON canônico consumido tanto pelo orchestrator quanto pelos judges.

A família de fragilidades vem do gate "ler `state.json`, validar status, abortar com mensagem específica" replicado em 6 commands do framework. Cada command re-codifica a whitelist de transições válidas; adicionar um estado novo significa lembrar de editar todos. A decisão #2 colapsa isso em um único `hspec-state.sh` com subcomandos `get`/`assert`/`transition`, com tabela de transições embutida (sem arquivo de dados separado), e a decisão #3 dá um passo além do GSD: o próprio script emite a mensagem pt-BR canônica, deixando as skills só propagarem o stderr. A matriz fechada na decisão #4 é forward-linear com um único backward (`planning → grilled`, acionado por BLOCK ou abortar planejamento); archive não é estado da máquina, é operação ortogonal.

O escopo total de scripts novos (decisão #5) ficou em 8: dois críticos (`extract-plan.sh`, `compute-waves.sh`), `hspec-state.sh` (já desenhado), e 5 úteis menores (`archive-task.sh`, `init-hspec.sh`, `gen-slug.sh`, `validate-verdict.sh`, `commit-task.sh`). `new-adr.sh` ficou explicitamente fora — ADRs são raros por design, fragilidade marginal. A linguagem (decisão #6) é híbrida deliberadamente: bash+jq nos 6 simples (segue precedente do `add-decision.sh`), Python+PyYAML nos 2 pesados (`extract-plan.sh` precisa parsear YAML+XML, `compute-waves.sh` faz topo-sort com detecção de ciclos — terreno onde bash vira pesadelo de regex).

A direção é coerente: cada script criado destrava um ponto onde o agente raciocinava sobre algo que tem resposta única e mecanizável, e os dois críticos (`extract-plan.sh` + `compute-waves.sh`) destravam em cascata o que o `plan-feasibility-judge` precisa fazer e o que o `hspec-implement-plan` precisa parsear.

## 2. Out of scope (for this task)

- **`new-adr.sh`** — gerar próximo `docs/adr/NNNN-*.md` sequencial. Considerado e rejeitado por baixa frequência (ADRs são oferecidos sparsely por design; raciocínio do agente é aceitável).
- **Mudar `add-decision.sh`** — o script existente fica como está; sua tabela de inferência `status → phase` continua sendo a fonte de verdade desse mapeamento (a `hspec-state.sh` não substitui).
- **Reformular `CONTEXT.md` ou criar ADRs** — nenhuma decisão deste grill atravessa o bar de ADR (são internas ao framework, não ao projeto-host) e nenhum termo novo foi cunhado pra glossário.
- **Migrar artefatos existentes** — não há `plan.md` antigo no formato prosa pra migrar; a mudança vale só pra planos novos.

## 3. Open for planner

- **Schema exato dos blocos `<task>`** — decidido que existem (`<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>`, `<notes>`), mas a sintaxe interna de cada filho (CSV vs lista markdown dentro do XML; atributos vs filhos) fica pro plan-builder e pra reescrita do `PLAN-FORMAT.md`. Constraint: tem que ser extraível deterministicamente pelo `extract-plan.sh`.
- **Formato de saída do `extract-plan.sh`** — JSON, mas o shape exato (array plano de tasks vs aninhado por fase; se inclui frontmatter do plano ou só tasks) fica pro planner alinhar com o que `compute-waves.sh` e os judges precisam.
- **Quais commands chamam `hspec-state.sh` `assert` vs `transition` e em que pontos** — o gate de pré-condição é claro (todo command faz `assert` no início). O ponto exato de `transition` dentro do fluxo de cada skill (antes ou depois do trabalho, em qual checkpoint) precisa ser mapeado. Constraint: transition é estrita, então cada skill tem ponto único de transição.
- **Onde a tabela `status → próximo-comando` pra mensagens de erro vive no `hspec-state.sh`** — função/array/case bash. Constraint: única (decisão #3) e em pt-BR.
- **Tratamento de colisão em `archive-task.sh`** — se `archived/<slug>` já existe (raro mas possível em re-runs), qual estratégia: sufixo timestamp, abort com erro, sobrescrever. Constraint: nunca destrutivo silenciosamente.

## 4. Suggested entry points

- `plugins/engineering/scripts/add-decision.sh` — precedente de estilo (bash+jq, walk-up `.hspec/`, atomic write via `.tmp` + `mv`). Os 6 scripts bash novos devem seguir o mesmo padrão.
- `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` — alvo principal de reescrita (decisão #1).
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` — orquestra plan-builder; precisa apontar pro novo formato e pro `extract-plan.sh`.
- `plugins/engineering/agents/plan-builder.md` — agente que gera o plan; precisa do novo template.
- `plugins/engineering/agents/plan-feasibility-judge.md` — passa a auditar JSON extraído em vez de prosa.
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` — substitui prosa de "compute waves topologically" por chamada ao `compute-waves.sh`; substitui prosa de validação de estado por `hspec-state.sh assert`.
- `plugins/engineering/commands/hspec-{new-task,grill,create-plan,implement-plan,audit,archive}.md` — todos os 6 ganham `hspec-state.sh assert` no Step 1 substituindo o gate em prosa.
- `plugins/engineering/skills/hspec-new-task/SKILL.md` — passa a usar `gen-slug.sh` e `init-hspec.sh`.
- `plugins/engineering/skills/hspec-audit/SKILL.md` — opcionalmente usa `validate-verdict.sh` antes de confiar em PASS dos judges.
- `~/.claude/agents/gsd-planner.md` linhas 419-480 — referência para o padrão YAML frontmatter + blocos `<task>` XML que vamos espelhar.
