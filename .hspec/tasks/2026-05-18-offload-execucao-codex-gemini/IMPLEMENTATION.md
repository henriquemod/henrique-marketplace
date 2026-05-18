---
task_slug: 2026-05-18-offload-execucao-codex-gemini
generated: 2026-05-18
mode: multi-phase
lane: sequential-on-main (legacy)
---

# IMPLEMENTATION — offload de execução para Codex (executor + auditor)

Esta task implementou o offload de dois agents do framework hspec para o Codex CLI:
o per-task executor de `hspec-implement-plan` (fase 02) e o code-judge de `hspec-audit`
(fase 03), opt-in via `.hspec/config.json`. Defaults permanecem em Claude; `gemini`
fica como porta arquitetural aberta no schema (D10), sem wiring.

## Fases e tasks executadas

### Fase 01 — Config schema foundation (4 tasks, 2 waves)

| ID | Subject | SHA |
|---|---|---|
| T-01 | `chore(hspec-init): semear bloco agents no template de config` | `4789d7c` |
| T-02 | `feat(hspec-config): adicionar getters do bloco agents` | `70b4eac` |
| T-03 | `test(hspec-config): cobrir getters do bloco agents` | `08055a6` |
| T-04 | `docs(engineering): documentar superfície de config do plugin` | `838eedb` |

Cobertura: 16 asserts em `test_hspec_config_agents.sh` (todos passing).

### Fase 02 — Codex executor integration (8 tasks, 3 waves)

| ID | Subject | SHA |
|---|---|---|
| T-01 | `feat(agents): adicionar codex-executor para offload do executor` | `eed935d` |
| T-02 | `feat(hspec-implement-plan): adicionar prompt skeleton do codex executor` | `17eca66` |
| T-03 | `feat(scripts): helper de dispatch do codex executor` | `ffbcf5f` |
| T-04 | `feat(scripts): telemetria JSONL e bump de state para o codex executor` | `71e8a88` |
| T-05 | `feat(scripts): ladder de effort do codex executor` | `e79071d` |
| T-06 | `feat(hspec-implement-plan): wirear caminho codex em WORKTREE-LANE` | `e21ef8f` |
| T-07 | `docs(hspec-implement-plan): integrar caminho codex no SKILL` | `c4a2927` |
| T-08 | `test(engineering): bats para integração do codex executor` | `85d6f99` |

Cobertura: 11 cenários bats em `codex-executor-integration.bats` (todos passing).

### Fase 03 — Codex auditor integration (4 tasks, 4 waves)

| ID | Subject | SHA |
|---|---|---|
| T-01 | `feat(agents): adicionar codex-auditor como contraparte do code-judge` | `4c53710` |
| T-02 | `feat(hspec-audit): ramificar code-judge por agents.audit` | `20688ce` |
| T-03 | `docs(codex-auditor): cruzar contratos de produtor e consumidor da telemetria` | `90b86c0` |
| T-04 | `test(engineering): bats para o branch codex em hspec-audit` | `ea7cf1d` |

Cobertura: 11 cenários bats em `codex-auditor-branch.bats` (todos passing).

## Range de commits

`4789d7c..ea7cf1d` — 16 commits per-task (4 + 8 + 4) na branch `main`, todos
produzidos via `hspec commit run --stage implement-plan`. Não há wave-summary
commits (Hard rule 8); o recap vive aqui.

## Desvios registrados (decisions.json fase implementation)

| # | Severidade | Task | Resumo |
|---|---|---|---|
| 12 | minor | P02-T-03 | Usar flag `--cd <worktree>` (codex CLI 0.130.0) ao invés de `--cwd` mencionada no PLAN — intent preservado. |
| 13 | major (pré-aprovado) | P02-T-08 | Bats co-localizado em `plugins/engineering/tests/` ao invés do path literal `tests/engineering/` do PLAN — path literal deixaria a suíte órfã do `run-bats.sh`. |
| 14 | minor | P02-T-08 | Substituir critério `bash -n` (inaplicável a arquivos `.bats`) pela evidência mais forte de pass do bats runner real (já presente como critério explícito do plan). |
| 15 | planner-resolved | P03-T-01 | Escolha `codex exec --output-schema` ao invés de `codex review` para o codex-auditor — schema literal de VERDICT-FORMAT.md fica explícito no contrato de invocação. |
| 16 | major (pré-aprovado) | P03-T-04 | Bats co-localizado em `plugins/engineering/tests/` ao invés de `tests/hspec-audit/` — mesma justificativa de #13. |

## Cadência da execução

Lane: **sequential-on-main** (legacy), conforme escolha humana via Q1 logo no
arranque. Worktrees disponíveis no toggle global (`use_worktrees=true`) mas
não utilizados aqui. Cada task: implementação inline → verificação contra
`verification_criteria` → commit atômico via `hspec commit run` →
`hspec tree assert-clean`. Tree-clean foi assertado depois de cada um dos
16 commits.

## Caminho de ativação (para o usuário do framework)

Para passar o per-task executor a rodar via Codex em uma futura task hspec:

```bash
jq '.agents.implement_plan_executor = "codex"' .hspec/config.json > /tmp/c && mv /tmp/c .hspec/config.json
```

Para o auditor:

```bash
jq '.agents.audit = "codex"' .hspec/config.json > /tmp/c && mv /tmp/c .hspec/config.json
```

Defaults (`"claude"`) permanecem o comportamento atual; nenhuma instalação
existente é mutada por este offload.
