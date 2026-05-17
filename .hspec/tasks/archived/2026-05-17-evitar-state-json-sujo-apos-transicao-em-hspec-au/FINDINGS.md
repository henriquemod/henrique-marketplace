# FINDINGS — evitar state.json sujo após transição em hspec-audit/ship

## Narrative thread

O bug observado é simples e mecânico: `assert-clean-tree.sh` está correto — quem está em ordem errada são os SKILL.md. Em `hspec-audit/SKILL.md` Step 3, a sequência atual é `commit-task.sh → assert-clean-tree → rev-parse → transition --to audited`. A última chamada muta `.hspec/tasks/<slug>/state.json` DEPOIS do `assert-clean-tree`, deixando a working tree suja até o próximo commit. Se o usuário escolher "Manter aberta" no prompt de archive, ou se o archive standalone rodar depois, o `assert-clean-tree` final acusa a dirt herdada.

A correção (D1) é uniforme para todas as skills com commit terminal próprio (`grill`, `create-plan`, `implement-plan`, `audit`, `archive`): a transição `--to <next>` roda ANTES do `commit-task.sh`, e o `state.json` é staged junto dos artefatos do stage. Assim o commit é atômico — captura artefatos + transição num único objeto git — e o `assert-clean-tree` final passa porque não há mais escrita pendente.

`hspec-ship` é a anomalia consciente (D2): não tem commit terminal próprio, então as mutações de `set-ship-fields` + `transition --to shipped` ficam sujas até o próximo skill. O usuário aceitou esse gap como conhecido — o ônus de absorver essa dirt é transferido para `archive` (D3), que precisa explicitamente `git add` o per-task `state.json` após o `git mv`, porque rename não carrega modificações unstaged.

## Out of scope

- `assert-clean-tree.sh`: o script está correto, é a evidência do bug, não a causa. Não muda.
- `commit-task.sh` e `hspec-state.sh`: internalizar a transição no commit-task seria uma solução mais elegante porém fora de escopo declarado em TASK.md.
- Outras skills hspec além de `audit`, `ship` e `archive` (a parte de archive vive dentro de `hspec-audit/SKILL.md` Step 5 e do standalone `hspec-archive` se existir). Skills `grill`/`create-plan`/`implement-plan` já seguem ou seguirão o padrão D1 por uniformidade, mas não foi auditado SKILL-por-SKILL nesta task — o planner valida.
- Adicionar um commit dedicado em `hspec-ship` (rejeitado em D2 pelo escopo do gap reconhecido).

## Open for planner

- Auditar `hspec-create-plan/SKILL.md`, `hspec-implement-plan/SKILL.md` e `hspec-grill/SKILL.md` para confirmar que a ordem `transition-antes-do-commit` já está em vigor ou precisa do mesmo reordenamento de `hspec-audit`. A correção é a mesma classe (D1); só não foi inspecionado linha-a-linha.
- Confirmar se existe um `hspec-archive` standalone separado do Step 5 dentro de `hspec-audit/SKILL.md`. Se existir, aplicar D3 também lá.
- Regressão estática: lint que rejeite `transition --to <terminal-status>` aparecendo DEPOIS de `commit-task.sh` num mesmo Step — desejável, mas explicitamente NÃO vira tarefa nesta task. Fica como nota para um meta-skill futuro.
- Definir como o `state.json` per-task entra no `git add` em cada SKILL: a forma idiomática é `git add .hspec/tasks/<slug>/state.json` logo após `hspec-state.sh transition --to <next>` e antes de `commit-task.sh`. O planner decide se isso vira uma helper ou fica inline em cada Step.

## Suggested entry points

- `plugins/engineering/skills/hspec-audit/SKILL.md` linhas 144-148 (reordenar Steps 3.3, 3.4, 3.5: transition primeiro, `git add` do state.json, commit, então `assert-clean-tree`).
- `plugins/engineering/skills/hspec-audit/SKILL.md` Step 5 / B.3-B.5 (adicionar `git add .hspec/tasks/archived/${SLUG}/state.json` explícito depois do `git mv`, para absorver a dirt de ship — D3).
- `plugins/engineering/scripts/assert-clean-tree.sh`: ler para confirmar contrato — não modificar.
- `plugins/engineering/scripts/commit-task.sh`: ler a seção "post-commit dirty-tree warning" (linhas 248-265) para entender o que o script já considera como dirt residual aceitável vs. erro.
