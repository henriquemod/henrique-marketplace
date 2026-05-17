# Política de língua en-US no plugin engineering + fix do bug de scope no grill

A gente tava com um problema chato no plugin de engineering: como eu converso em pt-BR com o agente, ele assumiu que skills, commands, FINDINGS, decisions, commits — tudo isso podia ser em português também. Não é o caso. Tudo que é durável e interno do framework precisa ser em en-US; pt-BR fica reservado pra superfícies onde tem humano lendo direto (PR title/body, Jira, DEBRIEFING.md, chat com o agente, prompts de AskUserQuestion).

A solução foi um único `LANGUAGE-POLICY.md` em `plugins/engineering/` no mesmo padrão dos `*-FORMAT.md`. Cada `SKILL.md` e cada `*-FORMAT.md` ganhou uma linha apontando pra ele — a regra em si nunca é duplicada. De brinde, a gente aproveitou pra fechar um bug do grill: ao fim do grill o `TASK.md` ficava com `*A definir durante o grill.*` em Scope In/Out. Agora o scope resolvido vive numa seção nova do `FINDINGS.md` e o grill reescreve aquelas duas linhas do `TASK.md` pra um pointer literal apontando pra lá.

A parte de stderr de script foi a única decisão onde meu instinto era ir num caminho e o usuário foi noutro — vale conferir abaixo.

## O que pode pegar

### Por que um `LANGUAGE-POLICY.md` único em vez da regra inline em cada skill?

A gente cogitou duas alternativas: colar a regra inline dentro de cada `SKILL.md`, ou enfiar uma seção num `AGENTS.md` do plugin. Fomos com o doc canônico + pointer pelo mesmo motivo que já existem `DECISIONS-FORMAT.md`, `CONTEXT-FORMAT.md`, `FINDINGS-FORMAT.md`: documento único previne drift. Hoje mesmo a frase "stderr é pt-BR" aparecia em três lugares só no `hspec-grill/SKILL.md` — replicar regra é garantia de divergência ao longo do tempo.

**Se perguntarem:** se vier "mas e quem lê a skill, não vai ver a regra?", a resposta é que cada skill tem uma linha curta no topo (depois do frontmatter ou logo após o H1) apontando pro `LANGUAGE-POLICY.md`. É um clique. Se vier "por que não AGENTS.md?", é porque AGENTS.md mistura várias coisas e a precedência do `*-FORMAT.md` já existe no plugin — sai mais barato seguir o padrão estabelecido.

### Stderr de script em en-US, com o agente traduzindo na hora de mostrar

Essa foi a decisão onde a gente divergiu. Meu argumento era "stderr é UX pedagógica, o humano lê isso direto, então pt-BR faz sentido". O usuário cortou: scripts são artefato interno do plugin, então caem na regra geral de en-US, sem exceção. A consequência prática é que toda prose dentro de `hspec-*/SKILL.md` que dizia "propague o stderr do script as-is pro usuário" virou errada — agora o agente absorve o passo de tradução quando vai relatar pro humano.

**Se perguntarem:** se vier "isso não degrada a UX?", a resposta é que sim, marginalmente, mas o ganho é consistência estrita — o agente é o tradutor; o artefato durável fica limpo. Se vier "e os scripts que já tinham stderr em pt-BR?", aí cai na decisão de retroatividade (próxima seção): forward-only, ninguém reescreve histórico.

### Política é forward-only, sem reescrever artefato antigo

A gente discutiu três opções: aplicar full-retroactive (reescrever todo TASK.md, FINDINGS.md, commit message antigo), aplicar só nos live-docs, ou cortar reto em "daqui pra frente". Fomos com forward-only. Reescrever artefato antigo é reescrever a verdade do que foi decidido naquele momento; e em commit message significa history rewrite no main, que ninguém quer.

**Se perguntarem:** se vier "mas e os commits em pt-BR que ainda aparecem nesse próprio task?", a resposta é exatamente essa — eles são evidência arqueológica de quando a regra ainda não tinha aterrissado no disco. A política protege o futuro; o passado é prova, não alvo.

### Sem enforcement mecânico (por enquanto)

A gente cogitou plugar regex no `commit-task.sh` ou um `langdetect`/`fasttext` no `assert-clean-tree.sh`. Não fomos por nenhum dos dois. Detecção de língua por regex é frágil — cedilha não prova pt-BR, loanword em inglês não prova en-US — e implementar direito com detector real é desproporcional pro tamanho do payoff agora. A regra ainda vai se refinar com uso vivido; adicionar enforcement depois é barato, remover regex false-positive de um script que já tá em uso diário é caro.

**Se perguntarem:** se vier "como você garante que a regra vai ser seguida então?", a resposta é que por enquanto é responsabilidade do agente (a regra agora está explícita e centralizada — não dá mais pra alegar ambiguidade). Quando a política tiver maturado, a gente volta e mecaniza.

### Scope resolvido mora no FINDINGS, e o TASK fica como snapshot imutável

O bug original era: o grill terminava e o `TASK.md` ficava com `- *A definir durante o grill.*` nas duas listas de Scope. A gente discutiu reescrever o `TASK.md` inline com as bullets resolvidas, mas isso quebra o uso do `TASK.md` como snapshot de intake — que é justamente o input do AUDIT pra trace causal "intent → código". Fomos por uma terceira via: o scope resolvido vai pra uma seção nova do `FINDINGS.md` (`## 2. Scope (resolved)`), e o grill reescreve só aquelas duas linhas do `TASK.md` pra um pointer literal: `- _Resolved in FINDINGS.md §Scope._`. Esse pointer é a única mutação que o grill faz no `TASK.md`.

**Se perguntarem:** se vier "por que não popula o TASK.md de uma vez?", é pra preservar a imutabilidade do intake — o `AUDIT.md` consome o `TASK.md` original como ponto de partida da cadeia causal. Se vier "por que não um helper novo no `grill_vault.py`?", é porque a substituição é duas trocas de string literais sem variabilidade, sem outro caller — overengineering pra uma operação que o agente já faz via Edit em vinte outros lugares da skill.

## Ficou em aberto

- Enforcement mecânico (regex / langdetect) está deferido por design (decisão #5). Em algumas semanas de uso, a gente revisita e decide se vale o custo de um detector real.
- O sweep de prose de stderr cobriu 12 arquivos identificados; se aparecer alguma menção a "stderr pt-BR" que tenha escapado, é correção pontual, não retrabalho.
