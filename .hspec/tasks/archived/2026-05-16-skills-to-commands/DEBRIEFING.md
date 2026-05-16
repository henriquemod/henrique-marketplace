# Colapso dos command-wrappers do hspec nas skills

A gente tinha as cinco fases do hspec (`grill`, `create-plan`, `implement-plan`, `audit`, `new-task`) existindo em dois lugares ao mesmo tempo: uma skill com o trabalho de verdade e um command file de ~30 linhas em cima, que só fazia `assert` de estado e dispatch pra skill. Era duplicação pura, e do lado das skills as descriptions ainda estavam em estilo gatilho-contextual ("Use when an hspec task is in 'X' state…"), o que convida o agente a auto-ativar por leitura de contexto.

O que mudou é que a lógica de `assert`/`transition` que vivia em cada command file foi absorvida pra dentro da própria SKILL.md numa seção `## Pre-conditions and state transitions` colada no topo, logo abaixo do frontmatter. Em seguida os cinco commands sumiram. Sobrou um único command no plugin: `hspec-archive`, que é one-shot e não tem ciclo — esse a gente deixou intacto de propósito.

Como o Claude Code resolve `/engineering:hspec-grill` direto na skill quando o command file não existe, a UX não regrediu — todos os `/<nome>` continuam funcionando, e as ~20 mensagens "Próximo passo: `/engineering:hspec-*`" espalhadas pelo codebase não precisaram de uma vírgula a menos.

## O que pode pegar

### "Mas o GSD não era command-only? Você disse que ia copiar isso."

Era essa a premissa quando a task abriu, mas no grill a gente foi olhar `~/.claude/` de verdade e descobriu que o GSD tem 78 skills e 14 commands — não é command-only. A filosofia real do GSD é **sem duplicação entre superfícies**: cada capability vive em exatamente um dos dois lados. Workflow com state-gating de fase mora em skill (cf. `gsd-plan-phase`, `gsd-execute-phase`); ação one-shot sem ciclo mora em command (cf. `commit`, `open_pr`, `debug`). A gente passou a seguir esse padrão, não a premissa errada de partida.

**Se perguntarem:** "então o problema da auto-ativação não foi resolvido?" — foi, sim. As descriptions das skills migraram pro estilo action-oriented que o GSD usa ("Run the hspec grill phase — relentless one-question interview…"), em vez do `"Use when…"` gatilho-contextual. Menos convite pra auto-ativação por leitura de contexto.

### Por que `hspec-archive` continua como command e os outros não?

Porque ele é a exceção legítima do padrão: é one-shot, ortogonal à state machine, não tem verification loop, não tem multi-step. No GSD esse perfil mora em command (`commit`, `open_pr`). Promover ele a skill por simetria visual seria sobre-modelar uma ação que é, no fundo, uma operação única.

**Se perguntarem:** "isso não cria inconsistência na cabeça de quem vai ler o plugin?" — na real reforça o padrão. Olhando `plugins/engineering/`, a regra fica visível: 5 skills com workflow + 1 command com ação isolada. Igualzinho ao recorte do GSD entre `skills/` e `commands/`.

### Gating inline no topo de cada SKILL.md em vez de `shared/`

A lógica de `hspec-state.sh assert --expect X` e `transition --to Y` foi pra um bloco no início de cada skill, não pra um arquivo compartilhado. A gente cogitou extrair pra `skills/shared/state-gating.md` (menos repetição) e cogitou empacotar como modo "guard" no próprio `hspec-state.sh` (lógica num lugar só), e foi com o inline mesmo.

**Se perguntarem:** "não fica repetitivo?" — fica um pouco, mas o padrão GSD é skill auto-contida: abrir uma SKILL.md mostra o fluxo completo, sem caça em arquivos compartilhados. A repetição é o preço da legibilidade local, e como são só 5 ocorrências o custo de manutenção é baixo.

### Não reescrevemos as ~20 strings `/engineering:hspec-*` espalhadas pelo codebase

Os hints do `hspec-state.sh`, o smoke test `polir-flow-smoke.sh`, o agent `plan-decomposer`, as mensagens "Próximo passo" — tudo continua referenciando `/engineering:hspec-grill`, `/engineering:hspec-create-plan`, etc. A gente não tocou em nenhuma delas.

**Se perguntarem:** "isso não vai quebrar?" — não, porque o slash do Claude Code resolve direto na skill quando o command file não existe. A invocação tá preservada bit-a-bit. O smoke test rodou no fim (T-07) com exit 0 confirmando isso.

## O agente decidiu sozinho

- **Description das skills:** o plano dizia "migrar a description do command para a skill *só se* for mais action-oriented que a atual". O agente avaliou caso a caso e migrou onde fazia sentido — o critério ficou implícito no diff, mas o racional é o que o plano já previa (preferência por descriptions GSD-style sobre as gatilho-contextuais herdadas).
