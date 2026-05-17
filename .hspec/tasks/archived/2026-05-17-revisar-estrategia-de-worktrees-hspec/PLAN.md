---
plan_id: 2026-05-17-revisar-estrategia-de-worktrees-hspec
task_slug: 2026-05-17-revisar-estrategia-de-worktrees-hspec
mode: single-phase
generated: 2026-05-17
iteration: 1
---

# PLAN: Revisar estratégia de worktrees do hspec (merge-back via merge --no-ff + pre-merge rebase + guards GSD)

## Tasks

<task id="T-01">
  <name>Substituir cherry-pick por merge --no-ff no worktree-helpers.sh</name>
  <description><![CDATA[
Reverter a decisão #6 da task arquivada 2026-05-16: trocar o mecanismo de merge-back em `plugins/engineering/scripts/worktree-helpers.sh`.

Mudanças:
- Renomear (ou substituir) a função `cherry_pick_worktree_branch` por `merge_worktree_branch`. Manter um shim com o nome antigo apenas se algum outro script do plugin invocar pelo nome legado; caso contrário, remover.
- Nova implementação: executar `git merge --no-ff --no-edit <branch>` a partir do target branch do orquestrador, com mensagem de commit padronizada (ex.: `Merge hspec task <slug> into <target>`).
- Detectar saída não-zero do merge e devolver código distinto para o caller (ex.: 10 = merge conflict no orquestrador) distinto do código de erro genérico, para que `hspec-implement-plan` possa diferenciar.
- A função NÃO deve tentar `git merge --abort` automaticamente em conflito — deixa o estado para inspeção (consistente com decisão #7: abort wave + preservar artefatos).
- `cleanup_worktree_silent` permanece e SÓ é chamada após merge OK (sem mudança na função, mas o caller em SKILL.md muda).
- `detect_intra_wave_overlap` e `compute_submodule_paths` permanecem intactos (decisões #3 e #5).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/worktree-helpers.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -n 'git merge --no-ff --no-edit' plugins/engineering/scripts/worktree-helpers.sh` retorna ao menos uma linha.
    - `grep -n 'cherry-pick' plugins/engineering/scripts/worktree-helpers.sh` não retorna usos do mecanismo legado (pode aparecer apenas em comentário histórico explícito ou ser totalmente ausente).
    - `grep -nE 'merge_worktree_branch\(\)|merge_worktree_branch\s*\(' plugins/engineering/scripts/worktree-helpers.sh` retorna a definição da nova função.
    - `bash -n plugins/engineering/scripts/worktree-helpers.sh` passa (syntax check).
  </verification_criteria>
</task>

<task id="T-02">
  <name>Adicionar higiene per-worktree (gc.auto=0 e proibir stash) no spawn</name>
  <description><![CDATA[
Implementa guard (g) da decisão #4: higiene per-worktree.

Adicionar em `worktree-helpers.sh`, no helper que cria/spawna o worktree (a função existente que executa `git worktree add` — identificá-la por leitura do arquivo):
- Logo após `git worktree add`, rodar `git -C <worktree-path> config --local gc.auto 0` para desligar GC dentro daquele worktree (escopo per-worktree, NÃO global — restrição explícita da seção 3 do FINDINGS).
- Não é necessário env var: o `config --local` fica gravado apenas em `.git/worktrees/<id>/config` e some quando o worktree é removido. Auditável via `git -C <wt> config --local --get gc.auto`.
- Documentar (comentário inline na função) que `git stash` é proibido dentro do executor porque o reflog do stash é compartilhado entre worktrees (pegadinha sinalizada pela web research e pelo FINDINGS). A proibição efetiva fica no prompt skeleton do executor (T-06).
- Documentar (comentário inline) que cleanup deve usar `git worktree remove` (já é o caso via `cleanup_worktree_silent`); nunca `rm -rf` do diretório, pois deixa entries órfãs em `.git/worktrees/`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/worktree-helpers.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -n 'config --local gc.auto 0' plugins/engineering/scripts/worktree-helpers.sh` retorna a linha que aplica o setting.
    - `grep -in 'stash' plugins/engineering/scripts/worktree-helpers.sh` retorna ao menos um comentário documentando a proibição.
    - `bash -n plugins/engineering/scripts/worktree-helpers.sh` passa.
  </verification_criteria>
</task>

<task id="T-03">
  <name>Adicionar pre-merge guards (block-on-deletions, bulk-delete revert, drift check) em worktree-helpers.sh</name>
  <description><![CDATA[
Implementa guards (a), (b) e (d) da decisão #4 como funções utilitárias em `worktree-helpers.sh` invocadas pelo orquestrador antes/depois do merge.

Funções novas:
- `assert_no_unexpected_deletions <worktree-path> <target-branch>`: compara `git diff --name-status <target>..<branch>` e bloqueia (exit não-zero) se houver linhas começando com `D` que não estejam declaradas em `files_to_touch` da task. Implementação inicial: bloquear QUALQUER deleção (conservador); refinar para cruzar com files_to_touch só se trivial. Documentar via comentário inline qual variante foi escolhida.
- `revert_bulk_deletions_if_threshold <merge-commit-sha> <threshold> <allow_env_var_name>`: após merge OK, contar arquivos com status `D` no merge commit; se >= threshold E a env var `${allow_env_var_name}` não estiver setada (ex: `HSPEC_ALLOW_BULK_DELETE=1`), executar `git revert --no-edit -m 1 <merge-commit-sha>` e retornar código distinto sinalizando "bulk-delete revertido".
- `assert_orchestrator_branch <expected-branch>`: lê o branch atual via `git rev-parse --abbrev-ref HEAD` no cwd do orquestrador e aborta se diferente de `<expected-branch>`. Equivalente ao drift check do GSD (#3174).

Threshold default e nome da env var (item aberto seção 3 FINDINGS): copiar literalmente do GSD para minimizar surpresa — threshold=5, env var=`HSPEC_ALLOW_BULK_DELETE` (renomeado de `ALLOW_BULK_DELETE` para namespace hspec, evitando colisão se usuário roda GSD e hspec no mesmo repo). Documentar a escolha em comentário no topo da função.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/worktree-helpers.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -nE 'assert_no_unexpected_deletions\s*\(\)' plugins/engineering/scripts/worktree-helpers.sh` retorna definição.
    - `grep -nE 'revert_bulk_deletions_if_threshold\s*\(\)' plugins/engineering/scripts/worktree-helpers.sh` retorna definição.
    - `grep -nE 'assert_orchestrator_branch\s*\(\)' plugins/engineering/scripts/worktree-helpers.sh` retorna definição.
    - `grep -n 'HSPEC_ALLOW_BULK_DELETE' plugins/engineering/scripts/worktree-helpers.sh` retorna a referência à env var.
    - `bash -n plugins/engineering/scripts/worktree-helpers.sh` passa.
  </verification_criteria>
</task>

<task id="T-04">
  <name>Adicionar stage `rebased` em hspec-state.sh:upsert-worktree</name>
  <description><![CDATA[
Estender a máquina de estados do worktree em `plugins/engineering/scripts/hspec-state.sh` (função `upsert-worktree` ou equivalente). Introduzir o stage `rebased` entre `committed` e `merged`:

Sequência canônica do stage do worktree (após esta task):
1. `spawned` — worktree criado, executor disparado.
2. `committed` — executor commitou suas mudanças no branch da task dentro do worktree.
3. `rebased` — executor rodou `git fetch && git rebase <target>` com sucesso dentro do worktree (sem conflito).
4. `merged` — orquestrador rodou `merge --no-ff --no-edit` no target branch com sucesso.
5. `removed` — `git worktree remove` executado com sucesso.

Validar transições permitidas (rejeitar saltos: ex. `spawned -> merged` direto). Conflito no rebase NÃO transiciona — fica em `committed` com um campo `rebase_conflict_report_path` apontando para o arquivo gerado pelo executor (T-05).

Adicionar campo `rebase_conflict_report_path` (string, opcional, default null) ao schema do registro de worktree dentro do state.json — preservar todos os campos existentes.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE '\brebased\b' plugins/engineering/scripts/hspec-state.sh` retorna referências ao novo stage.
    - `grep -n 'rebase_conflict_report_path' plugins/engineering/scripts/hspec-state.sh` retorna a referência ao novo campo.
    - `bash -n plugins/engineering/scripts/hspec-state.sh` passa.
    - Inspeção manual: a função de transição rejeita `spawned -> merged` direto (documentado em comentário ou validado em código).
  </verification_criteria>
</task>

<task id="T-05">
  <name>Definir formato do reporte estruturado de conflito de rebase do executor</name>
  <description><![CDATA[
Resolve o item aberto da seção 3 FINDINGS sobre "Formato exato do reporte estruturado de conflito".

Decisão (planner): JSON em arquivo dedicado dentro do worktree, em path canônico `<worktree-root>/.hspec-rebase-conflict.json`. Justificativa: (a) Agent(isolation="worktree") já entrega o worktree-root no output, então o orquestrador acha o arquivo determinísticamente; (b) stdout estruturado polui logs e é frágil a quebra de linha; (c) state.json é do orquestrador (single-writer, guard c), executor não deve escrever lá.

Schema do arquivo (documentar em `plugins/engineering/skills/hspec-implement-plan/SKILL.md` na seção do executor):

```
{
  "schema_version": 1,
  "task_slug": "<slug>",
  "branch": "<task-branch>",
  "target_branch": "<orchestrator-target>",
  "rebase_failed_at": "<ISO-8601>",
  "conflicting_files": ["path/a", "path/b"],
  "hunks": [
    {"file": "path/a", "diff": "<git diff output for the file with conflict markers>"}
  ],
  "git_status_porcelain": "<output of git status --porcelain at failure>"
}
```

Tarefa concreta: criar o documento de referência `plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md` descrevendo:
- Path canônico do arquivo.
- Schema acima (literal).
- Quem escreve (executor) e quem lê (orquestrador).
- Sinal de "rebase falhou": existência do arquivo + state stage não avança para `rebased` (T-04).
- Que o executor NÃO faz `git rebase --abort` antes de sair — deixa o worktree em estado "rebasing in progress" para inspeção humana (alinhado com decisão #7).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - Arquivo `plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md` existe.
    - `grep -n '.hspec-rebase-conflict.json' plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md` retorna o path canônico.
    - `grep -n 'schema_version' plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md` retorna o campo do schema.
    - Inspeção manual: documento cobre escritor (executor), leitor (orquestrador), sinal de falha e ausência de --abort automático.
  </verification_criteria>
</task>

<task id="T-06">
  <name>Reescrever hspec-implement-plan/SKILL.md em torno de merge --no-ff + pre-merge rebase</name>
  <description><![CDATA[
Reescrever as seções `Step 2.4 — Commit + cherry-pick merge-back`, `Cherry-pick merge-back (orchestrator)` (L284-302), `Step 2.5 — Legacy sequential-on-main lane` e `Executor subagent prompt skeleton` (L320+) em `plugins/engineering/skills/hspec-implement-plan/SKILL.md`.

Mudanças concretas:

1. Renomear `Step 2.4` para `Step 2.4 — Commit + pre-merge rebase + merge-back`. Substituir descrição de cherry-pick por:
   - Executor commita seu trabalho no branch da task.
   - Executor roda `git fetch origin` + `git rebase <target-branch>` dentro do worktree.
   - Se rebase OK: executor sinaliza `rebased` e termina.
   - Se rebase falha: executor escreve `.hspec-rebase-conflict.json` (ver `rebase-conflict-report.md`), NÃO roda `git rebase --abort`, e sinaliza falha.
   - Orquestrador: ao ler resultado, se houver `.hspec-rebase-conflict.json`, aplica política de aborto da decisão #7 (T-08).
   - Se rebase OK: orquestrador roda `assert_orchestrator_branch`, `assert_no_unexpected_deletions`, `git merge --no-ff --no-edit`, depois `revert_bulk_deletions_if_threshold`, depois `cleanup_worktree_silent`.

2. Reescrever `Cherry-pick merge-back (orchestrator)` para `Merge-back (orchestrator)` documentando exatamente a sequência de guards (T-03) e o uso de `merge_worktree_branch` (T-01).

3. Em `Executor subagent prompt skeleton`:
   - Adicionar passo obrigatório de pre-merge rebase com instrução literal (comando `git fetch && git rebase <target>`).
   - Proibir explicitamente `git stash` e `git reset --hard` dentro do worktree.
   - Especificar que conflito de rebase → escrever JSON estruturado em `<worktree-root>/.hspec-rebase-conflict.json` conforme schema (referenciar `rebase-conflict-report.md`).
   - Cross-reference para `worktree-path-safety.md` (T-07).

4. Em `Step 2.5 — Legacy sequential-on-main lane`: manter, mas atualizar para usar `git merge --no-ff --no-edit` em vez de cherry-pick também (consistência forward-only — decisão #6 sem toggle).

5. Adicionar nota explícita no topo da seção 2 que esta task reverte a decisão #6 da task arquivada 2026-05-16-add-worktree-support-to-hspec (cross-reference auditável — decisão #6 desta task).

6. Documentar `wave contract estrito` (guard f, decisão #4): wave N totalmente merged+removed antes de iniciar wave N+1, sem cross-wave parallel. Pode ser uma subseção curta sob `Wave dispatching`.

7. Documentar `single-writer do orquestrador` (guard c, decisão #4): listar literalmente quais arquivos só o orquestrador escreve. Travado: `IMPLEMENTATION.md`, `state.json` por task. Item aberto da seção 3 FINDINGS — confirmar lendo o próprio SKILL.md. Resolução do planner: incluir adicionalmente `decisions.json` e qualquer `PLAN.md` de fases multi-phase como single-writer. Executor pode ler todos mas NUNCA escreve.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-03,T-05</depends_on>
  <verification_criteria>
    - `grep -n 'merge --no-ff --no-edit' plugins/engineering/skills/hspec-implement-plan/SKILL.md` retorna ao menos uma ocorrência.
    - `grep -in 'cherry-pick' plugins/engineering/skills/hspec-implement-plan/SKILL.md` não retorna o mecanismo como ativo (apenas em nota histórica/cross-reference, se houver).
    - `grep -n 'pre-merge rebase' plugins/engineering/skills/hspec-implement-plan/SKILL.md` retorna a nova etapa documentada.
    - `grep -n '.hspec-rebase-conflict.json' plugins/engineering/skills/hspec-implement-plan/SKILL.md` retorna o path canônico no prompt do executor.
    - `grep -n 'wave contract' plugins/engineering/skills/hspec-implement-plan/SKILL.md` retorna a subseção do guard (f).
    - `grep -n '2026-05-16-add-worktree-support-to-hspec' plugins/engineering/skills/hspec-implement-plan/SKILL.md` retorna o cross-reference de reversão.
    - Inspeção manual: lista de single-writer inclui IMPLEMENTATION.md, state.json, decisions.json e PLAN.md.
  </verification_criteria>
</task>

<task id="T-07">
  <name>Atualizar worktree-path-safety.md com seção de pre-merge rebase + reporte estruturado</name>
  <description><![CDATA[
Atualizar `~/.claude/get-shit-done/references/worktree-path-safety.md` (path absoluto: `/Users/henrique.souzapx.center/.claude/get-shit-done/references/worktree-path-safety.md`).

Restrição da seção 3 FINDINGS: não quebrar as três checagens existentes (HEAD assertion, cwd-drift, branch namespace). Adicionar uma nova seção dedicada (sem reordenar as existentes) intitulada algo como `Pre-merge rebase (hspec)` que documenta:

- Por que o executor faz pre-merge rebase (decisão #2 desta task; cross-ref ao FINDINGS).
- Sequência exata: `git fetch origin <target>` + `git rebase origin/<target>` dentro do worktree.
- Conflito → escrever `.hspec-rebase-conflict.json` no root do worktree (schema em `rebase-conflict-report.md`); NÃO rodar `git rebase --abort`; sair com código não-zero.
- Sucesso → transição de stage para `rebased` no state (referência a T-04).
- Proibições reforçadas: `git stash`, `git reset --hard`, `rm -rf` do worktree.

Nota: este arquivo vive no diretório do GSD (`~/.claude/`) mas é referenciado pelo executor prompt do hspec — preservar a natureza de "referência compartilhada" no comentário de topo da nova seção.
  ]]></description>
  <files_to_touch>
    - /Users/henrique.souzapx.center/.claude/get-shit-done/references/worktree-path-safety.md
  </files_to_touch>
  <depends_on>T-05</depends_on>
  <verification_criteria>
    - `grep -n 'Pre-merge rebase' /Users/henrique.souzapx.center/.claude/get-shit-done/references/worktree-path-safety.md` retorna a nova seção.
    - `grep -n '.hspec-rebase-conflict.json' /Users/henrique.souzapx.center/.claude/get-shit-done/references/worktree-path-safety.md` retorna o path canônico.
    - Inspeção manual: as três checagens originais (HEAD assertion, cwd-drift, branch namespace) ainda existem inalteradas.
  </verification_criteria>
  <notes><![CDATA[
Item flag-para-usuário: o arquivo vive em `~/.claude/` (fora do repo do plugin). A edição é compatível com o escopo (decisão #5 lista explicitamente este arquivo como IN) mas o executor deve confirmar que tem permissão de escrita — se não tiver, escalar ao usuário antes de proceder.
  ]]></notes>
</task>

<task id="T-08">
  <name>Implementar política de abort-wave do orquestrador no consumo do reporte de conflito</name>
  <description><![CDATA[
No fluxo do orquestrador (em `plugins/engineering/skills/hspec-implement-plan/SKILL.md` — instrução prosaica que o agente Claude segue — e nos helpers correspondentes em `worktree-helpers.sh` se houver função utilitária equivalente), implementar a política da decisão #7:

- Ao terminar cada subagent executor, o orquestrador verifica existência de `<worktree-root>/.hspec-rebase-conflict.json`.
- Se existir:
  1. Encerrar a wave imediatamente (não dispatch das tasks restantes).
  2. NÃO rodar `cleanup_worktree_silent` em nenhum dos worktrees da wave — preserva forensics.
  3. Emitir para o usuário: o conteúdo do JSON (resumo legível) + a string literal de cleanup manual via `print_manual_cleanup_cmd` (função existente — confirmar lendo `worktree-helpers.sh`; se não existir com esse nome exato, criar uma função `print_manual_cleanup_cmd <worktree-path>...` que imprime os comandos `git worktree remove --force` para cada worktree preservado).
  4. Marcar a task no state como `blocked_on_rebase_conflict` (novo valor) com o `rebase_conflict_report_path` apontando para o JSON.
- Nada de downgrade automático nem re-dispatch com hint (decisão #7 rejeita explicitamente — opções β e γ).

Adicionar (ou confirmar e estender) `print_manual_cleanup_cmd` em `worktree-helpers.sh`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/scripts/worktree-helpers.sh
    - plugins/engineering/scripts/hspec-state.sh
  </files_to_touch>
  <depends_on>T-03,T-04,T-05,T-06</depends_on>
  <verification_criteria>
    - `grep -n 'print_manual_cleanup_cmd' plugins/engineering/scripts/worktree-helpers.sh` retorna a função.
    - `grep -n 'blocked_on_rebase_conflict' plugins/engineering/scripts/hspec-state.sh` retorna o novo valor de stage/status.
    - `grep -n 'abort wave' plugins/engineering/skills/hspec-implement-plan/SKILL.md` (case-insensitive) retorna a documentação da política.
    - `bash -n plugins/engineering/scripts/worktree-helpers.sh` e `bash -n plugins/engineering/scripts/hspec-state.sh` passam.
  </verification_criteria>
</task>

<task id="T-09">
  <name>Estender test_worktree_helpers.sh cobrindo merge --no-ff e guards</name>
  <description><![CDATA[
Adicionar casos de teste em `plugins/engineering/scripts/test_worktree_helpers.sh`:

1. `merge_worktree_branch` em cenário happy-path: dois commits em branches separados, sem overlap, merge --no-ff produz commit de merge com dois pais.
2. `merge_worktree_branch` em cenário de conflito: orquestrador detecta exit code distinto (10 conforme T-01), repo fica em estado conflicting (não fez --abort automático).
3. `assert_no_unexpected_deletions`: bloqueia quando branch deleta arquivo não declarado.
4. `revert_bulk_deletions_if_threshold`: com threshold=5 e merge que deleta 6 arquivos, sem `HSPEC_ALLOW_BULK_DELETE=1`, gera revert commit. Com a env setada, não reverte.
5. `assert_orchestrator_branch`: bloqueia quando branch atual difere do esperado.
6. Higiene per-worktree: após spawn, `git -C <wt> config --local --get gc.auto` retorna `0`.
7. `print_manual_cleanup_cmd`: produz comando contendo `git worktree remove` para cada path passado.

Manter compatibilidade com o runner existente do arquivo (mesmas convenções de helpers de setup/teardown).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/test_worktree_helpers.sh
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-08</depends_on>
  <verification_criteria>
    - `bash plugins/engineering/scripts/test_worktree_helpers.sh` executa e todos os casos novos passam (exit 0).
    - `grep -nE 'merge_worktree_branch|assert_no_unexpected_deletions|revert_bulk_deletions_if_threshold|assert_orchestrator_branch|print_manual_cleanup_cmd' plugins/engineering/scripts/test_worktree_helpers.sh` retorna múltiplas linhas (uma por função coberta).
    - `grep -n 'HSPEC_ALLOW_BULK_DELETE' plugins/engineering/scripts/test_worktree_helpers.sh` retorna o teste do toggle.
  </verification_criteria>
</task>

<task id="T-10">
  <name>Estender test_commit_task_in_worktree.sh cobrindo pre-merge rebase e conflito estruturado</name>
  <description><![CDATA[
Adicionar casos em `plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh`:

1. Happy-path: executor commit + `git fetch && git rebase <target>` sem conflito → state transiciona `committed -> rebased`; nenhum arquivo `.hspec-rebase-conflict.json` é criado.
2. Conflito de rebase: simular target avançou com mudança incompatível na mesma linha; rebase falha; teste valida:
   - `.hspec-rebase-conflict.json` existe no root do worktree.
   - Schema do JSON conforme `rebase-conflict-report.md` (campos `schema_version`, `task_slug`, `branch`, `target_branch`, `conflicting_files`, `hunks`, `git_status_porcelain`).
   - Worktree NÃO sofreu `git rebase --abort` (estado ainda é "rebasing in progress" — `test -d <wt>/.git/rebase-merge` ou similar).
   - State da task ficou em `committed` (não avançou para `rebased`) e tem `rebase_conflict_report_path` populado.
3. Sequência completa orquestrador happy-path: após rebase OK, orquestrador roda `merge --no-ff --no-edit`, `cleanup_worktree_silent`, e o worktree desaparece (`git worktree list` não inclui o path).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh
  </files_to_touch>
  <depends_on>T-01,T-04,T-05,T-06,T-08</depends_on>
  <verification_criteria>
    - `bash plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` executa e os novos casos passam (exit 0).
    - `grep -n '.hspec-rebase-conflict.json' plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` retorna pelo menos uma asserção.
    - `grep -nE 'schema_version|conflicting_files' plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` retorna a validação de schema.
    - `grep -n 'merge --no-ff' plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` retorna o caso happy-path do orquestrador.
  </verification_criteria>
</task>
