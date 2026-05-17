# TASK: hspec-gemini-cli-web-research-subagent

**Created:** 2026-05-17

## Raw Intent

O GSD tem uma etapa de research (olhe mais como o gsd faz vendo os arquivos em ~/.claude/), etapa que eu gosto deveras eu diria, mas eu queria explorar algo um pouco diferente, hoje, existem momentos em que uma busca na web é necessaria, hoje como nãõ temos muito criterio quanto a isso, principalmente na etapa de grill onde eu as vezes pego para ele fazer uma busca, o agente acaba fazendo a busca na propria sessão, o que eu tenho em mente, integrar com o Gemini CLI, eu tenho ele aqui instalado, resta saber se conseguimos usar ele de forma nãõ interativa em conjunto com minha subscription deles, e dai meu hspec pode ter essa capacidade de disparar um subagent wrapper que chama o gemini cli com instrucoes claras do que buscar na internet i o output esperado, de forma que se em uma grill session eu quiser explorar algo que exiga web research, nos podermos usar essa estrategia para aliviar o consumo de tokens do claude code.

## Goal (agent interpretation)

*Interpretação do agente — refinar no grill.* Dar ao hspec (em particular à fase de grill) uma capacidade explícita de **web research delegada** a um CLI externo (Gemini CLI como primeira opção, Codex CLI como fallback), via subagent wrapper que recebe instruções claras de busca e schema de output esperado. O objetivo é descarregar tokens do Claude Code quando uma pergunta exige busca na web, mantendo o resultado curado e estruturado de volta no contexto do hspec. A escolha do CLI externo deve ser **runtime-detectada** com base no que está instalado na máquina do usuário, e o usuário sempre pode optar por manter a busca interna do Claude Code (subscription Claude).

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- O Gemini CLI suporta uso não-interativo / scriptável compatível com a subscription do usuário? (análogo a `claude -p --json ...`)
- Caso Gemini não sirva, o Codex CLI (também instalado) é alternativa viável?
- Como detectar em runtime quais CLIs externos estão disponíveis na máquina do usuário?
- Como apresentar a escolha ao usuário: (1) continuar com busca interna do Claude Code (subscription Claude), (2) delegar a um CLI externo identificado? Esse menu é por-invocação, configurável globalmente, ou ambos?
- Qual é o contrato de I/O do subagent wrapper (prompt de busca + schema de output esperado) para que o resultado volte estruturado e curado ao grill?
