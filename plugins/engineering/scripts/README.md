# hspec scripts — referência interna

Documento interno para mantenedores dos scripts do plugin `engineering`. Não é doc de usuário final.

## Dependências de runtime

- `bash` (>= 4)
- `jq` — leitura/escrita de JSON
- `python3` (>= 3.9) — usado por `extract-plan.sh`
- `PyYAML` — dependência Python de `extract-plan.sh` (parse de front-matter)

Falta de qualquer dependência runtime resulta em exit code `3`.

## Convenções compartilhadas

- **Walk-up até `.hspec/`**: quase todos os scripts localizam a raiz via `lib/hspec_common.sh::find_hspec_root` (bash) ou `lib/hspec_common.py::find_hspec_root` (Python). Exceção deliberada: `init-hspec.sh` opera literalmente no `cwd` e NÃO sobe pela árvore.
- **Escrita atômica de JSON**: mutações em `state.json`, `decisions.json` etc. usam padrão `.tmp` + `mv` para evitar arquivos parciais em caso de interrupção.
- **Mensagens em pt-BR**: toda saída de erro/log em `stderr` é em português. `stdout` é reservado para dados estruturados (JSON ou valores únicos).
- **Exit codes numerados**: ver tabela abaixo. Scripts nunca usam exit `1` genérico.

## Tabela de exit codes

| Código | Significado |
|-------:|-------------|
| 0  | Sucesso |
| 2  | Uso inválido / flag desconhecida |
| 3  | Dependência de runtime ausente (`jq`, `python3`, `PyYAML`) |
| 4  | `.hspec/` não encontrado a partir do `cwd` |
| 5  | Arquivo de estado da task ausente |
| 6  | Sem `active_task` definido em `.hspec/state.json` |
| 10 | Assert de estado falhou (state esperado != atual) |
| 11 | Transição de estado ilegal |
| 12 | Colisão em archive (destino já existe sem `--suffix=ts`/`--force`) |
| 13 | slug inválido / título vazio |
| 14 | verdict com schema inválido |
| 15 | `.hspec/` já initialized (sem `--idempotent`) |
| 16 | `depends_on` referencia task inexistente (`compute-waves.sh`) |
| 17 | Ciclo detectado no grafo de dependências (`compute-waves.sh`) |
| 24 | Nenhum arquivo staged para `commit-task.sh` / `hspec commit run` |

## Scripts cobertos nesta fase

- `add-decision.sh` — append atômico de decisão em `decisions.json` (precedente de padrão para os demais).
- `archive-task.sh` — move `tasks/<slug>/` para `tasks/archived/<slug>/`; resolve colisão via `--suffix=ts`/`--force`; zera `active_task` se aplicável.
- `commit-task.sh` — backend legado de `hspec commit run`; exige subject Conventional Commits completo, valida body/slug/stage, e falha com `24` quando nada foi staged.
- `compute-waves.sh` — calcula ondas de execução via topo-sort de `depends_on`; detecta ciclos e refs inválidas.
- `extract-plan.sh` — parseia `PLAN.md` (front-matter YAML + tasks) e emite JSON normalizado. Contrato de input documentado em `skills/hspec-create-plan/PLAN-FORMAT.md`.
- `gen-slug.sh` — gera slug determinístico `YYYY-MM-DD-<kebab>` a partir de título livre; desambigua contra `tasks/<slug>/` existentes.
- `hspec-state.sh` — leitura e transição de estado da task ativa com asserts.
- `init-hspec.sh` — bootstrap de `.hspec/` (state.json, tasks/, archived/) no `pwd`; idempotente sob `--idempotent`.
- `validate-verdict.sh` — valida schema de verdict JSON emitido por judges (`PASS`/`REVISE`/`BLOCK` + issues).

## Test harnesses

Rodar todos sequencialmente, parando no primeiro erro:

```bash
for f in plugins/engineering/scripts/tests/test_*.sh; do bash "$f" || break; done
```

Harnesses existentes:

- `test_extract_plan.sh`
- `test_compute_waves.sh`
- `test_hspec_state.sh`
- `test_gen_slug.sh`
- `test_init_hspec.sh`
- `test_archive_task.sh`
- `test_validate_verdict.sh`
- `test_commit_task.sh`
