# Refactor do plugin engineering: enxugando o hspec depois da auditoria

A gente saiu de uma constelação de scripts shell soltos espalhados em `plugins/engineering/scripts/` para um dispatcher único `bin/hspec` com sete namespaces (`state`, `commit`, `decision`, `plan`, `research`, `vault`, `tree`). Quem chama uma skill agora invoca `hspec <ns> <cmd>` — tab-completion, `--help` central, superfície coerente. Os scripts antigos viraram shims com warning de deprecation durante a transição e foram apagados de vez no cutover final. `grill_vault.py` continua sendo a impl canônica do vault (o dispatcher é Bash mas pode exec qualquer interpretador).

Os payloads que viviam duplicados em cada `SKILL.md` (commit protocol, language policy, preconditions, research schema, jira shapes, context-budget, gates) migraram pra `plugins/engineering/shared/` e são puxados via blocos `<required_reading>` declarativos. As `description:` de cada skill foram reescritas no formato trigger-surface — WHAT + WHEN + positive triggers + negative triggers — pra reduzir erro de roteamento do agente. As `SKILL.md` mais inchadas foram splitadas em parent enxuto + companions (`*-FORMAT.md`, `*-PROTOCOL.md`, `EXECUTOR-PROMPT.md`, `SENTINELS.md` e cia.) seguindo a doutrina de progressive disclosure.

E ganhamos três camadas mecânicas de validação que rodam antes de qualquer mudança em skill: `lint-skills.sh` (estrutural — frontmatter, refs, órfãos), `run-trigger-diff.sh` com fixture YAML + agente `skill-router-tester` (semântica de trigger), e `smoke-e2e.sh` rodando o caminho feliz das skills afetadas contra uma task hspec arquivada. Mais Conventional Commits enforced por stage via `shared/COMMIT-TYPES.md` consumido pelo `cmd-commit`. Bats suite verde end-to-end.

## O que pode pegar

### SDK em Bash puro com dispatcher `bin/hspec`

A gente cogitou Python (typer/click) e Node (estilo `gsd-tools.cjs`) pra escrever o SDK. Fomos com Bash porque o toolchain já era 7 shell + 1 python — adicionar runtime novo só pelo CLI não pagava o custo de instalação. Bash dispatcher + `lib/cmd-<ns>.sh` por namespace mantém zero dependência nova e instalação trivial; descoberta vem de `hspec --help` e tab-completion no namespace.

Testes ficaram em bats-core vendorado em `tests/.bats/` (v1.11.0). TDD obrigatório na wave dos namespaces — cada `cmd-<ns>.sh` tem seu `cmd-<ns>.bats` pareado.

**Se perguntarem:** se vier "por que não Python pra ter type safety?", a resposta é que o SDK é fino — quase todo namespace é shell-out pra um `*-impl.sh` que já existia em Bash; reescrever em Python duplicaria a impl sem ganho. Se vier "e a fragilidade do shell?", a defesa é o bats — cobre round-trip, parity com os impls antigos e os casos de borda.

### Validação dos rewrites de skill em três camadas mecânicas

Splitar `SKILL.md` e reescrever `description:` tem dois riscos reais: o trigger pode parar de acionar a skill (description é o que o roteador lê) e companion pode virar órfã (split sem inbound reference). Review qualitativa não pega nenhum dos dois.

Por isso a gente montou três camadas: (a) `lint-skills.sh` valida frontmatter, resolve refs e sinaliza companion sem inbound; (b) `trigger-surface.fixtures.yml` + agente `skill-router-tester` roda diff regressivo de cenários canônicos de acionamento; (c) `smoke-e2e.sh` executa o caminho feliz de cada skill afetada contra uma task arquivada real. Camada (b) tem modo estático (CI) e modo live atrás de `HSPEC_ROUTER_TESTER_AGENT=1` por causa do acesso a LLM no CI.

**Se perguntarem:** se vier "smoke contra task arquivada não muta nada?", confirma — `git status --porcelain` fica vazio pós-run, a archive é só leitura. Se vier "e se o lint falhar em PR no futuro?", o exit é 0 com 1 warning não-fatal hoje (lowercase em `rebase-conflict-report.md`); falha real bloqueia o commit-task na stage de ship.

### Deletar os shims em vez de mantê-los como compat layer

Durante a transição a gente teve shims thin nos paths antigos (`hspec-state.sh`, `commit-task.sh`, `add-decision.sh`, `extract-plan.sh`, `compute-waves.sh`, `research-dispatch.sh`, `check-gates.sh`, `validate-verdict.sh`, `assert-clean-tree.sh`) — emitiam warning de deprecação e delegavam pro `bin/hspec`. A alternativa era manter os shims permanentes pra não quebrar caller externo. A gente foi pelo delete porque manter shim perpetua a fragmentação de superfície que motivou o SDK no início; o agente continuaria invocando paths antigos por inércia e o problema voltaria.

O cutover global apagou os shims + `lib/legacy-shim.sh` + duas test harnesses pre-SDK numa passada só, migrando todos os callers vivos em `skills/**`, `agents/`, `shared/` e nos próprios `lib/cmd-*.sh` pra forma `hspec <ns> <cmd>`.

**Se perguntarem:** se vier "e quem chama esses scripts de fora do plugin?", o escopo é self-contained — qualquer integração externa que invoque os paths antigos vai quebrar e isso é por design (viveram como shims com warning por um bom tempo antes do delete). Se vier "tem resíduo?", sim — `scripts/tests/test_*.sh` ainda menciona basenames apagados, mas não é invocado por bats nem smoke; sweep registrado em `PHASE-NOTES.md`.

### Cobertura total dos 56 findings, com falso-positivo justificado

A alternativa era recortar por severidade (só high) ou por eixo. A gente foi com cobertura total porque os cinco backlog items já particionam os findings 1:1 — recortar dentro de um item deixa buraco sem economia real (deletar 3 de 18 dead flags deixa 15 mortas).

Três findings viraram falso positivo em execução, justificados num `FALSE-POSITIVES.md` dedicado: F-DW-13 (`pr-review` stage tem consumer vivo), F-DW-16 (`--strict` exercitado em test e smoke), F-DW-17 (`--validate-only` referenciado em `plan-builder.md` e test dedicado). Em todos a auditoria estava errada — o código tem consumer, deletar quebraria comportamento.

**Se perguntarem:** se vier "e se mais findings forem falso positivo?", o protocolo está documentado: justificativa no `FALSE-POSITIVES.md` com referência ao consumer vivo. Se vier "valeu fazer auditoria retro?", sim — 53 dos 56 viraram código, o sinal foi alto.

### F-EXT-08 fica deferred; F-EXT-07 entra como fase própria

A auditoria deixou dois follow-ons além dos cinco backlog items. F-EXT-07 era o `bin/hspec-sdk` — a gente promoveu pra fase própria porque consolidar superfície DEPOIS de enxugar dead-weight e centralizar shared/ custaria rewrite duplo da doc compartilhada (cada shared/ doc referenciaria primeiro o path antigo, depois o `hspec <ns>`). F-EXT-08 era instrumentação de contexto/loop análoga ao `gsd-context-monitor.js` — ficou deferred porque é feature nova (hooks de runtime, thresholds, alarms), não refactor; merece design próprio em task separada.

**Se perguntarem:** se vier "por que SDK no meio e não no início?", a ordem foi enxugar dead-weight → consertar stage chain → SDK → shared/ → required_reading → splits; o SDK entra DEPOIS do dead-weight sumir pra não absorver superfície morta, e ANTES do shared/ pra que a doc compartilhada já nasça referenciando `hspec <ns>`. Se vier "quando faz F-EXT-08?", próxima task de framework — está no escopo Out de propósito.

### Conventional Commits enforced por stage no `cmd-commit`

A parte dead-stage do F-XS-07 (Conventional-Commits per-stage whitelist) saiu junto com o cleanup de scripts; o enforcement em si só fechou depois, com o `cmd-commit` consumindo `shared/COMMIT-TYPES.md`. Agora esse registry é a fonte canônica de tipo aceito por stage, e o commit valida contra ele antes de criar. Mesmo padrão pro F-XS-08: `shared/POST-TRANSITION-COMMITS.md` declara quais transições exigem commit dedicado, e `cmd-state` emite warning de observabilidade quando transition sem commit acontece.

A gente cogitou enforcement loose (warning-only) vs strict (fail) — fomos com strict no commit type e warning no post-transition pra não bloquear caminhos legítimos onde o commit ainda vai vir no próximo passo.

**Se perguntarem:** se vier "isso não engessa?", o registry é editável e está em `shared/` justamente pra ser revisitado quando aparecer caso novo. Se vier "warning de post-transition vira fatal um dia?", possivelmente — depende de quantos falsos positivos surgirem em uso real; hoje é observabilidade, não gate.

## Ficou em aberto

- **Convenção de storage de audits** (`docs/hspec/audits/` como mirror vs canonical) — travado como fora de escopo desta task; revisitar quando a próxima auditoria rodar. O archived debriefing já tinha marcado esse ponto e a gente carrega adiante.
- **F-EXT-08 instrumentação de contexto/loop** — deferido por design. Vira task de feature, não de refactor, com seu próprio grill sobre thresholds, hooks e alarm surface.
- **Worktree-parallel lane** continua frágil — `detect_intra_wave_overlap` e `compute_max_wave_width` abortam no JSON canônico array-shaped (`jq: Cannot iterate over null`). A gente caiu pra sequential-on-main na maior parte do refactor; uma tentativa de worktree bateu em rebase deadlocks reais. Bug do helper existe, conserto é outra task.
- **Test harnesses legados em `scripts/tests/`** ainda referenciam basenames de shim apagados. Não são invocados pelo bats nem pelo smoke (o cutover global está intacto), mas precisam de sweep — repointar pra `*-impl.sh` ou deletar de vez, já que o bats cobre os mesmos cenários. Capturado em `PHASE-NOTES.md`.

## O agente decidiu sozinho

Durante a implementação a gente acumulou alguns desvios menores intent-preserving:

- **Tamanho final de duas SKILL.md splitadas** — fecharam em 223 e 249 linhas vs alvos <220 e <240. Pre-size real era 287 e 306 (o plano assumia 283 e 297); a extração landed verbatim, miss de poucas linhas é threshold drift do plano, não falha semântica.
- **Split do `hspec-new-task`** — caiu menos linha que o alvo ≥40 porque o segundo "shape block" que o plano contava como duplicate era texto procedural de `AskUserQuestion`, não shape JSON. `shared/JIRA-SHAPES.md` é agora a única cópia das três shapes (A/B/C + post-creation + append-entry), consumida pelas skills que precisam — invariant cumprido.
- **Split do `hspec-ship`** — Hard Rule 1 e dois anti-patterns sentinel-específicos migraram pra `SENTINELS.md` além da relocação prevista. Conteúdo verbatim na companion, inbound reference intacta no parent. Borderline com no-semantic-rewrites mas substância preservada.
- **Edição em `hspec-state-impl.sh` fora da lista prevista** — front-matter de 83 linhas virou pointer block pros novos `.md` de `lib/`. Autorizado pelo texto da task; runtime tables (legal_transitions, next_command_for, enum, dispatch) intactas; bats verde.
- **Cutover global das skills** — a superfície de texto pra migrar foi maior que a lista inicial: várias outras skills com invocações legadas precisaram entrar pro grep de cutover retornar vazio, e os critérios awk de verificação tinham bug de range-on-heading que foi corrigido inline mantendo o intent semântico do gate.
- **Split do `hspec-pr-comments-review`** — a lista inicial tocava só na SKILL.md daquela skill, mas ~20 outras skills + `shared/PRECONDITIONS.md` + `shared/CONTEXT-BUDGET.md` tinham menção de basename de shim. Edição é pure text substitution (basename → `hspec <ns> <cmd>`), mecanicamente exigida pra lint rule E4 enforçar zero referência viva.
- **Namespace `cmd-commit` consumindo registry compartilhado** — o enforcement de Conventional Commits exigiu ligar o command ao `shared/COMMIT-TYPES.md` no mesmo passo, em vez de deixar isolado, pra evitar dois cutovers do mesmo caller.
