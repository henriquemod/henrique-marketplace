# Exemplos e anti-padrões

Casos resolvidos ponta a ponta e a lista do que não fazer. Leia quando o ticket em mãos não se
parecer com nenhum caminho óbvio do `SKILL.md`, ou para conferir o fluxo antes de fechar.

## Exemplo 1 — "Sumiu o botão de remover desconto na aba Descontos da V2"

1. Decodifica: tela = Freight/aba Descontos (V2), ação = remover desconto de uma linha.
2. Paridade: no Nova a row-action de remover existe; no Inertia o registry genérico não expõe
   row-action opcional. Backend da remoção **já existe**.
3. Protocolo de delete: remoção é lógica no domínio (não apaga arquivo) — mapear consumidores mesmo
   assim; confirmado que não há side-effect externo.
4. Fix: expõe row-action opcional no registry genérico.
5. Testes + PHPStan nos arquivos alterados.
6. Evidência no degrau 1: o Nova tem a row-action e funciona, então o par V1 × V2 prova a paridade.
   O subagente loga, abre o contrato 348640 nas duas telas, printa as duas e mais o resultado do
   clique. Manifesto volta `PROVADO`.
7. Anexa os três prints na DEVX-123, abre o PR com `Skill(engineer:pr-principles)`; sem divergência
   a registrar.

## Exemplo 2 — "Recibo/comprovante não abre na V2"

1. Decodifica: sintoma "não abre" numa tela migrada.
2. Evidência: no Nova a URL do S3 vinha assinada; na V2 o resource devolve URL não assinada → 403.
3. Não é caso de delete; é diferença no caminho do dado (URL assinada). Causa raiz no resource, não
   na tela.
4. Fix: assinar a URL no resource, como o Nova fazia.
5. Evidência mista: print da V2 com o comprovante abrindo (degrau 2 — a V1 nunca teve o problema, o
   par não provaria nada) e o `curl -i` da URL assinada devolvendo 200 onde antes vinha 403, salvo
   como `backend-url-assinada.txt`.

## Exemplo 3 — "Na V2 não consigo apagar a imagem antiga como no Nova"

Aqui os **Passos 3 + 3c mandam**: antes de implementar o delete no S3, grep pelos consumidores do
arquivo. Se algum módulo (ex.: análise de risco) lê aquela mídia depois, o Nova **de propósito** não
apagava. Defira o delete no S3 sem perguntar (documente no Jira o porquê — o módulo de risco depende
do arquivo) e entregue o fix correto: só soltar o vínculo, preservando a regra de negócio.

## Exemplo 4 — "Operador de outra transportadora consegue puxar dado que não é dele pela API"

Fix puramente backend: nenhuma tela muda, o gate do endpoint passa a espelhar a Policy do Nova.
**Playwright não entra** — o Passo 5b pula o preflight visual e o subagente coleta o par de `curl -i`
que é a prova real: um papel que **deve** passar devolvendo 200 com o dado, e um que **deve** barrar
devolvendo 403. Um sozinho não prova; é o par que mostra que o gate discrimina. Salvo em
`backend-autorizacao.txt` com os comandos no topo, anexado no ticket, e o comentário do Jira descreve
em linguagem de produto quem passa a ver o quê.

## Anti-padrões

### Diagnóstico e escopo

- ❌ Implementar a partir da sua leitura do sintoma sem grep no código/git.
- ❌ Decodificar o ticket sem abrir os anexos do reporter. O print mostra a tela e o rótulo que a
  prosa não nomeia — e às vezes contradiz o que ela afirma ser a causa.
- ❌ "Melhorar" adicionando um X que mexe em regra de negócio/efeito colateral tratando-o como bug,
  sem provar que a omissão do Nova foi acidental (Passo 3).
- ❌ O oposto: recusar uma melhoria puramente cosmética/de eficiência como "fora de escopo" só
  porque o Nova não fazia — se não toca regra de negócio nem acesso a dado, é bem-vinda (Passo 3b).
- ❌ Aprovar uma melhoria "porque é conveniente" quando ela expõe dado novo ou alarga acesso que o
  operador não teria — conveniência não fura Policy/gate.
- ❌ Tratar como fix inline um escopo que é mini-projeto (nova tela/rota, migração, máquina de
  estado, invariante financeira) — roteie para `/tlc-spec-driven`.

### Perguntar e deferir

- ❌ Perguntar por nomenclatura, nomes, abordagem, ou pra confirmar uma recomendação que a evidência
  já sustenta — decida e siga (Passo 3c). O oposto também: escolher em silêncio quando as duas
  leituras levam a trabalhos materialmente diferentes e nenhuma dá pra confirmar — aí, sim, pergunte.
- ❌ Empurrar pro usuário uma recusa que a evidência já justifica — quando o pedido claramente
  contraria regra de negócio, defira e documente no Jira, não pergunte "posso não fazer?".
- ❌ Travar o ticket inteiro porque um dos pedidos infringe regra — aplique os válidos e defira o
  inválido no mesmo comentário.
- ❌ "Consertar" uma mudança de regra recente feita por outro time só porque o ticket caiu como bug
  da V2 — documente o achado no Jira e defira; reencaminhar é do usuário.

### Implementação

- ❌ Portar N+1 do Nova.
- ❌ Renomear slug/rota/page Inertia sem o dir `Pages/`.
- ❌ Apontar um link/coluna/ação/redirect novo para uma tela do Nova (`/torrepx/resources/...`), ou
  oferecer o Nova como opção numa pergunta. Destino é sempre V2 (`/admin/<slug>`); se a rota não
  existe, o certo é criar, não linkar pro Nova (exceção: `OpenV1Link`).
- ❌ Rodar PHPStan na árvore inteira; rodar a suite sequencial.
- ❌ Editar no checkout principal quando o trabalho pede worktree, ou provisionar a worktree depois
  de já ter editado (dessincroniza o Edit/Read).

### Evidência

- ❌ Fechar o ticket com "testes passando" como prova. Teste verde não é evidência para quem abriu o
  chamado — o Passo 5b existe justamente porque o ambiente local é funcional e dá para mostrar a tela.
- ❌ Coletar a evidência você mesmo em vez de delegar ao subagente, ou contar a ele como o fix foi
  feito — quem escreveu o código só sabe provar o caso feliz que já tinha em mente.
- ❌ Cair para o degrau 2 ou 3 da cascata por preguiça, sem a condição de queda; ou o oposto, forçar
  o par V1 × V2 quando a V1 nunca exerceu aquele caminho — o par vira decoração, não prova.
- ❌ Hardcodar `localhost:8080` na coleta de evidência — cada worktree tem porta própria
  (`worktree-setup.sh`, a partir de 8100). Derive de `<ROOT>/.env`; a porta errada printa a tela de
  outro branch e a evidência falsa passa despercebida.
- ❌ Improvisar `curl` no HTML da página quando falta `playwright-cli` — não é prova de tela, não
  finja evidência. E o oposto: parar o ticket para perguntar porque a ferramenta não está instalada.
  Ela é `npm i -g @playwright/cli`; a pergunta é para quando **nenhum** caminho de captura existe.
- ❌ Vender print vago como `PROVADO`, ou esconder um `PARCIAL`/`NÃO PROVADO` — o desfecho honesto
  vira uma linha no Jira e vale mais que uma imagem que não mostra o comportamento.
- ❌ Rodar DML para "criar o caso de teste" da evidência. Não existe entidade que exercite o fix?
  Isso é o achado, escreva no manifesto.

### PR e Jira

- ❌ Inventar seção no PR ou marcar checkbox de Tester — o template do repo é lei (Passo 6).
- ❌ Abrir o PR sem apontar entidade de staging que evidencie a mudança, quando o fix é verificável
  em dados — o revisor fica sem caso concreto para abrir na tela V2.
- ❌ Comentário no Jira com jargão técnico (nome de classe/arquivo/coluna, termo de framework) —
  isso é da descrição do PR; no Jira, linguagem de produto.
- ❌ Comentário no Jira tratando o reporter por nome ou como resposta pessoal ("Oi Fulano",
  "conforme você pediu") — é registro impessoal no histórico; fale do ajuste, não de quem pediu.
