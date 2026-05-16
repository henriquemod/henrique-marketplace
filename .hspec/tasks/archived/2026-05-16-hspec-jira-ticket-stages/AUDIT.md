# AUDIT: 2026-05-16-hspec-jira-ticket-stages

**Audited:** 2026-05-16
**Status:** audited
**Commits:** 25 (range: `2793ae9..837c5ce`)

## 1. Intent

**Raw Intent (TASK.md, verbatim):**

> Esta na hora de criar mais uma etapa no hspec, na task antiga @.hspec/tasks/archived/2026-05-16-hspec-ship-pr-stage/ itroduziu a etapa de ship para a abertura do pr, aogra quero adicionar uma para a etapa do jira, hoje no meu fluxo de trabalho, ou eu ja inicio uma task com uma task jira aberta OU eu casualmente inicio uma task a carater quase que investigativo, acontece que as vezes a investigacao vai tao bem que ja embala na implementacao, nesse cenario eu normalmente me pego em uma situação delicada e acobo por so abrir o PR e ferir as praticas da empresa, vamos corrigir isso com um hspec preparado para solucionar meu problema, da forma que eu vejo, quando eu rodar o hspec-new-task eu ja posso passar uma task, e se nao for fornecido o proprio agente me pergunta, com isso podemos não so salvar essa task na config ou state, mas como o nome da pasta da task pode ter a task, ao inves da data, o que faz muito mais sentido, se eu não tiver uma task agora, podemos seguir sem, contudo podemos adicionar alguma prop nova no state ou so identificar que nao existe task atribuida e, ao termino do grill, sugerir nao so a atual proxima etapa mas como mostrar que o commando x tbm esta disponivel para abrir o ticket, pq isso? Normalmente depois do grill uma serie de decisoes foram tomadas e ja temos bastante material para suportar a abertura de uma task no jira, é o momento em que eu provavelmente terei a claresa de decidir se o que foi grillado vale virar uma task ou nao, outro ponto, essa task precisa ser criada com a narrativa correta, talvez no grill ja tenhamos ate detalhes de implementacoes, mas quando abrimos uma task no jira muitas vezes eh para iniciar uma investigacao, atuar em algo, dificilmente uma abertura de task vira com detalhas de implementacao que so ficam claros no momento que a analise de codigo acontece. Outro ponto também é, as vezes um grill pode resultar em mim identificando que a task que eu inicies é um beco sem saida, e nesse caso posso querer simplesmente nukar a task e limpar o estado para uma nova task clean. Esclarecido o fluxo de abertura para uma task agora vamos para o final do fluxo, apos a abertura de um PR o proxima etapa plausivel do fluxo é a interassão no ticket jira (se tiver), essa é a etapa onde sintetizamos o que foi realizado na atividade e adicionamos comentarios no ticked para dar clareza para quem vai apenas olhar o card, talvez a gestão, muitas vezes o QA vai olhar o ticket e sera la o que ele se baseara para fazer seus testes, entao é valido adicionar informações boas sobre como testar ou validar o que foi feito, etc.

**Goal (agent interpretation):** Integrar o ciclo Jira ao hspec em dois pontos — abertura (intake de ticket no `new-task` + sugestão pós-grill para criar ticket com narrativa investigativa) e fechamento (comentário-síntese pós-ship + transição). Inclui caminho de "nuke" para abortar tasks beco-sem-saída e naming `<TICKET>-<slug>` quando há ticket.

**Scope (TASK.md):** In — novos comandos no plugin `engineering` (open/update/nuke ticket), alterações em `hspec-new-task`/`hspec-grill`/`hspec-ship`, bloco `jira` no state. Out — definido durante grill (ver FINDINGS §Out of scope).

## 2. Grill phase

**Decisions locked:** 10 (decisions.json ids #1–#10, phase=grill).

- **#1** — Três comandos novos (`hspec-open-ticket`, `hspec-update-ticket`, `hspec-nuke`) com scripts dedicados falando direto com a REST API.
- **#2** — Linguagem: Python + stdlib; helpers em `lib/jira_common.py`.
- **#3** — Auth 100% via env vars (`JIRA_API_TOKEN`/`JIRA_USERNAME`/`JIRA_URL`); transição resolvida via LLM + cache no state.
- **#4** — Naming `<TICKET>-<slug>` quando há ticket; rename via `git mv` no cenário B.
- **#5** — Template fixo de 4 seções (Contexto/Objetivo/Escopo/Critérios) derivado do TASK.md, proibido referenciar grill/decisions/arquivos.
- **#6** — Update-ticket: 4 seções (Resumo/Mudou/Como testar/Links); idempotência via `state.jira.updates[]` append-only + AskUserQuestion-antes-do-draft.
- **#7** — Nuke: `git rm -rf` + commit, sem cemitério, sem reason file; guard com AskUserQuestion (Cancelar default).
- **#8** — Intake: `--ticket` flag OU AskUserQuestion 3 opções; validação regex local + GET remoto opcional; bloco `jira.origin`.
- **#9** — State machine linear não muda; bloco `jira` ortogonal; pré-condições por comando.
- **#10** — Scripts emitem JSON compacto em stdout / JSON `{ok:false, code, msg}` em stderr com enum fechado.

**Glossary deltas (CONTEXT.md):** *N/A — repo has no CONTEXT.md or docs/adr/ at audit time.*

**ADRs created:** *N/A — repo has no CONTEXT.md or docs/adr/ at audit time.*

**Open-for-planner items deferred:** 9 (ver FINDINGS §"Open for planner") — issue type default, ADF body, paridade `hspec-state.sh`, política de `git status` sujo, mapeamento pt-BR dos `code`, helpers em `jira_common.py`, composição com `add-decision.sh`, ponto de injeção da sugestão pós-grill, detecção de duplicate-ticket-creation.

## 3. Planning phase

**Decisions locked:** 0 (nenhuma decisão `phase=planning` em `decisions.json`).

**Plan mode:** multi-phase (3 phases — ver ROADMAP.md).

**Iterations to PASS:**
- Phase 01 (`jira-foundation-and-intake`): 3 / 3 (PASS no iter-3).
- Phase 02 (`hspec-open-ticket-and-nuke`): 3 / 3 (PASS no iter-3).
- Phase 03 (`hspec-update-ticket-and-ship-hook`): 2 / 3 (PASS no iter-2).

Revisões em `plan-reviews/iter-N/{feasibility,alignment}.json` por fase. Os judges apontaram, principalmente nos iter-1 de cada fase, granularidade insuficiente das tasks e falta de critérios verificáveis; as iterações seguintes quebraram tasks em steps (notavelmente Phase 03 T-01..T-08 mapeando o SKILL.md em 6 passos) e fixaram acceptance criteria por task, atingindo PASS.

**Open-for-planner items resolved vs. still open:**
- Resolved no planning: `jira_common.py` helpers (refletido em Phase 01 T-01..T-03), mapeamento dos `code` pt-BR (Phase 01 T-02 `format_error`), ponto de injeção da sugestão pós-grill (Phase 02 T-04 — skill, não state.sh), template ADF (mantido determinístico no `build-jira-issue-body.py`).
- Carregados para implementação: issue type default (assumido `Task` no `jira-create-issue.py`, sem flag `--issue-type`), paridade `hspec-state.sh` (não exposta — helpers só em Python conforme D9), política de `git status` sujo no rename (implementada inline no `hspec-open-ticket/SKILL.md`).
- Ainda em aberto pós-implementação: auto-gravação de decisão "Ticket Jira aberto" via `add-decision.sh` (não implementada — fica como futura).

## 4. Implementation phase

**Decisions locked:** 1 (decision #11, phase=implementation) — registrada como deviation. Ver IMPLEMENTATION.md §Deviations.

**Waves executed:** 15 ao todo (Phase 01: 5 waves · Phase 02: 3 waves · Phase 03: 7 waves) sobre 22 tasks. Ver IMPLEMENTATION.md §Per-phase wave breakdown para a tabela completa de tasks/wave.

**Verifier findings:**
- Minor deviations auto-registradas: nenhuma além de #11.
- Major deviations que pausaram para usuário: 1 — decision #11 (`hspec-nuke/SKILL.md` P02-T-03): contradição interna na spec entre Hard rule exigindo menção literal a `NUKE-REASON.md`/`nuked/` e critério irmão proibindo essas substrings. Resolução: manter menções dentro da regra de proibição; espírito (proibição material) preservado.
- Demais tasks (21/22) passaram verifier sem deviation registrada.

**Commits (`git log --oneline --grep="^\[hspec/<slug>\]"`):**

```
837c5ce IMPLEMENTATION.md — wave summary + deviation note
33553d2 P03-T-08 — Orchestration recap TOC
9066493 P03-T-06 — Step 5 + Hard rules + File outputs + Anti-patterns
00baef0 P03-T-05 — Step 4 transition resolution + cache + idempotent no-op
d29104b P03-T-04 — Step 3 POST + audit log
65f09ef P03-T-03 — Step 2 4-section pt-BR draft
dcbe95d P03-T-02 — Step 1 idempotency guard
1cdd61c P03-T-07 — hspec-ship SKILL.md suggestion hook
9df29fe P03-T-01 — hspec-update-ticket scaffold
70dbf9e P02-T-04 — hspec-grill SKILL.md open-ticket suggestion
633b04c P02-T-02 — hspec-open-ticket SKILL.md
6f40076 P02-T-03 — record nuke verifier deviation (#11)
7c6daf8 P02-T-03 — hspec-nuke SKILL.md
2fe8135 P02-T-01 — build-jira-issue-body.py
f8032b9 T-10 — test_jira_common.sh
cbf9ab1 T-09 — hspec-new-task SKILL.md ticket flow
c1dba33 T-08 — jira-transition.py
a03198f T-07 — jira-add-comment.py
195d6a5 T-06 — jira-create-issue.py
3229e4d T-05 — jira-list-transitions.py
23cabcd T-04 — jira-get-issue.py
7a4b848 T-03 — update_state_jira
34eb476 T-02 — http_request + format_error + map_http_status
1b28d26 T-01 — jira_common.py auth + URL normalize
2793ae9 scaffold task (TASK, FINDINGS, decisions, ROADMAP, plans)
```

## 5. Causal trace

Cada linha: `código (commit)` → task no plan.md → decisão(ões) → trecho da intent original.

- `plugins/engineering/scripts/lib/jira_common.py` — `auth_header`/`normalize_url` (`1b28d26`) → P01-T-01 → D2 (Python+stdlib) + D3 (env vars + URL normalize) → intent "qual ferramenta/MCP usar para criar e comentar no Jira" (Open Questions).
- `plugins/engineering/scripts/lib/jira_common.py` — `http_request`/`format_error`/`map_http_status` (`34eb476`) → P01-T-02 → D3 + D10 (enum de codes) → intent "abrir/comentar no Jira" + requisito interno de output determinístico.
- `plugins/engineering/scripts/lib/jira_common.py` — `update_state_jira` (`7a4b848`) → P01-T-03 → D8 (bloco `jira` no state) + D9 (ortogonalidade do state) → intent "podemos adicionar alguma prop nova no state".
- `plugins/engineering/scripts/jira-get-issue.py` (`23cabcd`) → P01-T-04 → D8 (validação remota opcional persiste `summary`) + D10 → intent "validação… quando passa persiste o summary" (FINDINGS narrative).
- `plugins/engineering/scripts/jira-list-transitions.py` (`3229e4d`) → P01-T-05 → D3 (transition via list + LLM inferência) + D10 → intent "interassão no ticket jira… apos a abertura de um PR".
- `plugins/engineering/scripts/jira-create-issue.py` (`195d6a5`) → P01-T-06 → D1 (REST direto) + D5 (4 seções) + D10 → intent "essa task precisa ser criada com a narrativa correta".
- `plugins/engineering/scripts/jira-add-comment.py` (`a03198f`) → P01-T-07 → D1 + D6 (append-only updates[]) + D10 → intent "adicionamos comentarios no ticked para dar clareza".
- `plugins/engineering/scripts/jira-transition.py` (`c1dba33`) → P01-T-08 → D3 (transição + cache + `--no-transition`) + D6 (no-op idempotente) → intent "apos a abertura de um PR o proxima etapa plausivel… é a interassão no ticket".
- `plugins/engineering/skills/hspec-new-task/SKILL.md` (`cbf9ab1`) → P01-T-09 → D4 cenário A (pasta `<TICKET>-<slug>`) + D8 (flag `--ticket` + 3-opção AskUserQuestion + regex + GET remoto + bloco `jira.origin`) → intent "quando eu rodar o hspec-new-task eu ja posso passar uma task, e se nao for fornecido o proprio agente me pergunta".
- `plugins/engineering/scripts/tests/test_jira_common.sh` (`f8032b9`) → P01-T-10 → D2 + D10 (smoke suite mínima refletindo o `lib/` existente) → derivado de open-for-planner (cobertura de testes mínima).
- `plugins/engineering/scripts/build-jira-issue-body.py` (`2fe8135`) → P02-T-01 → D5 (template fixo TASK.md-derived, sem refs ao grill/arquivos) → intent "dificilmente uma abertura de task vira com detalhas de implementacao".
- `plugins/engineering/skills/hspec-open-ticket/SKILL.md` (`633b04c`) → P02-T-02 → D1 + D4 cenário B (`git mv` + commit dedicado) + D5 + D9 (pré-condição `jira.origin == null`) → intent "ao termino do grill, sugerir… que o commando x tbm esta disponivel para abrir o ticket".
- `plugins/engineering/skills/hspec-nuke/SKILL.md` (`7c6daf8`) + deviation commit (`6f40076`) → P02-T-03 → D7 (delete real + guard) + D11 (deviation: menções literais mantidas dentro da regra de proibição) → intent "posso querer simplesmente nukar a task e limpar o estado para uma nova task clean".
- `plugins/engineering/skills/hspec-grill/SKILL.md` (`70dbf9e`) → P02-T-04 → D9 (sugestão condicional no output do grill quando `jira.origin == null` e modo "criar depois") + D8 → intent "ao termino do grill, sugerir nao so a atual proxima etapa mas como mostrar que o commando x tbm esta disponivel".
- `plugins/engineering/skills/hspec-update-ticket/SKILL.md` scaffold (`9df29fe`) + steps 1–5 (`dcbe95d`, `65f09ef`, `d29104b`, `00baef0`, `9066493`) + TOC (`33553d2`) → P03-T-01..T-06,T-08 → D6 (4 seções, idempotência, AskUserQuestion-antes-draft, sha-warning, no-op idempotente) + D3 (transição inferida com cache) + D9 (pré-condição `status==shipped E jira.ticket!=null`) → intent "sintetizamos o que foi realizado na atividade e adicionamos comentarios no ticked… informações boas sobre como testar".
- `plugins/engineering/skills/hspec-ship/SKILL.md` (`1cdd61c`) → P03-T-07 → D9 (sugestão condicional pós-PR quando `jira.ticket != null`) → intent "apos a abertura de um PR o proxima etapa plausivel… é a interassão no ticket jira (se tiver)".

**Chain breaks identified:** 2

- **Decision unimplemented** — Auto-gravação de uma decisão "Ticket Jira aberto: AIP-1234" via `add-decision.sh` no `hspec-open-ticket` foi levantada como open-for-planner em FINDINGS, e não há tarefa de plan correspondente nem código que a implemente. Não bloqueia o fluxo; fica como follow-up.
- **Decision unimplemented (parcial)** — D10 prevê flag `--verbose` espelhando output no stderr + payload bruto da API em todos os scripts Jira. A revisão dos diffs sugere que a flag não foi uniformemente exposta em todos os `jira-*.py`. Não afeta caminho feliz (silêncio até resposta final está garantido); ponto para revisão futura.

Nenhum **Code without decision** identificado: todo arquivo tocado (ver IMPLEMENTATION.md §Files touched) rastreia para uma task no plan e uma decisão.
Nenhum **Plan task without code** identificado: as 22 tasks produziram diff observável no `git diff 2793ae9^..837c5ce --stat`.

## 6. Debrief summary

Esta task estendeu o hspec com o ciclo Jira em dois pontos do fluxo — intake no `new-task` e fechamento no `update-ticket` — mais um caminho de descarte (`nuke`), exatamente como o raw intent pedia. A entrega materializa 10 decisões de grill em 22 tasks distribuídas por 3 fases, com uma única deviation de implementação (decision #11) e nenhum chain break crítico. A surpresa principal foi a contradição interna da spec do `hspec-nuke` que disparou o registro de #11 — sinal de que critérios de verificação devem ser checados contra Hard rules antes de o plan fechar. Bons indicadores: zero novas decisões de planejamento foram necessárias (o grill produziu material suficiente para os planners convergirem), e a ortogonalidade do bloco `jira` no state (D9) deixou caminho aberto para `hspec-update-pr` futuro sem inflar o state machine. Próximo passo: gerar o `DEBRIEFING.md` em pt-BR para defesa de PR, traduzindo este traço causal de "arquivo → decisão → intent" para "capacidade observável → para quem importa".
