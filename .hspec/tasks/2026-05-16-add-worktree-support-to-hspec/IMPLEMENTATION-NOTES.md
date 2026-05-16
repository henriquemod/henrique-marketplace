# T-05 — Auditoria de não-regressão

Defesa do escopo trancado na decisão #9 8c: todo o blast radius worktree deve
ficar restrito a `hspec-implement-plan` + `worktree-helpers.sh` + `hspec-config.sh`.
Esta nota confirma que as outras 5 skills e `commit-task.sh` continuam intactas.

## 1. Skills auditadas — `grep -L worktree`

Comando executado a partir da raiz do repo:

```
grep -L worktree \
  plugins/engineering/skills/hspec-new-task/SKILL.md \
  plugins/engineering/skills/hspec-grill/SKILL.md \
  plugins/engineering/skills/hspec-create-plan/SKILL.md \
  plugins/engineering/skills/hspec-audit/SKILL.md \
  plugins/engineering/skills/hspec-ship/SKILL.md
```

Saída (todos os 5 arquivos NÃO mencionam `worktree`):

- `plugins/engineering/skills/hspec-new-task/SKILL.md`
- `plugins/engineering/skills/hspec-grill/SKILL.md`
- `plugins/engineering/skills/hspec-create-plan/SKILL.md`
- `plugins/engineering/skills/hspec-audit/SKILL.md`
- `plugins/engineering/skills/hspec-ship/SKILL.md`

Resultado: **PASS** — nenhuma skill fora do escopo foi tocada pela feature
worktree. Não há regressão de blast radius.

## 2. `commit-task.sh` — auditoria funcional

`commit-task.sh` continua delegando a localização do `.hspec/` para
`find_hspec_root()` em `lib/hspec_common.sh`, que sobe a árvore de diretórios
a partir de `$PWD` procurando `.hspec/`. Como uma `git worktree` materializa
o working tree do mesmo commit (com `.hspec/` checked out na raiz da worktree),
`find_hspec_root` resolve corretamente quando o cwd está dentro da worktree —
sem qualquer alteração no script.

Verificação automatizada: `plugins/engineering/scripts/test_commit_task_in_worktree.sh`
(convenção do repo é `test_*.sh`, não bats). O harness:

1. Cria repo temp com `.hspec/state.json` (`active_task=demo`) comprometido na
   branch `main`.
2. Adiciona uma worktree (`git worktree add -b wt-branch …`).
3. De dentro da worktree, faz `source lib/hspec_common.sh` e confere que
   `find_hspec_root` retorna a raiz da worktree.
4. Invoca `commit-task.sh -m "add wt-file"` dentro da worktree e confere que
   o subject do commit vem prefixado com `[hspec/demo]`.

Execução local:

```
$ bash plugins/engineering/scripts/test_commit_task_in_worktree.sh
…
Total: 2 | PASS: 2 | FAIL: 0
```

Resultado: **PASS** — `commit-task.sh` é worktree-safe sem mudanças.

## Conclusão

Blast radius confirmado exatamente como trancado pelo grill. Nenhuma das
skills fora do escopo (`hspec-new-task`, `hspec-grill`, `hspec-create-plan`,
`hspec-audit`, `hspec-ship`) menciona worktree, e `commit-task.sh` segue
funcional dentro de worktrees por construção (via `find_hspec_root`).
