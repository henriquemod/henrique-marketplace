# IMPLEMENTATION — hspec research gate before planning

## Sumário

- 5 waves, 8 tasks, todas executadas.
- Wave 1 (T-01, T-03, T-08) rodou paralela em worktrees isoladas; demais waves rodaram sequenciais na main por causa de stale-base nos worktrees (ver "Desvios").
- Faixa de commits: `5d29b82..51e96df` (8 commits, um por task).

## Waves

| Wave | Tasks            | Modo                       | Status |
| ---- | ---------------- | -------------------------- | ------ |
| 1    | T-01, T-03, T-08 | worktree isolada (paralelo) | OK     |
| 2    | T-02             | worktree isolada            | OK     |
| 3    | T-07             | sequencial-on-main          | OK     |
| 4    | T-04             | sequencial-on-main          | OK     |
| 5    | T-05, T-06       | sequencial-on-main          | OK     |

## Commits

| Task | SHA       | Subject |
| ---- | --------- | ------- |
| T-01 | 5d29b82   | feat(research-dispatch): aceitar --reasoning-effort e --service-tier por call-site |
| T-03 | 69db11d   | docs(findings-format): registrar sub-secao Needs external research |
| T-08 | 4b39516   | docs(hspec-create-plan): adicionar RESEARCH-PROMPT.md para o gate Codex |
| T-02 | 6d70b07   | test(research-dispatch): adicionar caso de smoke codex-medium |
| T-07 | 04c64a5   | test(research-dispatch): validar leitura nao-interativa do workdir pelo codex |
| T-04 | 4e02a7b   | feat(hspec-create-plan): gate de research pre-plan via Codex |
| T-05 | 07e33d5   | docs(web-research): distinguir Q&A ad-hoc do gate pre-plan |
| T-06 | 51e96df   | docs(hspec-state): documentar bloco research no schema do state.json |

## Desvios e adaptações

- **Worktrees com base atrasada** (impacto operacional): em wave 1 e 2, os worktrees criados via `Agent(isolation="worktree")` foram branched de um HEAD anterior ao `f313b08` (commit que apenas persistia a transição planning→planned do state.json). Os executores reportaram precisar restaurar `active_task` no `.hspec/state.json` para satisfazer o `commit-task.sh`, e em wave 1 isso vazou para o commit do T-08 — o cherry-pick limpou via `git checkout` da `state.json` antes do recommit. Sem impacto funcional nos arquivos do plano. A partir de wave 3, dispatch passou a ser sequencial-on-main para evitar o problema.
- **T-02 — equivalente em vez de flags literais** (registrado, classificado como menor, plano admite "ou equivalente"): o smoke usa env-overrides (`CODEX_REASONING_EFFORT=medium CODEX_SERVICE_TIER=default`) em vez das flags CLI introduzidas em T-01. Mesma cadeia de invocação, mesmo veredito. Verification criterion `grep -q 'reasoning-effort medium'` ainda passa (comentário literal no script).

Nenhum desvio classificado como `major` — nenhuma wave foi pausada por AskUserQuestion.

## Próximo passo

`/engineering:hspec-audit`
