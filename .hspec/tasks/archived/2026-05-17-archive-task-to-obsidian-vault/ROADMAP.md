# ROADMAP: 2026-05-17-archive-task-to-obsidian-vault

**Mode:** multi-phase
**Generated:** 2026-05-17

## Phases

| # | Slug | Status | Depends on | Goal |
|---|------|--------|------------|------|
| 01 | archive-transpile-hook | pending | — | PreToolUse hook que intercepta `mv`/`git mv` para `.hspec/tasks/archived/` e transpila a pasta da task para `$SPEC_OBSIDIAN_VAULT/<owner>/<repo>/tasks/<slug>/` com deny-list, env-gating e failure modes (decisões #1-5, #10). |
| 02 | grill-vault-script-and-skill-refactor | pending | — | `grill_vault.py` com subcomandos `context`/`adr` (dual-write local + vault, leitura vault-first) e refactor do `hspec-grill` SKILL.md para consumir o script (decisões #6-8). |

## Notes

- As duas fases são independentes (sem `depends_on`); podem ser implementadas em qualquer ordem ou em paralelo.
- Layout do vault é compartilhado: `$SPEC_OBSIDIAN_VAULT/<owner>/<repo>/{tasks,adr,CONTEXT.md}` (decisão #5 + decisão #6).
