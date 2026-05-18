---
plan_id: 2026-05-18-offload-execucao-codex-gemini/roadmap
task_slug: 2026-05-18-offload-execucao-codex-gemini
mode: multi-phase
generated: 2026-05-18
iteration: 1
---

# ROADMAP: Offload de execução para Codex (executor + auditor)

## Intenção

Reduzir consumo da subscription Anthropic migrando dois agents do framework hspec — o executor por-task de `hspec-implement-plan` e o code-judge de `hspec-audit` — para o Codex CLI (gpt-5.3-codex e gpt-5.5), opt-in via `.hspec/config.json`. Demais agents permanecem em Claude. Gemini fica fora desta task (porta arquitetural aberta no schema).

## Fases

| # | Slug | Goal | Depende de | Status |
|---|------|------|------------|--------|
| 01 | 01-config-schema-foundation | Adicionar `agents.{implement_plan_executor, audit, executor_effort_ladder}` ao `.hspec/config.json`, default `"claude"`, com `init-hspec.sh` semeando o bloco e o reader expondo as chaves; cobertura por teste. | — | pending |
| 02 | 02-codex-executor-integration | Wirear `hspec-implement-plan` para despachar um `codex-executor` (gpt-5.3-codex) com ladder de effort `low→medium→high` acionado pela escolha humana "Refazer task", persistência em `state.json`, novo `CODEX-EXECUTOR-PROMPT.md`, captura de stdout em log e telemetria JSONL. | 01 | pending |
| 03 | 03-codex-auditor-integration | Wirear `hspec-audit` para despachar `codex-auditor` (gpt-5.5, effort fixo `high`) em paralelo com `debriefing-narrative-judge` quando `agents.audit == "codex"`, consolidando em `AUDIT.md` e emitindo telemetria JSONL. | 01 | pending |

## Inter-phase dependency order

```
01 ──┬─→ 02
     └─→ 03
```

02 e 03 são independentes entre si após 01 (podem ser implementadas em qualquer ordem, ou em paralelo se o orquestrador suportar).

## Ligação com decisions.json

- Fase 01 implementa D2 (config schema) e parte de D3 (ladder configurável).
- Fase 02 implementa D3 (ladder de effort), D4 (model+effort do executor), D5 (naming), D6 (worktree ownership), D7 (contrato de saída), D9 (sem pre-flight), D11 (telemetria).
- Fase 03 implementa D4 (model+effort do auditor), D5 (naming), D8 (substituir só code-judge), D11 (telemetria).
- D1, D10 são restrições de escopo aplicadas a todas as fases.
