# FINDINGS: 2026-05-16-add-worktree-support-to-hspec

**Generated:** 2026-05-16 | **Grilled decisions:** 9

## 1. Narrative thread

O intent original era trazer worktree git para o hspec como default e oficializar uma raiz `~/.hspec/worktrees/<owner>/<repo>/...` no `$HOME`. A investigação do mecanismo do GSD reverteu duas premissas do raw input. Primeiro, o GSD paraleliza N plans dentro de uma phase, cada uma em sua própria worktree spawnada via `Agent(isolation="worktree")` do Task tool da CC (`~/.claude/get-shit-done/workflows/execute-phase.md:413-545`) — o análogo direto em hspec é uma worktree por `<task>` extraída de `compute-waves.sh` dentro de `hspec-implement-plan` Step 2, não uma worktree por task hspec inteira (ver decisão #1). Segundo, a harness do Claude Code é quem decide o path em disco e o nome da branch (`worktree-agent-<id>`); abrir mão do layout customizado em `~/.hspec/` foi explicitamente aceito pelo usuário em troca de reaproveitar as proteções de path-safety já maduras do GSD (`worktree-path-safety.md`) sem re-implementação (decisão #4).

Resolvido o mecanismo, a filosofia escolhida foi "GSD-paridade onde importa, divergência onde hspec tem requisitos próprios". Paridade: worktree por executor (#1), spawn via harness (#4), intra-wave overlap check (#7a), submodule disable per-task (#7b), fail-closed em runtime não-CC (#9). Divergência: hspec é escopado a tasks individuais — não milestones — então o skill apresenta AskUserQuestion no início da Step 2 calibrada pela complexidade do plano (`max_wave_width >= 2` separa "simples: direto OR worktree" de "complexo: paralelo OR sequencial" — decisões #2, #3). E o merge-back diverge intencionalmente do GSD (que usa `git merge --no-ff`): cherry-pick mantém a história linear `[hspec/<slug>]` que é marca visual do framework e produz PRs revisable como diff coeso (decisão #6 β2). Isso exige que safety nets (#7) sejam tratadas como obrigatórias, não opcionais — cherry-pick com overlap quebra.

Crash-safety foi tratada como cidadão de primeira classe. O usuário levantou o cenário "Anthropic cai, fecho o laptop, volto amanhã" — resposta foi estender `.hspec/tasks/<slug>/state.json` com um campo `implementation` rastreando cada worktree por stage granular (`dispatched | executor-finished-verifier-pending | verifier-passed | verifier-flagged-{minor,major} | committed | merged | failed`), escrito atomicamente via tmpfile+rename (#5). Re-entrada faz cross-check entre o state.json e `git worktree list --porcelain` e apresenta AskUserQuestion descrevendo o estado real. Sem prune automático: worktrees órfãs ou em falha são preservadas para inspeção, com o comando exato copiável `git worktree remove <path> --force && git branch -D <branch>` surfado ao usuário (#8c, #8d).

A invariante "executors do not commit" foi revisada para "executors commit only inside their isolated worktree; merge-back é responsabilidade do orchestrator" (#6 α1). O script `commit-task.sh` não precisa mudar — `find_hspec_root` walking up funciona dentro de qualquer worktree do mesmo repo. O cherry-pick acontece no orchestrator depois do verifier passar.

## 2. Out of scope (for this task)

- **Layout customizado em `~/.hspec/worktrees/<owner>/<repo>/<short-id>/`**: incompatível com `Agent(isolation="worktree")`, que é dona do path. Trocado por harness-managed (#4).
- **Detecção de `REPO_OWNER`/`REPO_NAME` via parse de `git remote`**: caiu junto com o layout customizado.
- **Diretório raiz oficial `~/.hspec/`** com expansões futuras: não criado nessa task. Pode ser introduzido depois sem dependência desse trabalho.
- **`worktree_skip_hooks` (paridade GSD)**: complexidade conceitual sem ganho claro agora. Postergado para um futuro `hspec-config` se surgir caso de uso (#9 8b).
- **Suporte a Codex/non-CC para execução**: requisito explícito do usuário é manter execução CC-only com modelos Anthropic. Codex pode ser usado em fluxos auxiliares (busca, research) no futuro, mas não toca worktrees.
- **Merge-back via `git merge --no-ff` (paridade GSD)**: rejeitado por gerar PRs poluídos com merge commits e quebrar a estética linear `[hspec/<slug>]` (#6).
- **Auto-prune de worktrees stale após N horas**: rejeitado por arriscar apagar contexto diagnóstico que o usuário pode querer inspecionar (#8).
- **Wave mista paralela+sequencial em caso de intra-wave overlap**: rejeitado por complexidade desproporcional à escala hspec (#7a) — rebaixar a wave inteira é mais simples e suficiente.
- **Mudanças em `hspec-new-task`, `hspec-grill`, `hspec-create-plan`, `hspec-audit`, `hspec-ship`, `commit-task.sh`**: nenhuma dessas precisa mudar. Escopo trancado em `hspec-implement-plan` + novo helper script (#9 8c).

## 3. Open for planner

- **Schema exato do campo `implementation` no state.json**: a forma proposta em #5 é direcional (`{current_wave, total_waves, worktrees:[{task_id, branch, path, stage, verifier_severity, executor_started_at, last_update_at}]}`). O planner deve validar contra o que `commit-task.sh` e `hspec-state.sh` esperam hoje, definir os enums de `stage` no nível de constante reutilizável, e decidir se há um arquivo de schema/validator.
- **Naming e localização do novo script de worktree helpers**: a recomendação foi `plugins/engineering/scripts/worktree-helpers.sh` (#9 8c), mas o planner deve confirmar contra o padrão `lib/hspec_common.sh` — pode ser que helpers entrem direto no common lib.
- **Texto exato das AskUserQuestions** (modo simples vs complexo na Q1; re-entrada na Q5; cherry-pick fail na Q8d): rascunhei em pt-BR durante o grill mas o planner deve consolidar com o tom usado pelas outras skills hspec.
- **Como o intra-wave overlap check (#7a) lê `files_to_touch`**: o planner deve confirmar se `extract-plan.sh` já expõe esse campo na JSON canônica ou se precisa de extensão. Constraint: a verificação roda sem chamar agentes, pura leitura+set intersection em bash/jq.
- **Como o submodule check (#7b) integra com a decisão por task** (vs por wave em #7a): per-task é a granularidade definida (#7b), o planner deve aterrissar o fluxo: por task, antes do spawn, decidir `USE_WORKTREE_FOR_THIS_TASK` baseado em submódulo; e isso convive com o rebaixamento de wave inteira que `#7a` pode fazer.
- **Detecção de runtime não-CC para fail-closed (#9 8a)**: GSD detecta via env var ou capability sniff. Planner define o método exato em hspec.
- **Bootstrap caveat — essa própria task será implementada SEM worktree**: a feature não existe ainda na hora da execução. O plano deve documentar essa não-aplicabilidade self-referencial; nenhum erro especial, só não acionar o caminho worktree quando hspec-implement-plan rodar nessa task.

## 4. Suggested entry points

- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` — superfície principal de edição: Step 2 (dispatch, registry, cherry-pick), Pre-conditions (toggle check), Hard rules (atualizar invariante "executors do not commit").
- `plugins/engineering/scripts/compute-waves.sh` — output consumido pelo registry e pelo overlap check; ler para confirmar campos expostos.
- `plugins/engineering/scripts/extract-plan.sh` — fonte de `files_to_touch` que alimenta o intra-wave overlap (#7a).
- `plugins/engineering/scripts/hspec-state.sh` — pode precisar de novo subcomando `set-implementation-field` ou similar para escrita atômica do registry.
- `plugins/engineering/scripts/commit-task.sh` — NÃO muda, mas planner deve confirmar que `find_hspec_root` walking up funciona dentro de worktrees do mesmo repo (esperado: sim).
- `plugins/engineering/scripts/lib/hspec_common.sh` — possível host para helpers de worktree em vez de script novo separado.
- `.hspec/config.json` — adicionar `use_worktrees: true|false` (default `true`).
- `~/.claude/get-shit-done/workflows/execute-phase.md:413-870` — referência canônica do fluxo de waves+worktree do GSD; copiar a lógica de safety nets (intra-wave overlap em `:438-470`, submódulo em `:498-507` e `per-plan-worktree-gate.md`), substituindo `git merge --no-ff` por `git cherry-pick`.
- `~/.claude/get-shit-done/references/worktree-path-safety.md` — proteções (HEAD assertion, cwd-drift sentinel, absolute-path guard) que hspec herda de graça por delegar à harness, mas que o planner deve referenciar nas instruções do executor.
