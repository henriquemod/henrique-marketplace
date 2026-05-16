---
plan_id: phase-03-integration-commands-skills-agents
task_slug: 2026-05-16-revisar-engineering-plugin
mode: multi-phase
phase: "03"
generated: 2026-05-16
iteration: 1
---

# PLAN: Phase 03 — integration-commands-skills-agents

## Summary

Integra os 8 scripts determinísticos (Phase 01 + Phase 02) e o novo `PLAN-FORMAT.md` em todos os 6 commands, em 4 skills (`hspec-new-task`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit`) e em 2 agentes (`plan-builder`, `plan-feasibility-judge`). Esta fase é majoritariamente "reescrita de prosa para chamada de script" — quase todas as tasks são paralelizáveis. Resolve o item "open-for-planner" da seção 3 do FINDINGS sobre **mapear o ponto exato de `assert` vs `transition` em cada skill**, fixando esse contrato na seção "State-machine call sites" abaixo. Inclui `plan-alignment-judge` (T-12) com escopo mínimo: passa a ler o JSON canônico via `extract-plan.sh` para inspecionar `files_to_touch`/`depends_on`, mantendo o resto da rubrica intacta — acoplamento óbvio ao JSON justifica a inclusão.

## Pre-conditions

- Phase 01 mergeada: `extract-plan.sh`, `compute-waves.sh`, `hspec-state.sh`, `lib/hspec_common.{sh,py}`, `scripts/README.md` em produção.
- Phase 02 mergeada: `gen-slug.sh`, `init-hspec.sh`, `archive-task.sh`, `validate-verdict.sh`, `commit-task.sh`, e o `PLAN-FORMAT.md` reescrito no novo schema YAML+XML.
- Mensagens canônicas pt-BR do `hspec-state.sh` (assert ilegal: exit 10; transition ilegal: exit 11) já estão fixadas — commands/skills apenas propagam stderr.
- Exit codes de scripts utilitários estão documentados em `plugins/engineering/scripts/README.md` (12, 13, 14, 15).
- Nenhuma task aqui modifica scripts (qualquer ajuste a script é fora-de-escopo desta fase; deve voltar como nova phase).

## State-machine call sites (resolve open-for-planner #3)

Mapeamento autoritativo de **onde** cada skill/command chama `hspec-state.sh` `assert` vs `transition`. `assert` sempre roda como gate inicial no Step 1 do command; `transition` roda em um único checkpoint dentro da skill.

| Command            | `assert --expect` (Step 1)              | Skill                      | `transition --to` (checkpoint)                                                                |
|--------------------|------------------------------------------|----------------------------|-----------------------------------------------------------------------------------------------|
| hspec-new-task     | (não aplicável — pode rodar sem task ativa; chama `init-hspec.sh` + `gen-slug.sh`) | hspec-new-task             | (skill cria `state.json` da task já com `status: initialized`; não usa `transition`)        |
| hspec-grill        | `initialized,grilling`                   | (inline no command)        | `transition --to grilling` no início da skill prose; `transition --to grilled` no final     |
| hspec-create-plan  | `grilled,planning`                       | hspec-create-plan          | `transition --to planning` ao iniciar a skill; `transition --to planned` após PASS dos dois judges; `transition --to grilled` (backward) em BLOCK ou abort |
| hspec-implement-plan | `planned,implementing`                 | hspec-implement-plan       | `transition --to implementing` ao iniciar a skill; `transition --to implemented` após última wave concluída |
| hspec-audit        | `implemented,auditing`                   | hspec-audit                | `transition --to auditing` ao iniciar a skill; `transition --to audited` após PASS dos judges |
| hspec-archive      | (não aplicável — archive é ortogonal à máquina, decisão #4) | (inline no command)        | (não usa `transition` — chama `archive-task.sh`)                                              |

Re-entry após interrupção é coberto pelo multi-valor em `--expect` (ex: `grilled,planning` permite retomar de uma sessão anterior que já transicionou para `planning`).

## Tasks

<task id="T-01">
  <name>Atualizar hspec-new-task.md (command)</name>
  <description>
Reescreve o Step 1 do command para invocar `init-hspec.sh --idempotent` (bootstrap do `.hspec/` se ausente) e `gen-slug.sh "<title>"` (slug determinístico com desambiguação default). Remove qualquer prosa que descrevia normalização manual de slug ou criação manual de diretórios. NÃO chama `hspec-state.sh assert` (este command precede qualquer task ativa). Mantém o resto da estrutura do command (delegação à skill `hspec-new-task`). stderr de qualquer script falho é propagado as-is ao usuário.
  </description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-new-task.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'init-hspec.sh' plugins/engineering/commands/hspec-new-task.md`.
    - `grep -q 'gen-slug.sh' plugins/engineering/commands/hspec-new-task.md`.
    - `! grep -qiE 'normaliz[ae].*slug|slugify' plugins/engineering/commands/hspec-new-task.md` (prosa de normalização manual removida).
    - `! grep -q 'hspec-state.sh' plugins/engineering/commands/hspec-new-task.md` (este command não usa state machine).
  </verification_criteria>
  <notes>Único command que não usa `hspec-state.sh assert` por design.</notes>
</task>

<task id="T-02">
  <name>Atualizar hspec-grill.md (command)</name>
  <description>
Substitui o gate em prosa de validação de status no Step 1 por uma chamada explícita `hspec-state.sh assert --expect initialized,grilling`. Documenta no command que stderr do script é propagado as-is. Inclui duas chamadas inline a `hspec-state.sh transition`: `--to grilling` no início do trabalho de grilling e `--to grilled` ao final (ver tabela "State-machine call sites"). Remove qualquer prosa que enumere whitelist de transições ou monte mensagens de erro pt-BR manualmente — agora vivem em `hspec-state.sh`.
  </description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-grill.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE "hspec-state\.sh assert --expect initialized,grilling" plugins/engineering/commands/hspec-grill.md`.
    - `grep -qE "hspec-state\.sh transition --to grilling" plugins/engineering/commands/hspec-grill.md`.
    - `grep -qE "hspec-state\.sh transition --to grilled" plugins/engineering/commands/hspec-grill.md`.
    - `! grep -qiE "whitelist|status atual.*esperado" plugins/engineering/commands/hspec-grill.md` (mensagens pt-BR não duplicadas em prosa).
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-03">
  <name>Atualizar hspec-create-plan.md (command)</name>
  <description>
Step 1 passa a chamar `hspec-state.sh assert --expect grilled,planning` (permite re-entry). Remove prosa de whitelist/mensagens. Mantém delegação à skill `hspec-create-plan` (que cuida dos `transition` em T-07). stderr propagado as-is.
  </description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-create-plan.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE "hspec-state\.sh assert --expect grilled,planning" plugins/engineering/commands/hspec-create-plan.md`.
    - `! grep -qiE "whitelist|status atual.*esperado" plugins/engineering/commands/hspec-create-plan.md`.
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-04">
  <name>Atualizar hspec-implement-plan.md (command)</name>
  <description>
Step 1 passa a chamar `hspec-state.sh assert --expect planned,implementing`. Remove prosa de validação. Delegação à skill `hspec-implement-plan` permanece (skill faz transition + extract-plan + compute-waves em T-08). stderr propagado as-is.
  </description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-implement-plan.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE "hspec-state\.sh assert --expect planned,implementing" plugins/engineering/commands/hspec-implement-plan.md`.
    - `! grep -qiE "whitelist|status atual.*esperado" plugins/engineering/commands/hspec-implement-plan.md`.
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-05">
  <name>Atualizar hspec-audit.md (command)</name>
  <description>
Step 1 passa a chamar `hspec-state.sh assert --expect implemented,auditing`. Remove prosa. Delegação à skill `hspec-audit` permanece (T-10 cuida das transitions). stderr propagado as-is.
  </description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-audit.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE "hspec-state\.sh assert --expect implemented,auditing" plugins/engineering/commands/hspec-audit.md`.
    - `! grep -qiE "whitelist|status atual.*esperado" plugins/engineering/commands/hspec-audit.md`.
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-06">
  <name>Atualizar hspec-archive.md (command)</name>
  <description>
Não usa `hspec-state.sh` (archive é ortogonal — decisão #4). Substitui prosa de "mover folder e zerar active_task" por chamada explícita ao `archive-task.sh [<slug>]` com documentação inline das flags `--suffix=ts` e `--force` para colisão. Remove qualquer prosa que reimplementa essa lógica. stderr propagado as-is.
  </description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-archive.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'archive-task.sh' plugins/engineering/commands/hspec-archive.md`.
    - `grep -qE '\-\-suffix=ts|--force' plugins/engineering/commands/hspec-archive.md` (flags de colisão documentadas).
    - `! grep -qiE 'mv .hspec/tasks|active_task = null|zera active_task' plugins/engineering/commands/hspec-archive.md` (lógica não duplicada em prosa).
    - `! grep -q 'hspec-state.sh' plugins/engineering/commands/hspec-archive.md`.
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-07">
  <name>Atualizar SKILL.md de hspec-create-plan</name>
  <description>
Reescreve referências de formato/parsing/estado: (a) aponta para o novo `PLAN-FORMAT.md` (YAML frontmatter + blocos `<task>` XML); (b) ao iniciar a skill chama `hspec-state.sh transition --to planning`; (c) após PASS dos dois judges chama `hspec-state.sh transition --to planned`; (d) em BLOCK ou abort de planejamento chama `hspec-state.sh transition --to grilled` (único backward legal); (e) após cada veredicto JSON dos judges (`plan-feasibility-judge`, `plan-alignment-judge`), chama `validate-verdict.sh <path>` antes de confiar no veredicto (incluído conforme FINDINGS open-for-planner — decisão sinalizada como "incluir"); (f) remove prosa de "topo-sort" ou parsing do plan (responsabilidade movida para `hspec-implement-plan`). Mantém limite de 3 iterações por judge inalterado.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE "hspec-state\.sh transition --to planning" plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -qE "hspec-state\.sh transition --to planned" plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -qE "hspec-state\.sh transition --to grilled" plugins/engineering/skills/hspec-create-plan/SKILL.md` (backward em BLOCK/abort).
    - `grep -q 'validate-verdict.sh' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'PLAN-FORMAT.md' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `! grep -qiE 'topo[ -]?sort|topological' plugins/engineering/skills/hspec-create-plan/SKILL.md` (parsing/sort não vive aqui).
  </verification_criteria>
  <notes>Inclui `validate-verdict.sh` por decisão registrada em FINDINGS open-for-planner.</notes>
</task>

<task id="T-08">
  <name>Atualizar SKILL.md de hspec-implement-plan</name>
  <description>
(a) Substitui prosa de "compute waves topologically" por sequência canônica: `extract-plan.sh <plan.md>` → JSON → `compute-waves.sh` (ou `compute-waves.sh --from-plan <plan.md>` em chamada única). (b) Ao iniciar a skill chama `hspec-state.sh transition --to implementing`. (c) Após a última wave concluída chama `hspec-state.sh transition --to implemented`. (d) Substitui prosa de "prefixar mensagem de commit com [hspec/<slug>]" por chamada a `commit-task.sh -m "<msg>"`. (e) Remove qualquer regex/parsing manual sobre `plan.md`. (f) Documenta que stderr de `extract-plan.sh`/`compute-waves.sh` (ciclo, referência inválida, frontmatter quebrado) é propagado as-is e aborta a implementação.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'extract-plan.sh' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -q 'compute-waves.sh' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -qE "hspec-state\.sh transition --to implementing" plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -qE "hspec-state\.sh transition --to implemented" plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -q 'commit-task.sh' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `! grep -qiE 'topo[ -]?sort|Kahn|in-degree' plugins/engineering/skills/hspec-implement-plan/SKILL.md` (algoritmo agora mora no script).
    - `! grep -qE '\[hspec/<slug>\].*git commit|git commit.*\[hspec' plugins/engineering/skills/hspec-implement-plan/SKILL.md` (lógica de prefixo não duplicada).
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-09">
  <name>Atualizar SKILL.md de hspec-new-task</name>
  <description>
Substitui prosa de geração manual de slug e bootstrap de `.hspec/` por chamadas explícitas a `gen-slug.sh "<title>"` e `init-hspec.sh --idempotent`. A skill continua criando o `state.json` da task inicial com `status: initialized` (não usa `hspec-state.sh transition` — ainda não há task ativa quando esse passo roda). Remove enumerações de regras de slug (lowercase, dedup, etc.) — agora vivem no script.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'gen-slug.sh' plugins/engineering/skills/hspec-new-task/SKILL.md`.
    - `grep -q 'init-hspec.sh' plugins/engineering/skills/hspec-new-task/SKILL.md`.
    - `! grep -qiE 'kebab[- ]case|lowercase.*slug|slug.*lowercase' plugins/engineering/skills/hspec-new-task/SKILL.md` (regras de normalização não duplicadas em prosa).
    - `! grep -q 'hspec-state.sh transition' plugins/engineering/skills/hspec-new-task/SKILL.md`.
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-10">
  <name>Atualizar SKILL.md de hspec-audit</name>
  <description>
(a) Ao iniciar a skill chama `hspec-state.sh transition --to auditing`. (b) Após PASS dos judges chama `hspec-state.sh transition --to audited`. (c) Antes de aceitar o JSON de PASS de qualquer judge de audit chama `validate-verdict.sh <path>` (uso opcional originalmente — esta fase formaliza como sempre executado por simetria com hspec-create-plan; se uma stderr legítima do validate ocorrer, audit falha). stderr propagado as-is. Mantém o resto da skill (rubrica de auditoria) inalterado.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE "hspec-state\.sh transition --to auditing" plugins/engineering/skills/hspec-audit/SKILL.md`.
    - `grep -qE "hspec-state\.sh transition --to audited" plugins/engineering/skills/hspec-audit/SKILL.md`.
    - `grep -q 'validate-verdict.sh' plugins/engineering/skills/hspec-audit/SKILL.md`.
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-11">
  <name>Atualizar agente plan-builder</name>
  <description>
Reescreve o agente para emitir planos no novo formato canônico: YAML frontmatter no topo (`plan_id`, `task_slug`, `mode`, `phase` quando aplicável, `generated`, `iteration`) + seção `## Tasks` contendo blocos `<task id="T-NN">` com filhos `<name>`, `<description>`, `<files_to_touch>` (lista markdown), `<depends_on>` (CSV de ids ou vazio), `<verification_criteria>` (lista markdown), `<notes>` opcional. Substitui qualquer instrução/exemplo prose-format pelo novo schema. Adiciona instrução explícita: "o plano emitido deve ser parseável por `plugins/engineering/scripts/extract-plan.sh` sem erros" — referenciando `PLAN-FORMAT.md` como contrato canônico. Mantém o resto da identidade do agente (papel, persona, regras de operação) inalterado salvo onde colidir com o novo formato.
  </description>
  <files_to_touch>
    - plugins/engineering/agents/plan-builder.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE '<task id="T-' plugins/engineering/agents/plan-builder.md`.
    - `grep -q '<files_to_touch>' plugins/engineering/agents/plan-builder.md`.
    - `grep -q '<depends_on>' plugins/engineering/agents/plan-builder.md`.
    - `grep -q '<verification_criteria>' plugins/engineering/agents/plan-builder.md`.
    - `grep -qE '^---$' plugins/engineering/agents/plan-builder.md` (frontmatter de exemplo no agente).
    - `grep -q 'extract-plan.sh' plugins/engineering/agents/plan-builder.md`.
    - `grep -q 'PLAN-FORMAT.md' plugins/engineering/agents/plan-builder.md`.
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-12">
  <name>Atualizar agente plan-feasibility-judge</name>
  <description>
Reescreve o agente para auditar o JSON canônico emitido por `extract-plan.sh <plan.md>` em vez de inspecionar prosa markdown. As "Hard rules" passam a ser asserções sobre o JSON: cada task tem `id` no formato `T-NN`, `name` não vazio, `description` não vazia, `files_to_touch` array não vazio, `depends_on` array (possivelmente vazio) referenciando apenas ids existentes, `verification_criteria` array não vazio. Inclui instrução explícita: "obter o JSON via `plugins/engineering/scripts/extract-plan.sh <path-to-plan.md>`; falhas do extract são automaticamente verdict REVISE com a stderr do script colada no `summary`". Mantém formato de saída do veredicto (`verdict`, `summary`, `issues`) inalterado — compatível com `validate-verdict.sh`.
  </description>
  <files_to_touch>
    - plugins/engineering/agents/plan-feasibility-judge.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'extract-plan.sh' plugins/engineering/agents/plan-feasibility-judge.md`.
    - `grep -qE 'JSON' plugins/engineering/agents/plan-feasibility-judge.md`.
    - `grep -qE '"id"|T-NN|T-[0-9]' plugins/engineering/agents/plan-feasibility-judge.md` (regras de id documentadas).
    - `grep -qE 'verdict|PASS|REVISE|BLOCK' plugins/engineering/agents/plan-feasibility-judge.md` (formato de saída preservado).
    - `! grep -qiE 'inspecion[ae].*prosa|regex.*markdown|grep.*plan\.md' plugins/engineering/agents/plan-feasibility-judge.md` (auditoria por prosa removida).
  </verification_criteria>
  <notes></notes>
</task>

<task id="T-13">
  <name>Atualizar agente plan-alignment-judge para ler JSON canônico</name>
  <description>
Acoplamento mínimo ao JSON canônico (decisão do planner conforme escopo): o agente passa a obter `files_to_touch` e `depends_on` via `extract-plan.sh <plan.md>` em vez de inferir de prosa markdown. O resto da rubrica de alignment (verificar que tasks atendem ao FINDINGS, decisions.json, ADRs; verificar que escopo não vazou para fora do que foi grilled) permanece inalterado. Formato de veredicto preservado (compatível com `validate-verdict.sh`). Esta task é incluída porque a skill `hspec-create-plan` (T-07) passa a chamar `validate-verdict.sh` no veredicto desse agente — é o acoplamento óbvio mencionado no escopo.
  </description>
  <files_to_touch>
    - plugins/engineering/agents/plan-alignment-judge.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'extract-plan.sh' plugins/engineering/agents/plan-alignment-judge.md`.
    - `grep -qE 'verdict|PASS|REVISE|BLOCK' plugins/engineering/agents/plan-alignment-judge.md` (formato de saída preservado).
    - `grep -qE 'FINDINGS|decisions\.json|ADR' plugins/engineering/agents/plan-alignment-judge.md` (rubrica semântica preservada).
  </verification_criteria>
  <notes>Incluído por decisão explícita do planner conforme escopo da fase ("pode ganhar uma tarefa se houver acoplamento óbvio ao JSON — sua decisão"). Acoplamento é real: alignment inspeciona `files_to_touch`, que agora é melhor obtido via JSON.</notes>
</task>

</content>
</invoke>