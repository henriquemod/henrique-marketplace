# TASK: 2026-05-17-hspec-pr-comments-review

**Created:** 2026-05-17

## Raw Intent

Quero adicionar ao hspec um comando que vai se encaixar logo apos o comando the ship, quando o pr é aberto, opcional e nãõ bloqueante para eu arquive, um comando para revisar comentarios de PR, eu ja havia criado uma skill antes para isso, para comodidade eu movi ela para @pr-review-resolver/SKILL.md, usaremos ela como ponto de partida para a nossa hspec-pr-comments-review, aqui eu quero trazer nao so a skill em si, mas integrar no fluxo do framework, isso eh importante, revisao de um pr continiu uma parte importante do fluxo, e quando e u atuo em uma branch devido a um review, essa são decisoes importante de serem documentadas para que quando eu rodar um archive essa parte tambem vá junto, isso no futuro para entender o decorrer de uma atividade ou pq alguma coisa foifeita vai ajudar bastante

## Goal (agent interpretation)

Criar uma nova skill `engineering:hspec-pr-comments-review` que se posiciona no fluxo hspec logo após `hspec-ship` (PR aberto) e antes de `hspec-archive`, sendo opcional e não-bloqueante para o archive. A skill parte do conteúdo de `pr-review-resolver/SKILL.md` como base, mas precisa ser integrada ao framework hspec — em particular, ações tomadas em resposta a comentários de PR (fixes, rebuttals, decisões de design) devem ser documentadas como artefatos da task ativa, de modo que `hspec-archive` carregue essa trilha junto, preservando o "porquê" das mudanças pós-review para auditoria futura.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- *Nenhuma identificada de cara — o grill vai descobrir.*
