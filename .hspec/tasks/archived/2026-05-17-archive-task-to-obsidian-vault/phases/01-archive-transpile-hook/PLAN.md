---
plan_id: 2026-05-17-archive-task-to-obsidian-vault/phase-01
task_slug: 2026-05-17-archive-task-to-obsidian-vault
mode: multi-phase
phase: 01-archive-transpile-hook
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 01 — Archive transpile hook

## Summary

Introduz um PreToolUse hook (Claude Code plugin) que intercepta `mv` e `git mv` cujo argumento de destino contenha `.hspec/tasks/archived/` e, antes de liberar o comando original, transpila a pasta-fonte da task para `$SPEC_OBSIDIAN_VAULT/<owner>/<repo>/tasks/<slug>/` aplicando uma deny-list. Tudo env-gated com warn pt-BR não-bloqueante. Cobre tanto o `archive-task.sh` quanto o bloco inline `git mv` do SKILL `hspec-audit` (decisões #1-5, #10).

## Decisions ancoradas

- D1: PreToolUse hook é o ponto único de transpilação no boundary do FS.
- D2: operação chamada "transpile" (sanitize + copy).
- D3: deny-list = `.commit-bodies/`, `PLAN-REVIEW-iter-*.md`, `feasibility-verdict-*.json`, `alignment-verdict-*.json`, `*.tmp`, `*.bak`, `*~`, `.judge-cache/`.
- D4: env ausente => warn pt-BR no stderr e libera `mv`.
- D5: layout `<owner>/<repo>/tasks/<slug>` (owner+repo do `git remote get-url origin`; fallback `local/<basename-toplevel>`).
- D10: vault inacessível => warn-and-proceed; colisão => sobrescreve; vault root preexiste; níveis internos via `mkdir -p`.

## Planner-locked choices (open-for-planner de FINDINGS §3)

1. **Local do hook:** `plugins/engineering/hooks/hooks.json` (manifesto) + executável Python em `plugins/engineering/hooks/archive_transpile.py`. O `plugin.json` é estendido com `"hooks": "hooks/hooks.json"` (convenção Claude Code plugins).
2. **Linguagem:** Python. Justificativa: alinhamento natural com `grill_vault.py` da fase 02 (decisão #7), parseamento robusto do JSON de PreToolUse (lido via stdin), uso de `shutil.copytree(..., ignore=...)` cobrindo a deny-list nativamente sem dependência externa (`rsync` não é universal em macOS sem flags equivalentes).
3. **Mecânica da deny-list:** `shutil.copytree(src, dst, dirs_exist_ok=True, ignore=_make_ignore())` com `_make_ignore()` retornando um callable que casa nomes de diretório exatos (`.commit-bodies`, `.judge-cache`) e `fnmatch` para os globs de arquivo (`PLAN-REVIEW-iter-*.md`, `feasibility-verdict-*.json`, `alignment-verdict-*.json`, `*.tmp`, `*.bak`, `*~`).

## Tasks

<task id="T-01">
  <name>Helper Python para detectar owner/repo do remote origin</name>
  <description><![CDATA[
Criar módulo `plugins/engineering/hooks/_vault_paths.py` exportando duas funções puras:

- `detect_owner_repo(cwd: str) -> tuple[str, str]`: executa `git -C <cwd> remote get-url origin` e parseia formas SSH (`git@github.com:OWNER/REPO(.git)?`) e HTTPS (`https://github.com/OWNER/REPO(.git)?`). Em falha (sem remote, sem git, parse fail), retorna `("local", os.path.basename(git_toplevel(cwd)))`. Se nem git toplevel existir, retorna `("local", os.path.basename(cwd))`.
- `vault_task_dst(vault_root: str, owner: str, repo: str, slug: str) -> str`: retorna o caminho `<vault_root>/<owner>/<repo>/tasks/<slug>`.

Funções determinísticas, sem efeitos colaterais além do `subprocess.run` para git. Cobre decisão #5 do FINDINGS.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/hooks/_vault_paths.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/hooks/_vault_paths.py`
    - `python3 -c "import ast,sys; ast.parse(open('plugins/engineering/hooks/_vault_paths.py').read())"` exits 0
    - `grep -E "def detect_owner_repo" plugins/engineering/hooks/_vault_paths.py` matches
    - `grep -E "def vault_task_dst" plugins/engineering/hooks/_vault_paths.py` matches
    - `grep -E "github\\.com[:/]" plugins/engineering/hooks/_vault_paths.py` matches (cobre SSH e HTTPS)
    - `grep -E "\"local\"" plugins/engineering/hooks/_vault_paths.py` matches (fallback)
  </verification_criteria>
</task>

<task id="T-02">
  <name>Implementar o hook PreToolUse archive_transpile.py</name>
  <description><![CDATA[
Criar `plugins/engineering/hooks/archive_transpile.py` (executável, shebang `#!/usr/bin/env python3`). Comportamento:

1. Lê o payload JSON do PreToolUse via stdin (formato Claude Code: contém `tool_name` e `tool_input` com a string de comando para Bash).
2. Se `tool_name != "Bash"`, emite passthrough (exit 0) sem ação.
3. Parseia o `command` string; identifica se é um `mv ...` ou `git mv ...` cujo último argumento (ou qualquer argumento) contém o substring `.hspec/tasks/archived/`. Caso contrário, passthrough.
4. Extrai SRC (o argumento imediatamente anterior ao DST) e SLUG = basename(DST sem trailing slash). SRC é resolvido relativo a `cwd` recebido no payload (ou `os.getcwd()` como fallback).
5. Checa `SPEC_OBSIDIAN_VAULT`. Se ausente: imprime no stderr `"[hspec] SPEC_OBSIDIAN_VAULT não setado — transpilação para vault pulada; arquivamento local prossegue."` e exit 0 (libera `mv`). Cobre decisão #4.
6. Se setado mas `os.path.isdir(vault_root)` for falso: warn pt-BR `"[hspec] vault inacessível em <path> — transpilação pulada."` e exit 0. Cobre decisão #10/9a.
7. Resolve `owner, repo = detect_owner_repo(cwd)` e `dst = vault_task_dst(vault_root, owner, repo, slug)`.
8. `os.makedirs(os.path.dirname(dst), exist_ok=True)` — cria níveis `<owner>/<repo>/tasks/` (não cria vault_root).
9. Se `os.path.exists(dst)`: `shutil.rmtree(dst)` (sobrescreve — decisão #10/9b).
10. `shutil.copytree(src, dst, dirs_exist_ok=False, ignore=_deny_list_ignore())`. O callable retorna o conjunto de nomes a ignorar em cada diretório, combinando match exato (`.commit-bodies`, `.judge-cache`) com `fnmatch` para `PLAN-REVIEW-iter-*.md`, `feasibility-verdict-*.json`, `alignment-verdict-*.json`, `*.tmp`, `*.bak`, `*~`.
11. Qualquer exceção interna durante a transpilação (passos 7-10) é capturada e converte em warn pt-BR no stderr (e.g. `"[hspec] falha ao transpilar <slug> para vault: <err> — arquivamento local prossegue."`) com exit 0. Nunca bloqueia o `mv`.
12. Caso de sucesso: imprime breve mensagem informativa no stderr (`"[hspec] task <slug> transpilada para <dst>"`) e exit 0.

Importante: `exit 0` SEMPRE; o hook não bloqueia o `mv`. PreToolUse aqui é usado pelo seu hook-point (rodar antes), não pelo bloqueio.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/hooks/archive_transpile.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/hooks/archive_transpile.py`
    - `head -n1 plugins/engineering/hooks/archive_transpile.py | grep -q "python3"`
    - `python3 -c "import ast; ast.parse(open('plugins/engineering/hooks/archive_transpile.py').read())"` exits 0
    - `grep -q "SPEC_OBSIDIAN_VAULT" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "\\.hspec/tasks/archived/" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "shutil.copytree" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "\\.commit-bodies" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "\\.judge-cache" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "PLAN-REVIEW-iter-" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "feasibility-verdict-" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "alignment-verdict-" plugins/engineering/hooks/archive_transpile.py`
    - `grep -Eq "\\*\\.tmp|\\*\\.bak|\\*~" plugins/engineering/hooks/archive_transpile.py`
    - `grep -q "from _vault_paths" plugins/engineering/hooks/archive_transpile.py` OR `grep -q "import _vault_paths" plugins/engineering/hooks/archive_transpile.py`
    - Hook nunca exita não-zero em fluxos esperados: `grep -E "sys\\.exit|exit\\(" plugins/engineering/hooks/archive_transpile.py | grep -v "exit(0)" | wc -l` retorna 0
  </verification_criteria>
  <notes><![CDATA[
Detalhe de parsing: comandos `mv` em uma linha podem usar aspas, múltiplas flags (`-f`), e formas exóticas. Estratégia: usar `shlex.split(command)` e procurar token literal `mv` ou par `git mv`; tomar o último token como DST e o anterior como SRC. Se houver `--` separador, respeitar. Comandos em pipeline (`&&`, `;`) ficam fora deste escopo — a heurística é: parsear apenas se o comando inteiro consistir de um único `mv` / `git mv`; caso contrário, passthrough sem ação. Documentar essa limitação no docstring do módulo.
  ]]></notes>
</task>

<task id="T-03">
  <name>Registrar o hook no manifesto do plugin engineering</name>
  <description><![CDATA[
Criar `plugins/engineering/hooks/hooks.json` no formato Claude Code plugin hooks (objeto JSON com chave `PreToolUse` apontando para uma lista de matchers). O matcher cobre tool `Bash` e dispara o `archive_transpile.py`:

```
{
  "PreToolUse": [
    {
      "matcher": "Bash",
      "hooks": [
        { "type": "command", "command": "${CLAUDE_PLUGIN_ROOT}/hooks/archive_transpile.py" }
      ]
    }
  ]
}
```

Atualizar `plugins/engineering/.claude-plugin/plugin.json` para referenciar o arquivo de hooks (chave `"hooks": "hooks/hooks.json"` ou equivalente conforme convenção do Claude Code para plugins).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/hooks/hooks.json
    - plugins/engineering/.claude-plugin/plugin.json
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/hooks/hooks.json`
    - `python3 -c "import json; json.load(open('plugins/engineering/hooks/hooks.json'))"` exits 0
    - `python3 -c "import json,sys; d=json.load(open('plugins/engineering/hooks/hooks.json')); sys.exit(0 if 'PreToolUse' in d else 1)"` exits 0
    - `grep -q "archive_transpile.py" plugins/engineering/hooks/hooks.json`
    - `grep -q "Bash" plugins/engineering/hooks/hooks.json`
    - `python3 -c "import json; json.load(open('plugins/engineering/.claude-plugin/plugin.json'))"` exits 0
    - `grep -q "hooks" plugins/engineering/.claude-plugin/plugin.json`
  </verification_criteria>
</task>

<task id="T-04">
  <name>Smoke test end-to-end (env setada) — transpilação aplica deny-list</name>
  <description><![CDATA[
Adicionar `plugins/engineering/scripts/tests/test_archive_transpile_hook.sh` que:

1. Cria um diretório fixture com uma task de mentira contendo: `TASK.md`, `PLAN.md`, `.commit-bodies/x.md`, `.judge-cache/c.json`, `PLAN-REVIEW-iter-1.md`, `feasibility-verdict-1.json`, `alignment-verdict-1.json`, `notes.tmp`, `backup.bak`, `editor~`, `subdir/keep.md`.
2. Cria tmpdir para `SPEC_OBSIDIAN_VAULT`.
3. Inicializa repo git temporário com remote origin sintético (e.g. `git@github.com:acme/widget.git`) — para validar a parte de `<owner>/<repo>`.
4. Simula a invocação do hook fornecendo no stdin um JSON com `tool_name=Bash`, `tool_input.command="mv .hspec/tasks/foo .hspec/tasks/archived/foo"`, `cwd=<repo_tmp>`.
5. Verifica:
   - `$VAULT/acme/widget/tasks/foo/TASK.md` existe.
   - `$VAULT/acme/widget/tasks/foo/PLAN.md` existe.
   - `$VAULT/acme/widget/tasks/foo/subdir/keep.md` existe.
   - `.commit-bodies`, `.judge-cache`, `PLAN-REVIEW-iter-1.md`, `feasibility-verdict-1.json`, `alignment-verdict-1.json`, `notes.tmp`, `backup.bak`, `editor~` NÃO existem no destino.
   - Hook exitou com código 0.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_archive_transpile_hook.sh
  </files_to_touch>
  <depends_on>T-02,T-03</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/tests/test_archive_transpile_hook.sh`
    - `bash -n plugins/engineering/scripts/tests/test_archive_transpile_hook.sh` exits 0
    - `bash plugins/engineering/scripts/tests/test_archive_transpile_hook.sh` exits 0
    - O script imprime PASS na saída final em stdout ou stderr (`grep -q PASS` no output capturado)
  </verification_criteria>
</task>

<task id="T-05">
  <name>Smoke test negative path — env ausente e vault inacessível</name>
  <description><![CDATA[
Adicionar `plugins/engineering/scripts/tests/test_archive_transpile_hook_negative.sh` cobrindo dois cenários:

A. `SPEC_OBSIDIAN_VAULT` ausente (`unset SPEC_OBSIDIAN_VAULT`): chama o hook com mesmo payload do T-04. Verifica:
   - Hook exit 0.
   - Stderr contém substring pt-BR mencionando `SPEC_OBSIDIAN_VAULT` e `pulada` (ou equivalente do warning).
   - Nenhuma criação de diretório fora do repo fixture.

B. `SPEC_OBSIDIAN_VAULT` aponta para path inexistente (`/tmp/does-not-exist-<rand>`): chama o hook. Verifica:
   - Hook exit 0.
   - Stderr contém substring pt-BR mencionando `vault inacessível` (ou equivalente).
   - O path inexistente NÃO foi criado.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_archive_transpile_hook_negative.sh
  </files_to_touch>
  <depends_on>T-02,T-03</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/tests/test_archive_transpile_hook_negative.sh`
    - `bash -n plugins/engineering/scripts/tests/test_archive_transpile_hook_negative.sh` exits 0
    - `bash plugins/engineering/scripts/tests/test_archive_transpile_hook_negative.sh` exits 0
    - `grep -q PASS` no output capturado do script
  </verification_criteria>
</task>

<task id="T-06">
  <name>Smoke test fallback owner=local (sem remote origin)</name>
  <description><![CDATA[
Adicionar `plugins/engineering/scripts/tests/test_archive_transpile_hook_local_fallback.sh`. Cria repo git temporário SEM remote origin, fixture similar ao T-04, env `SPEC_OBSIDIAN_VAULT` apontando para tmpdir válido. Invoca o hook e verifica:

- Destino criado em `$VAULT/local/<basename-do-tmprepo>/tasks/<slug>/` com `TASK.md` presente.
- Hook exit 0.

Cobre a parte do fallback de decisão #5.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_archive_transpile_hook_local_fallback.sh
  </files_to_touch>
  <depends_on>T-02,T-03</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/tests/test_archive_transpile_hook_local_fallback.sh`
    - `bash -n plugins/engineering/scripts/tests/test_archive_transpile_hook_local_fallback.sh` exits 0
    - `bash plugins/engineering/scripts/tests/test_archive_transpile_hook_local_fallback.sh` exits 0
    - `grep -q PASS` no output capturado
  </verification_criteria>
</task>

<task id="T-07">
  <name>Auditoria de cobertura — confirmar archive-task.sh e hspec-audit SKILL.md são interceptáveis</name>
  <description><![CDATA[
Verificação documental (sem mudança de comportamento) de que ambos os caminhos hoje executam `mv` ou `git mv` cujo destino contém `.hspec/tasks/archived/`, e portanto serão capturados pelo matcher do hook:

- `plugins/engineering/scripts/archive-task.sh` (linha ~100 hoje executa `mv "$SRC" "$FINAL_DST"` onde `$FINAL_DST` deriva de `$ARCHIVED_DIR=$ROOT/.hspec/tasks/archived`).
- `plugins/engineering/skills/hspec-audit/SKILL.md` (bloco ~lines 192-209 instrui `git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}`).

Acrescentar uma seção `## Hook coverage` no final de `plugins/engineering/hooks/README.md` (criar o arquivo) listando explicitamente esses dois call sites e a heurística do matcher. Esse README serve como contrato vivo: futuras call-sites de arquivamento devem manter o destino contendo `.hspec/tasks/archived/` para serem interceptadas.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/hooks/README.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/hooks/README.md`
    - `grep -q "archive-task.sh" plugins/engineering/hooks/README.md`
    - `grep -q "hspec-audit" plugins/engineering/hooks/README.md`
    - `grep -q "\\.hspec/tasks/archived/" plugins/engineering/hooks/README.md`
    - `grep -q "Hook coverage" plugins/engineering/hooks/README.md`
  </verification_criteria>
</task>
