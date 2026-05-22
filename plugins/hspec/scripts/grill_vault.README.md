# grill_vault.py

Utilitário CLI para espelhar contexto técnico (CONTEXT) e ADRs do repositório
para um Obsidian Vault externo, mantendo a fonte primária em arquivos locais e
o vault como cópia opcional consultável a partir de qualquer projeto.

Este README documenta a superfície de comandos em prosa, complementando o
`--help` embutido. As decisões de design referenciadas (`D5`, `D6`, `D8`, `D9a`,
`D10`) vêm do `FINDINGS.md` da task `2026-05-17-archive-task-to-obsidian-vault`.

## Visão geral

- Escrita: sempre grava no caminho local do repositório; quando
  `SPEC_OBSIDIAN_VAULT` está definido e o vault está acessível, grava também
  uma cópia espelhada no vault.
- Leitura: tenta primeiro o vault (`vault-first`); se indisponível, faz
  fallback para o arquivo local e emite um aviso em pt-BR no `stderr`.
- Idempotência: operações `set` sobrescrevem o conteúdo do termo/seção
  alvo sem afetar o restante do arquivo.

## Superfície de comandos

### `context get --term NAME`

Lê o trecho referente ao termo `NAME` dentro do `CONTEXT.md` do repositório
corrente. Procura primeiro no vault (se configurado e acessível); senão lê o
local e emite aviso em pt-BR no `stderr` informando que o vault não foi
consultado.

Exemplo:

```bash
grill_vault.py context get --term "Wave Plan"
```

### `context dump`

Imprime o `CONTEXT.md` completo para consumo de skills de planejamento. A leitura
é `vault-first`, com fallback local; se não houver contexto em nenhum lugar, sai
com `exit 0` e stdout vazio.

Exemplo:

```bash
hspec vault context dump
```

### `context set --term NAME --body TEXT`

Cria/atualiza a entrada do termo `NAME` em `CONTEXT.md`. Aceita o corpo via
`--body TEXT` (string literal) ou `--body-file PATH` (lê o arquivo). Grava
sempre no local; se o vault estiver configurado e acessível, grava também
lá. Se o vault estiver inacessível, segue D10/D9a: avisa em pt-BR no
`stderr`, preserva a escrita local e sai com `exit 0`.

Exemplos:

```bash
grill_vault.py context set --term "Wave Plan" --body "Plano de ondas..."
grill_vault.py context set --term "Wave Plan" --body-file ./wave-plan.md
```

### `adr new --id ID --title TITLE [--body TEXT|--body-file PATH]`

Cria um novo ADR sob `adr/<id>.md` com cabeçalho derivado de `TITLE` e, se
fornecido, corpo inicial (`--body` ou `--body-file`). Mesma política
local + mirror.

Exemplo:

```bash
grill_vault.py adr new --id 0007 --title "Adotar mirror de vault" \
  --body-file ./drafts/adr-0007.md
```

### `adr get --id ID [--section SECTION]`

Lê o ADR `ID`. Se `--section` for informado (um de `Status`, `Context`,
`Decision`, `Consequences`), retorna apenas aquela seção. Segue a política
`vault-first` com fallback para local + warn pt-BR no `stderr`.

Exemplos:

```bash
grill_vault.py adr get --id 0007
grill_vault.py adr get --id 0007 --section Decision
```

### `adr list [--format text|json]`

Lista ADRs ordenados por id. O formato `json` emite registros com `id`, `title`
e `path`, favorecendo o vault quando ele contém ADRs e caindo para `docs/adr`
local quando necessário.

Exemplo:

```bash
hspec vault adr list --format json
```

### `adr dump-all`

Imprime todos os ADRs, ordenados por id, em um único stream para briefing de
research/planning. A leitura segue a mesma política `vault-first` com fallback
local; se não houver ADRs, sai com `exit 0` e stdout vazio.

Exemplo:

```bash
hspec vault adr dump-all
```

### `adr set-section --id ID --section {Status,Context,Decision,Consequences} (--body TEXT|--body-file PATH)`

Sobrescreve apenas uma seção canônica do ADR `ID`. As demais seções
permanecem intactas. Mesma política local + mirror, com fallback de
warn pt-BR + `exit 0` quando o vault está inacessível.

Exemplos:

```bash
grill_vault.py adr set-section --id 0007 --section Status --body "Aceito"
grill_vault.py adr set-section --id 0007 --section Consequences \
  --body-file ./drafts/adr-0007-consequences.md
```

## Layout do vault (D5)

A raiz do vault é determinada por `SPEC_OBSIDIAN_VAULT`. Dentro dela, cada
repositório vive sob `<owner>/<repo>/`:

```
<vault>/
  <owner>/
    <repo>/
      CONTEXT.md
      adr/
        0001.md
        0002.md
      tasks/
        <slug>/
```

Pontos importantes:

- O prefixo `docs/` é **descartado** no vault. ADRs ficam em `adr/<id>.md`,
  não em `docs/adr/<id>.md`, mesmo que no repositório original o caminho
  canônico seja `docs/adr/`.
- `<owner>` e `<repo>` são derivados do remote do repositório corrente.
- Tasks espelhadas (quando aplicável) vivem sob `tasks/<slug>/`.

## Modelo env-gated (D6/D8)

- **Escrita local**: acontece sempre, independente de qualquer variável de
  ambiente. O repositório é a fonte primária.
- **Mirror no vault**: só ocorre quando `SPEC_OBSIDIAN_VAULT` está definido
  **e** o caminho é acessível para escrita.
- **Leitura**: `vault-first`. Se `SPEC_OBSIDIAN_VAULT` não estiver definido
  ou o vault estiver indisponível, lê o local e emite aviso pt-BR no
  `stderr` deixando claro que o vault não foi consultado.

Exemplo de configuração:

```bash
export SPEC_OBSIDIAN_VAULT="$HOME/Documents/ObsidianVaults/Engineering"
```

## Modos de falha (D10/D9a)

Quando o vault está inacessível durante uma operação de escrita:

1. A escrita local é preservada integralmente.
2. Um aviso em pt-BR é emitido no `stderr` indicando que o mirror falhou e
   apontando o caminho local efetivamente gravado.
3. O processo encerra com `exit 0` — a operação não é considerada falha
   porque a fonte primária (local) foi gravada com sucesso.

Em leitura, o comportamento análogo é: tenta o vault, no erro/ausência cai
para o local e avisa em pt-BR.

## Follow-ups (deliberadamente adiados)

- **`backfill`**: comando one-shot para popular retroativamente o vault a
  partir do estado atual do repositório (todos os termos do CONTEXT e
  todos os ADRs). Adiado para um momento em que houver volume suficiente
  para justificar a operação em lote.
- **Multi-context (`CONTEXT-MAP.md`)**: suporte a múltiplos arquivos de
  contexto indexados por um manifesto `CONTEXT-MAP.md` na raiz do
  repositório no vault. Adiado até existir caso real de repositório com
  mais de um contexto técnico relevante.

Esses follow-ups estão registrados aqui para que reviewers e mantenedores
saibam que a omissão é intencional, e não um esquecimento.
