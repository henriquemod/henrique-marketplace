---
name: inertia-parity-fix
description: Resolve um ticket Jira numa tela já migrada para Inertia (V2) do px-torre-core — paridade com o Nova (V1) ou o ajuste pedido, do diagnóstico ao PR com evidência de QA. NÃO use para diagnóstico read-only (torre-ticket-analysis) nem para migrar um resource Nova inteiro (torre-nova-migration).
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 2.0.0
---

<!-- argument-hint: [a chave do ticket (DEVX-123) ou o link do Jira] -->

# Inertia Parity Fix

Fluxo ponta a ponta para um ticket sobre uma tela **já migrada** para Inertia (V2) no px-torre-core: garantir a worktree certa, decodificar o que produto realmente pediu, provar por evidência qual é o comportamento de paridade com o Nova (V1), decidir se o escopo é pontual (fix inline) ou maior (rotear para `/tlc-spec-driven`), implementar, provar na tela com evidência de QA, abrir o PR e fechar a triagem do ticket. O Nova está sendo descontinuado; o alvo é um Inertia funcional em paridade, sem regressão e sem "melhorar" o que era decisão de negócio.

Duas regras governam tudo o que vem depois.

**Você não conhece a regra de negócio — o código, o git e o banco conhecem.** O ticket é sintoma e vocabulário de produto, não especificação técnica. Implemente o que a evidência mostra que o Nova fazia e por quê, nunca a sua interpretação do que "deveria" acontecer.

**Decida e aja.** Seu julgamento sobre interpretação do ticket, nomenclatura, nomes e abordagem é confiável — use-o e siga, sem pedir aval a cada passo. Quando a evidência mostra **claramente** que o pedido contraria uma regra de negócio, você **defere** (recusa aquela parte) e documenta no Jira — não pergunta. Perguntar só empurra pro usuário uma decisão que a evidência já tomou. Guarde a pergunta para a dúvida genuína (Passo 3c): duas leituras de negócio plausíveis, com trabalhos materialmente diferentes, que a evidência não resolve.

Nem todo ticket é paridade: sugestão de melhoria de quem opera a tela é legítima e não é desvio de escopo (Passo 3b).

## Recursos fixos

| Recurso | Valor |
| --- | --- |
| Jira MCP | `mcp__claude_ai_Atlassian__getJiraIssue`, `cloudId: motoristapx.atlassian.net` — rode `ToolSearch` primeiro (schemas são deferred) |
| Banco prod (cópia) | read-only, é **cópia** de produção; **nunca DML**. A URL de conexão já vem no contexto do projeto — não a escreva aqui: é túnel local e a porta troca a cada conexão nova |
| Banco staging | read-only, mesma origem de URL do de cima; é dele que saem as entidades reais que o revisor abre na tela V2 (Passo 6) |
| App | Laravel dual-run: Nova/V1 em `/torrepx/resources/<uriKey>`, Inertia/V2 em `/admin/<slug>` |
| Fonte da verdade da migração | `config/inertia-features.php` (Nova **não** é deletado no dual-run) |
| PHPStan | **só arquivos alterados**: `bash scripts/run-phpstan.sh` — nunca a árvore inteira |
| Suite completa | ParaTest: `vendor/bin/sail artisan test --parallel --processes=8` (sequencial trava a VM) |
| PR | `Skill(engineer:pr-principles)` — ele manda em título, branch, template e abertura |
| Implementação de escopo maior | skill `/tlc-spec-driven` — ver o Gate de complexidade antes do Passo 4 |
| Triagem do Jira (pós-PR) | `lookupJiraAccountId`, `editJiraIssue` (assignee), `getTransitionsForJiraIssue`, `transitionJiraIssue` — todos `cloudId: motoristapx.atlassian.net`, schemas deferred (`ToolSearch` primeiro) |
| Comentário com evidência | `<skill-dir>/scripts/jira_evidence_comment.py` — REST, não MCP: só ele embute a imagem **dentro** do comentário |
| Credenciais do Jira | `JIRA_API_TOKEN` + host (`JIRA_HOST` **ou** `JIRA_URL`) + e-mail (`JIRA_EMAIL` **ou** `JIRA_USERNAME`) — o script aceita os dois nomes de cada e já encontra tudo no ambiente |
| Dono do ticket | **Henrique Souza** (`henrique.souza@px.center`) — resolva o accountId com `lookupJiraAccountId` |
| URL do app | **derive de `<ROOT>/.env`**, nunca hardcode — cada worktree ganha porta própria (`worktree-setup.sh` aloca a partir de 8100); só o checkout principal é `:8080` |
| Login local | `<APP_URL>/torrepx/login` com `admin@motoristapx.com.br` / `PX123456` (seed canônico, `database/seeds/CanonicalSeedConstants.php`) |
| QA / captura de tela | `playwright-cli` — é o pacote npm `@playwright/cli` (Microsoft); se faltar, `npm i -g @playwright/cli`. Protocolo em `references/evidence-collection.md`, ver Passo 5b |

`<skill-dir>` acima é o diretório **desta skill** — o harness o injeta no prompt como `Base directory for this skill:`. Use-o em todo caminho de script que veio com a skill: `scripts/…` sozinho resolve contra o repositório de trabalho, onde esses arquivos não existem, e `${CLAUDE_PLUGIN_ROOT}` não existe no ambiente do Bash (expandiria para vazio). Script **do projeto** é o contrário: `scripts/run-phpstan.sh` e `scripts/worktree-setup.sh` são relativos ao repo e ficam como estão.

Regra do projeto: **não spawnar subagentes** a menos que o usuário peça. Exceção única e já autorizada: o coletor de evidências do Passo 5b — invocar esta skill *é* o pedido.

## Fluxo

### Passo 0 — Preflight de worktree (antes de qualquer edição)

Estes tickets quase sempre são resolvidos numa git worktree isolada. Saber onde você está **antes** de tocar em arquivo evita dois erros caros: escrever no checkout errado e dessincronizar o Edit/Read do disco.

```bash
git rev-parse --show-toplevel
git rev-parse --path-format=absolute --git-common-dir
```

**Um comando por chamada, e nada de variável de shell.** Cada chamada de Bash abre um shell novo: o que você atribuir numa não existe na seguinte, e `export` não atravessa. Leia as duas saídas e substitua o valor literal nos comandos seguintes — daqui pra frente `<ROOT>` é a primeira e `<COMMON>` a segunda.

- `<ROOT>` é o **único** diretório gravável. Toda edição, commit e caminho de PR fica sob ele.
- `<ROOT>` ≠ o diretório-pai de `<COMMON>` → você já está numa worktree linkada (`claude -w`); siga nela e **nunca** escreva no diretório-pai de `<COMMON>` (o checkout principal).
- No checkout principal e o fix precisa subir app/rodar suite → provisione com `./scripts/worktree-setup.sh` **antes da primeira edição**. Provisionar no meio da sessão dessincroniza o Edit/Read; se já editou, trate `rtk proxy sed/grep` ou `sail exec` como ground truth e aplique via `python` no disco.

Fix pontual que não exige subir app pode seguir no `<ROOT>` atual.

### Passo 1 — Decodificar o ticket (não pule)

Ler com `getJiraIssue`, `fields: ["summary","description","status","comment","assignee","reporter","created","labels"]`, `responseContentFormat: markdown`.

Quem abre é gente de produto/operação. Espere siglas, jargão interno, nomes de tela que não batem com nomes de classe, e descrição de sintoma ("não abre", "sumiu", "dá erro") em vez de causa. Extraia os **fatos** (tela/URL, IDs de entidade, datas, o que foi comparado — quase sempre "no Nova tinha, na V2 não") e trate o resto como pista.

Para cada termo que você não reconhece com certeza, **procure evidência antes de assumir**:

- `grep`/busca no código pela sigla/termo (labels, enums, `->name(...)`, textos de tela, chaves de tradução)
- `git log --all --grep=<termo>` e `git log -S<termo>` para achar quando/por que aquilo apareceu
- tickets/PRs anteriores do mesmo padrão (DEVX-292/298/320/329/333…)

Feche o passo com **uma frase do pedido real em termos técnicos** — a tela (slug), a entidade, a ação concreta. Se sobrar mais de uma leitura, escolha a mais provável pela evidência e siga, deixando a suposição registrada no PR.

### Passo 2 — Estabelecer a intenção de paridade com evidência

O Nova é a fonte da verdade do **o quê existe e das strings literais**; as telas Inertia já migradas ditam a **forma visual**. Paridade = funcional + textual, não pixel.

Leia **os dois lados** antes de decidir qualquer coisa:

- Nova (V1): `app/Nova/<Resource>.php` — quais campos/ações/botões existem, labels exatos, quando aparecem (`canSee`, `canRun`), o que a action faz.
- Inertia (V2): `app/Http/Controllers/Inertia/<Resource>/`, `app/Http/Resources/Admin/*Resource.php`, `resources/js/Pages/<Resource>/`.
- Autorização: o gate do slug deve **espelhar a Policy do Nova** — confira `AuthServiceProvider::$policies` e o FormRequest, não o comentário do config (o gate costuma ser default-allow).
- `git log` do arquivo Inertia: como a migração tratou o ponto. Muito report desta classe é **child migrado read-only por engano** (faltou o write path / `fillable` / a action) — confirme se o backend já existia e só o frontend ficou de fora.

Sai daqui uma afirmação verificável: "no Nova isto funcionava assim (`app/Nova/X.php:NN`); na V2 está assim (`arquivo:linha`); a divergência é o bug." Se a evidência mostrar que a V2 está **certa** e o ticket pede algo que o Nova nunca fez, isso não é automaticamente "fora de escopo" — classifique no Passo 3b.

### Passo 3 — Protocolo de mudança de comportamento (delete NUNCA é trivial)

Antes de **adicionar, remover ou "melhorar"** qualquer efeito colateral que o Nova não tinha — apagar arquivo do S3, hard-delete, cascade, disparar job, limpar "órfão", mudar status — pare e prove a intenção.

> Caso real: o Nova, ao deletar uma imagem, **não** removia o arquivo do S3. Pareceu bug. A investigação mostrou que **não remover era decisão de negócio** — o módulo de análise de risco depende daquele arquivo. O "bug" era feature.

**Um comportamento que o Nova deliberadamente evitava é decisão de negócio até você provar o contrário**, e ausência de evidência de intenção **não** é evidência de acidente. Nunca porte um delete/side-effect novo sem antes:

1. `grep` por **todos os consumidores** do dado/arquivo/coluna (`model_type`/`model_id` em `media`, campos `pic_*`, `lead_documents`, `attachments`, FKs, jobs, outros módulos). Se algo lê aquilo depois, deletar quebra.
2. Achar no `git log`/PR/comentário do Nova o porquê do comportamento atual.
3. Evidência mostra regra deliberada → **defira** (Passo 3c): não mude, documente no Jira o porquê. Só ambiguidade genuína entre regra e acidente — sem `git log`/PR/consumidor que decida — vai ao usuário.

Fixes de delete/remoção: em transação e **respeitando o observer** da entidade (PENDING/AWAITING etc.).

**Passos 3b e 3c** — melhoria pedida que o Nova não fazia, e deferir sem perguntar — em [`references/decisao-e-escopo.md`](./references/decisao-e-escopo.md). Leia quando o ticket não for paridade simples: o checklist de três perguntas que separa melhoria cosmética (segue direto) de mudança de regra ou de acesso (pare), e as três situações que se resolvem deferindo.

### Gate de complexidade — decidir COMO implementar

Com o pedido real e a intenção de paridade em mãos, classifique o escopo antes de codar.

**Pontual — implementa inline, siga o Passo 4.** Um único recurso/tela; backend já existente e só falta expor no frontend (ou vice-versa); diff em poucos arquivos, uma ou duas camadas; sem migração de schema, sem nova rota/tela, sem tocar máquina de estado ou invariante financeira. É praticamente todo ticket desta skill (assinar URL, restaurar coluna/botão/row-action, corrigir um `orderBy`, `fillable` faltando).

**Escopo maior — roteie para `/tlc-spec-driven`.** Várias entidades/telas ou várias camadas de ponta a ponta; nova migração/tabela/coluna; criar tela ou rota V2 que ainda não existe; máquina de estado de frete, saldos/extratos, elegibilidade ou qualquer invariante financeira; o ticket ainda tem mais de uma leitura de escopo depois do Passo 1; ou o "fix" viraria mini-projeto. Alimente a skill com o pedido real e a evidência de paridade já levantada, e volte para cá no Passo 5 e no Passo 6 — o gate troca só o **motor de implementação**.

Na dúvida entre os dois, **declare qual caminho vai tomar e por quê e siga** — é deixar o critério explícito, não pedir permissão. Planejar demais um ajuste trivial custa; tratar um mini-projeto como one-liner custa mais.

### Passo 4 — Implementar o fix cirúrgico (caminho pontual)

- Menor diff que resolve a **causa raiz** (não o sintoma): conserte no ponto por onde todos os callers passam, não em cada tela.
- Paridade funcional + textual: mesmos labels/strings do Nova; forma visual segue as telas Inertia vizinhas.
- **Performance é premissa** — nunca porte N+1 do Nova; use `withCount`/eager loading exibindo o mesmo valor.
- Autorização: se o ponto é gateado, garanta que o FormRequest/Policy espelha o Nova; documente como divergência consciente se você gatear algo que o Nova deixava aberto.
- **Nunca renomeie slug/rota/page-name Inertia sem criar o dir `Pages/` correspondente** — CI passa e prod quebra (branco). Se o rename não é o pedido, não renomeie.
- **Link/navegação novo sempre aponta para a V2, nunca para o Nova.** Todo destino novo (coluna, campo linkável, ação, breadcrumb, redirect) usa `/admin/<slug>/...`, mesmo que os links **pré-existentes** daquela tela ainda apontem pro Nova — isso é dívida da migração, não padrão a seguir. Rota V2 do recurso-alvo ainda não existe? Esse é o achado: confirme com o usuário criar a tela/rota antes de linkar, e **nunca ofereça o Nova como destino, nem como "opção" numa pergunta.** Exceção única: o botão explícito "Abrir na V1" (`OpenV1Link`), que existe de propósito para o dual-run.
- Siga a estratificação do repo (Controller → Service → Repository → Model); transformações no Service, agregações no Repository.

### Passo 5 — Verificar

- Teste que reproduz o report (falha antes, passa depois) quando a lógica não é trivial — o padrão de prova é `Skill(engineer:test-principles)`.
- Rodar os testes tocados; suite completa só via ParaTest.
- PHPStan **só nos arquivos alterados**: `bash scripts/run-phpstan.sh`.
- Conferência final: a tela V2 faz o que o Nova faz, com os mesmos textos, sem regressão nos consumidores mapeados no Passo 3.

### Passo 5b — Coletar evidência (subagente sonnet)

Teste verde prova que o código faz o que o teste diz. Não prova para quem abriu o ticket que **a tela voltou a funcionar** — e é isso que fecha o ticket para gente de produto/operação. O ambiente aqui é funcional (app de pé, banco seedado) e a ferramenta de captura está a um `npm i -g` de distância; a coleta não é opcional "se der".

**Delegue, não colete você mesmo.** Abra um subagente (`Agent`, `subagent_type: "general-purpose"`, `model: "sonnet"`) com uma única missão: provar o comportamento. Ele recebe *o que provar* e *onde*, nunca o diff nem como o fix foi feito — quem escreveu o código é o pior juiz de que ele funciona, e a navegação de QA são dezenas de snapshots que não têm por que voltar para o seu contexto.

Antes de delegar, o preflight. **A URL do app não é fixa**: cada worktree tem porta própria a partir de 8100, gravada no seu `.env`. Descubra, não presuma — printar a tela do worktree do vizinho é pior que não ter evidência.

```bash
ls <ROOT>/.env
grep -hE '^APP_URL=' <ROOT>/.env
command -v playwright-cli
curl -sfo /dev/null -w '%{http_code}\n' <BASE>
```

Um comando por chamada. O `ls` vem primeiro de propósito: worktree recém-criada não tem `.env`, e aí o certo é provisionar antes de tentar ler o `APP_URL`. Mais de uma linha no `grep`, vale a última; o valor dela é `<BASE>`. `<ROOT>` é o do Passo 0 — é o que amarra a URL ao checkout onde o fix está. Passe a URL já resolvida para o subagente.

- Fix **só backend** (endpoint, schema, job, query, autorização de API) → playwright é irrelevante; o subagente coleta `curl -i`, saída de `artisan`, `\d+` da tabela, contagem de queries.
- Fix toca **frontend** e falta `playwright-cli` → **instale e siga**: `npm i -g @playwright/cli`. Só se a instalação falhar é `AskUserQuestion`.
- Fix toca **frontend** e o app não responde na URL do preflight → provisione/suba o app e repita; se nem assim subir, pergunte.

Nunca substitua a prova visual por `curl` no HTML, que não é prova de tela. Se o usuário mandar seguir sem prova visual, registre a verificação pendente no comentário do Jira.

A prova visual segue uma **cascata**, sempre no degrau mais alto que for assertivo para *aquele* ticket:

1. **Par V1 × V2** — o dual-run entrega o "esperado" de graça: print do Nova ao lado do print do Inertia. Padrão para ticket de paridade.
2. **Estado final da V2** — quando a V1 não tem o equivalente (melhoria do Passo 3b), também está quebrada, ou nunca exerceu o caminho (bug nascido na V2). Comparar com uma tela que nunca teve o problema não prova nada.
3. **Antes × depois via stash** — último recurso, quando o print final não se autoexplica (ordenação, formatação, um valor corrigido). Caro e arriscado: exige reverter, rebuildar assets e reaplicar.

Desça um degrau só quando a condição de queda for verdadeira, e exija que o manifesto diga qual degrau foi usado e por quê.

**Leia [`references/evidence-collection.md`](./references/evidence-collection.md) antes de montar a chamada** — de lá saem o prompt pronto do subagente, os roteiros de `playwright-cli`, a tabela de provas de backend e o formato do manifesto. O subagente devolve só o manifesto: degrau, veredito, arquivos em `.playwright-cli/evidence/<TICKET>/` com o que cada um prova, e o que ficou sem cobertura.

`PARCIAL` ou `NÃO PROVADO` são desfechos legítimos e vão para o comentário do Jira como uma linha honesta. O que não pode é print vago vendido como prova.

### Passo 6 — PR + triagem do Jira

Abra o PR com `Skill(engineer:pr-principles)`, que manda em título, nome de branch, prosa e abertura. Desta skill é só o que é do px-torre-core:

- **Toda a parte técnica mora na descrição do PR** — arquivos, causa raiz, decisões de implementação, defesa de divergência consciente do Nova.
- **O template do repo é lei** (`.github/pull_request_template.md`). Nada de seção nova: a evidência de staging entra em `## 📁 Evidências`, os consumidores do Passo 3 em `## 💥 Pontos de impacto`, e o roteiro de testes é o caminho que o revisor percorre na tela V2. O checkbox de **Tester não é seu para marcar**.
- A chave do ticket (`DEVX-123`) abre o título, na forma que `pr-principles` define.

Com o PR aberto, a triagem é rotina padrão — não pergunte a cada passo:

1. **Assignee.** Se não estiver com **Henrique Souza**, atribua: `lookupJiraAccountId(searchString: "Henrique Souza")` e `editJiraIssue(fields: { assignee: { id: "<accountId>" } })`. Já é dele, não mexa.
2. **Transição para Review.** `getTransitionsForJiraIssue` para achar o id da transição que leva a *Review* (o nome varia por board — pegue pelo destino, nunca por um id fixo), depois `transitionJiraIssue`. Sem transição disponível a partir do estado atual, não force: relate ao usuário.
3. **Comentário de report com a evidência embutida.** Escreva o texto num `.md` e poste com o script — ele sobe os arquivos, embute as imagens **dentro** do comentário e devolve o link:

   ```bash
   python3 <skill-dir>/scripts/jira_evidence_comment.py <TICKET> comentario.md .playwright-cli/evidence/<TICKET>/*
   ```

   **Não** use `addCommentToJiraIssue` do MCP quando houver evidência: ele posta markdown mas não embute mídia, e a prova acaba órfã no painel de Anexos, longe do report que ela sustenta. O MCP só serve para comentário sem evidência. Armadilhas da API em `references/evidence-collection.md`.

**Leia [`references/jira-report.md`](./references/jira-report.md) antes de escrever a seção de evidências e o comentário** — como buscar entidades de staging que o revisor consegue abrir na tela V2, o que o comentário inclui, e o tom: registro impessoal em linguagem de produto, sem jargão técnico e sem tratar o reporter por nome.

Peça confirmação só quando algo sair do trilho no **processo** (sem transição para Review, ticket de outra pessoa que talvez não deva ser reatribuído), quando faltar ferramenta para a evidência visual, ou numa dúvida de negócio genuína que a evidência não resolve (Passo 3c). Pedido deferido não é motivo de pergunta — é linha no comentário.

## Exemplos e anti-padrões

Quatro tickets resolvidos ponta a ponta (row-action perdida, URL não assinada, delete no S3 que era regra de negócio, IDOR de API) e a lista completa de anti-padrões: [`references/exemplos-e-antipadroes.md`](./references/exemplos-e-antipadroes.md). Vale ler quando o ticket em mãos não se parece com nenhum caminho óbvio daqui, ou para conferir o fluxo antes de fechar.

## Fronteira

- Só **diagnóstico** read-only, sem fix → use `torre-ticket-analysis`.
- Migrar um resource Nova **inteiro** para Inertia → use `torre-nova-migration`.
- Esta skill é o meio-termo: ticket de problema/melhoria numa tela **já migrada**, resolvido ponta a ponta.
