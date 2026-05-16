# FINDINGS — 2026-05-16-hspec-jira-ticket-stages

## Narrative thread

O hspec hoje sabe abrir PRs (`hspec-ship`) mas é cego para Jira. O usuário tem dois fluxos típicos: começa uma task **com ticket pré-existente** ou **investigativo** (sem ticket), e nesse segundo caso a investigação às vezes embala em implementação sem que um ticket seja aberto — ferindo prática interna da empresa. Esta task integra Jira ao framework em **três comandos novos** (D1) escritos em **Python + stdlib** (D2):

- `hspec-open-ticket` — pós-grill (ou em qualquer fase ≥ `grilled`), sintetiza o material do grill numa **task Jira com narrativa de investigação**, deliberadamente *upstream* da implementação. Template fixo de 4 seções derivado do `TASK.md` (não do output do grill), explicitamente proibido de mencionar arquivos/comandos/decisions (D5).
- `hspec-update-ticket` — pós-ship, posta comentário-síntese voltado para gestão/QA (Resumo, O que mudou, Como testar, Links), traduzindo `DEBRIEFING.md` de "arquivos" para "capacidades observáveis" (D6). Idempotência via `state.jira.updates[]` (append-only audit log) + AskUserQuestion-antes-do-draft com cancelar-default quando já há updates do mesmo `kind`. Também executa transição Jira (ex.: "Ready to Test") resolvida via inferência LLM sobre `jira-list-transitions.py`, com cache em `state.jira.transitions_resolved`.
- `hspec-nuke` — descarta tasks que o usuário percebeu serem mal-formuladas no grill. `git rm -rf` + commit, sem cemitério, sem reason file, sem cerimônia (D7) — recuperação apenas via git history. AskUserQuestion confirmatório obrigatório com cancelar-default.

A captura de ticket no `hspec-new-task` ganha flag `--ticket AIP-1234` + AskUserQuestion-fallback com **três opções** (já tenho / vou criar depois / não vou usar) — a opção "criar depois" é o gatilho que faz o `hspec-grill` sugerir `hspec-open-ticket` no fim da sessão (D8). Validação em duas camadas: regex local + GET remoto opcional que persiste o `summary` em `state.jira.summary`.

Pasta da task **passa a se chamar `<TICKET>-<slug>`** quando há ticket; quando o ticket aparece pós-new-task (cenário B), o `hspec-open-ticket` executa `git mv` + atualiza `active_task` + commit dedicado de rename (D4).

Autenticação via **env vars puras** (`JIRA_API_TOKEN`, `JIRA_USERNAME`, `JIRA_URL`) lidas de `os.environ` — sem `.env`, sem config versionado, framework shell-agnóstico. Project key passada via `--project` no `hspec-open-ticket` (sem default). Scripts Python retornam **JSON compacto de uma linha** em stdout, JSON com `code` enumerado em stderr na falha; pt-BR humano fica na camada de skill (D3, D10).

State machine linear do hspec **não muda** (D9). Toda representação Jira vive em bloco ortogonal `jira` no `state.json` da task (`ticket`, `summary`, `origin`, `updates[]`, `transitions_resolved`, `transitioned_to`); pré-condições por comando são checadas contra `status` + `jira`, não via novos statuses. Outputs de `hspec-grill` e `hspec-ship` ganham linhas condicionais sugerindo os novos comandos quando aplicável.

## Out of scope

- **Anexos em ticket Jira** — usuário mencionou como futuro; a escolha de Python + stdlib (D2) deixa caminho aberto via `email.mime`, mas não implementamos agora.
- **`hspec-update-pr`** (comentário em PR após resolver review) — antecipado no design do `kind` em `state.jira.updates[]` (D6), mas é task futura.
- **Sincronização bidirecional** Jira ↔ hspec (ex.: detectar transition manual no Jira e refletir no state) — fora.
- **Custom fields** específicos por projeto Jira na criação — fica com defaults da API; se algum projeto exigir, vira ajuste pontual.
- **Login interativo / OAuth** — sempre Basic Auth via API token. Outro modelo de auth é fora.
- **UI ou dashboard** que mostre estado Jira das tasks — fora; tudo CLI.
- **Bloquear `hspec-ship` quando não há ticket** — não. Sem ticket continua sendo caminho válido (raw intent).

## Open for planner

- **Issue type** na criação da issue: assumir `Task` como default, e expor flag `--issue-type` no `hspec-open-ticket`? Confirmar com a API Jira (alguns projects têm screen schemes que rejeitam tipos).
- **ADF (Atlassian Document Format)** para o body da issue/comment: a v3 da REST exige ADF. Decidir se `jira_common.py` implementa um conversor Markdown-mínimo → ADF, ou se mantemos um template ADF JSON pré-fabricado por seção (mais determinístico, alinhado com preferência por padrões rígidos).
- **`hspec-state.sh` integration** com o bloco `jira` — adicionar subcomando read/write (ex.: `hspec-state.sh jira-set --key X --value Y`) ou criar `jira_common.py` com helpers Python diretos. Considerar a paridade existente entre `.sh` e `.py` no `lib/`.
- **Política para `git status` sujo** na hora do rename pasta (cenário B): erro early com mensagem pt-BR pedindo commit/stash. Confirmar mensagem alinhada com tom dos outros scripts.
- **Mensagens de erro Jira em pt-BR**: definir o mapeamento de cada `code` (AUTH_MISSING, NOT_FOUND, FORBIDDEN, INVALID_TICKET, NETWORK, UNKNOWN) para uma string instrutiva consistente (ex.: AUTH_MISSING ensina exatamente o que exportar).
- **Helpers reutilizáveis no `jira_common.py`**: `auth_header()`, `normalize_url()`, `http_request()`, `format_error()`, `update_state_jira()`. Cobertura de testes mínima (espelhando padrão atual do `lib/`).
- **Composição com `add-decision.sh`**: tickets criados via `hspec-open-ticket` devem auto-gravar uma decisão tipo "Ticket Jira aberto: AIP-1234"? Provavelmente sim, mas confirmar valor vs ruído.
- **Hook do `hspec-grill`**: onde exatamente injetar a sugestão condicional pós-grill (no skill `SKILL.md` ou no output do `hspec-state.sh transition`). O ponto de injeção mais limpo é a skill, mantendo `hspec-state.sh` agnóstico.
- **Detecção de duplicate-ticket-creation**: se o usuário rodar `hspec-open-ticket` duas vezes em janela curta por engano. `jira.origin != null` já bloqueia, mas confirmar UX da mensagem de bloqueio.

## Suggested entry points

- `plugins/engineering/scripts/lib/` — adicionar `jira_common.py` (auth, http, error format, state I/O).
- `plugins/engineering/scripts/` — adicionar `jira-create-issue.py`, `jira-add-comment.py`, `jira-list-transitions.py`, `jira-transition.py`, `jira-get-issue.py`, `nuke-task.sh` (ou espelho Python).
- `plugins/engineering/skills/` — adicionar `hspec-open-ticket/`, `hspec-update-ticket/`, `hspec-nuke/` (cada uma com `SKILL.md` no padrão `hspec-ship`).
- `plugins/engineering/skills/hspec-new-task/SKILL.md` — estender com flag `--ticket` + AskUserQuestion de 3 opções + persistência do bloco `jira` no state da task.
- `plugins/engineering/skills/hspec-grill/SKILL.md` — injetar sugestão condicional no output final quando `jira.origin == null` e modo "criar depois".
- `plugins/engineering/skills/hspec-ship/SKILL.md` — injetar sugestão condicional pós-PR quando `jira.ticket != null`.
- `.hspec/tasks/archived/2026-05-16-hspec-ship-pr-stage/` — leitura obrigatória pro planner; padrões de `hspec-ship` (preflight, build-body, build-title, idempotência por `pr_url` em state) são o template direto pros novos comandos Jira.
- `plugins/engineering/scripts/hspec-state.sh` — não muda a máquina de estado, mas ler para entender como `transition`/`assert` operam (referência pra como os novos comandos checam pré-condições).
