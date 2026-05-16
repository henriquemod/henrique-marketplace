# hspec scripts — referência interna

Documento interno para mantenedores dos scripts do plugin `engineering`. Não é doc de usuário final.

## Dependências de runtime

- `bash` (>= 4)
- `jq` — leitura/escrita de JSON
- `python3` (>= 3.9) — usado por `extract-plan.sh`
- `PyYAML` — dependência Python de `extract-plan.sh` (parse de front-matter)

Falta de qualquer dependência runtime resulta em exit code `3`.

## Convenções compartilhadas

- **Walk-up até `.hspec/`**: todos os scripts localizam a raiz via `lib/hspec_common.sh::find_hspec_root` (bash) ou `lib/hspec_common.py::find_hspec_root` (Python). Não dependem de `cwd`.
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
| 16 | `depends_on` referencia task inexistente (`compute-waves.sh`) |
| 17 | Ciclo detectado no grafo de dependências (`compute-waves.sh`) |

## Scripts cobertos nesta fase

- `add-decision.sh` — append atômico de decisão em `decisions.json` (precedente de padrão para os demais).
- `extract-plan.sh` — parseia `plan.md` (front-matter YAML + tasks) e emite JSON normalizado.
- `compute-waves.sh` — calcula ondas de execução via topo-sort de `depends_on`; detecta ciclos e refs inválidas.
- `hspec-state.sh` — leitura e transição de estado da task ativa com asserts.

## Test harnesses

Rodar todos sequencialmente, parando no primeiro erro:

```bash
for f in plugins/engineering/scripts/tests/test_*.sh; do bash "$f" || break; done
```

Harnesses existentes:

- `test_extract_plan.sh`
- `test_compute_waves.sh`
- `test_hspec_state.sh`
