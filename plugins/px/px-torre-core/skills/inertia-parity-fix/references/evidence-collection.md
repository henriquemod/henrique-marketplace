# Coleta de evidências — protocolo do subagente

Leia este arquivo quando o Passo 5b da skill disparar. Ele contém o preflight, a cascata de evidência, os roteiros de captura e o prompt do subagente. O agente principal **não** captura nada: ele faz o preflight, delega, recebe o manifesto e anexa.

## Sumário

- [Por que um subagente](#por-que-um-subagente)
- [Preflight (agente principal)](#preflight-agente-principal)
- [Recursos fixos do ambiente local](#recursos-fixos-do-ambiente-local)
- [Cascata de evidência — frontend](#cascata-de-evidência--frontend)
- [Evidência backend](#evidência-backend)
- [Prompt do subagente](#prompt-do-subagente)
- [Manifesto](#manifesto)
- [Anexar no Jira](#anexar-no-jira)
- [Anti-padrões da coleta](#anti-padrões-da-coleta)

## Por que um subagente

Coletar prova é trabalho de QA, não de implementação: exige subir tela, logar, navegar, comparar e descartar tentativa ruim — dezenas de idas e voltas de snapshot que envenenam o contexto de quem acabou de escrever o fix. Pior, quem escreveu o código é o pior juiz de que ele funciona: já sabe onde clicar pro caso feliz. Um agente separado, que recebe só *o que provar* e não *como foi consertado*, produz evidência que o revisor consegue reproduzir.

Modelo: **sonnet**. A tarefa é mecânica e verificável; o julgamento difícil já foi feito nos Passos 1–3.

O px-torre-core proíbe spawnar subagente sem o usuário pedir. **Invocar esta skill é o pedido** — foi decisão explícita do dono do repo. Não pergunte de novo a cada ticket.

## Preflight (agente principal)

Rode antes de delegar. Cada item que falhar tem desfecho definido.

```bash
git rev-parse --show-toplevel                    # -> <ROOT>
ls <ROOT>/.env                                   # existe? worktree provisionada?
grep -hE '^APP_URL=' <ROOT>/.env                 # -> <BASE> (se vier mais de uma linha, vale a última)
command -v playwright-cli                        # ferramenta
curl -sfo /dev/null -w '%{http_code}\n' <BASE>   # app de pé
```

**Um comando por chamada.** Cada chamada de Bash abre um shell novo — variável atribuída numa não existe na seguinte, e `export` não atravessa. Por isso nada de `ROOT=$(...)`: leia a saída e substitua o valor literal, como você já faz com `<TICKET>` e `<slug>`.

| Situação | O que fazer |
| --- | --- |
| Fix é **só backend** (API, schema, job, query) e não muda nada que se veja na tela | Pule o playwright — vá direto para [Evidência backend](#evidência-backend) |
| `playwright-cli` **não** encontrado e o fix toca frontend | Instale e siga: `npm i -g @playwright/cli` (é o pacote oficial, da Microsoft). `AskUserQuestion` só se a instalação falhar — não gaste um turno do usuário com um comando. Não improvise com `curl` no HTML, que não é prova de tela. |
| `<ROOT>/.env` **não existe** (o `ls` falha) | Worktree recém-criada, nunca provisionada — é o caso mais comum e ele estoura *antes* do `grep`. Rode `./scripts/worktree-setup.sh` e repita o preflight do começo. |
| `.env` existe mas sem `APP_URL` (o `grep` não devolve nada) | Provisionamento pela metade. Mesmo tratamento: `./scripts/worktree-setup.sh` — é ele que aloca a porta e escreve o `APP_URL`. |
| App não responde em `<BASE>` | No worktree: `./scripts/worktree-setup.sh` (idempotente, sobe o container e o Vite). No checkout principal: `vendor/bin/sail up -d`. Se não subir, mesmo tratamento do item acima. |
| Worktree sem app próprio | O Passo 0 já decidiu isso. Se o fix precisa de tela e você está no checkout principal sem app, provisione antes — não colete de um app que não tem o fix. |

Se o usuário optar por seguir sem evidência, registre isso no comentário do Jira (uma linha: verificação visual pendente) em vez de silenciar.

## Recursos fixos do ambiente local

**A porta não é fixa.** `scripts/worktree-setup.sh` aloca `APP_PORT` a partir de **8100**, incrementando por worktree, e escreve `APP_URL=http://localhost:<porta>` no `.env` daquele worktree (linhas 174 e 195 do script). `:8080` é só o checkout principal. Sempre derive `<BASE>` do `.env` do `<ROOT>` em que você está — apontar para a porta errada printa a tela de **outro branch** e produz evidência falsa, o pior desfecho possível deste passo.

| Recurso | Valor |
| --- | --- |
| App | `<BASE>` — derivado de `<ROOT>/.env` no preflight |
| Login | `<BASE>/torrepx/login` — em `APP_ENV=local` o form é **email + senha** (`LoginController::usesPasswordLogin()`); em prod é magic link, aqui não |
| Admin seedado | `admin@motoristapx.com.br` / `PX123456` — constantes de seed em `database/seeds/CanonicalSeedConstants.php`, user id 1 |
| Tela V1 (Nova) | `<BASE>/torrepx/resources/<uriKey>` — o prefixo vem de `config/nova.php` (`'path' => '/torrepx'`) |
| Tela V2 (Inertia) | `<BASE>/admin/<slug>` |
| Sessão salva | `.playwright-cli/torre-session.json` — **nunca** `auth.json` na raiz, que é outra coisa (http-basic do composer) |
| Saída das evidências | `.playwright-cli/evidence/<TICKET>/` — `.playwright-cli` já é gitignored |
| Banco staging | read-only; a URL de conexão já vem no contexto do projeto — é túnel local e a porta troca a cada conexão nova, então nunca a hardcode |

Cheque o alvo antes de printar. Um worktree provisionado põe o branch no `APP_NAME` (`APP_NAME="PX · <branch>"`), então dá para confirmar que a tela aberta é a do seu fix:

```bash
grep -hE '^APP_NAME=' <ROOT>/.env    # deve casar com o branch de <ROOT>
```

Login pelo `playwright-cli` (uma vez por sessão; depois reaproveite o state):

```bash
playwright-cli open "<BASE>/torrepx/login"
playwright-cli snapshot                                    # pegue os refs dos campos
playwright-cli fill e<email> "admin@motoristapx.com.br"
playwright-cli fill e<senha> "PX123456" --submit
playwright-cli state-save .playwright-cli/torre-session.json
```

## Cascata de evidência — frontend

Tente o degrau 1. Só desça quando a condição de queda for verdadeira — e **registre no manifesto qual degrau usou e por quê**. Descer não é falha; é o degrau 1 não ser assertivo para aquele ticket.

### Degrau 1 — par V1 × V2 (padrão)

Print da tela Nova e print da tela Inertia, mesmo recurso, mesma entidade. O dual-run entrega o "esperado" de graça: a V1 é a referência viva de paridade, sem stash nem rebuild.

```bash
playwright-cli goto "<BASE>/torrepx/resources/<uriKey>/<id>"
playwright-cli screenshot --hires --filename=.playwright-cli/evidence/<TICKET>/v1-<contexto>.png
playwright-cli goto "<BASE>/admin/<slug>/<id>"
playwright-cli screenshot --hires --filename=.playwright-cli/evidence/<TICKET>/v2-<contexto>.png
```

**Desça para o degrau 2 quando:** a V1 não tem o equivalente (ticket de melhoria do Passo 3b, ou tela/campo que só existe na V2); a V1 também está quebrada naquele ponto; o recurso não tem mais Nova espelhado; ou o bug foi **introduzido na V2** e a V1 nunca exerceu aquele caminho — comparar com uma tela que nunca teve o problema não prova o fix.

### Degrau 2 — estado final da V2

Print da tela Inertia mostrando o elemento presente / o comportamento correto. Enquadre a **prova**, não a página inteira: se voltou um botão, o print tem que mostrar o botão legível, de preferência em `screenshot e<ref>` do container, não um full-page onde ele vira 4 pixels.

```bash
playwright-cli goto "<BASE>/admin/<slug>/<id>"
playwright-cli snapshot                                    # localize o elemento, confirme que existe
playwright-cli screenshot e<ref> --filename=.playwright-cli/evidence/<TICKET>/v2-<contexto>.png
```

Se o fix é uma **ação** (botão que agora funciona, não só aparece), capture os dois momentos: antes do clique e o resultado depois. Dois arquivos, `-1-antes-clique` / `-2-resultado`.

**Desça para o degrau 3 quando:** o print final não se autoexplica — mudança de ordenação, formatação, agrupamento, contagem, um valor corrigido. Um print de uma lista ordenada certo é indistinguível de uma lista ordenada errado para quem não tem a de antes ao lado.

### Degrau 3 — antes × depois via stash (último recurso)

Caro: exige reverter o fix, recarregar e reaplicar. Se o diff toca `resources/js/`, precisa rebuildar assets nos dois estados, e é aí que dá errado. Use só quando os degraus 1 e 2 não provam.

```bash
git stash push -m "evidence-before"
# se o diff toca resources/js: rebuild dos assets antes de printar
playwright-cli goto <url>; playwright-cli reload
playwright-cli screenshot --filename=.playwright-cli/evidence/<TICKET>/antes-<contexto>.png
git stash pop
# rebuild de novo
playwright-cli goto <url>; playwright-cli reload
playwright-cli screenshot --filename=.playwright-cli/evidence/<TICKET>/depois-<contexto>.png
```

**Regra dura:** confirme `git stash pop` bem-sucedido e `git status` limpo do stash antes de encerrar. Perder o fix num stash órfão é pior que não ter evidência. Se o `pop` conflitar, **pare e avise o agente principal imediatamente** — não tente resolver sozinho.

## Evidência backend

Quando o fix não tem superfície visual (endpoint, schema, job, query, autorização de API). Salve a saída como `.txt` em `.playwright-cli/evidence/<TICKET>/backend-<contexto>.txt`, com o comando no topo do arquivo para o revisor reproduzir.

| Tipo de fix | Prova |
| --- | --- |
| Endpoint/API | `curl -i` do endpoint mostrando status e o campo corrigido no JSON. Inclua o comando; use um id real do staging quando possível. |
| Autorização | Dois `curl -i`: um com o papel que **deve** passar (200) e um com o que **deve** barrar (403). O par é a prova de que o gate discrimina — um sozinho não é. |
| Schema/migração | `psql ... -c '\d+ <tabela>'` depois da migração, ou o `SELECT` que agora retorna o dado certo. **Read-only, nunca DML.** |
| Query/agregação corrigida | O `SELECT` com o resultado, e a contagem de linhas afetadas. Números, não adjetivos. |
| Job/comando | Saída do `vendor/bin/sail artisan <comando>` com o efeito observável. |
| Regressão de performance | `withCount`/eager loading: contagem de queries antes e depois (Telescope, Debugbar ou log de query) — o número é a prova de que o N+1 não foi portado. |

Para chamar endpoint autenticado, reaproveite o cookie de sessão do login já feito:

```bash
playwright-cli cookie-list --domain=localhost      # pegue o cookie de sessão
curl -i -H "Cookie: <nome>=<valor>" "<BASE>/admin/<slug>/<id>"
```

## Prompt do subagente

Invoque com `Agent`, `subagent_type: "general-purpose"`, `model: "sonnet"`. Preencha os campos entre `<>`; **não** cole o diff nem explique como o fix foi feito — o agente prova comportamento, não implementação.

```
Você é um QA. Sua única missão é produzir evidência reproduzível de que um comportamento
está correto na tela/API abaixo. Você NÃO conserta código, NÃO edita arquivo de aplicação,
NÃO commita. Se algo estiver quebrado, isso é o seu achado — reporte, não conserte.

TICKET: <DEVX-123>
O QUE PROVAR: <uma frase, em termos observáveis: "o botão Remover aparece em cada linha da
  aba Descontos e, ao clicar, o desconto some da lista">
ONDE: V2 <<BASE>/admin/<slug>/<id>> | V1 <<BASE>/torrepx/resources/<uriKey>/<id> ou "não existe">
ENTIDADE DE TESTE: <id real que exercita o caso, e por que ele exercita>
TIPO: <frontend | backend | ambos>

AMBIENTE
- App: <a URL já resolvida no preflight, ex. http://localhost:8103> — já de pé, confirmado.
  Esta URL veio do APP_URL do .env DESTE worktree. Não a troque, não tente outra porta:
  cada worktree roda um branch diferente na sua própria porta, e printar a porta errada
  produz evidência de outro código. Se ela parar de responder, aborte e reporte.
- Login: <BASE>/torrepx/login — email admin@motoristapx.com.br, senha PX123456
- Salve a sessão em .playwright-cli/torre-session.json e reaproveite
- Saída: .playwright-cli/evidence/<DEVX-123>/ (crie o diretório)

PROTOCOLO
Leia references/evidence-collection.md desta skill e siga a cascata de evidência:
degrau 1 (par V1×V2) → degrau 2 (estado final V2) → degrau 3 (antes×depois via stash).
Só desça um degrau quando a condição de queda documentada for verdadeira, e diga no
manifesto qual degrau usou e por quê. Para fix de backend, use a tabela de provas backend.

SAÍDA
Devolva SOMENTE o manifesto no formato especificado no arquivo de referência. Nada de
resumo do que você tentou, nada de sugestão de código. Se não conseguiu provar, diga
exatamente o que travou — um manifesto honesto de falha vale mais que um print vago.
```

## Manifesto

O subagente devolve isto e nada mais. É o que o agente principal usa para anexar no Jira e escrever a seção `## 📁 Evidências` do PR.

```
DEGRAU: <1 | 2 | 3>  — <por que este e não o anterior>
VEREDITO: <PROVADO | PARCIAL | NÃO PROVADO>

ARQUIVOS
- .playwright-cli/evidence/DEVX-123/v1-descontos-linha.png — aba Descontos na V1, botão Remover visível em cada linha
- .playwright-cli/evidence/DEVX-123/v2-descontos-linha.png — mesma aba na V2, botão Remover agora presente (contrato 348640)
- .playwright-cli/evidence/DEVX-123/v2-descontos-resultado.png — após o clique, o desconto saiu da lista

ENTIDADES USADAS
- contrato 348640 (local) — tem 3 descontos ativos, exercita a row-action

NÃO COBERTO
- <o que ficou de fora e por quê, ou "nada">
```

`PARCIAL` e `NÃO PROVADO` são desfechos válidos e **não** devem ser escondidos: viram uma linha no comentário do Jira. Um manifesto que diz "não consegui reproduzir o caso porque não há contrato local com desconto pendente" é informação de verdade; um print genérico da tela não é.

## Postar o comentário com as evidências embutidas

Anexo solto no painel de Anexos é arquivo perdido: quem lê o ticket vê o report num lugar e a prova em outro. A evidência vale quando está **dentro do comentário**, logo abaixo do texto que ela sustenta. É isso que o script faz.

```bash
python3 <skill-dir>/scripts/jira_evidence_comment.py <TICKET> comentario.md .playwright-cli/evidence/<TICKET>/*
python3 <skill-dir>/scripts/jira_evidence_comment.py --dry-run <TICKET> comentario.md ...   # imprime o ADF, não posta
```

`<skill-dir>` é o diretório desta skill (o harness o injeta no prompt como `Base directory for this skill:`); `scripts/…` sozinho procuraria no repositório de trabalho, onde o script não existe. As credenciais já estão no ambiente e o script aceita os dois nomes de cada uma: host em `JIRA_HOST` ou `JIRA_URL`, e-mail em `JIRA_EMAIL` ou `JIRA_USERNAME`, mais `JIRA_API_TOKEN` — então isto é **uma** chamada, sem `export` antes e sem wrapper em arquivo temporário.

Escreva o texto do comentário num `.md` (regras de tom no Passo 6 da skill), passe os arquivos, e ele sobe tudo, embute as imagens no corpo e posta. Imagem entra inline no fim do comentário; `.txt` e afins vão para o painel, que é o certo para eles. Ele imprime o link direto do comentário criado.

### Por que precisa de script

Três armadilhas, todas verificadas contra a API real:

1. **Comentário v3 só aceita ADF.** Não existe `contentFormat: markdown` aqui — esse é o MCP, que por sua vez não sabe embutir mídia. Por isso o script fala REST direto e converte um markdown mínimo (parágrafo, `**negrito**`, lista `- `, link) para ADF.
2. **O nó `media` exige o UUID do media store, não o id do anexo.** Mandar o id numérico dá `ATTACHMENT_VALIDATION_ERROR`; omitir `collection` dá `INVALID_INPUT`. O UUID só aparece no `Location` do **303** de `/rest/api/3/attachment/content/<id>` — é de lá que o script extrai. O valor de `collection` não é validado (o Jira normaliza para `""`), mas o atributo precisa existir.
3. **`media` do tipo `external` é uma armadilha:** apontar a URL do anexo devolve **201** e depois renderiza "Can only create thumbnail". Aceito não é o mesmo que renderizado — não use.

### Verificação

- Upload: **HTTP 200**, array JSON de um elemento com `id`, `mimeType` e, para imagem, `thumbnail`. Comentário: **201**. O script aborta em qualquer coisa diferente, porque upload perdido em silêncio vira comentário citando prova que não está lá.
- **Não use `expand=renderedBody` para conferir se a imagem apareceu.** É o renderizador legado e ele devolve zero imagem para anexo recém-subido, mesmo com o comentário perfeito — a UI do Jira renderiza o ADF nativamente e mostra certo. Conferir por ali gera falso negativo e faz você "consertar" o que não está quebrado. Para conferir de verdade, abra o link que o script imprime.
- Sem `X-Atlassian-Token: no-check` o upload devolve **404, não 403** — parece "ticket não existe" e manda você caçar o erro na chave ou na credencial. O script já manda o header; a nota fica para quando você depurar na mão.
- Nome com acento passa intacto (`backend-autorizacao-válida.txt`), não precisa transliterar.
- Para remover algo depois: `DELETE /rest/api/3/attachment/<id>` e `DELETE /rest/api/3/issue/<TICKET>/comment/<id>`.

No texto do comentário, cite a prova em linguagem de produto ("a tela antiga e a nova, lado a lado, com o botão de volta"), nunca o caminho do arquivo local.

**Sobre o PR:** não dá para subir imagem para o GitHub via `gh` — a API de upload de imagem de comentário não é pública. Então em `## 📁 Evidências` do PR vai o **texto**: os IDs de staging (como o Passo 6 já manda), o que cada print prova, e a nota de que as imagens estão anexadas no ticket. Não invente URL de imagem nem prometa anexo que não existe no PR.

## Anti-padrões da coleta

- ❌ Passar o diff ou a explicação do fix para o subagente — ele deve provar comportamento sem saber onde o código foi tocado, senão só confirma o que já espera.
- ❌ Deixar o subagente editar código de aplicação. Ele coleta; achou problema, reporta.
- ❌ Full-page screenshot onde a prova é um botão de 20px. Enquadre o elemento.
- ❌ Descer para o degrau 2 ou 3 por conveniência, sem a condição de queda ser verdadeira — ou subir para o degrau 1 quando a V1 não exerce o caso, produzindo um par que não prova nada.
- ❌ Deixar o `git stash` do degrau 3 sem `pop` confirmado.
- ❌ DML no banco (local, staging ou prod-cópia) para "criar o caso de teste". Se não há entidade que exercite o fix, isso é o achado — escreva no manifesto.
- ❌ Reportar `PROVADO` com print que não mostra o comportamento descrito. Manifesto honesto de falha vale mais.
- ❌ Anexar o print no Jira e não mencionar no comentário, ou mencionar caminho de arquivo local no comentário de produto.
- ❌ Sobrescrever `auth.json` da raiz com `state-save` — é o http-basic do composer, não sessão de browser.
- ❌ Hardcodar `localhost:8080`. Cada worktree tem porta própria a partir de 8100; a do checkout principal é 8080. Printar a porta errada dá evidência de outro branch — parece certa e não é.
- ❌ Anexar sem checar o HTTP de cada upload e depois citar o anexo no comentário. Upload que falhou em silêncio vira comentário mentindo sobre prova que não está lá.
- ❌ Deixar a evidência só no painel de Anexos. O report é o comentário; prova que não está embutida nele é prova que ninguém vai abrir.
- ❌ Usar `expand=renderedBody` como prova de que a imagem apareceu — dá falso negativo em anexo recente. Abra o link do comentário.
