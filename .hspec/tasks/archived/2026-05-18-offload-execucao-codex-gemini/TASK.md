# TASK: 2026-05-18-offload-execucao-codex-gemini

**Created:** 2026-05-18

## Raw Intent

Vamos trocar uma ideia sobre expandir o uso do codex e do gemini aqui, hoje usamos eles em alguns momentos especificos, mas eu acho que podemos aliviar o uso da minha subscription da Anthropic, por exemplo, temos uma etapa de implementação onde geralmente quebramos em fases ou waves, qual era a minha ideia, para executar uma fase, ou seja, quando ja temos a especificação muito bem definida, ao inves de subir um agente usando o claude, vamos criar um agente especifico para o codex, algo como `Codex Coding Agent` e esse casa vai disparar um codex com gpt-5.3-codex, outra estrategia, temos 3 loops entre implementacao e validação, minha ideia, primeira itaracao do executor poderia ser com low effort, se o validator recusar, a segunda execucao vai com o medium effort, e se ainda assim falar, vamos com high effort, isso faria um offload tremendo, e o 5.3-codex é bom para esse tipo de atividade, para revisor podemos ter um "Codex Audit Agent" que vai fazer o review do que foi feito, aqui subirmos um codex com gpt.5-5 com medium effort

## Goal (agent interpretation)

Expandir o uso de Codex (e potencialmente Gemini) dentro do framework hspec para reduzir consumo da subscription Anthropic. Especificamente: introduzir um `Codex Coding Agent` (gpt-5.3-codex) para executar tasks de fases/waves quando a spec já está bem definida, com escala progressiva de effort (low → medium → high) ao longo dos loops de implement↔validate; e um `Codex Audit Agent` (gpt-5.5, medium effort) para a auditoria pós-implementação.

## Scope

**In:**
- _Resolved in FINDINGS.md §Scope._

**Out:**
- _Resolved in FINDINGS.md §Scope._

## Open Questions (for grill)

- Critérios de escala de effort nos loops (como decidir low → medium → high entre iterações falhas).
- Escopo dos agents a migrar para Codex (só implement-plan executors, ou também audit/research/etc.).
- Modelo do Audit Agent (gpt-5.5 vs codex) — validar se a escolha proposta é a certa para auditoria.
- Onde Gemini entra no mix (research, UI, fallback) além do Codex.
