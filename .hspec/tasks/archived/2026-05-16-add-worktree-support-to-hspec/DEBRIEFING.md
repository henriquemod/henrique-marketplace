# Worktree-aware dispatch no hspec-implement-plan

A gente tava sofrendo com duas coisas quando rodava plan com waves paralelas: tasks pisando no mesmo arquivo e verifier de uma task sendo contaminado por edição de outra rodando em paralelo. A ideia foi trazer isolamento por `git worktree` pro hspec, na linha do que o GSD já faz, mas calibrado pra granularidade de task individual em vez de milestone.

O `hspec-implement-plan` agora abre o Step 2 perguntando ao usuário se quer dispatch isolado ou direto na branch atual, com a pergunta calibrada pela complexidade do plan (existe wave paralela ou não). Quando vai de worktree, cada executor da wave roda em `Agent(isolation="worktree")` da harness da CC, commita lá dentro com o `commit-task.sh` inalterado, e o orchestrator faz cherry-pick dos commits pra branch hspec principal depois que o verifier passa. State.json ganhou um campo `implementation` que rastreia cada worktree por stage granular (`dispatched`, `verifier-passed`, `committed`, `merged`, `failed`, etc) com escrita atômica via tmpfile+rename, então re-entrada depois de crash sabe exatamente onde cada task parou.

Tem um toggle global `use_worktrees` em `.hspec/config.json` com default `true`, e safety nets pré-dispatch que rebaixam pra sequencial quando detectam overlap de `files_to_touch` intra-wave ou paths de submódulo. Escopo da mudança ficou trancado em `hspec-implement-plan/SKILL.md` + um novo `worktree-helpers.sh`; o resto do framework (new-task, grill, plan, audit, ship, `commit-task.sh`) não foi tocado.

## O que pode pegar

### Por que delegar worktree pra harness em vez de gerenciar a gente mesmo em `~/.hspec/`

O raw intent pedia explicitamente uma raiz `~/.hspec/worktrees/<owner>/<repo>/worktree_XXXXXX/` no `$HOME`, com layout próprio do framework. A gente foi pro outro lado: `Agent(isolation="worktree")` da harness é dono do path e do nome da branch (`worktree-agent-<id>`), hspec só consome o que a harness devolve. A troca foi consciente — abrir mão do layout customizado em troca de herdar de graça as proteções de path-safety já maduras do GSD (HEAD assertion, cwd-drift sentinel, absolute-path guard documentadas em `worktree-path-safety.md`).

A alternativa de chamar `git worktree add` na mão dentro de `~/.hspec/...` dava o layout bonito mas obrigava re-implementar toda a ferragem de safety, e seria divergir do modelo que a harness já valida em produção.

**Se perguntarem:** se vier "mas eu queria ver os worktrees organizados por repo no home", a resposta é que o trade foi explícito durante o grill e tá documentado — quem quiser inspecionar, `git worktree list --porcelain` resolve, e o cleanup manual já é mostrado com o path absoluto pronto pra copiar. Se vier "e se um dia a harness mudar o esquema de path?", a gente fica protegido porque não acopla a layout nenhum — consome o que vier de volta do Agent.

### Cherry-pick em vez de `merge --no-ff` no merge-back

GSD usa `git merge --no-ff` pra trazer worktree de volta. A gente foi de `git cherry-pick` por dois motivos: a história `[hspec/<slug>] T-XX — ...` linear é marca visual do framework, e o PR final precisa ser um diff coeso e revisable — merge commits intercalados poluem ambos. A consequência é que cherry-pick é frágil a conflito, então as safety nets pré-dispatch (overlap intra-wave + submódulo) viram obrigatórias, não belt-and-suspenders.

**Se perguntarem:** se vier "e quando o cherry-pick falhar mesmo assim?", a wave aborta, a worktree é preservada pra inspeção, e o usuário recebe o comando manual de cleanup literal pronto pra copiar. A gente não tenta resolver conflito automaticamente — é caso pra humano olhar. Se vier "por que não merge pra paridade com GSD?", a resposta é que hspec e GSD têm requisitos diferentes de output: GSD entrega milestones, hspec entrega PR.

### Worktree não é forçado — usuário escolhe por task

O raw intent dizia "worktree deveria ser o default pra evitar colisão", e a gente até concorda em espírito, mas hspec opera em escala de task individual (não milestone). Forçar overhead de worktree + cherry-pick em task pequena e sequencial é desperdício. A solução foi `AskUserQuestion` no início do Step 2 calibrada por complexidade: se `max_wave_width >= 2` (existe pelo menos uma wave com 2+ tasks paralelas) a pergunta é "paralelo com worktree OU sequencial sem"; se não, é "direto na branch OU worktree". O toggle `use_worktrees=false` em `.hspec/config.json` mata a pergunta inteira pra quem não quer nem ver.

**Se perguntarem:** se vier "isso não devia ser automático baseado em threshold?", a resposta é que auto-decisão silenciosa é opaca — o usuário tem contexto que o agente não tem (escopo do plan, estado do working tree, se ele tá experimentando). Manter a escolha explícita é doutrina GSD que a gente herdou de propósito.

### Crash-safety via `state.json.implementation` granular

Cenário levantado no grill: "Anthropic cai, fecho o laptop, volto amanhã" — o que acontece? Resposta foi estender `state.json` com um campo `implementation` rastreando `current_wave`, `total_waves` e um array de worktrees, cada uma com `stage` num enum fixo (`dispatched | executor-finished-verifier-pending | verifier-passed | verifier-flagged-{minor,major} | committed | merged | failed`). Escrita atômica via tmpfile+rename pra sobreviver SIGKILL. Re-entrada cross-checa o state com `git worktree list --porcelain` e apresenta uma `AskUserQuestion` descrevendo o estado real antes de fazer qualquer coisa.

Sem auto-prune de órfãs — se uma worktree ficou pra trás, ela fica até o usuário rodar o comando manual. Apagar pode destruir contexto diagnóstico.

**Se perguntarem:** se vier "e se o state.json ficar inconsistente com a realidade do git?", o cross-check com `git worktree list --porcelain` na re-entrada é justamente pra detectar isso e mostrar ao usuário antes de decidir. Se vier "por que não rastrear só wave inteira em vez de stage por worktree?", a granularidade fina é o que permite saber se uma task específica já commitou, se já mergeou, se o verifier rodou — sem isso, re-entrada mid-wave teria que assumir o pior.

### Executores agora commitam (mudança de invariante)

Hspec tinha como hard rule "executors do not commit" — o orchestrator era quem commitava no final. Pra worktree-aware dispatch isso não funciona, porque commit é o que materializa a entrega da task pra cherry-pick. A invariante foi revisada pra "executors commit only inside their isolated worktree; merge-back é responsabilidade do orchestrator". O `commit-task.sh` não precisou mudar — ele já se resolve via `find_hspec_root` walking up, que funciona dentro de qualquer worktree do mesmo repo.

**Se perguntarem:** se vier "isso não fura a invariante antiga?", sim, e tá documentado no SKILL.md. A invariante velha protegia contra dois executores commitando concorrente na mesma branch — com worktree, cada um tem sua própria branch isolada, então o risco original não existe. Quem audita o T-05 vai ver que o non-regression check confirmou que `commit-task.sh` opera idêntico dentro e fora de worktree.

### Escopo trancado em duas superfícies só

Decisão deliberada de não tocar `hspec-new-task`, `hspec-grill`, `hspec-create-plan`, `hspec-audit`, `hspec-ship` nem `commit-task.sh`. Toda a mudança caiu em `hspec-implement-plan/SKILL.md` (Step 2 reescrito) e num novo `worktree-helpers.sh` com 8 primitivas (complexity signal, overlap check, submodule check, cherry-pick, cleanup, runtime capability). T-05 foi um audit dedicado de não-regressão confirmando que o blast radius ficou exatamente onde a gente travou.

**Se perguntarem:** se vier "por que não aproveitou pra mexer no `hspec_common.sh`?", o helper ficou separado de propósito — `worktree-helpers.sh` carrega só quando o caminho worktree é exercitado, e mantém `hspec_common.sh` enxuto pra quem não usa. Reversão fica trivial se a gente quiser desligar a feature: tira o toggle e o arquivo.

## Ficou em aberto

- **Pipeline nunca foi exercitado end-to-end.** Essa própria task rodou bootstrap-sequential (sem worktree), porque a feature não existia ainda no momento da execução. Tá documentado como pre-condition no SKILL.md, mas o primeiro real `Agent(isolation="worktree")` vai acontecer na próxima task hspec que cair em `max_wave_width >= 2`. Se algo der errado no contrato com a harness, vai aparecer ali.

- **Layout `~/.hspec/worktrees/<owner>/<repo>/...` do intent original não foi entregue.** Trade aceito no grill em troca da harness gerenciar path, mas o item literal do TASK.md não tem código por trás. Se vier review perguntando "cadê o `$HOME`?", a resposta é decisão #4 do grill — e a gente pode reabrir essa conversa numa task futura se a harness algum dia expor configuração de root path.

- **Texto exato das `AskUserQuestion` de re-entrada e cherry-pick fail.** Foi consolidado no SKILL.md a partir de rascunhos do grill, mas só vai amadurecer com uso real — primeira rodada com worktree de verdade pode revelar que o tom precisa ajustar.

## O agente decidiu sozinho

- **Testes em `test_*.sh` em vez de `*.bats`.** O plano nomeava arquivos em `plugins/engineering/scripts/tests/*.bats`, mas o repo não tem dependência bats e todos os testes existentes seguem padrão `test_*.sh` direto em `plugins/engineering/scripts/`. O agente fez o swap e registrou como deviation minor (decisão #10). Cobertura é equivalente, não introduz dependência nova. Se vier "por que não bats?", a resposta honesta é que seguir convenção do repo > seguir nome literal do plano quando o ganho é zero.
