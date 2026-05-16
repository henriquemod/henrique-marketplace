# ROADMAP: 2026-05-16-revisar-engineering-plugin

**Mode:** multi-phase | **Phases:** 3

## Phase 01 — scripts-core

- **Goal:** Criar os 3 scripts fundacionais (extract-plan.sh em Python, compute-waves.sh em Python, hspec-state.sh em bash+jq) que destravam todo o resto.
- **Depends on:** []
- **Status:** pending
- **Plan file:** phases/01-scripts-core/plan.md

## Phase 02 — scripts-utils-and-format

- **Goal:** Criar os 5 scripts utilitários bash+jq restantes (archive-task.sh, init-hspec.sh, gen-slug.sh, validate-verdict.sh, commit-task.sh) e reescrever PLAN-FORMAT.md com o schema YAML frontmatter + blocos `<task>` XML.
- **Depends on:** [01]
- **Status:** pending
- **Plan file:** phases/02-scripts-utils-and-format/plan.md

## Phase 03 — integration-commands-skills-agents

- **Goal:** Integrar os 8 scripts e o novo PLAN-FORMAT em todos os 6 commands, nas skills (hspec-create-plan, hspec-implement-plan, hspec-new-task, hspec-audit) e nos agentes (plan-builder, plan-feasibility-judge).
- **Depends on:** [01, 02]
- **Status:** pending
- **Plan file:** phases/03-integration-commands-skills-agents/plan.md
