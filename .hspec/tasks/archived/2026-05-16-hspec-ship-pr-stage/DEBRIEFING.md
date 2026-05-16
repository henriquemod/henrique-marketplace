# Etapa de "abrir PR" no fluxo de engenharia

A gente tava num ponto onde a task aprovada não tinha pra onde ir — terminava na auditoria e ficava lá, esperando alguém abrir o PR na mão. Esse PR é a entrega real pro time, então faltava codificar essa etapa como parte do ciclo. A peça que entrou é um estado novo, `shipped`, entre `audited` e o archive, e uma skill `hspec-ship` que pega os artefatos da auditoria e monta o PR.

A regra de ouro do desenho é que o PR resultante **não menciona o framework**. Quem revisa não precisa saber que existe um hspec por trás — o PR é só "uma feature pronta, com um body bem estruturado". O título sai do Goal da task truncado em ~70 chars, o body é montado por script determinístico, e a LLM só toca prosa em pontos marcados explicitamente com `<!-- HSPEC:FILL ... -->`.

Tem também um ponto de extensão pra Jira preparado mas inerte: um campo `ticket` no state da task que, se preenchido, aparece como string no header do PR. Zero chamada de API, zero lookup — só carrega o campo pra task futura de integração só precisar plugar.

## O que pode pegar

### Por que um estado novo `shipped` em vez de embutir no `hspec-audit`?

A gente cogitou três caminhos: deixar `ship` ortogonal ao archive (ambos saindo de `audited`), embutir tudo no `hspec-audit` (auditoria já abre PR), ou substituir `audited` por `shipped` direto. Fomos com estado separado entre audited e archive porque tem uma dependência física: o body do PR consome arquivos de `.hspec/tasks/<slug>/`, e o archive move essa pasta. Se archive rodar antes de ship, os paths quebram.

Como bônus, isso preserva um checkpoint humano entre "auditoria aprovada" e "PR publicado" — que é uma ação irreversível e pública, dá pra parar e pensar.

**Se perguntarem:** se vier "e se eu quiser arquivar sem abrir PR? (tipo um spike que não vira PR)", a resposta é que `audited → archived` continua válido como escape hatch — o archive aceita os dois estados de entrada. Se vier "por que não embutir no audit?", é separação de responsabilidade: auditar é interno e reversível, abrir PR é externo e público.

### PR body determinístico com slots vs. delegar tudo pra LLM

A gente tinha três opções: usar o DEBRIEFING verbatim como body, gerar 100% por LLM a partir dos artefatos, ou sintetizar todos os artefatos num body novo. Fomos pela quarta: script monta o esqueleto, preenche tudo que é fato (título, branch, links, decisões filtradas, diff stat), e a LLM só toca prosa em sentinelas explícitos.

DEBRIEFING verbatim daria errado porque é defesa pessoal em pt-BR — tom errado pra reviewer. LLM solto inventa seção. Script puro fica robótico. O ponto de equilíbrio é determinismo no esqueleto + LLM em ilhas marcadas.

**Se perguntarem:** se vier "e se o repo tem template de PR?", template do repo sempre vence — o script detecta nessa ordem `.github/PULL_REQUEST_TEMPLATE.md`, `pull_request_template.md`, pasta `PULL_REQUEST_TEMPLATE/`, `docs/...`. Se vier "e quando tem múltiplos templates?", o script pede pro humano escolher via prompt. Sem template, cai pro fallback de 5 seções (Summary, Changes, Key Decisions, Verification, Trace).

### Filtro de "Key Decisions" que esconde grill do revisor

Na seção de decisões do body, filtramos fora tudo que é `phase == "grill"`. Só sobem decisões de planning e implementation. A razão é que decisões de grill são contextuais — são o histórico de pensamento do autor sobre "que abordagem tomar". Quem revisa quer ver desvios de plano e decisões de implementação, não esse stream de consciência.

**Se perguntarem:** se vier "e se uma decisão de grill for relevante pro revisor?", a resposta honesta é que vai entrar via Summary (slot de prosa) se for mesmo importante — a filtragem é heurística, não dogma. Se vier "por que filtrar pelo phase e não por importância?", phase é o sinal estrutural mais confiável que temos hoje; um filtro por importance precisaria de scoring que a gente não tem.

### Idempotência: `gh pr list` antes de qualquer coisa

O ship começa rodando `gh pr list --head <branch> --state open`. Se já tem PR aberto pra branch e o state tá em `audited`, a gente adopta — sincroniza o state pra `shipped`, grava o `pr_url`, e reporta "PR adotado". Isso cobre três cenários reais: crash entre `gh pr create` e a transição de state, dupla execução acidental, e o humano que abriu o PR na mão antes de rodar o ship.

Se `gh pr create` falhar, deliberadamente *não* transicionamos — state fica em `audited`, a próxima execução é idempotente. A regra é "state reflete realidade".

**Se perguntarem:** se vier "e se já estou em `shipped` e quero atualizar o body?", o ship oferece três opções via prompt: atualizar body via `gh pr edit`, não fazer nada, cancelar. Se vier "e se o `pr_url` ficar stale (alguém recriou o PR fora)?", aí a detecção pega o novo PR e reescreve — `gh pr list --head` é a fonte de verdade.

### Jira: campo carregado, zero código de integração

A integração real com Jira/acli/MCP tá explicitamente fora desta task. O que entrou: campo `ticket` opcional em `state.json` (populado via `--ticket DEVX-123` no bootstrap), slot textual no header do PR body, e um prefixo opcional no título controlado por config (`pr.ticket_prefix` em `.hspec/config.json`). Sem chamada de API, sem lookup, sem link clicável gerado por heurística.

Isso evita retrabalho quando a task dedicada de Jira chegar — não vai precisar mexer em state machine nem em shape de body, só preencher o campo. Ao mesmo tempo respeita o escopo de hoje.

**Se perguntarem:** se vier "por que não já fazer lookup via acli?", a resposta é escopo — fica pra task dedicada. Se vier "e o prefixo no título, conflita com a regra de não-mencionar-framework?", não, porque o filtro de "framework" no `build-pr-title.sh` rejeita os literais `hspec`/`framework` no texto do título, não o prefixo de ticket que vem de config.

## O agente decidiu sozinho

- **Deviations #7 e #9 — verifications inalcançáveis pela natureza meta da task.** O `build-pr-title.sh` rejeita títulos contendo `hspec`/`framework`, e o `build-pr-body.sh` foi verificado com `grep -ci hspec` esperando zero matches. Como essa task literalmente *implementa* a superfície que proíbe a palavra, os próprios artefatos (Goal text, branch `feat/hspec`, paths `.hspec/...`, texto de decisões) disparam os guards. O agente classificou como minor, manteve o guard estrito, e deixou registrado que tasks normais (em branches que não falam do hspec) vão passar organicamente.

- **Deviation #8 — caminho do `hspec-archive` divergente do plano.** O plano apontava pra `plugins/engineering/skills/hspec-archive/SKILL.md`, mas o archive vive em `plugins/engineering/commands/hspec-archive.md` (consequência de um cleanup recente que removeu cinco wrappers). O agente editou o caminho real sem perguntar — semântica idêntica, decisão mecânica.

- **Deviation #10 — T-13 sem commit dedicado.** A última task do plano era um gate arquitetural ("expor `/engineering:hspec-ship` no command surface"). Como o cleanup recente tornou wrapper-less resolution o padrão canônico, não havia nada a escrever — o tree produzido por T-11 já satisfaz os três critérios. O agente declarou T-13 verification-only e não criou commit.

- **`.hspec/config.json` versionado.** O `hspec-config.sh` cria o arquivo vazio se ausente, e isso acabou entrando no diff. Não há decisão explícita sobre commitar esse stub vs. adicionar ao `.gitignore` — vale revisar se faz sentido carregar config vazio no repo.
