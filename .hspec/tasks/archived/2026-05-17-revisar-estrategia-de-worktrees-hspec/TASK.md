# TASK: 2026-05-17-revisar-estrategia-de-worktrees-hspec

**Created:** 2026-05-17

## Raw Intent

Vamos fazer uma revisão de como funciona a implemtação atravez de worktrees, hoje eu ja notei alguns problemas, em especial na hora que o agente orquestrador tenta mergear a worktree de volta na branch, uma coisa que eu de fato notei foi, se eu tiver 2 worktrees, dai uma termina, e eh mergeada, quando a segunda termina e tenta mergear a arvore git mudou, i dai tem toda uma dor de cabecá, as vezes o agente sugere reletar a worktree e refazer o trabalho localmente, terrivel, desperdicio de tempo e tokens, para essa atividade eu recomendo uma boa analise da web para entender melhor as nuancias dessa estratedia e analisar minuciosamente como o GSD (arquivos disponiveis em ~/.claude/), framework que o hspec se inspira

## Goal (agent interpretation)

Revisar criticamente a estratégia atual do hspec para implementação via git worktrees — em particular o fluxo de merge-back da worktree para a branch principal quando múltiplas worktrees estão ativas em paralelo e a árvore git muda entre o início e o fim do trabalho de cada uma. O objetivo é desenhar uma estratégia mais robusta (sem que o agente sugira "deletar a worktree e refazer localmente") apoiada em (a) pesquisa web sobre boas práticas de worktree em fluxos multi-agente e (b) análise minuciosa de como o GSD (em `~/.claude/`) trata o mesmo problema, já que o hspec se inspira nele.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- *Nenhuma identificada de cara — o grill vai descobrir.*
