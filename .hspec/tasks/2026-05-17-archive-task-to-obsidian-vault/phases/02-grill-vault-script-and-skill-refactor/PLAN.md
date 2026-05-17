---
plan_id: 2026-05-17-archive-task-to-obsidian-vault/phase-02
task_slug: 2026-05-17-archive-task-to-obsidian-vault
mode: multi-phase
phase: 02-grill-vault-script-and-skill-refactor
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 02 — grill_vault.py + hspec-grill SKILL.md refactor

## Summary

Implementa o canal de mutações granulares decidido em D6/D7/D8: um script Python único `grill_vault.py` com subcomandos `context get/set` e `adr new/get/set-section`, dual-write env-aware (write local sempre; mirror no vault apenas se `SPEC_OBSIDIAN_VAULT` setado) e leitura vault-first com fallback local + warn pt-BR. Refatora `plugins/engineering/skills/hspec-grill/SKILL.md` para invocar o script em lugar de Edit/Write direto em `CONTEXT.md` e `docs/adr/<id>.md`, preservando o behavior "Update CONTEXT.md inline" (não batch). A fase 01 (hook de transpile no archive) é independente e fica fora deste plano.

## Decisions ancoradas

- D5: layout do vault `$SPEC_OBSIDIAN_VAULT/<owner>/<repo>/{CONTEXT.md,adr/<id>.md,tasks/<slug>/}` (prefixo `docs/` descartado no vault).
- D6: scripts explícitos para mutar CONTEXT.md/ADRs, não hook eager; dual-write env-aware.
- D7: script único Python `grill_vault.py` com subcomandos cobrindo create/read/edit; `--help` global e por subcomando.
- D8: leitura vault-first; cai para local com warn pt-BR no stderr se env ausente ou arquivo faltando.

## Planner-locked choices (open-for-planner §3 do FINDINGS)

1. **Caminho do script e resolução pelo SKILL:** `plugins/engineering/scripts/grill_vault.py`. O `hspec-grill` SKILL.md já documenta o padrão "find the script by walking up from `.hspec/` to the plugin root, or use the absolute path from the plugin install location" (ver SKILL.md atual, parágrafo sob `add-decision.sh`). Mantemos o mesmo precedente — invocação por caminho relativo a partir do plugin root, idêntico em forma a `commit-task.sh` e `add-decision.sh`. Aproveitamos `_vault_paths.py` (da fase 01) se já existir; caso a fase 01 não tenha rodado ainda, esta fase cria seu próprio helper local dentro do script (sem dependência cruzada de fases).
2. **Parser surgical edit do ADR:** regex sobre headings markdown (`^## (Status|Context|Decision|Consequences)\\s*$`). Justificativa: as seções são fixas pelo `ADR-FORMAT.md`; um parser estruturado (e.g. `markdown-it`, `mistune`) adiciona dependência externa para um ganho marginal sobre 4 nomes de seção conhecidos. A regex é ancorada (linha inteira, case-sensitive) e a operação é "substituir o bloco entre uma heading match e a próxima heading `## ` ou EOF" — comportamento determinístico e auditável.
3. **Backfill retroativo:** **adiado**. Não implementamos `grill_vault.py backfill` nesta fase. Justificativa: (a) a transpilação eager via hook (fase 01) cobre tasks novas; (b) backfill é one-shot e pode virar uma task dedicada quando necessário; (c) reduz superfície de teste desta fase ao essencial (D6-D8). Documentado como follow-up no README do script.

## Tasks

<task id="T-01">
  <name>Esqueleto do grill_vault.py com argparse e --help</name>
  <description><![CDATA[
Criar `plugins/engineering/scripts/grill_vault.py` (executável, shebang `#!/usr/bin/env python3`). Usar `argparse` com subparsers para a superfície decidida em D7:

- `context get --term NAME`
- `context set --term NAME --body TEXT` (ou `--body-file PATH`)
- `adr new --id ID --title TITLE [--body TEXT|--body-file PATH]`
- `adr get --id ID [--section SECTION]`
- `adr set-section --id ID --section {Status,Context,Decision,Consequences} (--body TEXT | --body-file PATH)`

`--help` global lista os subcomandos; cada subparser tem seu próprio `--help` com flags. Nesta task as funções de handler ficam como stubs que apenas imprimem o subcomando e os args parseados — implementação real vem nas tasks seguintes. Inclua docstring de módulo explicando D6/D7/D8 e o layout do vault (D5).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/grill_vault.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/grill_vault.py`
    - `head -n1 plugins/engineering/scripts/grill_vault.py | grep -q "python3"`
    - `python3 -m py_compile plugins/engineering/scripts/grill_vault.py` exits 0
    - `python3 plugins/engineering/scripts/grill_vault.py --help` exits 0 and stdout contains the literal tokens `context` and `adr`
    - `python3 plugins/engineering/scripts/grill_vault.py context --help` exits 0 and stdout contains `get` and `set`
    - `python3 plugins/engineering/scripts/grill_vault.py adr --help` exits 0 and stdout contains `new`, `get`, `set-section`
  </verification_criteria>
</task>

<task id="T-02">
  <name>Helpers de path: owner/repo detection e vault path resolution</name>
  <description><![CDATA[
Dentro de `grill_vault.py` (ou em módulo irmão `plugins/engineering/scripts/_vault_paths.py` se T-01 ainda não fundiu — mantenha em um único módulo, sem dependência cruzada com a fase 01) implementar funções puras:

- `detect_owner_repo(cwd: str) -> tuple[str, str]` — parseia `git -C cwd remote get-url origin` (SSH `git@github.com:OWNER/REPO(.git)?` e HTTPS `https://github.com/OWNER/REPO(.git)?`). Fallback: `("local", basename(git toplevel))`; se sem git, `("local", basename(cwd))`.
- `vault_context_path(vault_root, owner, repo) -> str` — `<vault_root>/<owner>/<repo>/CONTEXT.md`.
- `vault_adr_path(vault_root, owner, repo, adr_id) -> str` — `<vault_root>/<owner>/<repo>/adr/<adr_id>.md`.
- `local_context_path(repo_root) -> str` — `<repo_root>/CONTEXT.md` (ou respeitar `CONTEXT-MAP.md` se existir; nesta fase MVP: root CONTEXT.md, e a complexidade multi-context fica documentada como follow-up).
- `local_adr_path(repo_root, adr_id) -> str` — `<repo_root>/docs/adr/<adr_id>.md`.
- `repo_root() -> str` — `git rev-parse --show-toplevel` (fallback: `os.getcwd()`).
- `vault_enabled() -> str | None` — retorna `os.environ.get("SPEC_OBSIDIAN_VAULT")` se setado E `os.path.isdir(...)`; caso contrário `None` (chamadores decidem se warnam ou silenciam — consistente com D4 e D10/9a).

Layout cobre D5 (descartando o prefixo `docs/` no vault: ADRs ficam em `<owner>/<repo>/adr/`, não `<owner>/<repo>/docs/adr/`).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/grill_vault.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -E "def detect_owner_repo" plugins/engineering/scripts/grill_vault.py` matches
    - `grep -E "def vault_context_path" plugins/engineering/scripts/grill_vault.py` matches
    - `grep -E "def vault_adr_path" plugins/engineering/scripts/grill_vault.py` matches
    - `grep -E "def vault_enabled" plugins/engineering/scripts/grill_vault.py` matches
    - `grep -E "github\\.com[:/]" plugins/engineering/scripts/grill_vault.py` matches (SSH e HTTPS)
    - `grep -q "\"local\"" plugins/engineering/scripts/grill_vault.py`
    - `grep -q "SPEC_OBSIDIAN_VAULT" plugins/engineering/scripts/grill_vault.py`
    - `python3 -m py_compile plugins/engineering/scripts/grill_vault.py` exits 0
  </verification_criteria>
</task>

<task id="T-03">
  <name>context set/get idempotente por entrada de glossário</name>
  <description><![CDATA[
Implementar handlers `context set` e `context get` em `grill_vault.py` honrando a unidade "entry de termo" definida em `plugins/engineering/skills/hspec-grill/CONTEXT-FORMAT.md`. Uma entrada tem a forma:

  **TermName**:
  Definição em uma frase.
  _Avoid_: alias1, alias2

Comportamento de `context set --term NAME --body TEXT`:

1. Escrita local (sempre): localiza `CONTEXT.md` via `local_context_path`. Se não existir, cria com cabeçalho mínimo (`# Context` + `## Language`). Procura por uma entrada cujo header bata `**NAME**:` (case-sensitive). Se encontrada, substitui o bloco da entrada (do header até a linha em branco antes da próxima `**...**:` ou EOF). Se não encontrada, insere a nova entrada sob `## Language` na ordem de chegada (append no final da seção). Idempotência: rodar duas vezes com o mesmo `--term`/`--body` produz o mesmo arquivo (compare byte-a-byte).
2. Escrita no vault (condicional D6): se `vault_enabled()` retornar caminho válido, repetir a operação 1 sobre `vault_context_path(vault, owner, repo)`. Criar diretórios intermediários com `os.makedirs(..., exist_ok=True)`. Se a env estiver ausente, NÃO emitir warn em `set` (warn em `set` seria barulhento durante uso normal sem vault); apenas escreve local e exit 0. Justificativa: D4 fala em warn para reads/transpile; em writes, a ausência de env é o estado default e silencioso ao mesmo tempo que preserva a fonte local.
3. Em caso de falha de I/O no vault (path inacessível, permission): warn pt-BR no stderr (`"[hspec] falha ao espelhar CONTEXT.md no vault: <err> — escrita local preservada."`) e exit 0. Cobre D10/9a.

Comportamento de `context get --term NAME` (D8 vault-first):

1. Se `vault_enabled()` retornar caminho válido E `vault_context_path` existir E contiver a entrada → imprime no stdout o corpo da entrada e exit 0.
2. Senão, warn pt-BR no stderr (`"[hspec] entrada '<NAME>' não encontrada no vault — caindo para CONTEXT.md local."` ou `"[hspec] SPEC_OBSIDIAN_VAULT não setado — lendo CONTEXT.md local."`) e tenta o local.
3. Se nenhum dos dois tem a entrada: stderr `"[hspec] entrada '<NAME>' não encontrada."` e exit 1.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/grill_vault.py
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `python3 -m py_compile plugins/engineering/scripts/grill_vault.py` exits 0
    - `grep -E "def .*context_set|def cmd_context_set|context.*set" plugins/engineering/scripts/grill_vault.py` matches
    - `grep -q "Avoid" plugins/engineering/scripts/grill_vault.py` (sinal de awareness do formato CONTEXT-FORMAT.md)
    - <![CDATA[With tmpdir env: `SPEC_OBSIDIAN_VAULT=$VAULT python3 plugins/engineering/scripts/grill_vault.py context set --term FOO --body "definição de FOO"` exits 0; both `<repo>/CONTEXT.md` and `$VAULT/<owner>/<repo>/CONTEXT.md` contain the literal `**FOO**:`]]>
    - <![CDATA[Re-running the exact same `context set ...` command produces byte-identical files (idempotency): `diff <(sha256sum CONTEXT.md) <previous-sha>` matches]]>
    - With env unset: `python3 plugins/engineering/scripts/grill_vault.py context set --term BAR --body "x"` exits 0; only local CONTEXT.md is written (no path under any vault candidate is touched)
    - `SPEC_OBSIDIAN_VAULT=$VAULT python3 plugins/engineering/scripts/grill_vault.py context get --term FOO` exits 0 and prints the body to stdout
  </verification_criteria>
</task>

<task id="T-04">
  <name>adr new / get / set-section por regex de seção</name>
  <description><![CDATA[
Implementar handlers `adr new`, `adr get`, `adr set-section` em `grill_vault.py` honrando `plugins/engineering/skills/hspec-grill/ADR-FORMAT.md`. As seções editáveis são as 4 opcionais documentadas: `Status`, `Context`, `Decision`, `Consequences` (ADRs mínimos podem ter só o título + 1-3 frases; `set-section` força a existência da seção se ausente).

`adr new --id 0042 --title "Slug em pt-BR" [--body TEXT|--body-file PATH]`:

1. Local: cria `<repo>/docs/adr/0042-<slug-derivado-do-title>.md` se não existir; conteúdo inicial = `# <title>\n\n<body se fornecido, senão vazio>\n`. Falha (exit 1, stderr pt-BR) se já existir.
2. Vault (condicional D6): se `vault_enabled()`, espelha o arquivo recém-criado em `<vault>/<owner>/<repo>/adr/0042-<slug>.md` com `mkdir -p` do diretório `adr/`. Falha de I/O no vault → warn pt-BR e exit 0 (escrita local preservada).

`adr get --id 0042 [--section SECTION]` (D8 vault-first):

1. Resolve o arquivo no vault (`vault_adr_path` ou glob `0042-*.md` no diretório `adr/` do vault). Se encontrado, imprime o conteúdo completo (sem `--section`) ou só o bloco da seção pedida.
2. Senão warn pt-BR no stderr e cai para `<repo>/docs/adr/0042-*.md`.
3. Sem match em lugar nenhum → exit 1 com stderr pt-BR.

`adr set-section --id 0042 --section Decision (--body TEXT | --body-file PATH)`:

1. Validar `--section` contra o whitelist literal `{Status, Context, Decision, Consequences}`. Outras seções → exit 2 com stderr pt-BR.
2. Localizar o arquivo local (`docs/adr/0042-*.md`). Se não existir, exit 1 pt-BR (`adr new` é o caminho para criar).
3. Regex ancorada de seção: `r"^## (Status|Context|Decision|Consequences)\s*$"` (multiline). Localizar o header `## <section>` e substituir o bloco até o próximo `## ` ou EOF pelo `<body>`. Se a seção não existir, append no final do arquivo como `\n\n## <section>\n\n<body>\n`. Idempotência: re-rodar com o mesmo `--body` produz arquivo byte-idêntico.
4. Dual-write (D6) no vault, com a mesma lógica e mesmo tratamento de falha do `context set`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/grill_vault.py
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `python3 -m py_compile plugins/engineering/scripts/grill_vault.py` exits 0
    - `grep -E "set-section|set_section" plugins/engineering/scripts/grill_vault.py` matches
    - `grep -E "Status|Context|Decision|Consequences" plugins/engineering/scripts/grill_vault.py` matches all four section names
    - `grep -E "\\^## " plugins/engineering/scripts/grill_vault.py` matches (regex de heading ancorada)
    - <![CDATA[With tmpdir env: `SPEC_OBSIDIAN_VAULT=$VAULT python3 plugins/engineering/scripts/grill_vault.py adr new --id 0099 --title "teste" --body "primeira frase"` exits 0; both `docs/adr/0099-teste.md` and `$VAULT/<owner>/<repo>/adr/0099-teste.md` exist]]>
    - `python3 plugins/engineering/scripts/grill_vault.py adr set-section --id 0099 --section Decision --body "decidimos X"` exits 0; the local file gains a `## Decision` block with body `decidimos X`
    - Re-running the same `set-section` command produces a byte-identical local file (idempotency)
    - `python3 plugins/engineering/scripts/grill_vault.py adr set-section --id 0099 --section NotAReal --body "x"` exits non-zero with pt-BR stderr
  </verification_criteria>
</task>

<task id="T-05">
  <name>Smoke test end-to-end do grill_vault.py</name>
  <description><![CDATA[
Adicionar `plugins/engineering/scripts/tests/test_grill_vault.sh` que monta um repo git temporário (com remote origin sintético `git@github.com:acme/widget.git`), um tmpdir para `SPEC_OBSIDIAN_VAULT`, e exercita:

1. `--help` retorna 0 e cita `context`/`adr`.
2. `context set --term FOO --body "..."` com env setada — verifica que ambos `<repo>/CONTEXT.md` e `$VAULT/acme/widget/CONTEXT.md` ganham o bloco `**FOO**:` (D6 dual-write + D5 layout sem `docs/`).
3. Re-rodar o mesmo `context set` produz arquivos byte-idênticos (idempotência D7).
4. `context set --term BAR ...` com env unset — verifica que `<repo>/CONTEXT.md` foi atualizado mas nenhum diretório foi criado em qualquer candidato de vault path.
5. `context get --term FOO` com env setada — lê do vault (vault-first D8).
6. `context get --term FOO` apagando o arquivo do vault — emite warn pt-BR contendo `vault` e cai para o local (fallback D8).
7. `adr new --id 0099 --title "teste" --body "..."` com env setada — verifica criação local em `docs/adr/0099-teste.md` E mirror em `$VAULT/acme/widget/adr/0099-teste.md` (D5: sem `docs/` no vault).
8. `adr set-section --id 0099 --section Decision --body "..."` — verifica que o bloco `## Decision` existe no local com o corpo correto, e idempotência em re-run.

Script imprime `PASS` no final caso todas as assertions passem; exit non-zero em qualquer falha.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_grill_vault.sh
  </files_to_touch>
  <depends_on>T-03,T-04</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/tests/test_grill_vault.sh`
    - `bash -n plugins/engineering/scripts/tests/test_grill_vault.sh` exits 0
    - `bash plugins/engineering/scripts/tests/test_grill_vault.sh` exits 0
    - Output of the test script contains the literal token `PASS`
    - The test exercises both env-set and env-unset branches (grep the script for `unset SPEC_OBSIDIAN_VAULT` and `export SPEC_OBSIDIAN_VAULT=`)
  </verification_criteria>
</task>

<task id="T-06">
  <name>Refactor hspec-grill SKILL.md para invocar grill_vault.py</name>
  <description><![CDATA[
Editar `plugins/engineering/skills/hspec-grill/SKILL.md` para substituir as instruções que dizem "Update CONTEXT.md" e "Create/edit ADR" via Edit/Write direto por invocações de `grill_vault.py`. Pontos a tocar:

1. Seção `### Update CONTEXT.md inline` (atualmente diz "update `CONTEXT.md` immediately"): substituir o corpo por instrução explícita de invocar `plugins/engineering/scripts/grill_vault.py context set --term <NAME> --body "<DEFINIÇÃO>"`. Preservar a semântica "inline" (logo após o termo crystalizar — NUNCA batch ao final), preservar o pointer para `CONTEXT-FORMAT.md`, e citar D6/D8 (dual-write env-aware; leitura vault-first via `context get`).
2. Seção `### Offer ADRs sparingly`: substituir qualquer instrução de criar ADR via Write direto em `docs/adr/<id>.md` por invocação de `grill_vault.py adr new --id <ID> --title "<TITLE>" --body "<BODY>"`. Para edição de seção específica em ADR existente, instruir `grill_vault.py adr set-section --id <ID> --section <SECTION> --body "..."`.
3. Acrescentar uma nota de uma frase explicando que o script é env-aware: sem `SPEC_OBSIDIAN_VAULT` a escrita ocorre apenas local; com a env, mirror no vault acontece atomicamente no mesmo comando.
4. NÃO alterar nenhuma outra parte do SKILL.md (pre-conditions, state transitions, synthesis-check, commit flow, hard rules, etc.) — refactor cirúrgico.
5. Preservar o pointer para `CONTEXT-FORMAT.md` e `ADR-FORMAT.md`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-03,T-04</depends_on>
  <verification_criteria>
    - `grep -q "grill_vault.py context set" plugins/engineering/skills/hspec-grill/SKILL.md`
    - `grep -q "grill_vault.py adr new" plugins/engineering/skills/hspec-grill/SKILL.md`
    - `grep -q "grill_vault.py adr set-section" plugins/engineering/skills/hspec-grill/SKILL.md`
    - The SKILL.md must NOT instruct direct Edit/Write on CONTEXT.md or docs/adr in the refactored sections. Mechanically: scan the two sections (`### Update CONTEXT.md inline` and `### Offer ADRs sparingly`) for the tokens `Edit` or `Write` referring to CONTEXT.md / docs/adr — none should remain. Concrete check: `awk '/^### Update CONTEXT\\.md inline/,/^### /' plugins/engineering/skills/hspec-grill/SKILL.md | grep -E "Write|Edit" | grep -E "CONTEXT\\.md|docs/adr"` returns empty.
    - Same for the ADR section: `awk '/^### Offer ADRs sparingly/,/^## /' plugins/engineering/skills/hspec-grill/SKILL.md | grep -E "Write|Edit" | grep -E "docs/adr|adr/"` returns empty.
    - `grep -q "SPEC_OBSIDIAN_VAULT" plugins/engineering/skills/hspec-grill/SKILL.md` (a nota env-aware deve ser explícita)
    - Pointers preservados: `grep -q "CONTEXT-FORMAT.md" plugins/engineering/skills/hspec-grill/SKILL.md` and `grep -q "ADR-FORMAT.md" plugins/engineering/skills/hspec-grill/SKILL.md`
    - `grep -q "Update CONTEXT.md inline" plugins/engineering/skills/hspec-grill/SKILL.md` (heading preservada)
  </verification_criteria>
  <notes><![CDATA[
A SKILL.md atual NÃO contém invocações literais de Edit/Write em CONTEXT.md ou docs/adr (são instruções em prosa). O refactor substitui as instruções prosa por blocos de comando bash explícitos invocando grill_vault.py. O critério de verificação acima é tolerante a essa realidade: ele só falha se o texto refatorado ainda mandar Edit/Write naquelas paths, não se o original já era prosa.
  ]]></notes>
</task>

<task id="T-07">
  <name>README do script com superfície, env-gate, backfill follow-up</name>
  <description><![CDATA[
Criar `plugins/engineering/scripts/grill_vault.README.md` (ou seção em `plugins/engineering/scripts/README.md` se já existir um agregado — esta task assume arquivo dedicado, simples de localizar) documentando:

1. Superfície completa de subcomandos com exemplos de invocação (espelha o `--help` mas com prose).
2. Layout do vault (D5): `<vault>/<owner>/<repo>/{CONTEXT.md, adr/<id>.md, tasks/<slug>/}`. Reforçar que o prefixo `docs/` é descartado no vault.
3. Modelo env-gated (D6/D8): write local sempre, vault mirror quando `SPEC_OBSIDIAN_VAULT` setado E acessível; reads são vault-first com fallback local + warn pt-BR.
4. Failure modes (D10/9a): vault inacessível durante escrita → warn pt-BR, escrita local preservada, exit 0.
5. Seção "Follow-ups" listando explicitamente `backfill` como deferido (planner-locked choice #3 desta fase) e multi-context (`CONTEXT-MAP.md`) como follow-up se virar necessidade.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/grill_vault.README.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/scripts/grill_vault.README.md`
    - `grep -q "context set" plugins/engineering/scripts/grill_vault.README.md`
    - `grep -q "adr set-section" plugins/engineering/scripts/grill_vault.README.md`
    - `grep -q "SPEC_OBSIDIAN_VAULT" plugins/engineering/scripts/grill_vault.README.md`
    - `grep -q "vault-first" plugins/engineering/scripts/grill_vault.README.md`
    - `grep -qi "backfill" plugins/engineering/scripts/grill_vault.README.md`
    - `grep -q "owner" plugins/engineering/scripts/grill_vault.README.md` (cita layout D5)
  </verification_criteria>
</task>
