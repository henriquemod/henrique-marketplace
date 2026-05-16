# FINDINGS — fix-synthetic-verdict-message-field-to-problem

## Narrative thread

A task arquivada `2026-05-16-plan-builder-self-validate-xml-before-submit` introduziu, no T-03 do `hspec-create-plan`, um synthetic-REVISE gate: quando o `plan-builder` falha em produzir XML válido após o loop interno, o orquestrador escreve um verdict sintético em `plan-reviews/iter-N/feasibility.json` para forçar replanejamento. O `debriefing-code-judge` da audit dessa task surfou que o shape escrito usa `"message"` dentro de `issues[]`, mas o `plugins/engineering/scripts/validate-verdict.sh` (linhas 105–117) exige `"problem"` — string não-vazia. Consequência: o synthetic verdict é estruturalmente inválido pelo próprio validador downstream, derrubando a salvaguarda no exato momento em que ela deveria atuar.

Investigação durante o grill mostrou dois pontos vivos com o shape errado, não um:

1. `plugins/engineering/skills/hspec-create-plan/SKILL.md:119` — o exemplo do synthetic verdict no T-03 do gate.
2. `plugins/engineering/agents/plan-feasibility-judge.md:78` — o contrato de output do próprio judge, que diz `{ "severity": ..., "message": "..." }`. Esse achado é adicional à intent inicial (que só citava SKILL.md + plan-builder.md) e representa o **mesmo bug latente**: qualquer feasibility verdict real escrito conforme a spec do agent também seria rejeitado pelo `validate-verdict.sh`.

Os demais consumidores estão sãos: `validate-verdict.sh` é canônico (`"problem"`), `VERDICT-FORMAT.md` shared está correto, todas as fixtures de teste (`verdict-revise-with-issues.json`, `verdict-block.json`, `verdict-issue-bad-severity.json`) usam `"problem"`, e os outros judges (`plan-alignment-judge`, `debriefing-code-judge`, `debriefing-narrative-judge`, `plan-vs-code-verifier`) apontam para `VERDICT-FORMAT.md` em vez de redocumentar o shape. `plan-builder.md` mencionado na intent **não** carrega o shape errado — a referência ali é só ao gate, não ao corpo do verdict.

Decidido não acrescentar smoke test: o rename é de 2 linhas em docs/specs, as fixtures existentes já cobrem shape válido e inválido, e o gate em runtime falha ruidosamente (exit 14) se regredir. Custo > benefício marginal.

## Out-of-scope

- Não tocar em `plan-builder.md` — não carrega o shape errado.
- Não criar testes novos (fixtures/smoke). Confiar nas fixtures existentes em `plugins/engineering/scripts/tests/fixtures/`.
- Não revisitar a decisão #4 da task arquivada `2026-05-16-plan-builder-self-validate-xml-before-submit` — está congelada no histórico; o fix vive nos arquivos vivos, não no decisions.json arquivado.
- Não alterar `validate-verdict.sh` nem `VERDICT-FORMAT.md` — já são a referência canônica correta.

## Open-for-planner

- O plano precisa cobrir exatamente dois renames `"message"` → `"problem"`:
  - `plugins/engineering/skills/hspec-create-plan/SKILL.md:119`
  - `plugins/engineering/agents/plan-feasibility-judge.md:78`
- Verificação esperada: `grep -rn '"message"' plugins/engineering/` retorna zero ocorrências em contexto de `issues[]` / verdict shape após o fix.
- Tamanho sugerido: plano single-phase, 1 task (ou 2 tasks paralelas triviais sem dependência entre si).

## Suggested entry points

- `plugins/engineering/skills/hspec-create-plan/SKILL.md` — bloco T-03 (gate synthetic-REVISE) por volta da linha 119.
- `plugins/engineering/agents/plan-feasibility-judge.md` — seção "Saída esperada" / contrato do verdict por volta da linha 78.
- `plugins/engineering/scripts/validate-verdict.sh:105-117` — referência canônica do schema (não editar, só consultar).
- `plugins/engineering/skills/shared/VERDICT-FORMAT.md` — shape correto canônico (não editar, só consultar).
