# Engineering Hooks

Este diretório contém hooks do plugin `engineering` que reagem a eventos do Claude Code (atualmente `PreToolUse` em comandos `Bash`). Os hooks são registrados em `hooks.json` e implementados como scripts Python autocontidos.

## Arquivos

- `hooks.json` — registro declarativo dos hooks (matchers + comandos).
- `archive_transpile.py` — intercepta operações de arquivamento de tasks hspec e dispara a transpilação para o Obsidian vault (quando habilitada).
- `_vault_paths.py` — helpers compartilhados para resolver caminhos do vault.

## Hook coverage

O hook `archive_transpile.py` cobre hoje **dois call-sites conhecidos** de arquivamento de tasks hspec. Ambos terminam movendo o diretório da task para `.hspec/tasks/archived/<slug>/`, e é exatamente essa convenção de destino que o matcher usa para reconhecê-los:

- **`plugins/engineering/scripts/archive-task.sh`** — executa `mv "$SRC" "$FINAL_DST"`, onde `$FINAL_DST` deriva de `$ARCHIVED_DIR=$ROOT/.hspec/tasks/archived`. É o caminho canônico, invocado pela skill `engineering:hspec-archive` e pelo fluxo pós-auditoria.
- **`plugins/engineering/skills/hspec-audit/SKILL.md`** — instrui o agente a rodar `git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}` ao consolidar o arquivamento direto após audit/debrief.

### Heurística do matcher

O hook só atua quando **todas** as condições abaixo se confirmam, no evento `PreToolUse`:

1. Evento é `PreToolUse` sobre a ferramenta `Bash`.
2. O `command` consiste em **um único** comando `mv` ou `git mv` (sem encadeamento por `&&`, `;`, pipes, subshells etc.).
3. O **último argumento posicional** desse `mv`/`git mv` (i.e., o destino) contém o segmento literal `.hspec/tasks/archived/`.

Qualquer comando que falhe um desses três pontos passa direto, sem efeito colateral — o hook é deliberadamente conservador para evitar interceptar `mv`s não relacionados.

### Contrato vivo

Qualquer **novo call-site de arquivamento** introduzido no repositório (script, skill, automação externa) **deve manter o destino sob `.hspec/tasks/archived/`** para ser interceptado pelo hook. Mudar a convenção de destino sem atualizar o matcher quebra silenciosamente a transpilação para o vault. Auditorias e PRs externos podem usar esta seção como referência única para validar cobertura, sem precisar reler o código do hook.

### Env-gating

A transpilação efetiva só roda quando `SPEC_OBSIDIAN_VAULT` aponta para um vault Obsidian válido no ambiente. Sem essa variável, o hook permanece inerte (no-op), mas o matcher continua avaliando os comandos — o gate é apenas sobre o efeito, não sobre a interceptação.
