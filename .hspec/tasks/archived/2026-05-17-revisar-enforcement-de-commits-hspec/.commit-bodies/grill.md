# grill: 2026-05-17-revisar-enforcement-de-commits-hspec

## Summary
Travadas 7 decisões redesenhando templates de commit do hspec: filosofia GSD ("outcomes, não processo"), trailers Spec-* removidos, slug fora do subject, nome de stage não vaza, enforcement mecânico no commit-task.sh.

## Locked decisions
- decision-1: princípios externos (body=porquê, sem PASS, sem arquivos, sem narração de processo) — rationale: pesquisa Gemini consolidou prática 2024-2026
- decision-2: body auto-suficiente; sem referenciar paths em .hspec/ — rationale: .hspec/ pode estar gitignored, dead link risk
- decision-3: estrutura GSD (subject + 0-3 bullets), cadência hspec — rationale: stages hspec produzem outcomes semânticos distintos
- decision-4: trailers Spec-* removidos integralmente — rationale: trailers expõem framework no histórico público
- decision-5: slug fora do subject, escopo = área do código — rationale: slug datado expõe framework tanto quanto trailers
- decision-6: nome do stage hspec nunca aparece no commit — rationale: stage é gatilho interno, subject descreve o assunto
- decision-7: commit-task.sh aplica enforcement mecânico (regex) — rationale: agentes deslizam, freio mecânico mantém invariantes

## Open for planner
- Como commit-task.sh recebe o subject pronto (--subject livre, não derivado do stage).
- Onde mora a regex de validação de body (commit-task.sh vs lib/hspec_commit.sh).
- Se os arquivos .hspec/tasks/<slug>/.commit-bodies/<stage>.md continuam fazendo sentido para bodies de 0-3 bullets.
- Como atualizar os templates de body nos prompts das skills (grill/create-plan/audit/implement-plan).
- Se o modo legado -m / -F --no-task do commit-task.sh é removido ou preservado.
- Limites exatos do regex anti-bullets-de-arquivo (extensões e formato de path).

## Artifacts written
- .hspec/tasks/2026-05-17-revisar-enforcement-de-commits-hspec/FINDINGS.md
- .hspec/tasks/2026-05-17-revisar-enforcement-de-commits-hspec/decisions.json
- .hspec/tasks/2026-05-17-revisar-enforcement-de-commits-hspec/research/_briefing-20260517T020949Z.json
- .hspec/tasks/2026-05-17-revisar-enforcement-de-commits-hspec/research/20260517T021237Z-quais-so-as-prticas-atuais-2025-2026-recomendadas-pela-comun.md
