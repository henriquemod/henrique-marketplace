# Ciclo Jira no hspec — intake no new-task, sugestão pós-grill, update pós-ship e nuke

Antes desta PR o hspec sabia abrir PR mas era cego pro Jira. O fluxo típico do dia-a-dia tem dois sabores: ou a task já nasce com ticket, ou ela nasce investigativa e às vezes embala em implementação sem ticket nenhum — e a gente acaba abrindo PR sem ticket, ferindo a prática interna. Essa PR fecha esse buraco em dois pontos do fluxo (intake e fechamento) e adiciona um caminho de descarte pra quando o usuário percebe que a ideia era beco-sem-saída.

A entrega cabe em três comandos novos no plugin `engineering` (`hspec-open-ticket`, `hspec-update-ticket`, `hspec-nuke`) mais ganchos nos comandos existentes (`hspec-new-task`, `hspec-grill`, `hspec-ship`). A camada de máquina baixa vive em `plugins/engineering/scripts/` — cinco scripts Python (`jira-create-issue.py`, `jira-add-comment.py`, `jira-get-issue.py`, `jira-list-transitions.py`, `jira-transition.py`) falando direto com a REST API v3 da Atlassian, mais um `lib/jira_common.py` com auth, http e helpers de state. A camada humana em pt-BR fica nas skills.

O bloco `jira` no `state.json` da task é o que cola tudo: guarda `ticket`, `summary`, `origin`, `updates[]`, `transitions_resolved`, `transitioned_to`. Pré-condições dos comandos são checadas contra esse bloco, não contra novos status na máquina linear — que continua intacta.

## O que pode pegar

### Três comandos novos em vez de flags nos existentes

A gente cogitou colapsar `update` numa flag do `hspec-ship` e `nuke` numa flag do `hspec-archive`. Fomos com três comandos separados porque cada um tem semântica distinta: update roda **depois** do ship sem precisar reabrir PR, nuke é destrutivo (não é archive — não move pra lugar nenhum, apaga mesmo), e open-ticket é o caso interessante que motivou a coisa toda (sugerir abrir ticket *depois* do grill, com narrativa investigativa).

A operação Jira em si é encapsulada em scripts Python dedicados que retornam JSON compacto — o agente reage por `code` enumerado em vez de fazer parsing de mensagem.

**Se perguntarem:** "por que não MCP Atlassian?" — a gente quis controle fino sobre payload, error codes e futuros anexos/custom fields que MCP não cobre. urllib + stdlib basta pra REST + Basic Auth, e mantém o agente leve.

### Python + stdlib, sem dependências externas

`plugins/engineering/scripts/lib/jira_common.py` é stdlib puro — `urllib`, `json`, `base64`. Nada de `requests`, nada de `atlassian-python-api`. Helpers: `auth_header()`, `normalize_url()` (aceita `JIRA_URL` com ou sem protocolo), `http_request()`, `format_error()`, `map_http_status()`, `update_state_jira()`.

Reaproveita o precedente do `hspec_common.py` que já estava no repo. Zero `npm install`, zero venv, zero `package.json`.

**Se perguntarem:** "e multipart pra anexos no futuro?" — `email.mime` da stdlib resolve. Tá fora do escopo agora mas o caminho fica aberto.

### Auth via env vars puras, sem .env versionado

`JIRA_API_TOKEN`, `JIRA_USERNAME`, `JIRA_URL` lidos de `os.environ` direto. Se faltar qualquer um quando um comando Jira roda, `die()` em pt-BR explica exatamente o que exportar. Sem `.env`, sem `jira.json` versionado, sem config file. Framework shell-agnóstico — funciona igual em zsh e bash.

**Se perguntarem:** "e se a pessoa não tem token?" — caminho legítimo. `hspec-ship` não bloqueia por ausência de ticket; só os comandos Jira propriamente ditos exigem as envs. Quem não usa Jira nunca esbarra na exigência.

### Pasta da task vira `<TICKET>-<slug>` quando há ticket

Quando o `hspec-new-task` já recebe ticket (cenário A), a pasta nasce nomeada com a key. Quando o ticket é criado *depois* do grill via `hspec-open-ticket` (cenário B), a skill faz `git mv .hspec/tasks/<slug>/ .hspec/tasks/<TICKET>-<slug>/`, atualiza `active_task` em `.hspec/state.json` e commita o rename num commit dedicado.

Ticket key é identificador semântico estável; data vira ruído quando existe um ticket. Os artefatos internos (`decisions.json`, `state.json`) não gravam o slug como dado — só como path.

**Se perguntarem:** "e se o working tree tá sujo na hora do rename?" — a skill detecta `git status` sujo e erra cedo pedindo commit/stash. Tá inline no `hspec-open-ticket/SKILL.md`.

### Ticket Jira aberto com narrativa de *investigação*, não de implementação

Esse foi o ponto delicado do raw intent. Quando a gente abre ticket Jira na vida real, é pra **iniciar uma investigação** — não pra documentar retroativamente o que já se sabe. Mas o grill às vezes já produz detalhes de implementação. Se a gente jogasse o output do grill direto no Jira, o ticket nasceria sabendo demais.

A solução vive em `plugins/engineering/scripts/build-jira-issue-body.py` mais a skill `hspec-open-ticket/SKILL.md`: template fixo de 4 seções (Contexto, Objetivo, Escopo de investigação, Critérios de aceite) derivado **do `TASK.md`** (Raw Intent + Goal + Open Questions + Scope) — explicitamente **não** do material produzido durante o grill. E proíbe literalmente mencionar arquivos, comandos ou decisions internas do hspec no corpo do ticket.

**Se perguntarem:** "por que template rígido em vez de o agente escrever livre?" — preferência declarada de consistência cross-task. Mesmo que uma task específica saísse melhor com layout custom, o ganho de previsibilidade pra QA/gestão olhando 20 tickets justifica a rigidez.

### Idempotência do update-ticket: append-only com cancel-default

`hspec-update-ticket` posta comentário pós-ship em 4 seções (Resumo, O que mudou, Como testar, Links). Idempotência via `state.jira.updates[]`: cada post grava `{ts, kind, comment_id, triggered_by, sha}`. Antes de gerar o draft, se já existe entrada do mesmo `kind`, a skill mostra o histórico e dispara AskUserQuestion com **Cancelar como default** e "Adicionar novo comentário" como opção explícita. Bônus determinístico: warning extra se o sha do HEAD não mudou desde o último update.

Nunca edita comentário existente — append-only. Jira vira audit log natural. A transição que vai junto (resolvida via inferência LLM sobre `jira-list-transitions.py` e cacheada em `state.jira.transitions_resolved`) é no-op silencioso se `transitioned_to` já bate com o destino.

**Se perguntarem:** "por que cancelar como default?" — segurança em ambiguidade. Quem genuinamente quer re-postar (ex.: depois de resolver review) seleciona explicitamente. Quem rodou por engano (segundo Enter) não polui o ticket.

### Nuke é delete real, sem cemitério

`hspec-nuke` faz `git rm -rf .hspec/tasks/<slug>/`, zera `active_task` e commita. Sem pasta `nuked/`, sem `NUKE-REASON.md`, sem captura de motivo. Salvaguarda única: AskUserQuestion com Cancelar como default e "Nukear" como opção destrutiva, mostrando slug e status atual.

Permitido só em estágios iniciais — allowlist `{initialized, grilling, grilled, planned}`. Bloqueado em `implementing`, `implemented`, `auditing`, `audited`, `shipped` e `archived`; nesses casos o caminho é `hspec-archive` ou intervenção manual em git.

A justificativa: o gatilho do nuke é o próprio usuário percebendo que sua framing inicial não fechava. Captura de motivo seria ruído. Recuperação via `git reflog` se precisar.

**Se perguntarem:** "e se eu nukar por engano?" — `git reflog` + `git checkout <sha>^` resgata. O commit existe, só não tá no working tree. Como não há force-push neste fluxo, o blob fica acessível.

### State machine linear intacto; bloco `jira` é ortogonal

Decisão importante de design: a gente **não** criou status novos tipo `ticket-opened`/`ticket-updated`. Tudo Jira vive no bloco `jira` do `state.json` da task. Pré-condições viram checagens compostas: `hspec-open-ticket` roda se `status ∈ {grilled, planned, implemented, audited, shipped} E jira.origin == null`; `hspec-update-ticket` roda se `status == shipped E jira.ticket != null`.

Outputs do `hspec-grill` e do `hspec-ship` ganham linhas condicionais sugerindo os novos comandos quando aplicável — sem forçar.

**Se perguntarem:** "por que não fazer ticket-updated ser parte do status linear?" — porque não-uso de Jira é caminho legítimo (raw intent confirma). Forçar status Jira na máquina linear quebraria quem trabalha em repo pessoal sem Jira. E ortogonalidade deixa caminho aberto pra um futuro `hspec-update-pr` (também antecipado no `kind` de `updates[]`) sem inflar máquina de estado.

## Ficou em aberto

- **Auto-gravação de decisão "Ticket Jira aberto: AIP-1234"** via `add-decision.sh` no fluxo do `hspec-open-ticket` ficou como follow-up — não bloqueia nada, mas se mostrar valor vira ajuste pontual.
- **Flag `--verbose`** pra espelhar payload bruto da API no stderr não foi uniformemente exposta em todos os `jira-*.py`. Caminho feliz (silêncio até resposta final) tá garantido; debug hoje significa mexer manualmente no script até a flag aparecer.
- **Issue type** na criação assume `Task` como default sem flag `--issue-type`. Se algum projeto tiver screen scheme que rejeite `Task`, vira ajuste pontual — não há detecção automática.
- **ADF body** dos posts: a v3 da API exige Atlassian Document Format. Fomos com template ADF JSON determinístico no `build-jira-issue-body.py` em vez de conversor Markdown→ADF. Mais previsível, mas se um dia a gente quiser formatação rica nos comentários, vira refator.

## O agente decidiu sozinho

- **Contradição interna na spec do `hspec-nuke`** — a Hard rule pedia menção literal a `NUKE-REASON.md` e `nuked/` como artefatos proibidos; um critério irmão da mesma spec proibia essas substrings em qualquer lugar do arquivo. A gente manteve as menções dentro da regra de proibição (preserva clareza pra quem lê) e registrou isso como deviation — a proibição material continua valendo. Se o revisor genuinamente perguntar, a resposta é "a spec se contradizia, escolhi a leitura que preserva o espírito da regra".
