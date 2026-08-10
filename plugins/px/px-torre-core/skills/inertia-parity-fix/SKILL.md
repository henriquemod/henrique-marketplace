---
name: inertia-parity-fix
description: Resolve ponta a ponta um ticket Jira sobre problema ou melhoria numa tela já migrada para Inertia (V2) do px-torre-core, quando o objetivo é restaurar paridade com o Nova (V1) ou implementar o ajuste pedido — decodifica o jargão de produto, valida a intenção com evidências no código/git/banco, implementa o fix cirúrgico, coleta evidência de QA (screenshot da tela, curl da API) e abre PR + nota no Jira com os anexos. Use quando o usuário passar um ticket (DEVX-123, link motoristapx.atlassian.net) e pedir para "resolver", "corrigir", "dar vazão", "implementar o ajuste", "fazer a paridade com o Nova", "restaurar botão/coluna/ação que existia no Nova", ou disser que algo "sumiu na V2". NÃO use quando o usuário só quer diagnóstico read-only (use torre-ticket-analysis) nem para migrar um resource Nova inteiro (use torre-nova-migration).
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.8.0
---

<!-- argument-hint: [a chave do ticket (DEVX-123) ou o link do Jira] -->

# Inertia Parity Fix

Fluxo ponta a ponta para resolver um ticket sobre uma tela **já migrada** para Inertia (V2) no px-torre-core: garantir a worktree certa, decodificar o que a pessoa de produto realmente pediu, provar com evidência qual é o comportamento correto de paridade com o Nova (V1), decidir se o escopo é pontual (fix inline) ou maior (rotear para `/tlc-spec-driven`), implementar, provar com evidência de QA que a tela voltou a funcionar, abrir o PR e fechar a triagem do ticket (anexar a evidência, atribuir, mover para Review, reportar em linguagem de produto). O Nova está sendo descontinuado; o objetivo é chegar num Inertia funcional em paridade sem introduzir regressão nem "melhorar" o que era decisão de negócio.

A regra que define esta skill: **você não conhece a regra de negócio — o código, o git e o banco conhecem.** O ticket é sintoma e vocabulário de produto, não especificação técnica. Nunca implemente com base na sua interpretação do que "deveria" acontecer; implemente com base no que a evidência mostra que o Nova fazia e por quê. O objetivo é um Inertia funcional em paridade, sem regressão nem "melhorar" o que era decisão de negócio — **mas nem todo ticket é paridade.** Sugestão de melhoria de quem opera a tela é legítima: quando a melhoria é cosmética/de eficiência e não toca regra de negócio nem acesso a dado, ela é bem-vinda e não deve ser tratada como desvio de escopo (Passo 3b).

**Postura: decida e aja.** Seu julgamento sobre interpretação do ticket, nomenclatura, nomes e abordagem é confiável — use-o e siga, sem pedir aval a cada passo. A evidência (código/git/banco) é quem decide, e na maioria das vezes ela decide sozinha, inclusive contra o pedido: quando ela mostra **claramente** que o pedido contraria uma regra de negócio, você **defere** (recusa aquela parte) e documenta no Jira — não pergunta. Perguntar só empurra pro usuário uma decisão que a evidência já tomou. Guarde as perguntas para a dúvida genuína (Passo 3c): duas leituras de negócio plausíveis, com trabalhos materialmente diferentes, que a evidência não resolve.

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

Regra do projeto: **não spawnar subagentes** a menos que o usuário peça. Exceção única e já autorizada: o coletor de evidências do Passo 5b — invocar esta skill *é* o pedido. Nenhum outro subagente sem o usuário mandar.

## Fluxo

### Passo 0 — Preflight de worktree (antes de qualquer edição)

Estes tickets quase sempre são resolvidos numa git worktree isolada (a memória do projeto está cheia delas: `jolly-scribbling-pudding`, `eager-napping-wadler`…). Saber onde você está **antes** de tocar em arquivo evita dois erros caros: escrever no checkout errado e dessincronizar o Edit/Read do disco.

Rode uma vez, no início:

```bash
git rev-parse --show-toplevel
git rev-parse --path-format=absolute --git-common-dir
```

**Um comando por chamada, e nada de variável de shell.** Cada chamada de Bash abre um shell novo: o que você atribuir numa não existe na seguinte, e `export` não atravessa. Leia as duas saídas e substitua o valor literal nos comandos seguintes — daqui pra frente `<ROOT>` é a primeira saída e `<COMMON>` a segunda, do mesmo jeito que `<TICKET>` ou `<slug>`.

- `<ROOT>` é o **único** diretório gravável. Toda edição, commit e caminho de PR fica sob ele.
- Se `<ROOT>` ≠ o diretório-pai de `<COMMON>`, você já está numa worktree linkada (`claude -w`) — ótimo, siga nela; **nunca** escreva no diretório-pai de `<COMMON>` (o checkout principal).
- Se você está no checkout principal e o fix precisa rodar app/testes, provisione a worktree com `./scripts/worktree-setup.sh` **antes da primeira edição** — provisionar no meio da sessão dessincroniza o Edit/Read do que está no disco. Se já editou e precisou provisionar depois, trate `rtk proxy sed/grep` ou `sail exec` como ground truth e aplique via `python` no disco.

Decida cedo: fix pontual que não exige subir app/rodar suite pode seguir no `<ROOT>` atual; qualquer coisa que rode a aplicação ou a suite quer a worktree provisionada primeiro.

### Passo 1 — Decodificar o ticket (não pule)

Ler com `getJiraIssue`, `fields: ["summary","description","status","comment","assignee","reporter","created","labels"]`, `responseContentFormat: markdown`.

Quem abre é gente de produto/operação. Espere siglas, jargão interno, nomes de tela que não batem com nomes de classe, e descrição de sintoma ("não abre", "sumiu", "dá erro") em vez de causa. Extraia os **fatos** (tela/URL, IDs de entidade, datas, o que foi comparado — quase sempre "no Nova/V1 tinha, na V2 não") e trate o resto como pista, não verdade.

Para cada termo que você não reconhece com certeza, **procure evidência antes de assumir**:

- `grep`/busca no código pela sigla/termo (labels, enums, `->name(...)`, textos de tela, chaves de tradução)
- `git log --all --grep=<termo>` e `git log -S<termo>` para achar quando/por que aquilo apareceu
- olhar tickets/PRs anteriores do mesmo padrão (a memória do projeto tem muitos: DEVX-292/298/320/329/333…)

Feche o Passo 1 com **uma frase do pedido real em termos técnicos** — a tela (slug), a entidade, e a ação concreta. Se depois de investigar ainda sobrar mais de uma leitura, escolha a mais provável pela evidência e siga, deixando a suposição registrada no PR. Só pare pra perguntar quando as leituras levam a trabalhos materialmente diferentes **e** nenhuma dá pra confirmar no código/git/banco (Passo 3c) — não pergunte por nomenclatura, nome de coisas ou abordagem.

### Passo 2 — Estabelecer a intenção de paridade com evidência

O Nova é a fonte da verdade do **o quê existe e das strings literais**; as telas Inertia já migradas ditam a **forma visual**. Paridade = funcional + textual, não pixel.

Leia **os dois lados** antes de decidir qualquer coisa:

- Nova (V1): `app/Nova/<Resource>.php` — quais campos/ações/botões existem, labels exatos, quando aparecem (`canSee`, `canRun`), o que a action faz.
- Inertia (V2): `app/Http/Controllers/Inertia/<Resource>/`, `app/Http/Resources/Admin/*Resource.php`, `resources/js/Pages/<Resource>/`.
- Autorização: o gate do slug deve **espelhar a Policy do Nova** — confira `AuthServiceProvider::$policies` e o FormRequest, não confie no comentário do config (o gate costuma ser default-allow).
- `git log` do arquivo Inertia: como a migração tratou o ponto em questão. Muito report desta classe é **child migrado read-only por engano** (faltou o write path / `fillable` / a action) — confirme se o backend já existia e só o frontend ficou de fora.

Deste passo sai uma afirmação verificável: "no Nova isto existia/funcionava assim (`app/Nova/X.php:NN`); na V2 está assim (`arquivo:linha`); a divergência é o bug." Se a evidência mostrar que a V2 está **certa** e o ticket está pedindo algo que o Nova nunca fez, isso não é automaticamente "fora de escopo": pode ser um pedido de melhoria válido. Classifique-o no Passo 3b antes de decidir se implementa direto ou se leva ao usuário.

### Passo 3 — Protocolo de mudança de comportamento (delete NUNCA é trivial)

Antes de **adicionar, remover ou "melhorar"** qualquer efeito colateral que o Nova não tinha — apagar arquivo do S3, hard-delete, cascade, disparar job, limpar "órfão", mudar status — pare e prove a intenção.

> Caso real: o Nova, ao deletar uma imagem, **não** removia o arquivo do S3. Pareceu bug; a tentação foi "já limpar a imagem órfã" na V2. A investigação mostrou que **não remover era decisão de negócio** — o módulo de análise de risco depende daquele arquivo, e apagar quebraria o módulo. O "bug" era feature.

Regra: **um comportamento que o Nova deliberadamente evitava é decisão de negócio até você provar o contrário.** Nunca porte um delete/side-effect novo sem antes:

1. `grep` por **todos os consumidores** do dado/arquivo/coluna que você ia mexer (`model_type`/`model_id` em `media`, campos `pic_*`, `lead_documents`, `attachments`, FKs, jobs, outros módulos). Se algo lê aquilo depois, deletar quebra.
2. Achar no `git log`/PR/comentário do Nova o porquê do comportamento atual. Ausência de evidência de intenção **não** é evidência de que foi acidente.
3. Se a evidência mostrar que o comportamento é **regra de negócio deliberada**, defira (Passo 3c): não mude, documente no Jira o porquê. Só quando a evidência fica genuinamente ambígua entre regra e acidente — sem `git log`/PR/consumidor que decida — é que a dúvida vai ao usuário. Não decida sozinho que a regra está errada; mas não pergunte quando a evidência já a confirma.

Fixes de delete/remoção em geral: rodar em transação e **respeitar o observer** da entidade (estados PENDING/AWAITING etc.), como nos casos já resolvidos.

### Passo 3b — Ticket de melhoria: "o Nova não fazia" não é motivo pra recusar

Boa parte dos tickets não é bug nem paridade — é **sugestão de melhoria** de quem usa a tela o dia inteiro. O reflexo de "o Nova não fazia isso, então é desvio de escopo" está errado aqui: melhoria que deixa o operador mais eficiente é bem-vinda. O que você precisa decidir não é *se* pode melhorar, e sim se essa melhoria em particular é **cosmética/de eficiência** (segue direto) ou se **mexe em regra de negócio ou em acesso a dado** (aí sim vale o rigor do Passo 3 ou trazer ao usuário). Três perguntas, nessa ordem:

1. **Mexe em regra de negócio?** — invariante financeira, máquina de estado, elegibilidade, o *que* uma ação faz, ou um efeito colateral que o Nova deliberadamente evitava (Passo 3). Se sim, não é cosmético: aplique o Passo 3 (prove a intenção); se ela confirmar que é regra de negócio, defira pelo Passo 3c em vez de perguntar.
2. **Expõe informação ou acesso que a pessoa naturalmente já não teria naquela tela / para aquele papel?** — mostrar um dado que o operador não veria de outro jeito, furar o gate do slug/Policy, deixar agir sobre entidade que não é dele (IDOR). Se sim, **pare**: conveniência não justifica vazar dado nem alargar permissão. O gate continua espelhando a Policy do Nova.
3. **Passou nas duas?** Então é melhoria **cosmética/de eficiência sobre dado e ação que o operador já tem legitimamente** — reordenar/agrupar/destacar colunas, um filtro/busca/ordenação sobre o que já está na tela, copiar-para-área-de-transferência, um atalho, um totalizador de valores já exibidos, formatar melhor. **Isso é bem-vindo: siga para o Passo 4.** Não escale por escalar nem devolva como "fora de escopo" — o ganho de eficiência do operador é o ponto.

O teste que resume tudo: a melhoria **facilita o trabalho com o que a pessoa já enxerga e já pode fazer**, sem abrir dado novo nem regra nova? Segue. **Cria** acesso, informação ou comportamento que ela não tinha, ou esbarra numa regra de negócio? Aí é caso do Passo 3/3c. Se você seguiu direto com uma melhoria não pedida ao pé da letra na paridade, registre-a como divergência consciente no comentário do Jira (Passo 6) — é o histórico de por que a V2 ficou diferente do Nova.

### Passo 3c — Deferir com autonomia (em vez de perguntar)

Quando os Passos 2/3/3b batem numa regra de negócio, o desfecho normal **não é perguntar — é deferir**: recusar aquela parte e registrar o porquê no Jira. A evidência já tomou a decisão; empurrá-la pro usuário só atrasa. Três situações, todas resolvidas sem pergunta:

1. **O pedido contraria uma regra clara.** O ticket pede alterar X; ao investigar, a V2 já está exatamente como o Nova (V1) e mudar violaria uma regra evidente (invariante financeira, máquina de estado, elegibilidade, um efeito colateral deliberado do Passo 3). Não implemente. Documente no Jira, em linguagem de produto, *que* a tela está correta e *por que* mudar quebraria a regra.
2. **Ticket com vários pedidos, um inválido.** Aplique os que passam e **defira o que infringe** a regra — não trave o ticket inteiro nem devolva um "faço só um?". Entregue o válido e registre no comentário do Jira o que ficou de fora e por quê.
3. **Regressão que não é da migração.** Às vezes o `git log` mostra que **outro engenheiro** mudou uma regra de negócio recentemente e a V2 só herdou/expôs essa mudança — o ticket caiu pra nós como "bug da V2", mas a causa é a alteração recente, não a migração. **Não é nosso corrigir.** Documente no Jira o achado (o que mudou, quando, em qual commit/PR e por quem, em linguagem de produto) e defira; reencaminhar/reabrir com o time certo é do usuário.

Quando *de fato* perguntar: só quando a evidência **não** resolve — duas leituras de negócio genuinamente plausíveis, com trabalhos materialmente diferentes, e nenhuma confirmável no código/git/banco. Isso é raro. Nunca pergunte por nomenclatura, nomes, abordagem ou pra confirmar uma recomendação que a evidência já sustenta.

### Gate de complexidade — decidir COMO implementar

Com o pedido real e a intenção de paridade em mãos (Passos 1–3), classifique o escopo antes de codar. A distinção é entre um **ajuste pontual** — que você resolve direto aqui — e um **escopo maior**, que merece o rigor de planejamento/verificação da skill `/tlc-spec-driven`.

**Pontual (implementa inline, siga o Passo 4).** Sinais: um único recurso/tela, backend já existente e só falta expor no frontend (ou vice-versa), diff em poucos arquivos numa camada ou duas, sem migração de schema, sem nova rota/tela, sem tocar máquina de estado ou invariante financeira. Praticamente todos os exemplos desta skill são pontuais (assinar URL, restaurar coluna/botão/row-action, corrigir um `orderBy`, `fillable` faltando).

**Escopo maior (roteie para `/tlc-spec-driven`).** Sinais: várias entidades/telas ou várias camadas de ponta a ponta; nova migração/tabela/coluna; criar uma tela ou rota V2 que ainda não existe; mexer em máquina de estado de frete, saldos/extratos, elegibilidade ou qualquer invariante financeira; o próprio ticket ainda tem mais de uma leitura de escopo depois do Passo 1; ou você percebe que o "fix" viraria um mini-projeto. Nesse caso, **invoque a skill `/tlc-spec-driven`** para conduzir a implementação (Specify → Design → Tasks → Execute, com Verifier independente e commits atômicos), alimentando-a com o pedido real e a evidência de paridade que você já levantou. Volte para esta skill no Passo 5 (verificar) e Passo 6 (PR + triagem) — o gate só troca o **motor de implementação**, não o começo nem o fim do fluxo.

Na dúvida entre os dois, ou se o gate te empurrar para `/tlc-spec-driven` num ticket que o usuário pediu como "rapidinho", **declare qual caminho vai tomar e por quê e siga** — é deixar o critério explícito, não pedir permissão. O custo de planejar demais um ajuste trivial é real, e o de tratar um mini-projeto como one-liner é pior.

### Passo 4 — Implementar o fix cirúrgico (caminho pontual)

- Menor diff que resolve a **causa raiz** (não o sintoma): conserte no ponto por onde todos os callers passam, não em cada tela.
- Paridade funcional + textual: mesmos labels/strings do Nova; forma visual segue as telas Inertia vizinhas.
- **Performance é premissa** — nunca porte N+1 do Nova; use `withCount`/eager loading exibindo o mesmo valor.
- Autorização: se o ponto é gateado, garanta que o FormRequest/Policy espelha o Nova; documente como divergência consciente se você gatear algo que o Nova deixava aberto.
- **Nunca renomeie slug/rota/page-name Inertia sem criar o dir `Pages/` correspondente** — CI passa e prod quebra (branco). Se o rename não é o pedido, não renomeie.
- **Link/navegação novo sempre aponta para a V2, nunca para o Nova.** A migração está avançada e praticamente todas as rotas já existem no Inertia. Todo destino novo que você criar (coluna, campo linkável, ação, breadcrumb, redirect) usa a rota Inertia `/admin/<slug>/...` — mesmo que o Nova espelhado use `/torrepx/resources/<uriKey>`, e mesmo que os links **pré-existentes** daquela mesma tela ainda apontem pro Nova (isso é dívida da migração, não padrão a seguir). Mandar o operador de volta pro Nova é regressão de UX. Se a rota/tela V2 do recurso-alvo ainda **não existe**, isso é o achado: confirme com o usuário criar a tela/rota (ou uma rota mínima) antes de linkar — **nunca ofereça o Nova como destino, nem como "opção" numa pergunta.** Única exceção: o botão explícito "Abrir na V1" (`OpenV1Link`), que existe de propósito para o dual-run.
- Siga a estratificação do repo (Controller → Service → Repository → Model); transformações no Service, agregações no Repository.

### Passo 5 — Verificar

- Teste que reproduz o report (falha antes, passa depois) quando a lógica não é trivial — o padrão de prova é `Skill(engineer:test-principles)`.
- Rodar os testes tocados; suite completa só via ParaTest.
- PHPStan **só nos arquivos alterados**: `bash scripts/run-phpstan.sh`.
- Conferência de paridade final: a tela V2 agora faz o que o Nova faz, com os mesmos textos, sem regressão nos consumidores que você mapeou no Passo 3.

### Passo 5b — Coletar evidência (subagente sonnet)

Teste verde prova que o código faz o que o teste diz. Não prova para quem abriu o ticket que **a tela voltou a funcionar**. Quem reportou é gente de produto/operação: o que fecha o ticket para essa pessoa é ver o botão na tela, não um `PASS` no CI. Este passo produz essa prova e a anexa no Jira.

O ambiente aqui é funcional — app de pé, banco seedado — e a ferramenta de captura está a um `npm i -g` de distância. Não trate a coleta como opcional "se der".

**Delegue, não colete você mesmo.** Abra um subagente (`Agent`, `subagent_type: "general-purpose"`, `model: "sonnet"`) com uma única missão: provar o comportamento. Ele recebe *o que provar* e *onde*, nunca o diff nem como o fix foi feito — quem escreveu o código é o pior juiz de que ele funciona, e a navegação de QA são dezenas de snapshots que não têm por que voltar para o seu contexto.

Antes de delegar, o preflight. **A URL do app não é fixa**: `worktree-setup.sh` dá a cada worktree uma porta própria a partir de 8100 e grava o `APP_URL` no `.env` daquele worktree. Descubra, não presuma — printar a tela do worktree do vizinho é pior que não ter evidência.

```bash
ls <ROOT>/.env
grep -hE '^APP_URL=' <ROOT>/.env
command -v playwright-cli
curl -sfo /dev/null -w '%{http_code}\n' <BASE>
```

Um comando por chamada, como no Passo 0. O `ls` vem primeiro de propósito: worktree recém-criada não tem `.env`, e aí o certo é provisionar (`./scripts/worktree-setup.sh`) antes de tentar ler o `APP_URL`. Se o `grep` devolver mais de uma linha, vale a última; o valor dela é `<BASE>`.

`<ROOT>` é o do Passo 0 — é o que amarra a URL ao checkout onde o fix está. Passe a URL já resolvida para o subagente.

- Fix **só backend** (endpoint, schema, job, query, autorização de API) → playwright é irrelevante; o subagente coleta `curl -i`, saída de `artisan`, `\d+` da tabela, contagem de queries.
- Fix toca **frontend** e `playwright-cli` não existe → **instale e siga**: `npm i -g @playwright/cli`. Perguntar ao usuário é para quando *nenhum* caminho de captura existe — não para uma instalação de um comando num ambiente que printa a tela. Se a instalação falhar, aí sim `AskUserQuestion`.
- Fix toca **frontend** e o app não responde na URL do preflight → provisione/suba o app (Passo 0) e repita. Se nem assim subir, pergunte. Em nenhum dos dois casos substitua por `curl` no HTML, que não é prova de tela; se o usuário mandar seguir sem prova visual, registre a verificação pendente no comentário do Jira.

A prova visual segue uma **cascata**, tentando sempre o degrau mais alto que for assertivo para *aquele* ticket:

1. **Par V1 × V2** — o dual-run entrega o "esperado" de graça: print do Nova ao lado do print do Inertia. Padrão para ticket de paridade.
2. **Estado final da V2** — quando a V1 não tem o equivalente (melhoria do Passo 3b), também está quebrada, ou nunca exerceu o caminho (bug nascido na V2). Comparar com uma tela que nunca teve o problema não prova nada.
3. **Antes × depois via stash** — último recurso, quando o print final não se autoexplica (ordenação, formatação, um valor corrigido). Caro e arriscado: exige reverter, rebuildar assets e reaplicar.

Desça um degrau só quando a condição de queda for verdadeira, e exija que o manifesto diga qual degrau foi usado e por quê.

**Leia `references/evidence-collection.md` antes de montar a chamada** — de lá saem o prompt pronto do subagente, os roteiros de `playwright-cli`, a tabela de provas de backend e o formato do manifesto. O subagente devolve só o manifesto: degrau, veredito, arquivos em `.playwright-cli/evidence/<TICKET>/` com o que cada um prova, e o que ficou sem cobertura.

`PARCIAL` ou `NÃO PROVADO` são desfechos legítimos e vão para o comentário do Jira como uma linha honesta. O que não pode é print vago vendido como prova.

### Passo 6 — PR + triagem do Jira

Abra o PR com `Skill(engineer:pr-principles)`, que manda em título, nome de branch, prosa e abertura. Desta skill é só o que é do px-torre-core:

- **Toda a parte técnica mora na descrição do PR** — arquivos, causa raiz, decisões de implementação, defesa de divergência consciente do Nova.
- **O template do repo é lei** (`.github/pull_request_template.md`). Nada de seção nova: a evidência de staging entra em `## 📁 Evidências`, os consumidores que você mapeou no Passo 3 entram em `## 💥 Pontos de impacto`, e o roteiro de testes é o caminho que o revisor percorre na tela V2. O checkbox de **Tester não é seu para marcar**.
- A chave do ticket (`DEVX-123`) abre o título, na forma que `pr-principles` define.

**Evidência de staging (quando o fix é verificável em dados).** Você tem acesso read-only ao banco de staging — use-o para dar ao revisor **entidades reais que ele consiga abrir na tela V2 de staging e ver o comportamento novo**. A regra de paridade que você provou no Passo 2 vira uma consulta: se o ticket é "para usuário com característica X o acesso passa a ser Y", busque no staging alguns IDs que satisfazem X e liste em `## 📁 Evidências` os IDs com o link/rota `/admin/<slug>/<id>` de cada um — algo como *"Usuários 4821, 5093, 5110 em staging têm a característica X e evidenciam a mudança nesta tela"*. Escolha 2–3 casos que exercitam o fix (de preferência incluindo um caso de fronteira: um que passa a ter o comportamento e, se fizer sentido, um que continua sem — para o revisor ver que o gate discrimina certo). Só read-only, **nunca DML**. Se o fix não mapeia para nenhuma entidade consultável (mudança puramente visual/textual sem estado no banco), diga na seção que não há entidade para apontar e como validar na mão.

Na mesma seção entra o **manifesto do Passo 5b em texto**: o que cada print/saída prova e qual degrau da cascata foi usado. Imagem não sobe para o GitHub — não existe API pública de upload de anexo em comentário —, então o PR carrega o texto e aponta que os arquivos estão anexados no ticket. Nunca invente URL de imagem nem prometa anexo que o PR não tem.

Com o PR aberto, faça a triagem do ticket (esta é a nova rotina padrão; não precisa mais perguntar a cada passo):

1. **Assignee.** Leia o ticket; se não estiver atribuído a **Henrique Souza**, atribua. Resolva o accountId com `lookupJiraAccountId(searchString: "Henrique Souza")` e grave via `editJiraIssue(fields: { assignee: { id: "<accountId>" } })`. Se já for dele, não mexa.
2. **Transição para Review.** `getTransitionsForJiraIssue` para achar o id da transição que leva a *Review* (o nome/estado varia por board — pegue pelo destino, não por um id fixo), depois `transitionJiraIssue`. Se não houver transição disponível para Review a partir do estado atual, não force — relate ao usuário.
3. **Comentário de report com a evidência embutida.** Escreva o texto num `.md` e poste com o script — ele sobe os arquivos, embute as imagens **dentro** do comentário e devolve o link:

   ```bash
   python3 <skill-dir>/scripts/jira_evidence_comment.py <TICKET> comentario.md .playwright-cli/evidence/<TICKET>/*
   ```

   **Não** use `addCommentToJiraIssue` do MCP quando houver evidência: ele posta markdown mas não embute mídia, e a prova acaba órfã no painel de Anexos, longe do report que ela sustenta. O MCP só serve para comentário sem evidência. Detalhes e armadilhas da API em `references/evidence-collection.md`.

**Como escrever o comentário.** É um **registro no histórico do ticket**, não uma resposta pessoal. Quem reportou em geral nem acompanha o Jira — não trate por nome, não abra com "Oi/Olá <fulano>", não escreva "conforme você pediu/reportou". Fale do ajuste, não de quem pediu: descreva o estado da tela ("o botão voltou a aparecer"), não a pessoa. O comentário conta **o que muda para quem usa a tela**, não como o código foi mexido — sem nome de classe, arquivo, coluna de banco ou termo de framework; a parte técnica já está no PR. Escreva em português, direto e impessoal, no tom de "resolvido, é isto que a tela faz agora". Inclua:

- **O que foi feito**, em uma ou duas frases de negócio: o que voltou a funcionar / o que foi ajustado, do ponto de vista da tela.
- **O que esperar na V2** agora (o comportamento que a pessoa vai encontrar), se ajudar a validar.
- **Divergência consciente**, se houver: quando a V2 ficou de propósito diferente do que o Nova fazia (ou do que o ticket pediu), explique em linguagem de produto *o que* muda e *por quê* — a defesa técnica fica no PR. Divergência sempre entra aqui, porque o PR é esquecido e o Jira é o histórico.
- **Pedido deferido ou achado que não é nosso** (Passo 3c), se houver: quando você recusou parte do pedido por contrariar regra de negócio, diga em linguagem de produto *o que não foi feito* e *por que* (a tela já está correta / mudar quebraria a regra). Quando a causa é uma alteração recente de outro time, registre o achado — o que mudou, quando e por quem — e deixe claro que segue para o time certo. É o registro que fecha essa parte do ticket sem virar pergunta.
- **Uma linha sobre os anexos**, dizendo o que cada um mostra em linguagem de produto ("print da tela em anexo com o botão de volta na linha"), nunca o caminho do arquivo. Se o Passo 5b voltou `PARCIAL` ou `NÃO PROVADO`, diga o que não deu para verificar e o motivo — é informação, não fracasso a esconder.
- **Link do PR** para quem quiser o detalhe técnico.

Exemplo de tom (não copie literalmente — adapte ao ticket):

> Ajuste aplicado ✅ — o botão de remover desconto voltou a aparecer em cada linha da aba **Descontos** na V2, como já existia na versão antiga. Ao remover, o desconto sai do contrato na hora e o saldo é recalculado. Em anexo, a tela antiga e a nova lado a lado mostrando o botão. Deixei em Review; PR técnico: <link>.

Peça confirmação do usuário só quando algo sair do trilho no **processo** (sem transição para Review disponível, ticket de outra pessoa que talvez não deva ser reatribuído), quando o Passo 5b não tiver ferramenta para coletar a evidência visual, ou numa dúvida de negócio genuína que a evidência não resolve (Passo 3c). Pedido deferido não é motivo de pergunta — é linha no comentário. No caminho feliz, execute os três passos e reporte o que foi feito.

## Exemplos

### Exemplo 1 — "Sumiu o botão de remover desconto na aba Descontos da V2"

1. Decodifica: tela = Freight/aba Descontos (V2), ação = remover desconto de uma linha.
2. Paridade: no Nova a row-action de remover existe; no Inertia o registry genérico não expõe row-action opcional. Backend da remoção **já existe**.
3. Protocolo de delete: remoção é lógica no domínio (não apaga arquivo) — mapear consumidores mesmo assim; confirmado que não há side-effect externo.
4. Fix: expõe row-action opcional no registry genérico.
5. Testes + PHPStan nos arquivos alterados.
5b. Evidência no degrau 1: o Nova tem a row-action e funciona, então o par V1 × V2 prova a paridade. O subagente loga, abre o contrato 348640 nas duas telas, printa as duas e mais o resultado do clique. Manifesto volta `PROVADO`.
6. Anexa os três prints na DEVX-123, abre o PR com `Skill(engineer:pr-principles)`; sem divergência a registrar.

### Exemplo 2 — "Recibo/comprovante não abre na V2"

1. Decodifica: sintoma "não abre" numa tela migrada.
2. Evidência: no Nova a URL do S3 vinha assinada; na V2 o resource devolve URL não assinada → 403.
3. Não é caso de delete; é diferença no caminho do dado (URL assinada). Causa raiz no resource, não na tela.
4. Fix: assinar a URL no resource, como o Nova fazia.
5b. Evidência mista: print da V2 com o comprovante abrindo (degrau 2 — a V1 nunca teve o problema, o par não provaria nada) e o `curl -i` da URL assinada devolvendo 200 onde antes vinha 403, salvo como `backend-url-assinada.txt`.

### Exemplo 3 — "Na V2 não consigo apagar a imagem antiga como no Nova"

Aqui os **Passos 3 + 3c mandam**: antes de implementar o delete no S3, grep pelos consumidores do arquivo. Se algum módulo (ex.: análise de risco) lê aquela mídia depois, o Nova **de propósito** não apagava. Defira o delete no S3 sem perguntar (documente no Jira o porquê — o módulo de risco depende do arquivo) e entregue o fix correto: só soltar o vínculo, preservando a regra de negócio.

### Exemplo 4 — "Operador de outra transportadora consegue puxar dado que não é dele pela API"

Fix puramente backend: nenhuma tela muda, o gate do endpoint passa a espelhar a Policy do Nova. **Playwright não entra** — o Passo 5b pula o preflight visual e o subagente coleta o par de `curl -i` que é a prova real: um papel que **deve** passar devolvendo 200 com o dado, e um que **deve** barrar devolvendo 403. Um sozinho não prova; é o par que mostra que o gate discrimina. Salvo em `backend-autorizacao.txt` com os comandos no topo, anexado no ticket, e o comentário do Jira descreve em linguagem de produto quem passa a ver o quê.

## Anti-padrões

- ❌ Implementar a partir da sua leitura do sintoma sem grep no código/git.
- ❌ "Melhorar" adicionando um X que mexe em regra de negócio/efeito colateral tratando-o como bug, sem provar que a omissão do Nova foi acidental (Passo 3).
- ❌ O oposto: recusar uma melhoria puramente cosmética/de eficiência como "fora de escopo" só porque o Nova não fazia — se não toca regra de negócio nem acesso a dado, é bem-vinda (Passo 3b).
- ❌ Aprovar uma melhoria "porque é conveniente" quando ela expõe dado novo ou alarga acesso que o operador não teria — conveniência não fura Policy/gate.
- ❌ Portar N+1 do Nova.
- ❌ Renomear slug/rota/page Inertia sem o dir `Pages/`.
- ❌ Apontar um link/coluna/ação/redirect novo para uma tela do Nova (`/torrepx/resources/...`), ou oferecer o Nova como opção numa pergunta. Destino é sempre V2 (`/admin/<slug>`); se a rota não existe, o certo é criar, não linkar pro Nova (exceção: `OpenV1Link`).
- ❌ Rodar PHPStan na árvore inteira; rodar a suite sequencial.
- ❌ Perguntar por nomenclatura, nomes, abordagem, ou pra confirmar uma recomendação que a evidência já sustenta — decida e siga (Passo 3c). O oposto também: escolher em silêncio quando as duas leituras levam a trabalhos materialmente diferentes e nenhuma dá pra confirmar — aí, sim, pergunte.
- ❌ Empurrar pro usuário uma recusa que a evidência já justifica — quando o pedido claramente contraria regra de negócio, defira e documente no Jira, não pergunte "posso não fazer?" (Passo 3c).
- ❌ Travar o ticket inteiro porque um dos pedidos infringe regra — aplique os válidos e defira o inválido no mesmo comentário.
- ❌ "Consertar" uma mudança de regra recente feita por outro time só porque o ticket caiu como bug da V2 — documente o achado no Jira e defira; reencaminhar é do usuário.
- ❌ Editar no checkout principal quando o trabalho pede worktree, ou provisionar a worktree depois de já ter editado (dessincroniza o Edit/Read).
- ❌ Tratar como fix inline um escopo que é mini-projeto (nova tela/rota, migração, máquina de estado, invariante financeira) — roteie para `/tlc-spec-driven`.
- ❌ Inventar seção no PR ou marcar checkbox de Tester — o template do repo é lei (Passo 6).
- ❌ Comentário no Jira com jargão técnico (nome de classe/arquivo/coluna, termo de framework) — isso é da descrição do PR; no Jira, linguagem de produto.
- ❌ Comentário no Jira tratando o reporter por nome ou como resposta pessoal ("Oi Fulano", "conforme você pediu") — é registro impessoal no histórico; fale do ajuste, não de quem pediu.
- ❌ Abrir o PR sem apontar entidade de staging que evidencie a mudança, quando o fix é verificável em dados — o revisor fica sem caso concreto para abrir na tela V2.
- ❌ Fechar o ticket com "testes passando" como prova. Teste verde não é evidência para quem abriu o chamado — o Passo 5b existe justamente porque o ambiente local é funcional e dá para mostrar a tela.
- ❌ Coletar a evidência você mesmo em vez de delegar ao subagente, ou contar a ele como o fix foi feito — quem escreveu o código só sabe provar o caso feliz que já tinha em mente.
- ❌ Cair para o degrau 2 ou 3 da cascata por preguiça, sem a condição de queda; ou o oposto, forçar o par V1 × V2 quando a V1 nunca exerceu aquele caminho — o par vira decoração, não prova.
- ❌ Hardcodar `localhost:8080` na coleta de evidência — cada worktree tem porta própria (`worktree-setup.sh`, a partir de 8100). Derive de `<ROOT>/.env`; a porta errada printa a tela de outro branch e a evidência falsa passa despercebida.
- ❌ Improvisar `curl` no HTML da página quando falta `playwright-cli` — não é prova de tela, não finja evidência. E o oposto: parar o ticket para perguntar porque a ferramenta não está instalada. Ela é `npm i -g @playwright/cli`; a pergunta é para quando **nenhum** caminho de captura existe.
- ❌ Vender print vago como `PROVADO`, ou esconder um `PARCIAL`/`NÃO PROVADO` — o desfecho honesto vira uma linha no Jira e vale mais que uma imagem que não mostra o comportamento.
- ❌ Rodar DML para "criar o caso de teste" da evidência. Não existe entidade que exercite o fix? Isso é o achado, escreva no manifesto.

## Fronteira

- Só **diagnóstico** read-only, sem fix → use `torre-ticket-analysis`.
- Migrar um resource Nova **inteiro** para Inertia → use `torre-nova-migration`.
- Esta skill é o meio-termo: ticket de problema/melhoria numa tela **já migrada**, resolvido ponta a ponta.
