# T-07 — Validação empírica de sandbox/workdir do `codex exec`

> Relocação. Esta nota originalmente vivia como comentário in-line em
> `plugins/engineering/scripts/research-dispatch.sh` (linhas 316-324, antes da
> remoção por F-DW-18 / Phase B-02 T-18 em 2026-05-17). Foi movida para cá
> porque investigação histórica não pertence ao runtime path do script.

## Achado (2026-05-17)

Confirmado que `codex exec` com as flags `--skip-git-repo-check` +
`--sandbox read-only` lê arquivos do workdir corrente por caminho relativo
SEM solicitar confirmação interativa via tty. O cwd herdado pelo processo
codex equivale a `--cd "$PWD"`.

Não foi necessário adicionar `--full-auto` ou trocar para
`workspace-write`. Sub-caso `codex-read-workdir` em
`plugins/engineering/scripts/tests/research-dispatch-smoke.sh` exercita
esse contrato continuamente.

## Remediação se quebrar

Se o Codex passar a abrir prompt interativo no futuro: trocar
`--sandbox read-only` por `--full-auto` em `invoke_codex()` dentro de
`research-dispatch.sh`.
