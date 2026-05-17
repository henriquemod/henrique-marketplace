# FINDINGS: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co

**Generated:** 2026-05-17 | **Grilled decisions:** 12

## 1. Narrative thread

A intenção do TASK.md é portar o conceito de "fase UI" do GSD para o hspec como um gate opcional entre grill e planning, com ramificação em dois trabalhos paralelos (Codex programático + visual companion humano). O grill expandiu essa intenção em uma arquitetura uniforme de gates pré-plan e, no caminho, dobrou o escopo para também refatorar o research gate atual.

A decisão estrutural (decision #1) trava a topologia: o gate vive como **skill irmã standalone** (`/engineering:hspec-ui-research`), e `hspec-create-plan` opera como **gatekeeper bloqueante** — não como executor inline. Isso espelha o padrão GSD investigado em `~/.claude/get-shit-done/workflows/ui-phase.md`. A decisão #9 estende esse padrão retroativamente ao research gate inline existente (Step 1.5 de `hspec-create-plan`), extraindo-o para `/engineering:hspec-research`. Filosofia uniforme em todos os gates pré-plan: ninguém roda inline.

A forma do estado é a parte mais sutil. A investigação direta do GSD revelou que ele **não** usa um bloco `gates.<x>.completed` mutável — a verdade da conclusão vive em disco (presença de `*-UI-SPEC.md`). Inicialmente recomendei um bloco `gates` agrupado; a investigação me fez recalibrar para **flat top-level por concern** (`state.json.ui = {required: bool}` e análogo para research), idiomaticamente alinhado ao bloco `jira` já existente (decision #3). "Completed" e "skipped" não são campos: completion é inferida pelo artefato no disco; skip é flag de runtime do `hspec-create-plan`, não estado persistente da task — porque skip é decisão do momento, não propriedade da task. Decision #11 fecha a coerência: skills de gate **não** transicionam status — task permanece em `grilled` durante a execução, gates são satélites produtores de artefato.

O fluxo interno do UI gate (decisions #5, #6, #7) preserva literalmente a intenção do TASK.md: Codex em background via `research-dispatch.sh` (já existente, baixo effort, fast mode) escrevendo em `ui-research/programmatic/`, enquanto agente conduz visual companion portado do superpowers/brainstorming em foreground, com sync por stamp file ao final. Subset portado é deliberadamente magro — só etapas 2-4 do `brainstorming/SKILL.md` (oferta do companion, perguntas one-at-a-time, 2-3 approaches) mais o `visual-companion.md` integral, materializados em `VISUAL-COMPANION.md` auxiliar dentro da skill (decision #6). Etapas de design-doc/spec-review/handoff-para-writing-plans NÃO entram — são responsabilidade de `hspec-create-plan`. Scripts de servidor do visual companion (decision #8) são portados integralmente do `brainstorming/scripts/` para dentro do plugin para garantir self-containment publicável.

A detecção das flags é híbrida (decisions #2, #4): grill roda heurística textual sobre `TASK.md + decisions.json + FINDINGS.md` ao final, e para cada sinal positivo dispara AskUserQuestion antes do "Concluir/Continuar". `hspec-create-plan` fica burro: lê flag, chama `check-gates.sh` (decision #10), bloqueia se `required && !exists(artifact) && !skip-flag`. `check-gates.sh` é o único denominador comum extraído entre as duas skills — fluxos internos divergem genuinamente (research = só Codex; ui-research = Codex paralelo + visual companion), então herança seria over-engineering. Escape via CLI explícito (decision #12): `--skip-ui-phase` e `--skip-research` como flags individuais, privilegiando descobribilidade sobre extensibilidade abstrata.

## 2. Out of scope (for this task)

- Bloco `gates` agrupado no state.json — considerado e rejeitado em favor de flat top-level por concern (decision #3).
- Estados de status novos (`researching`, `ui-researching`, `gating`) — rejeitados; state machine permanece intocada (decision #11).
- Reusar a skill `brainstorming` do superpowers via Skill tool — rejeitado por conflito de fluxo terminal (decision #6); portagem é cirúrgica.
- Flag CLI genérica `--skip-gate <name>` ou CSV `--skip-gates ui,research` — rejeitadas em favor de flags individuais explícitas (decision #12).
- Dois artefatos finais separados (`UI-RESEARCH-PROGRAMMATIC.md` + `UI-RESEARCH-VISUAL.md`) — rejeitados em favor de `UI-RESEARCH.md` único com seções top-level (decision #5).
- Notificação assíncrona via hook para término do Codex — rejeitada em favor de stamp-file + polling (decision #7).
- Migração do research gate para skill standalone como task separada — rejeitada; entra nesta task (decision #9).

## 3. Open for planner

- **Definição exata da heurística textual de detecção UI no grill** (decision #4). Lista de termos-âncora travada (`tela|component|layout|css|tsx|jsx|ui|botão|formulário|mockup|fluxo de usuário`); planner decide se vira regex única ou matcher modular, e se ranqueia sinais por força.
- **Estrutura do prompt `UI-RESEARCH-PROMPT.md` para o Codex** (decision #5). Já existe precedente em `RESEARCH-PROMPT.md`; planner define quais inputs (TASK.md, decisions.json, FINDINGS.md, paths frontend conhecidos) entram no briefing e qual schema de saída se espera em `ui-research/programmatic/`.
- **Algoritmo de polling do stamp file** (decision #7). Constraint travada: timeout escalonado default 60s, depois AskUserQuestion com 3 opções. Planner define intervalo de polling, formato do stamp file e como exit code do Codex é persistido.
- **Forma exata de invocação de `check-gates.sh`** dentro de `hspec-create-plan` (decision #10). Constraint: itera sobre lista declarativa `[ui, research]`; planner define formato de output (JSON? linhas? exit code?) e como `hspec-create-plan` consome o resultado.
- **Migração suave do research gate inline** (decision #9). Constraint: Step 1.5 atual de `hspec-create-plan` é removido; planner define se há período de coexistência (feature flag temporário) ou cut-over atômico.
- **Schema de migração do state.json para tasks existentes** (decision #3). Tasks já no disco não têm bloco `ui`/`research`. Planner define se há migração automática (default `required: false`), validação preguiçosa, ou regravação no primeiro `hspec-create-plan`.
- **Comportamento quando usuário roda `/engineering:hspec-ui-research` manualmente com `ui.required: false`** (decision #4 escape hatch). Planner define se a skill se recusa, executa silenciosamente, ou atualiza a flag post-hoc para `true`.

### Needs external research

- Modelo de processo do `start-server.sh` portado do `brainstorming/scripts/`: ele já lida com cleanup em SIGINT/SIGTERM, ou precisa de wrapper adicional para conviver com a sessão do agente?
- A pasta `brainstorming/scripts/` foi feita para rodar a partir de qualquer diretório, ou tem path assumptions relativos que quebram após mover para `plugins/engineering/skills/hspec-ui-research/scripts/`?

## 4. Suggested entry points

- `plugins/engineering/skills/hspec-create-plan/SKILL.md:Step 1.5` — research gate inline atual, alvo da extração (decision #9).
- `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` — prompt Codex existente, referência para o novo `UI-RESEARCH-PROMPT.md`.
- `plugins/engineering/scripts/research-dispatch.sh` — dispatch Codex reusado por ambas as skills (decisions #5, #7).
- `plugins/engineering/scripts/hspec-state.sh` — gerencia state.json; ganha campos `ui` e `research` no schema (decision #3).
- `plugins/engineering/skills/hspec-grill/SKILL.md` — recebe o synthesis-check com heurística antes do AskUserQuestion final (decision #4).
- `plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md:Needs external research` — precedente para detecção de research (decision #4).
- `brainstorming/SKILL.md` (local, .gitignore) — fonte do subset portado (decision #6).
- `brainstorming/visual-companion.md` (local, .gitignore) — guide canônico, portado integralmente.
- `brainstorming/scripts/{server.cjs, start-server.sh, stop-server.sh, helper.js, frame-template.html}` — portados para dentro do plugin (decision #8).
- `~/.claude/get-shit-done/workflows/ui-phase.md` — referência da filosofia GSD aplicada (decisions #3, #11).
- `.hspec/state.json` schema (commit `51e96df`) — precedente do bloco `research` parcial existente, baseline da expansão.
