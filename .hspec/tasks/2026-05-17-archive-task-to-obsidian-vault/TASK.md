# TASK: 2026-05-17-archive-task-to-obsidian-vault

**Created:** 2026-05-17

## Raw Intent

Esta na hora de implementar uma baita feature, armazenamento do hspec no vailt do obsidian, isso vem para tratar o eixo final do fluxo, de ter os archives em um local do obsidian. de forma essa pasta seria copiada, essa feature é env gated, eu tenho no meu zsh uma env exportada, a SPEC_OBSIDIAN_VAULT, ela seta o path do meu vault do obsidian destinado para isso. Pq essa funcionalidade sera boa? Pq agora eu consigo, de forma organizada, centralizar as tasks arquivadas em um valt, qualquer projeto que eu uso essa spec eu vou armazenando la, ao longo do tempo eu terei um material rico para diversas coisas, algumas que eu consigo apontar: facil busca para achar coisas que eu fiz, facil visibilidade e atividades feitas, uma fonte unica de busca por acontecimentos e decisoes historicos, alem de que, posso metrificar melhor meu trabalho, gerar graficos, as possibilidades que ter esse vault me libera sao muitas, mas para isso precisamos focar nisso, uma outra coisa que eu acho valida é validar a consistencia do formato ddos arquivos presenter na task, e tambem fazer uma limpa em coisas que nao são relevantes, por exemplo, os rounds de verificacao de plano seriam apenas ruido, eles faziam sentido durante a execucao da atividade

## Goal (agent interpretation)

Estender o fluxo de arquivamento do hspec para — quando a env var `SPEC_OBSIDIAN_VAULT` estiver setada — copiar a pasta da task arquivada para esse vault do Obsidian, formando um repositório histórico cross-projeto consultável e metrificável. Antes de copiar, executar uma etapa de saneamento que (a) valide a consistência do formato dos arquivos da task e (b) remova ruído irrelevante para o histórico (ex.: rounds de verificação de plano que só faziam sentido durante a execução). Feature é env-gated: sem a env, comportamento atual permanece intacto.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Quais arquivos/diretórios contam como "ruído" a remover antes do copy (definição precisa do conjunto além dos rounds de verificação de plano)?
- O que conta como "consistência de formato" e o que fazer quando falha (bloquear arquivamento? avisar? auto-corrigir?)?
- Estrutura/organização dentro do vault (por projeto? flat? por data?) e política de colisão de nomes.
- Copy vs move, e o que acontece se o vault estiver indisponível/inacessível quando a env está setada.
