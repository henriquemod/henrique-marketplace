# TASK: 2026-05-16-add-worktree-support-to-hspec

**Created:** 2026-05-16

## Raw Intent

Vamos implementar o uso de worktree no hspec, analise a fundo como o GSD faz (~/.claude/), o gsd acaba te dando a opção de usar o repositorio corrent do diretorio, dependendo da complexidade pergunta se quer criam uma branch ou trabalhar com worktree, para não complicar muito acho que trabalhar com worktree deveria ser o default para evitar 2 tarefas em paralelo de tentarem editar o mesmo arquivo OU a validacao de erro de um agente dar erro por conta da change de outro agente que estava rodando em paralelo. Outra coisa é que o GSD acaba criando as worktreen em .claude/.worktrees no proprio projeto, eu  gsoto muito disso, acho que é hora de oficializar um diretorio no home do usuario destinado a esse framework, hj vai ter apenas a pasta de worktree mas no futuro pode expandir, e para manter organização, vamos separar a arvode de pastas em worktrees/REPO_OWNER/REPO_NAME/worktree_XXXXXX ou algo assim, pq podemos ter multiplas sessoes de claude code em diferentes projetos rodando essa spec

## Goal (agent interpretation)

Adicionar isolamento via git worktree como default ao hspec, evitando que tarefas paralelas colidam em arquivos ou que validações sejam contaminadas por mudanças concorrentes de outros agentes. Oficializar um diretório central no `$HOME` do usuário (ex.: `~/.hspec/` ou similar) como raiz do framework, começando pela pasta de worktrees, organizada como `worktrees/<REPO_OWNER>/<REPO_NAME>/worktree_XXXXXX/` para suportar múltiplas sessões de Claude Code em projetos distintos sem colisão.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Análise a fundo do mecanismo de worktrees do GSD em `~/.claude/` (estrutura, criação, cleanup, integração com fluxo).
- Qual nome/caminho oficial do diretório home do framework hspec (`~/.hspec/`? outro?).
- Esquema exato de nomeação do worktree (`worktree_XXXXXX` — hash? timestamp? slug da task?).
- Como detectar `REPO_OWNER`/`REPO_NAME` de forma robusta (origin remoto? fallback?).
- Em quais skills o worktree é criado/destruído (new-task? implement-plan?) e como interage com o state machine.
- Se worktree é default, qual o opt-out e quando faria sentido.
