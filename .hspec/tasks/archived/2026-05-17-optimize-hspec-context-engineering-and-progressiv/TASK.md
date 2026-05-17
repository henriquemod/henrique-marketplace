# TASK: 2026-05-17-optimize-hspec-context-engineering-and-progressiv

**Created:** 2026-05-17

## Raw Intent

Acho que esta na hora de dar um overview no ja temos no hspec, ele ja chegou em um ponto onde estou bem satisfeito, mas estou me preocupando com a estrutura interna do hspec mas preciso tentar otimizar os processos internos, principalmente falando de context engineering e em duplicacoes de intruções, acho que explorar mais progressive disclosure poderia ser uma boa, para nos auxiliar, realize uma analise web para entender boas praticas para lidar com frameworks spec driven, como esse hspec eh fortemente inspirado no GSD (Olhe os arquivos em ~/.claude/ para mais informacoes sobre o GSD) olhe como eles fazem as coisas por la, quais são as estrategias utilizadas para otimizar o fluxo?

## Goal (agent interpretation)

Audit the current hspec framework's internal structure with a focus on context engineering quality — specifically identifying instruction duplication across skills, opportunities to apply progressive disclosure more aggressively, and structural redundancy that bloats agent context. The work pairs an inward review of hspec's own skills/scripts with an outward research pass: web research on spec-driven framework best practices, plus a comparative study of GSD (under `~/.claude/`) since hspec is heavily inspired by it. Output should be actionable optimization recommendations — not yet an implementation — that the grill will refine into concrete scope.

## Scope

**In:**
- _Resolved in FINDINGS.md §Scope._

**Out:**
- _Resolved in FINDINGS.md §Scope._

## Open Questions (for grill)

- Qual o escopo aceitável: só recomendações (audit-only) ou já incluir refactor das skills no mesmo ciclo?
- Quais skills/scripts são candidatas prioritárias de revisão (todas as ~15 skills hspec? Subset?)?
- Como medir "duplicação de instruções" — diff textual, semântico, ou inspeção qualitativa?
- Progressive disclosure aqui significa: (a) split de skills longas em sub-skills referenciadas, (b) lazy-load de seções via referências, (c) outra estratégia?
- A pesquisa web/GSD deve gerar um artefato durável (RESEARCH.md) ou alimentar direto o plano?
- Há restrições de compatibilidade — manter API atual das skills, ou refactor pode quebrar invocações existentes?
