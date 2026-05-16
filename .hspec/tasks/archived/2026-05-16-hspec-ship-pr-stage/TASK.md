# TASK: 2026-05-16-hspec-ship-pr-stage

**Created:** 2026-05-16

## Raw Intent

Minha hspec spec framwork (totalmente insperada no GSD, mais info im ~/.claude) chegou em um ponto onde preciso fazer algo que o gsd não faz, nao pq o gsd é ruim, mas pq agora vamos adentrar em uma camada organizacional, coisa que o gsd não conseguiria atingir dado que é um framework voltado para engenehiros em geral, agora quero var uma enfase nas especificidades do meu trabalho, aqui eu vou de fato fazer esse framework se diferenciar dos demais que vemos por ai por ir adentro das minha especificas necessidades aqui na empresa que trabalho. Dito isso, parte do fluxo de engenharia é abrir o PR, quando fazemos uma task ela, em ultima analise, se tornara um PR. Disso isso precisamos agora comportar essa etapa do framework, quando terminamos a auditoria da atividade e confirmamos sua aprovação, tecnicamente não existe nada a ser feito alem de passar ela para frente em forma de PR. Vamos analisar as formas de fazer isso, e o principal, sempre tendo em mente `como o GSD faria isso?`

## Goal (agent interpretation)

Estender o framework hspec com uma nova etapa pós-audit que transforma a task aprovada em um Pull Request — a camada "organizacional" que diferencia o hspec do GSD (genérico para engenheiros) ao codificar o fluxo real de entrega do usuário na empresa. A task deve desenhar **e** implementar: decidir onde a etapa se encaixa no state machine, que artefatos do hspec viram corpo do PR, e entregar a skill/comando que opera o passo. A skill existente `branch-to-pr` serve como referência conceitual (não dependência) — Jira/ticket está fora do escopo desta task.

## Scope

**In:**
- Desenhar a etapa de "ship/abrir PR" como parte do ciclo de vida hspec.
- Decidir o ponto de inserção no state machine (post-audit / pré ou pós-archive / novo estado).
- Definir o conteúdo do PR body a partir dos artefatos hspec (DEBRIEFING, AUDIT, decisions, etc.).
- Implementar a skill/comando hspec correspondente.
- Estudar `branch-to-pr` e o pattern GSD análogo como referência.

**Out:**
- Integração com Jira/ticket (explicitamente fora — fica para uma task futura).
- Reuso direto da skill `branch-to-pr` como dependência runtime.

## Open Questions (for grill)

- Onde encaixar a etapa no state machine — novo estado (`pr-opened`?), antes/depois de `archived`, ou ortogonal ao archive?
- Como o GSD faria isso? (mapear o pattern análogo no GSD antes de decidir o do hspec)
- Que artefatos do hspec compõem o corpo do PR e em que ordem/seções?
- Como futura integração com Jira/ticket vai plugar nesse desenho sem retrabalho (mesmo estando fora de escopo agora)?
