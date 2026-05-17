---
plan_id: 2026-05-16-add-worktree-support-to-hspec
task_slug: 2026-05-16-add-worktree-support-to-hspec
mode: single-plan
generated: 2026-05-16
iteration: 1
---

# PLAN: Add worktree support to hspec

## Summary

Adicionar isolamento via `Agent(isolation="worktree")` ao `hspec-implement-plan`, com
escolha calibrada por complexidade do plano (`max_wave_width >= 2`), safety nets
intra-wave (overlap de `files_to_touch`) e por-task (submódulos), merge-back via
`git cherry-pick` (não merge), rastreio de estado granular em
`.hspec/tasks/<slug>/state.json#implementation`, toggle `use_worktrees` em
`.hspec/config.json` (default `true`), fail-closed em runtime não-CC e cleanup
automático no caminho feliz com comando manual copiável no caminho de falha.
Escopo de edição trancado em `hspec-implement-plan/SKILL.md` + novo
`worktree-helpers.sh`; demais skills e `commit-task.sh` inalterados.

## Pre-conditions

- Esta task será implementada SEM worktree (bootstrap): a feature não existe na hora
  da execução. Documentado por design; nenhum tratamento especial necessário no plan.

## Tasks

<task id="T-01">
  <name>Estender hspec-state.sh com subcomando set-implementation</name>
  <description><![CDATA[
Adicionar suporte ao campo top-level "implementation" no state.json para rastrear worktrees em voo. O subcomando deve permitir escrita atômica (tmpfile + rename) de chaves dentro de implementation.current_wave, implementation.total_waves e implementation.worktrees[]. Cada elemento de worktrees[] segue o schema fixo derivado da decisão #5: { task_id, branch, path, stage, verifier_severity, executor_started_at, last_update_at }. O enum de "stage" é constante reutilizável: dispatched | executor-finished-verifier-pending | verifier-passed | verifier-flagged-minor | verifier-flagged-major | committed | merged | failed. Operações necessárias: set-implementation-meta (current_wave/total_waves), upsert-worktree (cria/atualiza entrada por task_id), set-worktree-stage (transição validada contra enum). Também expor um subcomando read-implementation que retorna o objeto inteiro como JSON em stdout para o skill ler em re-entrada.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
    - plugins/engineering/scripts/tests/hspec-state-implementation.bats
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`grep -q 'set-implementation\|upsert-worktree\|set-worktree-stage\|read-implementation' plugins/engineering/scripts/hspec-state.sh`]]>
    - <![CDATA[Transição de stage para valor fora do enum retorna exit code != 0 com mensagem clara em stderr.]]>
    - Escrita usa tmpfile + rename (grep por padrão `mktemp` + `mv` no script).
    - Bats test cobre upsert idempotente (mesmo task_id atualiza, não duplica) e read-implementation retorna JSON parseável por `jq .`.
  </verification_criteria>
  <notes><![CDATA[Referência: decisão #5 em decisions.json. Schema é direcional mas trancado aqui como contrato consumido por T-03/T-04/T-05.]]></notes>
</task>

<task id="T-02">
  <name>Criar worktree-helpers.sh com primitives de overlap, submodule, cherry-pick e cleanup</name>
  <description><![CDATA[
Novo script `plugins/engineering/scripts/worktree-helpers.sh` exportando as primitives bash consumidas pelo SKILL.md:

1. `compute_max_wave_width <canonical_json>` — lê o JSON de compute-waves.sh e imprime o maior tamanho de wave. Saída é um inteiro em stdout.
2. `detect_intra_wave_overlap <canonical_json> <wave_index>` — extrai files_to_touch de cada task da wave, computa set-intersection em jq/bash puro (sem agentes), retorna exit 0 e imprime "OK" se não há overlap; exit 0 e imprime "OVERLAP: <file> shared by <task_a>,<task_b>" se houver. Nunca chama LLM.
3. `compute_submodule_paths` — parseia `.gitmodules` na raiz do repo e imprime caminhos absolutos (relativos à raiz) um por linha. Vazio se não há submódulos.
4. `task_touches_submodule <task_json> <submodule_paths_file>` — exit 0 (true) se algum files_to_touch da task intersecta um submódulo; exit 1 caso contrário.
5. `cherry_pick_worktree_branch <branch> <target_branch>` — roda `git cherry-pick <first..last>` para todos os commits exclusivos da branch worktree-agent-<id> contra target_branch; em conflito, aborta com `git cherry-pick --abort` e retorna exit != 0 com mensagem estruturada.
6. `cleanup_worktree_silent <path> <branch>` — `git worktree remove <path> --force && git branch -D <branch>`, usado em caminho feliz e em reverter/refazer.
7. `print_manual_cleanup_cmd <path> <branch>` — emite em stdout exatamente a string: `git worktree remove <path> --force && git branch -D <branch>` (forma única literal, conforme decisão #8).
8. `detect_worktree_runtime_capability` — exit 0 se Agent(isolation="worktree") está disponível (heurística: presença de env var CLAUDE_CODE_AGENT_RUNTIME ou capability marker definido pela harness CC); exit != 0 caso contrário. Usado para fail-closed (#9 8a).

Script começa com `set -euo pipefail`, carrega `lib/hspec_common.sh`, e é executável (chmod +x). Cada primitive tem um docstring no topo da função.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/worktree-helpers.sh
    - plugins/engineering/scripts/tests/worktree-helpers.bats
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -x plugins/engineering/scripts/worktree-helpers.sh`]]>
    - <![CDATA[`grep -q 'compute_max_wave_width\|detect_intra_wave_overlap\|compute_submodule_paths\|task_touches_submodule\|cherry_pick_worktree_branch\|cleanup_worktree_silent\|print_manual_cleanup_cmd\|detect_worktree_runtime_capability' plugins/engineering/scripts/worktree-helpers.sh`]]>
    - Bats: dado JSON fixture com 2 tasks que compartilham `src/foo.ts`, `detect_intra_wave_overlap` imprime linha começando com `OVERLAP:`.
    - Bats: dado fixture sem `.gitmodules`, `compute_submodule_paths` imprime stdout vazio e exit 0.
    - <![CDATA[Bats: `print_manual_cleanup_cmd /tmp/wt worktree-agent-abc` imprime exatamente `git worktree remove /tmp/wt --force && git branch -D worktree-agent-abc`.]]>
    - Bats: `compute_max_wave_width` em fixture com waves [[T-01,T-02],[T-03]] imprime `2`.
  </verification_criteria>
  <notes><![CDATA[Referência: FINDINGS §3 + decisões #6, #7, #8, #9. Helpers ficam em script separado (não em hspec_common.sh) porque são domain-specific de implement-plan.]]></notes>
</task>

<task id="T-03">
  <name>Adicionar toggle use_worktrees em .hspec/config.json via hspec-config.sh</name>
  <description><![CDATA[
Estender `plugins/engineering/scripts/hspec-config.sh` para reconhecer a chave `use_worktrees` (boolean, default `true` quando ausente). Expor getter `hspec-config.sh get use_worktrees` que imprime `true` ou `false` em stdout. O default é `true` mesmo se o arquivo de config não tiver a chave — o getter resolve via fallback. O `init-hspec.sh` NÃO é alterado neste plano (o default já está no getter), mas o template de config gerado por `init-hspec.sh` deve ser atualizado para incluir a chave com comentário explicativo se possível, ou documentar no README.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-config.sh
    - plugins/engineering/scripts/init-hspec.sh
    - plugins/engineering/scripts/tests/hspec-config-worktree.bats
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`bash plugins/engineering/scripts/hspec-config.sh get use_worktrees` em repo sem chave imprime `true`.]]>
    - <![CDATA[Com `.hspec/config.json` contendo `{"use_worktrees": false}`, o getter imprime `false`.]]>
    - <![CDATA[`grep -q 'use_worktrees' plugins/engineering/scripts/init-hspec.sh` ou o template gerado.]]>
  </verification_criteria>
  <notes><![CDATA[Referência: decisão #9 8b.]]></notes>
</task>

<task id="T-04">
  <name>Reescrever Step 2 de hspec-implement-plan SKILL.md para dispatch worktree-aware</name>
  <description><![CDATA[
Editar `plugins/engineering/skills/hspec-implement-plan/SKILL.md` para introduzir o fluxo worktree no Step 2 (dispatch). Pontos obrigatórios:

a) **Pre-conditions adicionais**: ler `use_worktrees` via hspec-config.sh; se `false`, pular todo o caminho worktree e rodar sequencial-na-main como hoje. Se `true`, chamar `detect_worktree_runtime_capability` — se não disponível, ABORTAR com mensagem clara orientando setar `use_worktrees=false`.

b) **AskUserQuestion Q1 calibrada por complexidade**: chamar `compute_max_wave_width` no canonical JSON do plano. Se < 2: pergunta "direto na branch atual OU worktree". Se >= 2: pergunta "paralelo com worktree por task-executora OU sequencial sem worktree". Texto exato em pt-BR consistente com o tom das outras skills hspec (rascunho documentado inline na SKILL.md).

c) **Pre-dispatch safety nets por wave**: para cada wave, chamar `detect_intra_wave_overlap`. Se houver overlap, rebaixar a wave inteira para sequencial-sem-worktree e emitir mensagem informativa ao usuário (não bloqueia). Outras waves não afetadas.

d) **Pre-dispatch por task**: chamar `compute_submodule_paths` uma vez por execução; por task da wave, se `task_touches_submodule` for true, esse executor específico roda sequencial-sem-worktree na main tree; outras tasks da mesma wave seguem com worktree.

e) **Dispatch via Agent(isolation="worktree")**: o spawn da CC recebe instruções herdando as proteções de path-safety da harness (referenciar `~/.claude/get-shit-done/references/worktree-path-safety.md` no prompt). Logo após o spawn, registrar a entrada no state.json via `hspec-state.sh upsert-worktree` com stage=`dispatched`.

f) **Hard rules**: atualizar a invariante de "executors do not commit" para "executors commit only inside their isolated worktree; merge-back é responsabilidade do orchestrator". commit-task.sh permanece inalterado (já funciona dentro de worktrees via find_hspec_root walking up).

g) **Merge-back via cherry-pick**: após o verifier passar para uma worktree, chamar `cherry_pick_worktree_branch` da branch worktree-agent-<id> para a branch hspec principal. Em conflito: abortar a wave, preservar a worktree, surfar comando de inspeção e o comando manual de cleanup ao usuário (decisão #8d).

h) **Cleanup**: caminho feliz (verifier pass + cherry-pick OK) → `cleanup_worktree_silent`. Verifier major + usuário escolhe "Reverter"/"Refazer" → `cleanup_worktree_silent`. Falha de spawn/executor → stage=`failed`, NÃO auto-remove; na re-entrada, mostrar `print_manual_cleanup_cmd`. Cherry-pick falhou → idem manual.

i) **Re-entrada**: no Pre-conditions, chamar `hspec-state.sh read-implementation`; cross-checar paths com `git worktree list --porcelain`; apresentar AskUserQuestion descrevendo o estado real por task antes de prosseguir.

j) **Bootstrap caveat**: documentar no topo da skill que esta própria task (`2026-05-16-add-worktree-support-to-hspec`) foi/é implementada sem worktree.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-01, T-02, T-03</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -q 'use_worktrees' plugins/engineering/skills/hspec-implement-plan/SKILL.md`]]>
    - <![CDATA[`grep -q 'isolation=\"worktree\"' plugins/engineering/skills/hspec-implement-plan/SKILL.md` ou variação com aspas escapadas.]]>
    - <![CDATA[`grep -q 'cherry-pick' plugins/engineering/skills/hspec-implement-plan/SKILL.md`]]>
    - <![CDATA[`grep -q 'max_wave_width\|compute_max_wave_width' plugins/engineering/skills/hspec-implement-plan/SKILL.md`]]>
    - <![CDATA[`grep -q 'detect_intra_wave_overlap\|intra-wave' plugins/engineering/skills/hspec-implement-plan/SKILL.md`]]>
    - <![CDATA[`grep -q 'submodule\|submódulo' plugins/engineering/skills/hspec-implement-plan/SKILL.md`]]>
    - <![CDATA[`grep -q 'read-implementation\|upsert-worktree' plugins/engineering/skills/hspec-implement-plan/SKILL.md`]]>
    - <![CDATA[`grep -q 'worktree-path-safety' plugins/engineering/skills/hspec-implement-plan/SKILL.md`]]>
    - Hard rule "executors commit only inside their isolated worktree" textual e presente.
    - Bootstrap caveat referenciando o slug desta task documentado.
  </verification_criteria>
  <notes><![CDATA[Referência consolidada: decisões #1, #2, #3, #4, #5, #6, #7, #8, #9. Esta é a task de maior superfície textual; o judge alignment deve confirmar que cada subitem (a..j) tem cobertura no diff final.]]></notes>
</task>

<task id="T-05">
  <name>Auditoria de não-regressão em commit-task.sh e demais skills</name>
  <description><![CDATA[
Verificação puramente confirmatória de que o escopo trancado na decisão #9 8c não regrediu. Auditar que commit-task.sh continua usando `find_hspec_root` walking up e funciona quando cwd está dentro de uma worktree do mesmo repo (test funcional bats: criar worktree temp, rodar commit-task.sh dentro dela, conferir que encontra o `.hspec/` correto). Auditar via grep que `hspec-new-task`, `hspec-grill`, `hspec-create-plan`, `hspec-audit`, `hspec-ship` NÃO mencionam worktree e não tiveram alterações funcionais. Resultado é um arquivo `IMPLEMENTATION-NOTES.md` curto dentro da pasta da task confirmando a auditoria.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/commit-task-in-worktree.bats
    - .hspec/tasks/2026-05-16-add-worktree-support-to-hspec/IMPLEMENTATION-NOTES.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - Bats: dentro de worktree de fixture, `commit-task.sh` resolve o `.hspec/` da main repo corretamente.
    - <![CDATA[`grep -L worktree plugins/engineering/skills/hspec-new-task/SKILL.md plugins/engineering/skills/hspec-grill/SKILL.md plugins/engineering/skills/hspec-create-plan/SKILL.md plugins/engineering/skills/hspec-audit/SKILL.md plugins/engineering/skills/hspec-ship/SKILL.md` confirma ausência de menção worktree nessas skills.]]>
    - IMPLEMENTATION-NOTES.md existe e lista as 5 skills auditadas + resultado da auditoria de commit-task.sh.
  </verification_criteria>
  <notes><![CDATA[Esta task é de defesa do escopo: garante que o blast radius ficou exatamente onde o grill trancou.]]></notes>
</task>
