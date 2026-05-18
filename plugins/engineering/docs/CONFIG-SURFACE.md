# Superfície de config — `.hspec/config.json`

Este documento lista as chaves canônicas de `.hspec/config.json` lidas pelo
plugin engineering, seus tipos, valores aceitos, defaults, e o getter
correspondente em `plugins/engineering/scripts/hspec-config.sh`.

## Princípios

- **Retrocompat por construção.** Um `.hspec/config.json` sem qualquer das
  chaves abaixo é válido — todo getter retorna um default seguro. Instalações
  pré-existentes não precisam migrar.
- **Whitelist defensiva.** Getters de string com conjunto fechado de valores
  (ex.: `claude|codex|gemini`) caem para o default quando encontram um valor
  fora do conjunto, ao invés de propagar typos silenciosamente para runtime.
- **Single source of truth.** O template inicial é semeado por
  `plugins/engineering/scripts/init-hspec.sh` na criação de um novo
  `.hspec/`. Instalações existentes nunca são mutadas pelo init.

## Chaves

| Caminho JSON | Tipo | Valores aceitos | Default | Getter |
|---|---|---|---|---|
| `.use_worktrees` | boolean | `true` \| `false` | `true` | `hspec-config.sh get use_worktrees` |
| `.agents.implement_plan_executor` | string | `"claude"` \| `"codex"` \| `"gemini"` | `"claude"` | `hspec-config.sh get implement_plan_executor` |
| `.agents.audit` | string | `"claude"` \| `"codex"` \| `"gemini"` | `"claude"` | `hspec-config.sh get audit` |
| `.agents.executor_effort_ladder` | array<string> não-vazio | tiers em `{minimal, low, medium, high, xhigh}` | `["low","medium","high"]` (CSV: `low,medium,high`) | `hspec-config.sh get executor_effort_ladder` |

## Notas

### `gemini` é forward-looking

`"gemini"` é aceito léxico pelo schema dos getters `implement_plan_executor`
e `audit`, mas **não está wireado** na fase atual da task
`2026-05-18-offload-execucao-codex-gemini` (fase 01 — config foundation) nem
nas fases subsequentes (02 — codex-executor, 03 — codex-auditor). A porta
arquitetural fica aberta para uma futura task de integração Gemini, sem
custar uma mudança no reader nesse momento. Decisão de escopo: D10.

### Retrocompat de `.agents`

`.hspec/config.json` legados (sem o bloco `agents`) continuam válidos.
Os três getters do bloco retornam defaults documentados quando a chave
está ausente:

- `implement_plan_executor` → `"claude"`
- `audit` → `"claude"`
- `executor_effort_ladder` → `low,medium,high` (CSV)

### Whitelist e fallback

Para `implement_plan_executor` e `audit`, qualquer valor fora de
`{claude, codex, gemini}` cai para o default `claude`. Para
`executor_effort_ladder`, array vazio ou contendo tier fora de
`{minimal, low, medium, high, xhigh}` cai para o default
`["low","medium","high"]`.

## Referência viva

A suíte de teste canônica que prova o contrato acima é
`plugins/engineering/scripts/test_hspec_config_agents.sh` — espelha o estilo
de `test_hspec_config_worktree.sh` e cobre 16 assertions em tmpdirs
descartáveis.

Para rodar localmente:

```bash
bash plugins/engineering/scripts/test_hspec_config_agents.sh
bash plugins/engineering/scripts/test_hspec_config_worktree.sh
```
