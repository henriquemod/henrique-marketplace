# ROADMAP: melhorar-commits-hspec-conventional-commits

**Generated:** 2026-05-16
**Mode:** multi-phase
**Phases:** 2

## Phases

| # | Slug | Goal | Status | Depends on |
|---|------|------|--------|------------|
| 01 | evolve-commit-task-script | Evoluir `commit-task.sh` com flags estruturadas (`--stage`/`--type`/`--subject`/`--body-file`/`--plan-task`), validação Conventional Commits, injeção de trailers `Spec-*`, mensagens pedagógicas pt-BR, check pós-commit; criar `assert-clean-tree.sh` e helpers em `lib/`; cobrir tudo com testes em `plugins/engineering/scripts/tests/`. | pending | — |
| 02 | wire-skills-to-commit-task | Atualizar cada skill hspec (`new-task`, `grill`, `create-plan`, `implement-plan`, `audit`, `archive` se separada, `update-ticket`) para invocar `commit-task.sh --stage=…` no passo final, chamar `assert-clean-tree.sh`, escrever body sources em `.hspec/tasks/<slug>/.commit-bodies/`, e adicionar Hard rules / Anti-patterns proibindo `git commit` direto. | pending | 01 |

## Rationale

A fase 01 entrega a fonte de verdade (script) que a fase 02 consome. As camadas são verificadas independentemente: 01 via testes em `plugins/engineering/scripts/tests/`; 02 via walkthrough das skills + integração end-to-end. Acoplar as duas em um único plano misturaria validation harnesses e impediria progresso paralelo se 02 precisar replanejar.

## Inter-phase contract

Fase 01 expõe (e fase 02 consome):
- `commit-task.sh --stage=<stage> --type=<type> --subject=<text> --body-file=<path> [--plan-task=T-XX]` com validação completa e injeção de trailers `Spec-Task` / `Spec-Stage` / `Spec-Plan-Task`.
- `assert-clean-tree.sh` (sai 0 se limpo; stderr pedagógico pt-BR caso contrário).
- Convenção `.hspec/tasks/<slug>/.commit-bodies/<step>.md` para body sources versionados.
- Enum de stages reconhecidas: `new-task | grill | create-plan | implement-plan | audit | archive | update-ticket`.
