# TASK: 2026-05-16-fix-synthetic-verdict-message-field-to-problem

**Created:** 2026-05-16

## Raw Intent

pra fix cirúrgico "message"→"problem"

## Goal (agent interpretation)

A task anterior (`2026-05-16-plan-builder-self-validate-xml-before-submit`) deixou um defeito estrutural surfado pelo `debriefing-code-judge`: o shape do verdict sintético escrito pelo gate do orquestrador `hspec-create-plan` usa o campo `"message"` dentro de `issues[]`, mas `plugins/engineering/scripts/validate-verdict.sh:108` exige `"problem"` (exit 14 = "schema inválido"). Resultado: a primeira coisa que o synthetic-REVISE gate produz é rejeitada pelo próprio validador downstream, derrubando a salvaguarda exatamente quando ela deveria atuar. Fix cirúrgico: renomear `message` → `problem` em todos os pontos que documentam/produzem o shape (SKILL.md T-03 do gate, prompt do `plan-builder.md`, e qualquer outro local que tenha replicado o exemplo errado), e ajustar a descrição de decisão #4 da task arquivada se houver eco vivo no codebase.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Quais arquivos concretamente carregam o shape errado hoje? (Pelo menos `plugins/engineering/skills/hspec-create-plan/SKILL.md` e `plugins/engineering/agents/plan-builder.md` — confirmar se há mais.)
- A regex/schema do `validate-verdict.sh` é a referência canônica única, ou existe outro consumidor que aceita `message`?
- Vale adicionar um teste pequeno (smoke) que escreve um synthetic verdict no shape correto e roda `validate-verdict.sh` para garantir que regressão futura é capturada?
- Há histórico de outros pontos no plugin que copiaram o exemplo errado (e.g. agentes/skills correlatos)?
