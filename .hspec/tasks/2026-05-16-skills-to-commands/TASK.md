# TASK: 2026-05-16-skills-to-commands

**Created:** 2026-05-16

## Raw Intent

o plugin engineering hoje basicamente é meu framework, ele é fortemente insperado no GSD porem com uma abordagem um pouco mais simples, dito isso, vejo que acabei ficando com algumas skills e alguns camandos, o analisar melhor os arquivos do GSD (olhe ~/.claude que vc ver esses arquivos também) notei que eles utilizam apenas comandos, o que de certa forma é uma forma inteligente de lidar com a situaçãõ ao meu ver, isso evita ativações de uma determinada skill so pq o agente analisou o contexto da conversa e achou pertinente ativar ela, é possivel fazer isso nesse projeto também?

## Goal (agent interpretation)

*Interpretação do agente — sujeita a refinamento no grill.*

Reestruturar o plugin `engineering` (framework hspec) para seguir o padrão observado no GSD em `~/.claude`: usar **apenas commands** como superfície de entrada, eliminando (ou reduzindo) skills auto-ativáveis. A motivação é controle de ativação — commands são invocados explicitamente pelo usuário, enquanto skills podem disparar por inferência de contexto, gerando ativações indesejadas. Escopo exato (total vs híbrido) fica a definir no grill.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- *Nenhuma identificada de cara — o grill vai descobrir.*
