# TASK: 2026-05-16-revisar-engineering-plugin

**Created:** 2026-05-16 | **Status:** initialized

## Raw Intent

Precisamos revisar o plugin engineering, anteriormente conduzi a conversa @chat.txt que originou essas mudanças, precisamo identificar se sobrou alguma area turva a ser conversada, se algo ficou faltando, e se o resultado final esta satisfatorio ou precisamos ajustar also, outro ponto é que, ter scripts deterministicos é bom, nos criamos apenas  um, o @plugins/engineering/scripts/add-decision.sh, sera que não podemos ganhar mais segurança nos processos que precisam ser deterministicos? estou aberto a usar tanto bash quanto python os js scripts

## Goal (agent interpretation)

*Interpretação do agente:* revisar retroativamente o plugin `engineering` (resultado da conversa registrada em `chat.txt`) em duas frentes paralelas — (1) auditar a entrega: identificar áreas turvas remanescentes, lacunas de design e pontos onde o resultado final não está satisfatório e precisa de ajuste; (2) reforçar determinismo: mapear quais processos do framework hspec hoje dependem de raciocínio livre do agente quando poderiam ser scripts determinísticos (bash/python/js) — `add-decision.sh` é o único existente e provavelmente não é suficiente.

## Scope

**In:**
- Auditoria do estado atual do plugin `engineering/` (skills, commands, agents, scripts) contra a intenção original do `chat.txt`.
- Identificação de áreas turvas, gaps e ajustes necessários.
- Mapeamento de processos do hspec que se beneficiariam de scripts determinísticos novos.
- Proposta de quais scripts criar e em qual linguagem (bash/python/js — aberto).

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Quais processos do hspec hoje são frágeis por dependerem de raciocínio do agente em vez de script determinístico?
- O `chat.txt` cobre tudo que precisava, ou ficaram decisões/áreas não exploradas?
- Existe alguma parte do resultado final (skills, agents, formatos) que o usuário já intui que precisa ajuste?
- Critério para escolher bash vs python vs js em cada script proposto.
