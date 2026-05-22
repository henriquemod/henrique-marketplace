# Rebase Conflict Report

Formato canônico do reporte estruturado emitido pelo executor quando o pre-merge rebase falha durante o merge-back de worktrees hspec.

## Path canônico

```
<worktree-root>/.hspec-rebase-conflict.json
```

O arquivo é gravado na raiz da worktree da task (não na raiz do repo principal).

## Schema

```
{
  "schema_version": 1,
  "task_slug": "<slug>",
  "branch": "<task-branch>",
  "target_branch": "<orchestrator-target>",
  "rebase_failed_at": "<ISO-8601>",
  "conflicting_files": ["path/a", "path/b"],
  "hunks": [
    {"file": "path/a", "diff": "<git diff output for the file with conflict markers>"}
  ],
  "git_status_porcelain": "<output of git status --porcelain at failure>"
}
```

Todos os campos são obrigatórios. `schema_version` é literal `1` nesta versão.

## Quem escreve, quem lê

- **Escritor (executor):** o subagente `hspec-executor` grava o arquivo no momento exato em que `git rebase <target_branch>` retorna não-zero, antes de encerrar.
- **Leitor (orquestrador):** o comando `hspec-implement-plan` (orquestrador) detecta e parseia o arquivo após o retorno do executor, para classificar a falha e decidir a próxima ação (parar a wave, reportar ao humano, etc.).

## Sinal de "rebase falhou"

A falha de rebase é detectada pela combinação:

1. Existência de `<worktree-root>/.hspec-rebase-conflict.json`.
2. O state stage da task **não** avança para `rebased` (ver T-04 — o stage só transiciona em rebase bem-sucedido).

Ambas as condições juntas constituem o sinal canônico. O orquestrador NÃO infere falha apenas pelo exit code do subagente.

## Não fazer `git rebase --abort`

O executor **NÃO** executa `git rebase --abort` antes de sair (decisão #7 da revisão de merge-back).

A worktree é deixada em estado "rebasing in progress" intencionalmente, para permitir inspeção humana direta (`git status`, `git diff`, edição manual dos arquivos em conflito). Limpeza/abort é responsabilidade do operador humano após triagem.
