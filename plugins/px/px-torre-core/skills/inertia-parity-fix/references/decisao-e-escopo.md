# Decisão de escopo — melhoria válida e deferimento

Detalhe dos Passos 3b e 3c do `SKILL.md`. Leia quando a evidência dos Passos 2/3 mostrar que o
ticket não é paridade simples: pede algo que o Nova nunca fez, ou pede algo que uma regra de
negócio contraria.

## Passo 3b — "o Nova não fazia" não é motivo pra recusar

Boa parte dos tickets não é bug nem paridade — é **sugestão de melhoria** de quem usa a tela o dia
inteiro. O reflexo de "o Nova não fazia isso, então é desvio de escopo" está errado aqui: melhoria
que deixa o operador mais eficiente é bem-vinda. O que você decide não é *se* pode melhorar, e sim
se essa melhoria é **cosmética/de eficiência** (segue direto) ou se **mexe em regra de negócio ou
em acesso a dado** (aí vale o rigor do Passo 3, ou trazer ao usuário). Três perguntas, nessa ordem:

1. **Mexe em regra de negócio?** — invariante financeira, máquina de estado, elegibilidade, o *que*
   uma ação faz, ou um efeito colateral que o Nova deliberadamente evitava. Se sim, não é
   cosmético: aplique o Passo 3 (prove a intenção); se ela confirmar que é regra de negócio, defira
   pelo Passo 3c em vez de perguntar.
2. **Expõe informação ou acesso que a pessoa naturalmente já não teria naquela tela / para aquele
   papel?** — mostrar dado que o operador não veria de outro jeito, furar o gate do slug/Policy,
   deixar agir sobre entidade que não é dele (IDOR). Se sim, **pare**: conveniência não justifica
   vazar dado nem alargar permissão. O gate continua espelhando a Policy do Nova.
3. **Passou nas duas?** Então é melhoria **cosmética/de eficiência sobre dado e ação que o operador
   já tem legitimamente** — reordenar/agrupar/destacar colunas, um filtro/busca/ordenação sobre o
   que já está na tela, copiar-para-área-de-transferência, um atalho, um totalizador de valores já
   exibidos, formatar melhor. **Isso é bem-vindo: siga para o Passo 4.** Não escale por escalar nem
   devolva como "fora de escopo" — o ganho de eficiência do operador é o ponto.

O teste que resume tudo: a melhoria **facilita o trabalho com o que a pessoa já enxerga e já pode
fazer**, sem abrir dado novo nem regra nova? Segue. **Cria** acesso, informação ou comportamento
que ela não tinha, ou esbarra numa regra de negócio? Aí é caso do Passo 3/3c.

Se você seguiu direto com uma melhoria que não estava no pedido ao pé da letra, registre-a como
divergência consciente no comentário do Jira (Passo 6) — é o histórico de por que a V2 ficou
diferente do Nova.

## Passo 3c — deferir com autonomia, em vez de perguntar

Quando os Passos 2/3/3b batem numa regra de negócio, o desfecho normal **não é perguntar — é
deferir**: recusar aquela parte e registrar o porquê no Jira. A evidência já tomou a decisão;
empurrá-la pro usuário só atrasa. Três situações, todas resolvidas sem pergunta:

1. **O pedido contraria uma regra clara.** O ticket pede alterar X; ao investigar, a V2 já está
   exatamente como o Nova e mudar violaria uma regra evidente (invariante financeira, máquina de
   estado, elegibilidade, um efeito colateral deliberado do Passo 3). Não implemente. Documente no
   Jira, em linguagem de produto, *que* a tela está correta e *por que* mudar quebraria a regra.
2. **Ticket com vários pedidos, um inválido.** Aplique os que passam e **defira o que infringe** a
   regra — não trave o ticket inteiro nem devolva um "faço só um?". Entregue o válido e registre no
   comentário do Jira o que ficou de fora e por quê.
3. **Regressão que não é da migração.** Às vezes o `git log` mostra que **outro engenheiro** mudou
   uma regra de negócio recentemente e a V2 só herdou/expôs essa mudança — o ticket caiu como "bug
   da V2", mas a causa é a alteração recente, não a migração. **Não é nosso corrigir.** Documente
   no Jira o achado (o que mudou, quando, em qual commit/PR e por quem, em linguagem de produto) e
   defira; reencaminhar/reabrir com o time certo é do usuário.

Quando *de fato* perguntar: só quando a evidência **não** resolve — duas leituras de negócio
genuinamente plausíveis, com trabalhos materialmente diferentes, e nenhuma confirmável no
código/git/banco. Isso é raro. Nunca pergunte por nomenclatura, nomes, abordagem, nem pra confirmar
uma recomendação que a evidência já sustenta.
