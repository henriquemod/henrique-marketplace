# TASK: 2026-05-16-hspec-jira-ticket-stages

**Created:** 2026-05-16

## Raw Intent

Esta na hora de criar mais uma etapa no hspec, na task antiga @.hspec/tasks/archived/2026-05-16-hspec-ship-pr-stage/ itroduziu a etapa de ship para a abertura do pr, aogra quero adicionar uma para a etapa do jira, hoje no meu fluxo de trabalho, ou eu ja inicio uma task com uma task jira aberta OU eu casualmente inicio uma task a carater quase que investigativo, acontece que as vezes a investigacao vai tao bem que ja embala na implementacao, nesse cenario eu normalmente me pego em uma situação delicada e acobo por so abrir o PR e ferir as praticas da empresa, vamos corrigir isso com um hspec preparado para solucionar meu problema, da forma que eu vejo, quando eu rodar o hspec-new-task eu ja posso passar uma task, e se nao for fornecido o proprio agente me pergunta, com isso podemos não so salvar essa task na config ou state, mas como o nome da pasta da task pode ter a task, ao inves da data, o que faz muito mais sentido, se eu não tiver uma task agora, podemos seguir sem, contudo podemos adicionar alguma prop nova no state ou so identificar que nao existe task atribuida e, ao termino do grill, sugerir nao so a atual proxima etapa mas como mostrar que o commando x tbm esta disponivel para abrir o ticket, pq isso? Normalmente depois do grill uma serie de decisoes foram tomadas e ja temos bastante material para suportar a abertura de uma task no jira, é o momento em que eu provavelmente terei a claresa de decidir se o que foi grillado vale virar uma task ou nao, outro ponto, essa task precisa ser criada com a narrativa correta, talvez no grill ja tenhamos ate detalhes de implementacoes, mas quando abrimos uma task no jira muitas vezes eh para iniciar uma investigacao, atuar em algo, dificilmente uma abertura de task vira com detalhas de implementacao que so ficam claros no momento que a analise de codigo acontece. Outro ponto também é, as vezes um grill pode resultar em mim identificando que a task que eu inicies é um beco sem saida, e nesse caso posso querer simplesmente nukar a task e limpar o estado para uma nova task clean. Esclarecido o fluxo de abertura para uma task agora vamos para o final do fluxo, apos a abertura de um PR o proxima etapa plausivel do fluxo é a interassão no ticket jira (se tiver), essa é a etapa onde sintetizamos o que foi realizado na atividade e adicionamos comentarios no ticked para dar clareza para quem vai apenas olhar o card, talvez a gestão, muitas vezes o QA vai olhar o ticket e sera la o que ele se baseara para fazer seus testes, entao é valido adicionar informações boas sobre como testar ou validar o que foi feito, etc.

## Goal (agent interpretation)

Integrar o ciclo Jira ao framework hspec em dois pontos: (1) **abertura** — `hspec-new-task` aceita/pergunta ticket; ao término do `grill`, se não houver ticket associado, sugerir um novo comando que sintetize o material grillado em uma task Jira com narrativa de *investigação/intenção* (não de implementação); (2) **fechamento** — após o `ship` (PR aberto), um novo comando posta no ticket Jira um comentário-síntese voltado para gestão/QA, com o que foi feito e como validar. Inclui também um caminho de "nuke" para abortar tasks identificadas como beco sem saída no grill, e ajustar o naming da pasta da task para usar a chave do ticket quando houver (caindo no formato data atual quando não houver).

## Scope

**In:**
- Comandos novos no plugin `engineering` para abrir e atualizar ticket Jira a partir de artefatos hspec.
- Alterações em `hspec-new-task` (intake de ticket, naming de pasta condicional), `hspec-grill` (sugestão final quando sem ticket), `hspec-archive`/fluxo de nuke (limpar estado para retomar clean), e `hspec-ship` (encaminhar para etapa Jira pós-PR).
- Estado por-task: campo `ticket` já existe — estender para suportar "criado-pelo-hspec" vs "fornecido" se necessário.

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Qual ferramenta/MCP usar para criar e comentar no Jira (acli px-manager / mcp-atlassian / Atlassian MCP) e qual board/projeto default?
- Naming exato da pasta quando há ticket: `<TICKET>-<slug>` puro, ou `<TICKET>-<YYYY-MM-DD>-<slug>`? Como lidar com renomear pasta se o ticket for criado *depois* do new-task (no fim do grill)?
- Narrativa da task Jira na abertura: que seções? (Contexto, Hipótese, O que investigar, Critérios de aceite) — e como suprimir detalhes de implementação que vazaram no grill.
- Comentário pós-ship no Jira: template fixo (Resumo, O que mudou, Como testar, Links) ou derivado do DEBRIEFING.md?
- Comando de "nuke": é uma flag de `hspec-archive` ou um comando dedicado (`hspec-nuke`)? Apaga ou move para `archived/`?
- Onde encaixar as novas etapas no state machine (entre `audited`→`shipped`→`ticket-updated`?).
