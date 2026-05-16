# Polir o flow do hspec depois do primeiro uso real

Depois de rodar a primeira task de ponta a ponta e arquivar, sobraram cinco rugosidades incomodando: DEBRIEFING vazando processo interno, zero visibilidade de qual LLM rodava cada subagent, `TASK.md` mostrando status defasado em relação ao `state.json`, `implementation.md` em lower no meio de um time de arquivos UPPER, e os commands fechando com "arquive a task" em prosa em vez de sugerir o comando.

A gente atacou tudo num eixo só: **eliminar fontes-duplicadas-de-verdade** e **convergir UX com o GSD**. Centralizamos o lookup de modelo num wrapper (`dispatch-agent.sh`), passamos a logar cada dispatch em stderr, espelhamos o vocabulário de profile do GSD (`balanced`/`power`/`fast`), removemos o `Status` do header do `TASK.md` (state.json virou o oráculo único), padronizamos `IMPLEMENTATION.md` em UPPER, e centralizamos a frase de próximo passo no `hspec-state.sh` com `/clear` antes do command sugerido.

O hspec sai daqui mais convergente com o GSD e mais auto-consistente: cada artefato canônico em UPPER, single source of truth pro lookup de LLM e pra mensagem de próximo passo, e um judge de DEBRIEFING que agora enxerga telemetria de processo como violação explícita.

## O que pode pegar

### DEBRIEFING virou estritamente defesa de PR — não é mais retro de processo

A gente cogitou duas alternativas reais: manter o formato anterior (que misturava defesa e retro) e cortar junto a seção "Se perguntarem". Foi com o caminho do meio: deny-list explícita no `DEBRIEFING-FORMAT.md` proibindo contagem de commits/phases/arquivos, narrativa cronológica de execução, menção a iterações REVISE de qualquer judge e qualquer telemetria do hspec (estados, transições, tempo gasto). E a seção "Se perguntarem" fica — ela é defesa antecipada, não retro.

O enforcement vive em dois lugares: o `DEBRIEFING-FORMAT.md` carrega o contrato (deny-list textual), e o `debriefing-narrative-judge` referencia o FORMAT como source of truth e rejeita o doc se algum item da lista aparecer. Sem duplicação — o judge cita, não copia.

**Se perguntarem:** se vier "mas e se o reviewer quiser saber quantos commits a feature tem?", a resposta é que isso vive no PR (commits ficam visíveis no GitHub) e no `AUDIT.md` (que é o forensic trail). DEBRIEFING responde "me explica essa PR" no nível de design, não de volumetria. Se vier "por que manter 'Se perguntarem' se a gente cortou o resto da telemetria?", a justificativa é que "Se perguntarem" antecipa perguntas de review — é defesa, não relato de processo.

### Visibilidade de LLM por subagent — herdamos o vocabulário do GSD em vez de inventar nomes próprios

A queixa original era "não sabia qual LLM rodou cada phase". A gente discutiu criar tiers semânticos próprios (algo tipo `reasoning`/`balanced`/`fast`) com mapeamento configurável, mas isso era abstração prematura — o GSD já validou `opus`/`sonnet`/`haiku` direto, e o usuário usa GSD ativamente. Convergir no mesmo vocabulário evita ter que traduzir entre dois modelos mentais.

Cada agent e skill declara `model_tier:` no frontmatter (valores `opus`/`sonnet`/`haiku`). O profile (`balanced`/`power`/`fast`, default `balanced`, espelhando GSD) vive em `.hspec/config.json`. O wrapper `dispatch-agent.sh` faz o lookup `profile × tier → model` numa tabela embutida — e essa tabela é o **único** lugar do repo que conhece nomes concretos de modelo. Cada dispatch emite em stderr `[hspec] dispatching <agent> (<model>, profile=<profile>)`, então em qualquer momento o usuário vê quem está rodando.

**Se perguntarem:** se vier "e se eu quiser trocar de profile no meio de uma task?", pode — é só editar `.hspec/config.json` direto. Profile é preferência de execução corrente, não parte do histórico da task. Próximo dispatch já lê o valor atualizado. Sem comando dedicado, sem migração. Se vier "e se eu setar um profile inválido?", o `read_profile` faz fallback pra `balanced` com warning em stderr.

### `state.json` virou o oráculo único — TASK.md perdeu o campo Status

A task arquivada anterior tinha `TASK.md` com header `Status: initialized` mesmo depois de finalizada. Sincronizar dois lugares pro mesmo dado é convite a drift. A gente cogitou um hook que reescrevesse o header em cada transição, mas eliminar a duplicação saiu mais barato e mais robusto.

`hspec-new-task` parou de emitir a linha `Status:` no template. Transições não tocam mais em `TASK.md` — quem quer saber o status corre `hspec-state.sh status`. `TASK.md` virou narrativo puro (intent + goal + scope + open questions), sem metadata mutável.

**Se perguntarem:** se vier "e as tasks antigas que ainda têm `Status:` no header?", a gente deixou como está — archived é artefato histórico imutável. A mudança é forward-only: vale pras tasks novas.

### Próximo passo virou comando concreto + `/clear`, centralizado no `hspec-state.sh`

Antes, cada command terminava com prosa do tipo "agora arquive a task" e o usuário tinha que adivinhar qual comando rodar. Agora o `hspec-state.sh` é o único lugar que emite a sugestão, com frase canônica: `Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-<próximo>.`. Commands e skills só propagam o stderr — não inventam wording.

A gente cogitou deixar cada command emitir sua própria sugestão e até listar opções (continuar/arquivar/etc), mas centralizar elimina drift e o `/clear` antes de cada phase espelha o pattern GSD — evita poluição de contexto entre phases.

**Se perguntarem:** se vier "por que `/clear` é obrigatório?", a justificativa é que o contexto da phase anterior raramente ajuda na próxima (cada phase tem seu próprio set de inputs canônicos) e polui o budget. Se vier "e em estado terminal?", o `next_command_for` cobre cada estado mapeando pro command seguinte (inclusive `audited → engineering:hspec-archive`); só quando cai no catch-all (estado desconhecido) o helper omite a linha.

### Rename `implementation.md` → `IMPLEMENTATION.md` foi forward-only

Decisão pequena mas que vale o callout porque tem pegadinha de migration. A gente cogitou renomear retroativamente o `implementation.md` da task arquivada anterior, mas optou por deixar o histórico imutável. Apenas referências em código/templates passam a usar `IMPLEMENTATION.md`. Quem grep-a por `implementation.md` no `plugins/engineering/` agora não acha nada — só na pasta archived.

**Se perguntarem:** se vier "isso quebra alguma ferramenta que lê tasks antigas?", a resposta é que nada no plugin lê tasks archived programaticamente — elas são referência humana. O smoke test `polir-flow-smoke.sh` faz sweep no frontmatter de agents/skills, não em archived.

## O agente decidiu sozinho

- **T-08 (deny-list em `DEBRIEFING-FORMAT.md`) foi entregue no commit de T-07.** Ambos rodaram em paralelo na wave 1 e tocaram o mesmo arquivo. Os Edits eram disjuntos (string replace pro rename vs. inserção de seção pra deny-list) e os dois sobreviveram no working tree. Quando o `commit-task.sh` foi stagear T-07, levou junto o conteúdo de T-08 — sobrou nada pra commitar quando chegou a vez de T-08. O agente classificou como Minor porque a semântica do plano sobreviveu (deny-list está no arquivo, `grep -ci "deny-list\|Proibido"` retorna 2) e seguiu em frente. O racional que dá pra inferir é "atom-per-task é desejável, mas refazer o staging pra separar Edits disjuntos no mesmo arquivo não compensa quando o conteúdo final está correto".

- **`hspec-archive.md` referencia `dispatch-agent.sh` em prosa em vez de invocá-lo.** O critério de T-05 era "all 6 commands referenciam `dispatch-agent.sh`". O `hspec-archive` não dispara subagent — é puro filesystem/state — então invocar o wrapper seria artificial. O agente documentou como Nota no command em vez de forçar a chamada. Coerente, mas vale o callout pra quem revisar entender por que esse arquivo é diferente dos outros 5.
