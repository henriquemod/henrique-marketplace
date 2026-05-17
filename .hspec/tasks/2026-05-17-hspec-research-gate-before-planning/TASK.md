# TASK: 2026-05-17-hspec-research-gate-before-planning

**Created:** 2026-05-17

## Raw Intent

Agora que nos ja temos um norte quanto ao uso do gemini e do codex, existe um elemento importante no GSD que eu gosto que acho que é totalmente valido de trazer, olhe como o  GSD é estruturado em ~/.claude/ para mais detalhes, mas basicamente ao termino de uma fase de discussãõ, quando o usuario roda o comando para criar o plano de ação, o GSD valida se a etapa de reseach foi executada, e se nãõ, valida a necessidade de tal, (o GSD pode precisar de alguma busca na web ou analise de codebase e nuancias dela), aqui eu quero propor o mesmo para quando saimos do grill e tentamos entrar na etapa de planejamento, o pulo do gato é que vamos usar o codex para isso, isso pq eu tenho o plano pro e quero tirar proveito disso, para essa research vamos usar o gpt-5.4 com effort medio

## Goal (agent interpretation)

Trazer para o hspec o padrão do GSD em que, entre as fases de discussão (grill) e planejamento (create-plan), existe um gate de research que avalia se uma etapa de pesquisa (web + análise de codebase) é necessária e, se for, a executa antes de permitir entrar no planejamento. A execução dessa research deve ser delegada ao Codex CLI com modelo `gpt-5.4` em effort `medium`, aproveitando o plano Pro do usuário. A integração deve reusar a infra de research-dispatch já existente no plugin.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Como exatamente o GSD decide se a research é necessária? (avaliação automática vs. pergunta ao usuário)
- Onde se encaixa o gate: dentro de `hspec-create-plan` (pré-condição) ou como skill separada `hspec-research`?
- Qual o formato de saída da research (RESEARCH.md? campo em FINDINGS.md?) e como ela é consumida pelo plan-builder?
- Codex CLI suporta `gpt-5.4` com effort `medium` no envelope atual de research-dispatch? Precisa ajuste de tier?
- Web search e análise de codebase: ambos via Codex, ou web fica com Gemini e codebase com Codex?
- Como lidar com falha/timeout da research — bloqueia planejamento ou degrada gracefully?
