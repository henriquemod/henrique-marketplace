# TASK: 2026-05-17-act-on-context-engineering-audit-backlog

**Created:** 2026-05-17

## Raw Intent

> vamos atuar naauditoria @.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/AUDIT-REPORT.md, vejs @.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/DEBRIEFING.md

Escopo confirmado em follow-up: **Todos** os cinco backlog items (B-01 a B-05). Sem ticket Jira.

## Goal (agent interpretation)

Executar o backlog completo da auditoria de context engineering arquivada em `.hspec/tasks/archived/2026-05-17-optimize-hspec-context-engineering-and-progressiv/` — os cinco TASKs sugeridos (B-01 reconciliar stage chain + `commit-task.sh`; B-02 remover dead flags/enums/helpers; B-03 centralizar payload compartilhado em `shared/`; B-04 adotar `<required_reading>` + context-budget doctrine; B-05 splitar os cinco maiores `SKILL.md` por progressive disclosure). O alvo é coletar os 56 findings rankeados num refactor coerente do plugin engineering, deixando o hspec mais enxuto, consistente e barato em contexto. O grill vai decidir se isso vira um plano único multi-fase ou se algum backlog item precisa virar TASK separada.

## Scope

**In:**
- _Resolved in FINDINGS.md §Scope._

**Out:**
- _Resolved in FINDINGS.md §Scope._

## Open Questions (for grill)

- Ordenação de execução entre B-01..B-05: tem dependência hard (ex.: B-03 antes de B-05 porque o split consome o `shared/`)?
- Os 56 findings entram todos ou recortamos por severidade (ex.: só high)?
- B-04 menciona follow-on `bin/hspec-sdk` e instrumentação de contexto — entram nesta task ou ficam para depois?
- Splitar SKILL.md grandes (B-05) tem risco de quebrar triggers — como validar que o trigger surface continua acertando?
- Audit-only deixou o mirror em `docs/hspec/audits/`; alguma parte do refactor afeta essa convenção?
