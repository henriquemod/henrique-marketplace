# TASK: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co

**Created:** 2026-05-17

## Raw Intent

Baseado no GSD (olhe os arquivos do GSD em ~/.claude/) eu quero trazer o conceito de fase UI que ele tem para o hspec, porem com uma pegada um pouco diferente, eu ja portei o reseach, agora tbm quero quer, ao terminar um grill, se o usuario tentar fazer um planning e for detectado que a task vai envolver tocar em elementos de frontend, que seja disparado o gate de ui research, igual o GSD faz, dando ao usuario a chagne de rodar se o quiser, se o usuario executar, dai que as coisas mudam um pouco, vamos portar o UI research mas vamos trazer o conceito de companheiro visual que o `superpower` traz, dado que estamos em uma faze de pesquisa de UI, nos vamos ramificar em 2 tarefas dintintas, para pegar os dados de UI, padroes de frontend, etc, parte programatica, nos vamos subir um codex com gpt-5-4 low effort em fast mode, e para ajudar nas decisoes visuais que irao decidir como a tela ou component sera montado, usamos o proprio claude code e rodamos o visual companion, ainda digo mais, podemos deixar o processo do codex rodando em background enquanto o usuario passa pelos questionarios do visual companion, para ajudar eu pouxe toda a skill do brainstorming do susperpower para poderem pegar apenas o que interessa para nosso fluxo, mais info em @brainstorming/SKILL.md

## Goal (agent interpretation)

Portar o conceito de "fase UI" do GSD para o hspec como um **gate opcional disparado entre grill e planning** quando a task tocar em frontend. Quando o usuário aceita rodar o gate, o fluxo se ramifica em dois trabalhos paralelos: (1) um Codex em background (gpt-5-4 low effort, fast mode) coletando dados programáticos de UI/padrões de frontend, e (2) o próprio Claude Code conduzindo um "visual companion" inspirado no superpowers/brainstorming para decisões visuais com o usuário. Os dois resultados se reúnem para alimentar o planning subsequente.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- Como detectar deterministicamente que uma task "toca frontend" ao fim do grill?
- Onde exatamente o gate entra: dentro de `hspec-create-plan` ou como skill separada `hspec-ui-research`?
- Como o Codex em background é dirigido (prompt, inputs, outputs em disco) e como o claude code coleta o resultado?
- Qual subset da skill `brainstorming` do superpowers é portado, e como casa com o visual companion já existente?
- Como sincronizar o término do Codex com o fim do questionário visual (espera, polling, notificação)?
- O artefato final é um único `UI-RESEARCH.md` ou dois arquivos separados (programmatic + visual)?
