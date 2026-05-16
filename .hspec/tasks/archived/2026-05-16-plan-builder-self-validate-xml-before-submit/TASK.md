# TASK: 2026-05-16-plan-builder-self-validate-xml-before-submit

**Created:** 2026-05-16

## Raw Intent

Eu quero atuar em um fix cirurgico em um aspecto do meu hspec, eu estou vendo um padrao se repetirm todo review de um plano, o primeiro deles, sempre esta falhando na etapa de feasibility, um erro besta de formatação, veja mais detalhes em @.hspec/tasks/archived/2026-05-16-hspec-jira-ticket-stages/phases/01-jira-foundation-and-intake/plan-reviews/iter-1/feasibility.json, e isso gera curstos, mais chamadas para a llm, mais uma rodada de review, so pq o agente que fez esse plano não validou se o formato estava de acordo, nãõ temos um script justamente para assegurar isso?

## Goal (agent interpretation)

O agente `plan-builder` deve rodar `extract-plan.sh` (ou equivalente já existente no repo) sobre o `plan.md` que acabou de gerar e auto-corrigir qualquer XML mal-formado **antes** de entregar o plano para os judges. Hoje a iter-1 do feasibility-judge falha sistematicamente por erro besta de formatação no bloco `<task>` (ex.: `not well-formed (invalid token)`), gastando uma rodada inteira de review/LLM. A fix é cirúrgica: fechar esse loop dentro do próprio builder em vez de pagar uma iteração extra de judges.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Qual script de validação canônico usar? (`extract-plan.sh` aparece no feasibility — confirmar se é o oracle único.)
- Onde exatamente plugar a validação dentro do agente `plan-builder` (loop interno de auto-correção vs. uma única passada pré-entrega)?
- Quantas tentativas de auto-correção antes de desistir e deixar o judge reprovar?
- Vale também adicionar um gate duro no orquestrador (`hspec-create-plan`) que recusa chamar judges com XML inválido, como rede de segurança?
