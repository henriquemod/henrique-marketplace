# UI research gate entre grill e planning + retrofit do research gate

A gente trouxe pro hspec o conceito de "fase UI" que o GSD tem, mas com uma virada: virou um **gate opcional** que dispara entre o grill e o planning quando a task toca em frontend. Quando o gate roda, o trabalho se divide em duas frentes paralelas — um Codex em background coletando dados programáticos de UI/padrões de frontend, e o próprio claude code rodando um **visual companion** (portado do superpowers/brainstorming) pra decidir como tela/componente vai ser montado. As duas frentes convergem num `UI-RESEARCH.md` único que o planner consome.

No caminho, a gente aproveitou e padronizou o research gate antigo também — ele tava inline dentro de `hspec-create-plan` (Step 1.5) e virou skill irmã standalone `/engineering:hspec-research`. Agora `hspec-create-plan` é um gatekeeper burro: lê `state.json.{ui,research}.required`, chama `check-gates.sh`, e bloqueia se faltar artefato. Quem decide se a task precisa de UI é o `hspec-grill` no final, via heurística textual + AskUserQuestion.

Em `plugins/engineering/skills/` agora vivem três skills irmãs (`hspec-research`, `hspec-ui-research`, `hspec-create-plan`) com responsabilidade clara: as duas primeiras produzem artefato, a terceira bloqueia quem chegou sem artefato.

## O que pode pegar

### Por que skill irmã standalone em vez de gate inline

A gente cogitou manter o gate inline dentro do `hspec-create-plan` (que é como o research gate vivia antes) ou disparar a skill via delegação cruzada sem bloqueio. Foi com skill standalone bloqueante porque é o padrão que o GSD usa em `ui-phase.md` e porque mantém o `hspec-create-plan` enxuto — ele vira detector+gatekeeper, e quem faz o trabalho real é a skill irmã. Aplicar o mesmo refactor no research gate antigo de quebra eliminou a coexistência de duas filosofias.

**Se perguntarem:** se vier "mas isso não fica chato pro usuário, ter que rodar uma skill separada?", a resposta é que o gate é **bloqueante** — `hspec-create-plan` recusa rodar se a flag tá `required:true` e o artefato não existe, então o usuário é guiado direto pro próximo comando. Se vier "e se o usuário quiser pular?", aí tem `--skip-ui-phase` / `--skip-research` (decisão #12, flags individuais explícitas em vez de `--skip-gate <name>` genérico).

### Schema flat `state.json.ui = {required: bool}` em vez de bloco `gates` agrupado

Inicialmente a inclinação era um bloco `gates.<name>.{required,completed,skipped,artifact}`. A gente foi investigar o GSD direto e descobriu que ele **não** persiste `completed` — a verdade da conclusão tá no disco (presença de `*-UI-SPEC.md`). Aplicamos a mesma filosofia: schema flat top-level espelhando o bloco `jira` já existente, e "completed" é inferido por `[ -f UI-RESEARCH.md ]`. Skip é flag runtime de quem invoca o `hspec-create-plan`, não estado persistente da task.

**Se perguntarem:** se vier "mas isso não vai dar inconsistência se alguém mexer no disco?", a resposta é que o disco É a fonte da verdade — não tem como ficar "completed:true sem artefato". Se vier "e tasks antigas que não têm o bloco `ui`?", aí tem migração lazy via `jq '.ui // {required:false}'` aplicada no primeiro `hspec-create-plan` (phase 03 T-03).

### Paralelismo Codex + visual companion com sync por stamp file

A intenção do TASK.md era literal: "deixar o codex rodando em background enquanto o usuário passa pelos questionarios do visual companion". A gente montou exatamente isso — `research-dispatch.sh` (que já existia, low effort, fast mode) dispara o Codex em background escrevendo em `ui-research/programmatic/`, e ao mesmo tempo o agente conduz o visual companion em foreground escrevendo em `ui-research/visual/`. Quando o visual termina, polling de stamp file `.done` com timeout escalonado de 60s + AskUserQuestion 3-opções (aguardar mais / cancelar Codex / abortar gate).

**Se perguntarem:** se vier "por que não notificação push em vez de polling?", a resposta é que stamp file é o padrão já estabelecido pelo research-dispatch (sem dependência de infra de hook). Se vier "60s não é pouco?", aí é o caso patológico — Codex low-effort termina em segundos enquanto o visual companion com humano leva muito mais; polling completa imediato no caso comum.

### Portar `brainstorming/scripts/` integral em vez de symlink ou Skill tool

O visual companion precisa de um servidor local (`server.cjs`, `start-server.sh`, `helper.js`, `frame-template.html`) — sem isso a skill não funciona. A gente cogitou symlink pra `brainstorming/scripts/` ou reusar a skill `brainstorming` via Skill tool. Foi com portagem integral porque (a) o plugin tem que ser publicável standalone sem dependência de arquivos fora do repo, e (b) o fluxo terminal do `brainstorming/SKILL.md` (etapas 5-9: design doc, spec review, handoff pra writing-plans) **conflita** com o que a gente precisa aqui — responsabilidade dessa parte é do `hspec-create-plan`. Subset cirúrgico: só etapas 2-4 do brainstorming + `visual-companion.md` integral, materializados em `VISUAL-COMPANION.md` dentro da skill.

**Se perguntarem:** se vier "isso não vai dar drift entre as duas cópias?", a resposta é que o `brainstorming/` local permanece em `.gitignore` como referência histórica — a cópia portada é a canônica. Se vier "e se o superpower atualizar o server?", aí a gente avalia o diff e porta de novo conscientemente — não é dependência runtime.

### Retrofit do research gate na mesma task em vez de diferir

Quando a gente travou que o UI gate vira skill standalone, ficou um problema imediato: o research gate antigo continua inline em `hspec-create-plan`. Coexistência de duas filosofias seria tech debt eterno. A gente optou por extrair o research gate pra `/engineering:hspec-research` **nesta mesma task** — cut-over atômico, sem feature flag. Agora os dois gates seguem o mesmo padrão (state flag + artefato no disco + `check-gates.sh`).

**Se perguntarem:** se vier "dobrar escopo no meio da task não é arriscado?", a resposta é que o custo de não fazer agora é maior — cada manutenção futura no `hspec-create-plan` ia ter que lidar com as duas filosofias. Se vier "e se quebrar algo no fluxo de research existente?", aí tem o smoke test (phase 01 T-04, commit `ea9ecf8`) que valida 6 critérios determinísticos.

### Gates não transicionam status — task fica `grilled` durante a execução

A gente cogitou estados intermediários (`researching`, `ui-researching`) ou um estado guarda-chuva `gating`. Investigação direta do GSD em `~/.claude/get-shit-done/workflows/ui-phase.md` mostrou que o `ui-phase` lá **não** transiciona phase status — a única coisa que escreve é `state.record-session` (waypoint de retomada, ortogonal ao ciclo de vida). Aplicamos a mesma filosofia: status fica `grilled` durante execução de qualquer gate, e re-entrância é resolvida via stamp file no disco.

**Se perguntarem:** se vier "e como o usuário sabe que tá no meio de um gate?", a resposta é a presença/ausência do artefato + stamp file. Se vier "e se a state machine evoluir e precisar de um estado novo?", aí a gente revisita — mas a invariante atual ("`hspec-create-plan` exige `grilled`") fica preservada.

## O agente decidiu sozinho

- **Switch de worktree-paralelo pra sequential-on-main no meio da phase 01.** O harness de worktrees tava criando workspaces a partir de um commit base velho (`1f4d051`) em vez do HEAD atual. T-04 chegou a rodar uma vez em worktree stale reportando falsamente 6 fails. O agente descartou o worktree, escalou pro usuário, e seguiu sequential pelas 16 tasks restantes. O racional que dá pra inferir: paralelismo só agrega quando as tasks são independentes; quando uma task precisa **observar** output de tasks anteriores (smoke checks, lazy migration), worktree stale é veneno. Não virou decisão formal porque não mudou o produto final — só o método de chegar nele.

- **Phase 03 T-01 documentou o schema `ui` no header do `hspec-state.sh` em vez de adicionar validação ativa.** O script já tem schema implícito via uso; o agente optou por documentar o bloco no comentário do header em vez de adicionar uma checagem ativa. O racional inferível: validação ativa de schema seria over-engineering pro escopo da phase — `check-gates.sh` já lida com ausência via `// {required:false}`. Se aparecer task futura precisando validar shape do `state.json`, aí entra.
