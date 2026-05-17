# TASK: 2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au

**Created:** 2026-05-17

## Raw Intent

I am facing an issue in the hspec, i feel that i most related to the @plugins/engineering/scripts/assert-clean-tree.sh, something in my flow are making the agent doesnt comment the state.json and it is making the branch dirty and making errors, see the chat history to get more context

## Goal (agent interpretation)

Fechar a brecha de fluxo nos skills `hspec-audit` e `hspec-ship` em que a transição de estado feita **depois** do commit terminal (audit → audited, ship → shipped) deixa `.hspec/tasks/<slug>/state.json` modificado fora de qualquer commit, contaminando a working tree e fazendo `assert-clean-tree.sh` falhar (corretamente) na etapa final do lifecycle ou no commit de archive subsequente. A correção esperada é reordenar/bundlear a transição de estado dentro do mesmo commit que materializa o stage, mantendo `assert-clean-tree.sh` como canário sem alterá-lo.

## Scope

**In:**
- `plugins/engineering/skills/hspec-audit/SKILL.md` — reordenar o passo de transição `--to audited` para dentro do commit de audit
- `plugins/engineering/skills/hspec-ship/SKILL.md` — mesma classe de bug com `--to shipped`
- Garantir que tanto o caminho "Arquivar agora" quanto "Manter aberta" terminam com working tree limpo
- Verificar consistência com `assert-clean-tree.sh` (que **não** deve ser alterado — ele está correto)

**Out:**
- `plugins/engineering/scripts/assert-clean-tree.sh` — fora de escopo de mudança; é a evidência, não o bug
- Outros skills hspec (grill, create-plan, implement-plan, archive standalone) — só se o grill provar que compartilham o mesmo padrão
- Mudanças em `commit-task.sh` ou `hspec-state.sh` — fora de escopo na primeira tentativa; o fix vive no SKILL.md

## Open Questions (for grill)

- A transição `--to audited` pode ser feita ANTES do `commit-task.sh --stage audit` sem quebrar a semântica do comando (que confirma "o audit foi feito")? Ou faz mais sentido um commit dedicado pós-transição?
- O mesmo desenho serve para `hspec-ship` (`--to shipped` em SKILL.md:95)?
- Existem outros pontos de transição pós-commit no flow hspec que sofrem do mesmo bug?
- Devemos adicionar um teste de regressão (smoke ou integration) que dispare se um SKILL.md voltar a chamar `transition` depois do `commit-task.sh` terminal?
