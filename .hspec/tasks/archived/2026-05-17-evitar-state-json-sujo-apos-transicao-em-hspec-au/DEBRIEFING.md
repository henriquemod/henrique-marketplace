# Fluxo hspec: transição de estado entra no mesmo commit do stage

A gente vinha esbarrando num bug chato: depois que um stage do hspec rodava seu `commit-task.sh` terminal e o `assert-clean-tree.sh` passava, ainda restava uma chamada `hspec-state.sh transition --to <next>` que mutava o `state.json` da task. Resultado: working tree dirty fora de qualquer commit, e o próximo `assert-clean-tree.sh` (no archive, por exemplo) acusava a sujeira corretamente. O `assert-clean-tree.sh` tava certo o tempo todo — quem tava em ordem errada eram os SKILL.md.

A correção é uniforme: nos stages com commit terminal próprio (grill, create-plan, implement-plan, audit), a transição roda ANTES do `commit-task.sh`, com `git add` explícito do `state.json` per-task, pra que o commit do stage absorva a mutação no mesmo objeto git. O caso do archive ganhou um `git add` extra do per-task `state.json` depois do `git mv`, porque rename não carrega modificações unstaged — e essa dirt vem do ship, que continua sem commit próprio por design.

Em `plugins/engineering/skills/hspec-*/SKILL.md` agora a sequência canônica é: escrever artefato → transitionar → stage explícito → `commit-task.sh` → `assert-clean-tree.sh` como passo verdadeiramente final.

## O que pode pegar

### Por que não internalizar a transição no `commit-task.sh`?

Seria mais elegante — um único ponto, sem chance de ordem errada. Mas `commit-task.sh` e `hspec-state.sh` estavam explicitamente out-of-scope da task (foi a primeira coisa que o TASK.md travou). O fix vive no SKILL.md de cada stage, que é exatamente onde o bug morava. Trade-off consciente: aceita-se a duplicação de "transition + git add + commit" em quatro SKILLs em troca de não tocar nos scripts compartilhados nesta rodada.

**Se perguntarem:** se vier "mas e se alguém escrever um SKILL novo e errar a ordem de novo?", a resposta honesta é que hoje não tem lint estático pra isso — ficou listado como nota pra um meta-skill futuro, NÃO virou task aqui. Por enquanto a defesa é o `assert-clean-tree.sh` falhando no stage seguinte, que é o canário que nos trouxe até aqui.

### Por que ship continua sem commit terminal?

Ship muta `state.json` (set-ship-fields + transition `--to shipped`) e não comita. A gente reconheceu o gap em vez de fechar: adicionar um commit em ship seria escopo extra sem benefício imediato, já que o próximo skill com commit terminal (archive, tipicamente) absorve a dirt herdada. A contrapartida concreta foi exigir `git add` EXPLÍCITO do per-task `state.json` no archive depois do `git mv` — sem isso, o `assert-clean-tree.sh` final do archive ainda falharia.

**Se perguntarem:** se vier "e se o usuário rodar ship e não rodar archive em seguida?", o working tree fica dirty até alguém commitar manualmente ou rodar o próximo stage com commit terminal. É um gap conhecido, documentado em prosa dentro do próprio `hspec-ship/SKILL.md`.

### Por que o standalone `hspec-archive` não recebeu o mesmo tratamento?

Inspeção do `archive-task.sh` mostrou que o standalone faz `mv` de filesystem comum (não `git mv`), edita `state.json` via `jq` direto no working tree, e nunca invoca `commit-task.sh` nem `assert-clean-tree.sh`. Ou seja, não há commit terminal pra absorver nada — D3 não se aplica mecanicamente. Em vez de inflar o escopo adicionando um commit terminal ao standalone, a gente deixou uma nota dentro de `hspec-archive.md` explicando o contrato: se um dia adicionarem commit ao standalone, têm que aplicar D3 junto.

**Se perguntarem:** se vier "então o standalone deixa working tree dirty?", sim — explicitamente. A nota orienta o usuário a commitar manualmente ou usar o caminho integrado via `hspec-audit` Step 5 (que é o que aplica D3).

### Surpresa: o `hspec-implement-plan` não tinha commit terminal

Na fase de grill a gente focou em audit + ship porque era onde o bug aparecia mais óbvio. Quando o planner foi auditar os outros stages descobriu que `hspec-implement-plan` cometia cada task individualmente mas `IMPLEMENTATION.md` + a transição `--to implemented` ficavam órfãos — mesma classe de bug, só mais sutil. T-05 introduziu um commit terminal análogo ao do audit, absorvendo `IMPLEMENTATION.md` e a transição num único objeto git.

**Se perguntarem:** se vier "esse commit terminal não é wave-summary?", não — ele carrega `IMPLEMENTATION.md` + `state.json`, nada de resumo de wave. A hard rule de "no wave-summary commit" continua valendo.

## O agente decidiu sozinho

- O planner escolheu o subject `chore(hspec-lifecycle): fechar implementação do plano` para o commit terminal do implement-plan. A escolha não foi discutida — o racional inferível do código é que `chore(hspec-lifecycle)` segue o padrão dos outros commits da task (todos com escopo `hspec-lifecycle`) e o verbo "fechar" sinaliza terminalidade sem usar a palavra "implement" no header, que o validador do `commit-task.sh` filtra.
