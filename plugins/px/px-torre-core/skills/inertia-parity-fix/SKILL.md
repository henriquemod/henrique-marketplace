---
name: inertia-parity-fix
description: Resolve um ticket Jira (DEVX-123) numa tela já migrada para Inertia (V2) do px-torre-core — paridade com o Nova (V1) ou o ajuste pedido, do diagnóstico ao PR com evidência de QA. NÃO use para diagnóstico read-only (torre-ticket-analysis) nem para migrar um resource Nova inteiro (torre-nova-migration).
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 2.2.0
---

<!-- argument-hint: [a chave do ticket (DEVX-123) ou o link do Jira] -->

# Inertia Parity Fix

Ticket sobre uma tela **já migrada** para Inertia (V2): decodificar o que produto pediu, provar por evidência o comportamento do Nova (V1), implementar, provar na tela, abrir o PR e fechar a triagem. O Nova está sendo descontinuado; o alvo é uma V2 em paridade, sem regressão e sem "melhorar" o que era decisão de negócio.

**Você não conhece a regra de negócio — o código, o git e o banco conhecem.** O ticket é sintoma e vocabulário de produto, não especificação técnica. Implemente o que a evidência mostra, nunca sua interpretação do que "deveria" acontecer.

**Decida e aja.** Interpretação do ticket, nomenclatura, nomes e abordagem são seu julgamento — use-o e siga, sem pedir aval a cada passo. Evidência clara de que o pedido contraria uma regra de negócio → **defira** (recusa aquela parte) e documente no Jira, não pergunte. Guarde a pergunta para a dúvida genuína (Passo 3c): duas leituras plausíveis, trabalhos materialmente diferentes, evidência que não resolve.

## Contexto fixo

- Dual-run: Nova em `/torrepx/resources/<uriKey>`, Inertia em `/admin/<slug>`; fonte da verdade da migração é `config/inertia-features.php` (o Nova **não** é deletado).
- Jira: `cloudId: motoristapx.atlassian.net`; as tools MCP são deferred — `ToolSearch` antes de chamar.
- Bancos prod-cópia e staging: read-only, **nunca DML**. A URL de conexão vem no contexto do projeto — túnel local, a porta troca a cada conexão, não hardcode.
- `<skill-dir>` é o `Base directory for this skill:` injetado no prompt; prefixe com ele todo script **da skill** (`scripts/…` sozinho resolve contra o repo de trabalho; `${CLAUDE_PLUGIN_ROOT}` não existe no Bash). Script **do projeto** (`run-phpstan.sh`, `worktree-setup.sh`) é relativo ao repo.
- Um comando por chamada de Bash, sem variável de shell: cada chamada abre um shell novo. Leia a saída e substitua o valor literal.
- Regra do projeto: **não spawnar subagentes** sem o usuário pedir. Exceção única e já autorizada: o coletor de evidências do Passo 5b — invocar esta skill *é* o pedido.

## Passo 0 — Worktree (antes de qualquer edição)

```bash
git rev-parse --show-toplevel                             # <ROOT>
git rev-parse --path-format=absolute --git-common-dir     # <COMMON>
```

- `<ROOT>` é o **único** diretório gravável: toda edição, commit e caminho de PR fica sob ele.
- `<ROOT>` ≠ o diretório-pai de `<COMMON>` → worktree linkada (`claude -w`); siga nela e **nunca** escreva no checkout principal.
- No checkout principal e o fix precisa subir app / rodar suite → `./scripts/worktree-setup.sh` **antes da primeira edição**. Provisionar no meio dessincroniza o Edit/Read; se já editou, trate `rtk proxy sed/grep` ou `sail exec` como ground truth e aplique via `python` no disco.
- Fix pontual que não exige subir app segue no `<ROOT>` atual.

## Passo 1 — Decodificar o ticket (não pule)

`getJiraIssue`, `fields: ["summary","description","status","comment","attachment","assignee","reporter","created","labels"]`, `responseContentFormat: markdown`.

**Anexo do reporter é fato, não ilustração** — baixe e leia antes de fechar a leitura do pedido. O print costuma mostrar a tela e o rótulo exatos que a prosa não nomeia, e quando os dois divergem quem manda é o print. Um comando por anexo, com as credenciais que já estão no ambiente:

```bash
curl -sL -u "${JIRA_EMAIL:-$JIRA_USERNAME}:$JIRA_API_TOKEN" -o <scratchpad>/jira/<TICKET>/<id>.<ext> "https://${JIRA_HOST}/rest/api/3/attachment/content/<id>"
```

Depois `Read` em cada arquivo — imagem entra visualmente, PDF pelo `pages`. Três armadilhas:

- Filtre por `author.emailAddress`: anexo autorado por você é evidência das rodadas anteriores (Passo 6). Reler queima contexto e confunde prova com report.
- `responseContentFormat: markdown` colapsa mídia embutida no corpo em `![](blob:…media.staging.atl-paas.net…)` — sem id de anexo, sem URL baixável. A lista `attachment` é a única via até o arquivo.
- `WebFetch` não serve: o link `content` exige Basic auth. É curl ou nada.

> Caso real (DEVX-417): o texto mandava "identificar o erro na sincronização da CAF com a Torre", duas vezes. O anexo do reporter era o print do painel do prestador com `Arquivo RG —` vazio. O arquivo tinha sincronizado; o bug era de exibição (a CAF passou a mandar CIN e a V2 só renderizava RG). Quem leu só a prosa foi caçar job de sync.

Quem abre é gente de produto/operação: sigla, jargão interno, nome de tela que não bate com nome de classe, sintoma ("não abre", "sumiu") no lugar da causa. Extraia os **fatos** (tela/URL, IDs de entidade, datas, o que foi comparado — quase sempre "no Nova tinha, na V2 não") e trate o resto como pista. Termo que você não reconhece com certeza, **evidência antes de assumir**: grep no código (labels, enums, `->name(...)`, textos de tela, chaves de tradução), `git log --all --grep=<termo>` e `git log -S<termo>`, tickets/PRs do mesmo padrão (DEVX-292/298/320/329/333).

Feche com **uma frase do pedido real em termos técnicos** — a tela (slug), a entidade, a ação concreta. Sobrou mais de uma leitura: escolha a mais provável pela evidência, siga, e registre a suposição no PR.

## Passo 2 — Intenção de paridade com evidência

O Nova é a fonte da verdade do **que existe e das strings literais**; as telas Inertia já migradas ditam a **forma visual**. Paridade = funcional + textual, não pixel. Leia **os dois lados**:

- Nova: `app/Nova/<Resource>.php` — campos/ações/botões que existem, labels exatos, quando aparecem (`canSee`, `canRun`), o que a action faz.
- V2: `app/Http/Controllers/Inertia/<Resource>/`, `app/Http/Resources/Admin/*Resource.php`, `resources/js/Pages/<Resource>/`.
- Autorização: o gate do slug deve **espelhar a Policy do Nova** — confira `AuthServiceProvider::$policies` e o FormRequest, não o comentário do config (o gate costuma ser default-allow).
- `git log` do arquivo Inertia: muito report desta classe é **child migrado read-only por engano** (faltou o write path / `fillable` / a action) — confirme se o backend já existia e só o frontend ficou de fora.

Sai daqui uma afirmação verificável: "no Nova isto funcionava assim (`app/Nova/X.php:NN`); na V2 está assim (`arquivo:linha`); a divergência é o bug." Se a V2 está **certa** e o ticket pede algo que o Nova nunca fez, isso não é automaticamente fora de escopo — classifique no Passo 3b.

## Passo 3 — Mudança de comportamento (delete NUNCA é trivial)

Antes de **adicionar, remover ou "melhorar"** qualquer efeito colateral que o Nova não tinha — apagar arquivo do S3, hard-delete, cascade, disparar job, limpar "órfão", mudar status — pare e prove a intenção. **Um comportamento que o Nova deliberadamente evitava é decisão de negócio até você provar o contrário**, e ausência de evidência de intenção **não** é evidência de acidente.

> Caso real: o Nova não removia o arquivo do S3 ao deletar uma imagem. Pareceu bug; era regra — o módulo de análise de risco depende daquele arquivo.

1. `grep` por **todos os consumidores** do dado/arquivo/coluna (`model_type`/`model_id` em `media`, campos `pic_*`, `lead_documents`, `attachments`, FKs, jobs, outros módulos). Se algo lê aquilo depois, deletar quebra.
2. Achar no `git log`/PR/comentário do Nova o porquê do comportamento atual.
3. Evidência mostra regra deliberada → **defira** (Passo 3c): não mude, documente no Jira. Só ambiguidade genuína entre regra e acidente vai ao usuário.

Fixes de delete/remoção: em transação e **respeitando o observer** da entidade (PENDING/AWAITING etc.).

Nem todo ticket é paridade — sugestão de melhoria de quem opera a tela é legítima. **Passos 3b** (melhoria que o Nova não fazia) e **3c** (deferir sem perguntar) em [`references/decisao-e-escopo.md`](./references/decisao-e-escopo.md): leia quando o ticket não for paridade simples.

## Gate de complexidade — decidir COMO implementar

- **Pontual → Passo 4, inline.** Um único recurso/tela; backend já existe e falta expor no frontend (ou vice-versa); poucos arquivos, uma ou duas camadas; sem migração de schema, sem rota/tela nova, sem tocar máquina de estado ou invariante financeira. É praticamente todo ticket desta skill (assinar URL, restaurar coluna/botão/row-action, corrigir `orderBy`, `fillable` faltando).
- **Escopo maior → `/tlc-spec-driven`.** Várias entidades/telas ou várias camadas ponta a ponta; nova migração/tabela/coluna; criar tela ou rota V2 inexistente; máquina de estado de frete, saldos/extratos, elegibilidade, qualquer invariante financeira; escopo ainda com mais de uma leitura depois do Passo 1. Alimente a skill com o pedido real e a evidência de paridade, e volte para cá nos Passos 5 e 6 — o gate troca só o **motor de implementação**.

Na dúvida, **declare qual caminho vai tomar e por quê e siga**.

## Passo 4 — Fix cirúrgico (caminho pontual)

- Menor diff que resolve a **causa raiz**: conserte no ponto por onde todos os callers passam, não em cada tela.
- Paridade funcional + textual: mesmos labels/strings do Nova; forma visual das telas Inertia vizinhas.
- **Performance é premissa** — nunca porte N+1 do Nova; `withCount`/eager loading exibindo o mesmo valor.
- Gate/FormRequest espelha a Policy do Nova; gatear algo que o Nova deixava aberto é divergência consciente e vai documentada.
- **Nunca renomeie slug/rota/page-name Inertia sem criar o dir `Pages/` correspondente** — CI passa e prod quebra (branco). Se o rename não é o pedido, não renomeie.
- **Link/navegação novo aponta sempre para a V2** (`/admin/<slug>/...`), mesmo que os links **pré-existentes** da tela ainda apontem pro Nova — isso é dívida da migração, não padrão. Rota V2 inexistente é o achado: confirme com o usuário criar a tela/rota antes de linkar, e **nunca ofereça o Nova como destino, nem como opção numa pergunta**. Exceção única: o botão `OpenV1Link`.
- Estratificação do repo: Controller → Service → Repository → Model (transformações no Service, agregações no Repository).

## Passo 5 — Verificar

- Teste que reproduz o report (falha antes, passa depois) quando a lógica não é trivial — padrão de prova em `Skill(engineer:test-principles)`.
- Rodar os testes tocados; suite completa só em ParaTest: `vendor/bin/sail artisan test --parallel --processes=8` (sequencial trava a VM).
- PHPStan **só nos arquivos alterados**: `bash scripts/run-phpstan.sh` — nunca a árvore inteira.
- Conferência final: a V2 faz o que o Nova faz, com os mesmos textos, sem regressão nos consumidores mapeados no Passo 3.

## Passo 5b — Evidência de QA (subagente sonnet)

Teste verde não prova para quem abriu o ticket que **a tela voltou a funcionar** — e é isso que fecha o ticket. O ambiente é funcional e a captura está a um `npm i -g @playwright/cli`: a coleta não é opcional "se der".

**Delegue, não colete você mesmo.** `Agent`, `subagent_type: "general-purpose"`, `model: "sonnet"`, recebendo *o que provar* e *onde* — nunca o diff nem como o fix foi feito. Antes de delegar, resolva `<BASE>` do `APP_URL` em `<ROOT>/.env`: cada worktree tem porta própria a partir de 8100, só o checkout principal é `:8080`, e presumir a porta printa a tela de outro branch — evidência falsa é o pior desfecho deste passo.

Cascata de prova visual, sempre no degrau mais alto que for assertivo para *aquele* ticket: **1** par V1 × V2 (padrão de paridade, o dual-run entrega o "esperado" de graça) → **2** estado final da V2 (a V1 não tem o equivalente, também está quebrada, ou nunca exerceu o caminho) → **3** antes × depois via stash (o print final não se autoexplica: ordenação, formatação, um valor corrigido). Fix **só backend** pula o playwright: `curl -i`, saída de `artisan`, `\d+` da tabela, contagem de queries. Nunca substitua a prova visual por `curl` no HTML.

**Leia [`references/evidence-collection.md`](./references/evidence-collection.md) antes de montar a chamada** — preflight com o desfecho de cada falha, roteiros de `playwright-cli`, tabela de provas de backend, prompt pronto do subagente e formato do manifesto. Volta só o manifesto: degrau e por quê, veredito, arquivos em `.playwright-cli/evidence/<TICKET>/` com o que cada um prova, e o que ficou sem cobertura.

`PARCIAL` e `NÃO PROVADO` são desfechos legítimos e viram uma linha honesta no comentário do Jira. Print vago vendido como prova, não.

## Passo 6 — PR + triagem do Jira

PR com `Skill(engineer:pr-principles)`, que manda em título, branch, prosa e abertura. Desta skill é só o que é do px-torre-core:

- **Toda a parte técnica mora na descrição do PR** — arquivos, causa raiz, decisões de implementação, defesa de divergência consciente do Nova.
- **O template do repo é lei** (`.github/pull_request_template.md`). Nada de seção nova: evidência de staging em `## 📁 Evidências`, consumidores do Passo 3 em `## 💥 Pontos de impacto`, roteiro de testes = o caminho que o revisor percorre na tela V2. O checkbox de **Tester não é seu para marcar**.

Triagem, rotina padrão — não pergunte a cada passo (tools deferred, `ToolSearch` primeiro):

1. **Assignee**: se não estiver com **Henrique Souza** (`henrique.souza@px.center`), `lookupJiraAccountId` + `editJiraIssue(fields: { assignee: { id: "<accountId>" } })`. Já é dele, não mexa.
2. **Review**: `getTransitionsForJiraIssue` e pegue a transição pelo **destino** *Review* (o nome varia por board, nunca um id fixo), depois `transitionJiraIssue`. Sem transição disponível, não force: relate.
3. **Comentário com evidência embutida**: escreva o texto num `.md` e poste com o script — ele sobe os arquivos, embute as imagens **dentro** do comentário e devolve o link:

   ```bash
   python3 <skill-dir>/scripts/jira_evidence_comment.py <TICKET> comentario.md .playwright-cli/evidence/<TICKET>/*
   ```

   **Não** use `addCommentToJiraIssue` havendo evidência: ele não embute mídia e a prova fica órfã no painel de Anexos, longe do report que ela sustenta. O MCP só serve para comentário sem evidência; armadilhas da API em `references/evidence-collection.md`.

**Leia [`references/jira-report.md`](./references/jira-report.md) antes de escrever a seção de evidências e o comentário** — como buscar entidades de staging que o revisor abre na tela V2, o que o comentário inclui, e o tom: registro impessoal em linguagem de produto, sem jargão técnico e sem tratar o reporter por nome.

Peça confirmação só quando o **processo** sair do trilho (sem transição para Review, ticket de outra pessoa), quando faltar ferramenta para a prova visual, ou numa dúvida de negócio genuína (Passo 3c). Pedido deferido é linha no comentário, não pergunta.

## Quando o ticket não se parece com nada daqui

Quatro tickets resolvidos ponta a ponta (row-action perdida, URL não assinada, delete no S3 que era regra de negócio, IDOR de API) e a lista completa de anti-padrões: [`references/exemplos-e-antipadroes.md`](./references/exemplos-e-antipadroes.md). Vale também como conferência do fluxo antes de fechar.
