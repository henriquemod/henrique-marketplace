# Correção dos defeitos da skill `inertia-parity-fix` — Tasks

Alvo: `plugins/px/px-torre-core/skills/inertia-parity-fix/` (3 arquivos).
Abreviação usada abaixo: `SKILL` = `SKILL.md`, `EVID` = `references/evidence-collection.md`, `PY` = `scripts/jira_evidence_comment.py`.

## Test Coverage Matrix

| Camada | O que cobre | Como | Por quê |
| --- | --- | --- | --- |
| `PY` — resolução de credencial | Derivação de host a partir de `JIRA_URL`, precedência de `JIRA_HOST`, mensagem de credencial faltante | `--selfcheck` já existente, estendido com `assert` | Lógica de verdade (regex + precedência + saída de erro); é o único ponto do escopo que pode quebrar em silêncio |
| `PY` — rede (upload, comentário) | — | nenhum teste | Exige Jira real; `--dry-run` é o ensaio manual e já está documentado |
| `SKILL` / `EVID` — documentação | Ausência das strings erradas e presença das certas | `grep` determinístico no Gate de cada task | Não há comportamento a testar num markdown; o que dá para verificar é a string, e é isso que o gate faz |

## Gate Check Commands

Rodar a partir da raiz do repo (`$ROOT` = `henrique-marketplace`). `SK` abaixo é `plugins/px/px-torre-core/skills/inertia-parity-fix`.

| Gate | Comando |
| --- | --- |
| Selfcheck do script | `python3 $SK/scripts/jira_evidence_comment.py --selfcheck` |
| Nenhum caminho relativo ao repo | `! grep -rnE '(^\|[^>/])scripts/jira_evidence_comment\.py' $SK` |
| Origem do playwright documentada | `grep -rn '@playwright/cli' $SK` |
| Nenhuma pergunta por ferramenta instalável | `! grep -rniE 'pare e pergunte.*playwright'` no `$SK` |
| Nenhuma porta de banco duplicada | `! grep -rnE '51571\|54926' $SK` |
| Nenhum arquivo particular do repo nomeado | `! grep -rniE 'local\.md' plugins/px/px-torre-core` |
| Nenhum estado de shell atravessando chamada | inspeção do diff: nenhum `$ROOT`/`$BASE` usado fora do comando que o define |

## Execution Plan

```
T1 -> T2
T3 -> T4
```

Dependências entre fases apontam sempre para trás. Dentro de cada fase as tasks são independentes.

### Phase 1 — O script (é o que bloqueia)

#### T1: Resolver credencial com fallback e validar antes de tocar arquivo ✅

**Requirement**: IPFIX-02, IPFIX-03, IPFIX-04
**Where**: `plugins/px/px-torre-core/skills/inertia-parity-fix/scripts/jira_evidence_comment.py`
**Depends on**: none
**What**: substituir `_auth_header()` por um `_creds()` memoizado que resolve host (`JIRA_HOST`, senão `JIRA_URL` sem esquema e sem barra final), e-mail (`JIRA_EMAIL`, senão `JIRA_USERNAME`) e token (`JIRA_API_TOKEN`); sair com uma mensagem única listando os nomes aceitos de cada credencial faltante. Trocar os três `os.environ["JIRA_HOST"]` por `_creds()`. Chamar `_creds()` no topo de `main()` no caminho que vai à rede, antes de abrir o `.md` e antes de ler evidência — e **não** chamar em `--dry-run`. Atualizar o docstring, que hoje afirma exigir `JIRA_HOST`/`JIRA_EMAIL`.
**Tests**: `_selfcheck()` estendido — host derivado de `JIRA_URL` com esquema e barra final; `JIRA_HOST` vence quando os dois existem; ambiente vazio produz `SystemExit` cujo texto cita os nomes alternativos.
**Gate**: `python3 plugins/px/px-torre-core/skills/inertia-parity-fix/scripts/jira_evidence_comment.py --selfcheck` sai 0.

### Phase 2 — Como a skill manda invocar

#### T2: Caminho do script resolvido pelo diretório da skill ✅

**Requirement**: IPFIX-01
**Where**: `SKILL.md` e `references/evidence-collection.md` (mesma edição espelhada nos 2 arquivos — separar em dois commits deixaria a documentação incoerente no meio)
**Depends on**: T1
**What**: nos 4 pontos (`SKILL:34`, `SKILL:201`, `EVID:209`, `EVID:210`) trocar `scripts/jira_evidence_comment.py` por `<skill-dir>/scripts/jira_evidence_comment.py` e declarar uma vez, junto ao primeiro uso, que `<skill-dir>` é o diretório desta skill — o harness o injeta no prompt como `Base directory for this skill:`, e não existe `${CLAUDE_PLUGIN_ROOT}` no ambiente do Bash. Na tabela de Recursos fixos, nomear as três credenciais que o script consome, com os nomes alternativos que T1 passou a aceitar.
**Tests**: none — markdown; a verificação é o grep do Gate.
**Gate**: `! grep -rnE '(^|[^>/])scripts/jira_evidence_comment\.py' plugins/px/px-torre-core/skills/inertia-parity-fix` e `grep -c 'JIRA_URL' plugins/px/px-torre-core/skills/inertia-parity-fix/SKILL.md` ≥ 1.

#### T3: `playwright-cli` documentado; preflight instala e segue ✅

**Requirement**: IPFIX-05
**Where**: `SKILL.md` e `references/evidence-collection.md` (a linha da tabela de Recursos fixos e a linha correspondente da tabela de desfechos do preflight)
**Depends on**: none
**What**: registrar que `playwright-cli` é o pacote npm `@playwright/cli` (Microsoft) e que a instalação é `npm i -g @playwright/cli`. Trocar o desfecho "**pare e pergunte**" por "instale e siga", reservando o `AskUserQuestion` para o caso de a instalação falhar. Ajustar o anti-padrão correspondente, que hoje manda perguntar quando a ferramenta falta, e a frase do Passo 5b que afirma que a ferramenta está sempre instalada.
**Tests**: none — markdown; a verificação é o grep do Gate.
**Gate**: `grep -rn '@playwright/cli' plugins/px/px-torre-core/skills/inertia-parity-fix` retorna ≥ 2 e `! grep -rniE 'pare e pergunte.*playwright' plugins/px/px-torre-core/skills/inertia-parity-fix`.

### Phase 3 — Snippets e valores que são locais da máquina

#### T4: Snippets que sobrevivem a um shell novo e a uma worktree nova ✅

**Requirement**: IPFIX-06, IPFIX-08
**Where**: `SKILL.md` e `references/evidence-collection.md` (os blocos do Passo 0 e do preflight do Passo 5b, espelhados nos 2 arquivos)
**Depends on**: T3
**What**: reescrever os blocos como **um comando por linha**, cuja saída o agente lê e substitui no comando seguinte, em vez de atribuir `ROOT`/`COMMON`/`BASE` — cada chamada de Bash abre um shell novo, então essas variáveis nunca chegam ao passo seguinte. Declarar isso explicitamente uma vez. No preflight, provisionar a worktree quando o `.env` não existe, antes de tentar ler `APP_URL`, e dar linha própria na tabela de desfechos para "`.env` ausente", distinta de "`APP_URL` vazio".
**Tests**: none — markdown; a verificação é a inspeção do diff descrita no Gate.
**Gate**: nenhum `$ROOT`/`$BASE`/`$COMMON` usado num comando diferente do que o define, e `grep -n 'worktree-setup.sh' references/evidence-collection.md` aparece antes da leitura do `APP_URL`.

#### T5: Nada de valor local de máquina nem de arquivo particular do repo ✅

**Requirement**: IPFIX-07
**Where**: `SKILL.md` e `references/evidence-collection.md` (tabela de Recursos fixos, prosa do Passo 6, tabela do ambiente local e as 2 linhas da regra de subagentes)
**Depends on**: none
**What**: remover host, porta e nome de base das URLs de prod e staging nos três pontos — a porta é túnel Teleport e troca a cada conexão nova (confirmado pelo dono), então nenhum número escrito aqui sobrevive. Preservar o que **não** é local da máquina e importa: prod é cópia read-only, staging é read-only, nunca DML. Remover também o nome do arquivo de contexto particular do px-torre-core nas 2 linhas onde ele é citado hoje, **preservando a regra** que elas carregam (não spawnar subagente sem pedido; a coleta do Passo 5b é a exceção autorizada) — para este marketplace aquele arquivo não existe. A porta do **app** não entra aqui: continua sendo a provisionada na worktree (`APP_URL` do `.env`), com o anti-padrão de hardcodar preservado.
**Tests**: none — markdown; a verificação é o grep do Gate.
**Gate**: `! grep -rnE '51571|54926' plugins/px/px-torre-core/skills/inertia-parity-fix` e `! grep -rniE 'local\.md' plugins/px/px-torre-core` (o padrão evita escrever o nome do arquivo aqui) e a regra de subagentes segue legível nos 2 pontos.

## Task Breakdown

| Task | Defeito | Requirement | Arquivos | Fase |
| --- | --- | --- | --- | --- |
| T1 | B2, B3, B4 | IPFIX-02, 03, 04 | `PY` | 1 |
| T2 | B1 | IPFIX-01 | `SKILL`, `EVID` | 2 |
| T3 | B5 | IPFIX-05 | `SKILL`, `EVID` | 2 |
| T4 | B7, B8 | IPFIX-06, 08 | `SKILL`, `EVID` | 3 |
| T5 | B6 | IPFIX-07 | `SKILL`, `EVID` | 3 |

5 tasks, um batch (≤ 8) — execução inline, sem sub-agentes. Um commit atômico por task; o Verifier roda ao fim.
