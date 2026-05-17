---
plan_id: 2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au
task_slug: 2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au
mode: single-plan
generated: 2026-05-17
iteration: 2
---

# PLAN: evitar state.json sujo apos transicao em hspec-audit/ship

## Summary

Reordenar os SKILL.md dos stages com commit terminal para que a transicao de estado (`hspec-state.sh transition --to <next>`) rode ANTES do `commit-task.sh`, com `git add` explicito do per-task `state.json`, de modo que o commit do stage absorva atomicamente a mutacao. Tratamento especial em `hspec-audit` Step 5 (archive) para staged-add do per-task `state.json` apos o `git mv`, absorvendo a dirt herdada de `hspec-ship` (que permanece sem commit por D2). Plano respeita D1, D2, D3 e mantem `assert-clean-tree.sh` intacto.

## Cobertura do standalone hspec-archive (FINDINGS open-for-planner item 2 / D3)

O planner inspecionou `plugins/engineering/commands/hspec-archive.md` e `plugins/engineering/scripts/archive-task.sh`. Conclusao: o caminho standalone EXISTE, porem **nao realiza commit git**. `archive-task.sh` faz um `mv` de sistema de arquivos comum (linha 100, NAO `git mv`), atualiza `.hspec/state.json` via `jq` direto no working tree, e termina. O orquestrador `hspec-archive.md` chama apenas o script — nao executa `commit-task.sh` nem `assert-clean-tree.sh`. Portanto D3 (git add explicito do per-task state.json apos rename, para que seja absorvido pelo commit terminal) **nao se aplica mecanicamente ao standalone**: nao ha commit terminal para absorver nada. A dirt deixada pelo standalone (per-task state.json movido com modificacoes unstaged + root state.json mutado) e tratada pelo proximo skill com commit terminal (tipicamente nao ha um, ja que archive standalone e geralmente terminal de fluxo). T-08 abaixo torna esta conclusao explicita no proprio `hspec-archive.md` como nota de auditoria, para que uma futura adicao de commit terminal ao standalone obrigue tambem a aplicacao de D3.

## Tasks

<task id="T-01">
  <name>Reordenar hspec-audit Step 3: transition antes do commit + stage do state.json</name>
  <description><![CDATA[
Em `plugins/engineering/skills/hspec-audit/SKILL.md`, Step 3 (audit commit), a sequencia atual e: compor subject -> body -> `commit-task.sh --stage audit` -> `assert-clean-tree.sh` -> `git rev-parse HEAD` -> `hspec-state.sh transition --to audited`. Conforme D1, reordenar para: compor subject -> body -> `hspec-state.sh transition --to audited` -> `git add .hspec/tasks/<slug>/state.json` -> `commit-task.sh --stage audit` -> `git rev-parse HEAD` (captura AUDIT_SHA) -> `assert-clean-tree.sh` como passo verdadeiramente final do Step 3. O commit do audit passa a absorver a transicao de status no mesmo objeto git, eliminando a dirt residual que faz `assert-clean-tree` falhar mais tarde. Atualizar tambem os snippets de exemplo e a Hard rule #8 se a redacao implicar a ordem antiga.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Em hspec-audit/SKILL.md Step 3, a linha que invoca `hspec-state.sh transition --to audited` aparece ANTES da linha que invoca `commit-task.sh --stage audit` (verificar via `grep -n` por linha numerica crescente).]]>
    - <![CDATA[Step 3 contem instrucao explicita `git add .hspec/tasks/<slug>/state.json` (ou equivalente com ${SLUG}) entre a transicao e o `commit-task.sh`.]]>
    - <![CDATA[`assert-clean-tree.sh` no Step 3 aparece DEPOIS de `commit-task.sh` e DEPOIS da captura do AUDIT_SHA, como passo final do step.]]>
    - <![CDATA[Hard rule #8 continua exigindo `assert-clean-tree.sh` apos o commit do audit, sem mencionar ordem revogada.]]>
  </verification_criteria>
  <notes><![CDATA[D1 (decisions.json). Cuidado: o Step 3 atualmente tem dois itens numerados como "3." (bug pre-existente de numeracao). Renumerar pode ser tentador mas e fora de escopo; manter foco no reorder.]]></notes>
</task>

<task id="T-02">
  <name>Reforcar hspec-audit Step 5 (archive): git add explicito do per-task state.json</name>
  <description><![CDATA[
Em `plugins/engineering/skills/hspec-audit/SKILL.md` Step 5, sub-passo B.3, apos `git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}` e o edit de `.hspec/state.json` (root, active_task=null), adicionar uma linha EXPLICITA: `git add .hspec/tasks/archived/${SLUG}/state.json`. Justificativa: o per-task `state.json` pode estar dirty desde `hspec-ship` (D2 deixa ship sem commit proprio), e `git mv` preserva modificacoes unstaged como dirt no novo path. Sem o `git add` explicito, o archive commit (B.5) nao absorve a dirt herdada e o `assert-clean-tree.sh` final (B.6) falha. Atualizar tambem o snippet de codigo de B.3 e a prosa imediatamente apos para citar D3 como motivacao.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[B.3 contem a linha literal `git add .hspec/tasks/archived/${SLUG}/state.json` (ou variante semanticamente equivalente que stage o per-task state.json apos o `git mv`).]]>
    - <![CDATA[A prosa de B.3 ou B.4 explica que a operacao absorve dirt herdada de ship (mencao a ship/shipped/D3 ou `set-ship-fields`).]]>
    - <![CDATA[Anti-pattern existente sobre invocar commit-task.sh para o archive stage sem --slug permanece; nenhum anti-pattern e removido por engano.]]>
    - <![CDATA[B.6 ainda exige `assert-clean-tree.sh` como passo final.]]>
  </verification_criteria>
  <notes><![CDATA[D3. Nao usar `git add -A` (rejeitado em alternativas de D3 por arrastar lixo).]]></notes>
</task>

<task id="T-03">
  <name>Reordenar hspec-grill Step 4: transition antes do commit + stage do state.json</name>
  <description><![CDATA[
Em `plugins/engineering/skills/hspec-grill/SKILL.md`, a transicao `hspec-state.sh transition --to grilled` ocorre no fim do Step 2 (linhas ~43-47), ANTES do commit (Step 4). Isso significa que o `state.json` ja esta modificado quando o `commit-task.sh --stage grill` roda (Step 4.3), mas NAO ha instrucao explicita de `git add` para o per-task `state.json` — o stage depende de o `commit-task.sh` arrastar a mutacao via `git add -A` interno (se houver) ou da mutacao ja estar staged. Por uniformidade com D1, adicionar no inicio do Step 4 (antes de Step 4.3) uma instrucao explicita: `git add .hspec/tasks/<slug>/state.json` para garantir que o per-task state.json entre no commit do grill. Nao alterar a ordem ja correta (transition antes do commit) — apenas tornar o staging explicito.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Step 4 de hspec-grill/SKILL.md contem instrucao explicita `git add .hspec/tasks/<slug>/state.json` (ou equivalente) ANTES da invocacao de `commit-task.sh --stage grill`.]]>
    - <![CDATA[A ordem transition (Step 2) -> git add state.json -> commit-task.sh -> assert-clean-tree.sh permanece preservada e visivel via grep linear.]]>
    - <![CDATA[Nenhuma mencao de transicao APOS `assert-clean-tree.sh` (regressao D1) foi introduzida.]]>
  </verification_criteria>
  <notes><![CDATA[D1 por uniformidade. Confirma "Open for planner" item 1 da FINDINGS: grill ja segue D1, falta apenas o staging explicito.]]></notes>
</task>

<task id="T-04">
  <name>Reforcar hspec-create-plan Step 3/4: stage do state.json no commit do plan</name>
  <description><![CDATA[
Em `plugins/engineering/skills/hspec-create-plan/SKILL.md`, o commit do plan acontece no Step 3 e a transicao `--to planned` no Step 4 (linha ~304), ou seja, a transicao corre DEPOIS do `assert-clean-tree.sh` do Step 3 — exatamente o anti-padrao que D1 proibe. Reordenar: dentro do Step 3 (single-plan, sub-passo 3) e dentro do Step 3 multi-phase (apos cada phase plan PASS), executar `hspec-state.sh transition --to planned` ANTES do `commit-task.sh --stage plan` SOMENTE no ponto onde for a transicao definitiva (single-plan: imediatamente antes do unico commit; multi-phase: imediatamente antes do commit do ULTIMO phase plan que fecha o conjunto, mantendo os commits intermediarios sem transicao). Adicionar `git add .hspec/tasks/<slug>/state.json` antes do `commit-task.sh` no ponto em que a transicao ocorre. Ajustar Step 4 para que ele apenas valide o estado `planned` ja alcancado, em vez de transicionar.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[A instrucao `hspec-state.sh transition --to planned` aparece ANTES (linha numerica menor) do `commit-task.sh --stage plan` correspondente em hspec-create-plan/SKILL.md, tanto no caminho single-plan quanto no commit final do caminho multi-phase.]]>
    - <![CDATA[`git add .hspec/tasks/<slug>/state.json` aparece entre o transition e o commit-task.sh no caminho single-plan.]]>
    - <![CDATA[`assert-clean-tree.sh` continua sendo o passo apos cada commit; nenhuma transicao de estado aparece DEPOIS de um assert-clean-tree.sh.]]>
    - <![CDATA[Step 4 (Conclusion) nao reintroduz uma transicao `--to planned` que ja foi feita no Step 3.]]>
  </verification_criteria>
  <notes><![CDATA[D1. Atencao a multi-phase: cada phase commit intermediario NAO transiciona (estado segue `planning`); apenas o ultimo commit, antes da conclusao, faz a transicao para `planned`.]]></notes>
</task>

<task id="T-05">
  <name>Reforcar hspec-implement-plan Step 3: transition antes do commit final + stage do state.json</name>
  <description><![CDATA[
Em `plugins/engineering/skills/hspec-implement-plan/SKILL.md`, a transicao `--to implemented` ocorre no Step 3 (linhas ~366-368) DEPOIS de todos os per-task commits e DEPOIS do `IMPLEMENTATION.md` ser escrito. Nao ha commit terminal proprio para `IMPLEMENTATION.md` + transicao no fluxo atual (cada task commita o seu pedaco). Por D1, isso significa que `IMPLEMENTATION.md` + mutacao de `state.json` para `implemented` precisam ser absorvidos por um commit. Opcao escolhida (alinhada com FINDINGS scope-out de tocar `commit-task.sh`): adicionar no Step 3 da skill um commit-task.sh com `--stage implement-plan` dedicado para `IMPLEMENTATION.md`, executando NA ORDEM: escrever IMPLEMENTATION.md -> `hspec-state.sh transition --to implemented` -> `git add .hspec/tasks/<slug>/IMPLEMENTATION.md .hspec/tasks/<slug>/state.json` -> `commit-task.sh --stage implement-plan --subject ... --body-file ...` -> `assert-clean-tree.sh`. Documentar que este e o commit terminal do stage implement-plan (analogo ao audit commit de hspec-audit Step 3).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[Em hspec-implement-plan/SKILL.md Step 3, `hspec-state.sh transition --to implemented` aparece ANTES de um `commit-task.sh` que stage `IMPLEMENTATION.md` + state.json.]]>
    - <![CDATA[Existe instrucao explicita de `git add` para `IMPLEMENTATION.md` E `.hspec/tasks/<slug>/state.json` antes desse commit-task.sh.]]>
    - <![CDATA[`assert-clean-tree.sh` aparece como passo final do Step 3.]]>
    - <![CDATA[Hard rule sobre "no wave-summary commit" continua valida — o novo commit terminal e sobre IMPLEMENTATION.md + transicao, nao um wave-summary; o body NAO deve conter uma secao H2 Wave summary.]]>
  </verification_criteria>
  <notes><![CDATA[D1 por uniformidade. Esta task ENTRA no escopo apesar de FINDINGS marcar implement-plan como "open for planner": o reorder e a mesma classe de D1 e exige a mesma correcao.]]></notes>
</task>

<task id="T-06">
  <name>Documentar gap consciente em hspec-ship (D2) com nota explicita</name>
  <description><![CDATA[
Em `plugins/engineering/skills/hspec-ship/SKILL.md`, apos o Step 10 (sub-passo 4 que invoca `transition --to shipped`), adicionar um bloco de prosa curta (1-3 linhas) declarando explicitamente que ship NAO possui commit terminal proprio por decisao consciente (D2 da task atual), que as mutacoes de `set-ship-fields` + `transition --to shipped` permanecem no working tree sem commit ate o proximo skill rodar, e que o archive commit (hspec-audit Step 5 / B.3) e responsavel por absorver essa dirt via `git add` explicito do per-task `state.json`. NAO adicionar `commit-task.sh` nem `assert-clean-tree.sh` — isso violaria D2. Apenas documentar o gap para auditoria futura e referenciar a contrapartida em hspec-audit (D3).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[hspec-ship/SKILL.md contem um bloco de prosa (proximo ao Step 10) com a string `D2` OU com explicacao explicita de que ship nao tem commit terminal e que archive absorve a dirt.]]>
    - <![CDATA[NAO foi adicionada nenhuma invocacao de `commit-task.sh` ou `assert-clean-tree.sh` em hspec-ship/SKILL.md (grep -c deve permanecer igual ao baseline pre-task ou 0).]]>
    - <![CDATA[A ordem de operacoes do Step 10 (set-ship-fields antes de transition --to shipped) permanece preservada.]]>
  </verification_criteria>
  <notes><![CDATA[D2. Documentacao-only; nenhum comportamento muda. Critico que esta task NAO transforme ship em stage com commit terminal.]]></notes>
</task>

<task id="T-07">
  <name>Verificacao integrada: simular dry-run mental da ordem em todos os skills</name>
  <description><![CDATA[
Apos T-01..T-06 e T-08 estarem implementadas, ler cada SKILL.md modificado e verificar manualmente (via grep linear) que a sequencia obrigatoria por D1 esta correta em cada stage com commit terminal: (1) artifact write -> (2) hspec-state.sh transition --to <next> -> (3) git add .hspec/tasks/<slug>/state.json (+ outros artefatos) -> (4) commit-task.sh --stage <stage> -> (5) assert-clean-tree.sh. Para hspec-audit Step 5/archive: (1) git mv -> (2) edit + git add do root state.json -> (3) git add do per-task state.json (D3) -> (4) commit-task.sh --stage archive --slug ${SLUG} -> (5) assert-clean-tree.sh. Para hspec-ship: confirmar que D2 esta documentado e que NENHUM commit terminal foi adicionado. Para hspec-archive standalone (command + script): confirmar que a nota de T-08 esta presente e que nenhum commit foi adicionado ao caminho standalone.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
    - plugins/engineering/skills/hspec-grill/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-ship/SKILL.md
    - plugins/engineering/commands/hspec-archive.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04,T-05,T-06,T-08</depends_on>
  <verification_criteria>
    - <![CDATA[Para cada SKILL.md de stage com commit terminal (audit, grill, create-plan, implement-plan), `grep -n 'transition --to' <skill>` e `grep -n 'commit-task.sh' <skill>` mostram que a primeira linha de transition para o status terminal do stage aparece com numero MENOR que a linha do commit-task.sh correspondente.]]>
    - <![CDATA[`grep -n 'assert-clean-tree.sh' <skill>` mostra que cada invocacao tem linha MAIOR que a linha do commit-task.sh que a precede no mesmo step.]]>
    - <![CDATA[Em hspec-ship/SKILL.md, `grep -c 'commit-task.sh' plugins/engineering/skills/hspec-ship/SKILL.md` retorna 0 (ship continua sem commit terminal proprio, D2).]]>
    - <![CDATA[Em hspec-archive.md, `grep -c 'commit-task.sh' plugins/engineering/commands/hspec-archive.md` retorna 0 (standalone continua sem commit terminal, ver T-08).]]>
    - <![CDATA[`plugins/engineering/scripts/assert-clean-tree.sh` NAO foi modificado: `git diff --name-only HEAD~ HEAD -- plugins/engineering/scripts/assert-clean-tree.sh` retorna vazio.]]>
  </verification_criteria>
  <notes><![CDATA[Gate consolidado. Se algum grep falhar, voltar a tarefa correspondente.]]></notes>
</task>

<task id="T-08">
  <name>Documentar em hspec-archive (standalone) por que D3 nao se aplica mecanicamente</name>
  <description><![CDATA[
Endereca FINDINGS open-for-planner item 2 e o trecho de D3 "e o equivalente em hspec-archive standalone se existir/quando existir". O planner confirmou que o standalone EXISTE como o par `plugins/engineering/commands/hspec-archive.md` + `plugins/engineering/scripts/archive-task.sh`. Inspecao do script revela que ele faz `mv` de filesystem comum (NAO `git mv`) na linha 100, edita `.hspec/state.json` via `jq` direto no working tree, e NUNCA invoca `git add`, `commit-task.sh` ou `assert-clean-tree.sh`. O orquestrador `hspec-archive.md` tambem nao realiza commit — apenas dispara o script e emite confirmacao ao usuario. Conclusao: D3 (git add explicito do per-task state.json para que seja absorvido pelo commit terminal do archive) NAO se aplica mecanicamente ao standalone porque NAO HA commit terminal no standalone. Acao concreta desta task: adicionar em `plugins/engineering/commands/hspec-archive.md` (secao Notes no fim do arquivo) um paragrafo curto explicitando: (1) o standalone nao comita; deixa o working tree dirty se a task arquivada tinha mutacoes unstaged; (2) o usuario deve commitar manualmente apos rodar o standalone, ou usar o caminho integrado via `hspec-audit` Step 5 (que SIM aplica D3); (3) referencia D3 da task atual como contrapartida quando/se um commit terminal for adicionado ao standalone no futuro — nesse caso, `git add .hspec/tasks/archived/<slug>/state.json` deve ser parte do commit. NAO adicionar `commit-task.sh` nem `assert-clean-tree.sh` ao standalone nesta task — isso expandiria escopo alem do que TASK.md autoriza. Apenas documentar.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-archive.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[hspec-archive.md contem um paragrafo (proximo ou dentro da secao `## Notes`) que cita D3 OU explica explicitamente que o standalone nao comita e portanto deixa eventual dirt no working tree para commit manual posterior.]]>
    - <![CDATA[`grep -c 'commit-task.sh' plugins/engineering/commands/hspec-archive.md` retorna 0 — nenhum commit terminal foi adicionado ao standalone.]]>
    - <![CDATA[`grep -c 'assert-clean-tree.sh' plugins/engineering/commands/hspec-archive.md` retorna 0 — nenhuma assercao de clean tree foi adicionada ao standalone.]]>
    - <![CDATA[`plugins/engineering/scripts/archive-task.sh` NAO foi modificado nesta task: `git diff --name-only HEAD -- plugins/engineering/scripts/archive-task.sh` retorna vazio.]]>
  </verification_criteria>
  <notes><![CDATA[Atende ao gap flagado pelo plan-alignment-judge na iter-1. Decisao explicita: opcao (b) do feedback do orquestrador — justificar por que D3 nao se aplica mecanicamente ao standalone, em vez de aplicar mudanca de codigo. Justificativa: o standalone nao comita; sem commit, `git add` seria no-op e adicionar commit expandiria escopo alem do declarado em TASK.md (`commit-task.sh` e `hspec-state.sh` sao out-of-scope, e por simetria adicionar um novo commit terminal em archive standalone tambem extrapola). A nota documental preserva a invariante D3 caso futura task estenda o standalone com commit.]]></notes>
</task>
