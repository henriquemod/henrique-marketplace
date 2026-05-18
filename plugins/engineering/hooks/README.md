# Engineering Hooks

Este diretório contém hooks do plugin `engineering` que reagem a eventos do Claude Code (atualmente `PreToolUse` em comandos `Bash`). Os hooks são registrados em `hooks.json` e implementados como scripts Python autocontidos.

## Arquivos

- `hooks.json` — registro declarativo dos hooks (matchers + comandos). Atualmente vazio: o antigo hook de transpilação de archive foi removido em favor do comando explícito `hspec archive task` (ver `plugins/engineering/scripts/archive_impl.py`).
