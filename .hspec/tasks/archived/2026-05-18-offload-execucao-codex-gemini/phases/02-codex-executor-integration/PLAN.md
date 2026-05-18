---
plan_id: 2026-05-18-offload-execucao-codex-gemini/phase-02
task_slug: 2026-05-18-offload-execucao-codex-gemini
mode: multi-phase
phase: "02-codex-executor-integration"
generated: 2026-05-18
iteration: 1
---

# PLAN — Fase 02: integração do codex-executor no hspec-implement-plan

Pré-condições herdadas da Fase 01 (NÃO repetir como tasks; já implementadas):

- `.hspec/config.json` expõe `agents.implement_plan_executor` (default `"claude"`) e `agents.executor_effort_ladder` (default `["low","medium","high"]`).
- O leitor de configuração (`plugins/engineering/scripts/hspec-config.sh` ou equivalente já entregue na Fase 01) retorna esses valores.

Escopo fora desta fase: agentes/skills de auditoria (Fase 03), wiring de Gemini, qualquer mudança em `plan-vs-code-verifier`.

Decisões load-bearing aqui: D3 (executor selecionável por config), D4 (codex exec com cwd no worktree), D5 (efforts ladder low→medium→high), D6 (escalada apenas via "Refazer task" humano), D7 (telemetria JSONL versionada), D9 (sem pre-flight auth), D11 (exit-code como porta de entrada; sinais on-disk como canal estruturado).

## Tasks

<task id="T-01">
  <name>Criar agente codex-executor</name>
  <description><![CDATA[
Criar o arquivo de definição do agente `codex-executor` em `plugins/engineering/agents/codex-executor.md`, seguindo o mesmo layout dos demais agentes do diretório (frontmatter `name`/`description` mais corpo em prosa). Esse agente é a contraparte do executor genérico (`general-purpose` com `isolation="worktree"`) descrita em `EXECUTOR-PROMPT.md`, mas para dispatch via `codex exec`.

O frontmatter deve declarar:

- `name: codex-executor`
- `description`: explica que executa UMA task de PLAN.md dentro de um worktree git já criado pelo orquestrador, via `codex exec -c model="gpt-5.3-codex" -c model_reasoning_effort=<tier>` com `cwd=<worktree>`. Inclui gatilhos bilíngues ("executar task via codex", "dispatch codex executor", "rodar codex no worktree").

O corpo deve referenciar o prompt canônico em `plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md` (criado em T-02), deixando explícito que o orquestrador é dono do `git worktree add/remove` e do merge-back — o codex-executor NÃO cria nem remove worktree, apenas opera dentro do `cwd` recebido.

Documentar que stdout do `codex exec` é capturado em log mas NÃO é parseado; o canal estruturado é o exit-code mais sinais on-disk (`.hspec-rebase-conflict.json`, commit no branch `worktree-agent-<id>`).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/codex-executor.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/agents/codex-executor.md` retorna 0.
    - `grep -q '^name: codex-executor$' plugins/engineering/agents/codex-executor.md`.
    - `grep -q 'CODEX-EXECUTOR-PROMPT.md' plugins/engineering/agents/codex-executor.md`.
    - `grep -q 'codex exec' plugins/engineering/agents/codex-executor.md`.
    - `grep -q 'worktree' plugins/engineering/agents/codex-executor.md`.
  </verification_criteria>
</task>

<task id="T-02">
  <name>Criar CODEX-EXECUTOR-PROMPT.md espelhando EXECUTOR-PROMPT.md</name>
  <description><![CDATA[
Criar `plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md` ao lado de `EXECUTOR-PROMPT.md`. Conteúdo: o prompt textual injetado em cada invocação de `codex exec`, espelhando 1:1 o contrato de `EXECUTOR-PROMPT.md`:

- Path-safety contract (referência a `~/.claude/get-shit-done/references/worktree-path-safety.md`): proibido sair do worktree via `cd`, proibido tocar paths absolutos fora dele, assert HEAD antes de operações git.
- Invocação obrigatória de commit per-task via `hspec commit run --stage implement-plan --type <conv-type> --subject "<...>" --body-file .hspec/tasks/<slug>/.commit-bodies/T-XX.md --plan-task T-XX` dentro do worktree, seguida de `hspec tree assert-clean`.
- Pre-merge rebase: `git fetch && git rebase <target>` (orquestrador injeta `<target>`).
- FORBIDDEN explícito (lista literal): `git stash`, `git reset --hard`, `git rebase --abort`, `cd` para fora do worktree.
- Contrato de conflito: escrever `<worktree-root>/.hspec-rebase-conflict.json` conforme `plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md` (task_id, branch, target, conflicted_paths[], rebase_head, message) e sair com exit-code não-zero. O orquestrador aplica política de aborto, NÃO faz merge.
- Sinalização `rebased` no sucesso; merge-back fica com o orquestrador.
- Nota explícita: este prompt é consumido por `codex exec`, NÃO pelo subagent genérico Claude. Portanto, NÃO mencionar `Agent(isolation="worktree")` — o isolamento é o `cwd=<worktree>` passado pelo orquestrador.

Wrappar qualquer trecho com `<`/`>`/`&` em CDATA se este arquivo for futuramente referenciado em XML, mas o arquivo em si é Markdown puro.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md` retorna 0.
    - `grep -q 'hspec commit run' plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`.
    - `grep -q '\-\-stage implement-plan' plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`.
    - `grep -q '.hspec-rebase-conflict.json' plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`.
    - `grep -q 'git stash' plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`.
    - `grep -q 'git reset --hard' plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`.
    - `grep -q 'git rebase --abort' plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`.
    - `grep -q 'worktree-path-safety' plugins/engineering/skills/hspec-implement-plan/CODEX-EXECUTOR-PROMPT.md`.
  </verification_criteria>
</task>

<task id="T-03">
  <name>Helper de dispatch do codex executor</name>
  <description><![CDATA[
Criar `plugins/engineering/scripts/codex-executor-dispatch.sh` — helper shell invocado pelo orquestrador para uma única dispatch de task ao codex-executor. Responsabilidades (todas dentro de um worktree previamente criado pelo orquestrador):

1. Argumentos posicionais: `--task-id T-XX`, `--worktree <path>`, `--effort <low|medium|high>`, `--slug <task-slug>`, `--prompt-file <path-para-prompt-renderizado>`, `--model gpt-5.3-codex` (default permitido).
2. Validar que `<worktree>` existe e é um git worktree (`git -C <worktree> rev-parse --is-inside-work-tree`).
3. Garantir diretório `.hspec/tasks/<slug>/logs/` (criar se ausente).
4. Invocar literalmente:
   `codex exec -c model="<model>" -c model_reasoning_effort=<effort> --cwd <worktree> < <prompt-file>` (ou flag equivalente para passar prompt — checar `codex exec --help` se necessário, mas o contrato é `cwd=<worktree>`).
5. Capturar stdout (e stderr mesclado) em `.hspec/tasks/<slug>/logs/codex-executor-<task-id>.log` via `tee`. NÃO parsear stdout.
6. Medir duração em segundos (epoch antes/depois).
7. Após retorno, emitir JSON em stdout para o orquestrador consumir:
   `{"task_id": "...", "exit_code": <int>, "duration_s": <int>, "log_path": "...", "model": "...", "effort": "...", "attempt": <int>}` (attempt vem por flag `--attempt <n>`).
8. Exit-code do helper = exit-code do `codex exec`.

NÃO fazer pre-flight auth (D9). Falha de auth aparece como exit-code não-zero do `codex exec` e é tratada upstream.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/codex-executor-dispatch.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/codex-executor-dispatch.sh`.
    - `grep -q 'codex exec' plugins/engineering/scripts/codex-executor-dispatch.sh`.
    - `grep -q 'model_reasoning_effort' plugins/engineering/scripts/codex-executor-dispatch.sh`.
    - `grep -q 'logs/codex-executor-' plugins/engineering/scripts/codex-executor-dispatch.sh`.
    - `bash -n plugins/engineering/scripts/codex-executor-dispatch.sh` (lint sintático) retorna 0.
    - `grep -nq 'attempt' plugins/engineering/scripts/codex-executor-dispatch.sh`.
  </verification_criteria>
</task>

<task id="T-04">
  <name>Telemetria JSONL e estado de tentativas</name>
  <description><![CDATA[
Criar `plugins/engineering/scripts/codex-executor-telemetry.sh` com duas subcommands:

1. `record-run` — append uma linha JSON em `.hspec/tasks/<slug>/codex-runs.jsonl` com schema exato:
   `{"task_id": str, "agent": "codex-executor", "model": str, "effort": str, "exit_code": int, "duration_s": int, "attempt": int, "timestamp": ISO8601}`.
   Argumentos via flags `--slug --task-id --model --effort --exit-code --duration-s --attempt`.
2. `bump-state` — atualizar `.hspec/tasks/<slug>/state.json` para persistir, por task: `executor_attempts[T-XX]` (incrementa em 1) e `last_effort[T-XX]` (sobrescreve). Usar `jq` para edição atômica (escrever em temp, `mv`). Sem perda de outros campos.

Documentar no topo do script que `codex-runs.jsonl` é versionado (sem `.gitignore`) — D7. Logs em `.hspec/tasks/<slug>/logs/` também são versionados.

Garantir que `.hspec/.gitignore` (se existir) NÃO contenha entradas para `codex-runs.jsonl` nem `logs/codex-executor-*.log`. Se houver entrada bloqueadora pré-existente, removê-la nesta task.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/codex-executor-telemetry.sh
    - .hspec/.gitignore
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/codex-executor-telemetry.sh`.
    - `bash -n plugins/engineering/scripts/codex-executor-telemetry.sh` retorna 0.
    - `grep -q 'record-run' plugins/engineering/scripts/codex-executor-telemetry.sh`.
    - `grep -q 'bump-state' plugins/engineering/scripts/codex-executor-telemetry.sh`.
    - `grep -q 'executor_attempts' plugins/engineering/scripts/codex-executor-telemetry.sh`.
    - `grep -q 'last_effort' plugins/engineering/scripts/codex-executor-telemetry.sh`.
    - `grep -q 'codex-runs.jsonl' plugins/engineering/scripts/codex-executor-telemetry.sh`.
    - Se `.hspec/.gitignore` existir, `! grep -E 'codex-runs\.jsonl|codex-executor-.*\.log' .hspec/.gitignore`.
  </verification_criteria>
  <notes>Se `.hspec/.gitignore` ainda não existir e não houver necessidade real, criar arquivo vazio ou simplesmente pular a edição — verificação aceita inexistência.</notes>
</task>

<task id="T-05">
  <name>Lógica de ladder de effort (low→medium→high)</name>
  <description><![CDATA[
Criar `plugins/engineering/scripts/codex-effort-ladder.sh` exportando duas funções shell (ou subcommands):

- `next_effort <current>` — retorna o próximo tier conforme `agents.executor_effort_ladder` lido via `hspec-config.sh` (default `["low","medium","high"]`). `low` → `medium`; `medium` → `high`; `high` → exit 2 (teto atingido, sem auto-retry).
- `initial_effort` — retorna sempre o primeiro tier da ladder (default `low`). Primeira dispatch de qualquer task é SEMPRE este valor (D5).

Documentar literalmente no cabeçalho: "Escalada acontece apenas no caminho humano 'Refazer task' do AskUserQuestion de desvio major (D6). Nunca em retry automático."

Esta lib é consumida tanto pelo wiring em `WORKTREE-LANE.md` (T-06) quanto pelos testes (T-08).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/codex-effort-ladder.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/codex-effort-ladder.sh`.
    - `bash -n plugins/engineering/scripts/codex-effort-ladder.sh` retorna 0.
    - `bash -c 'source plugins/engineering/scripts/codex-effort-ladder.sh; next_effort low' | grep -q '^medium$'`.
    - `bash -c 'source plugins/engineering/scripts/codex-effort-ladder.sh; next_effort medium' | grep -q '^high$'`.
    - `bash -c 'source plugins/engineering/scripts/codex-effort-ladder.sh; next_effort high'; [ $? -eq 2 ]`.
    - `bash -c 'source plugins/engineering/scripts/codex-effort-ladder.sh; initial_effort' | grep -q '^low$'`.
    - `grep -q 'Refazer task' plugins/engineering/scripts/codex-effort-ladder.sh`.
  </verification_criteria>
</task>

<task id="T-06">
  <name>Wire WORKTREE-LANE.md para branch codex</name>
  <description><![CDATA[
Editar `plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md` para adicionar, dentro da Step 2.2 (dispatch do executor), o ramo condicional baseado em `agents.implement_plan_executor`:

1. Logo antes de invocar `Agent(isolation="worktree")` (o caminho Claude default), ler:
   `executor=$(plugins/engineering/scripts/hspec-config.sh get agents.implement_plan_executor)` (default `claude`).
2. Se `executor == "claude"` — comportamento atual, sem mudanças.
3. Se `executor == "codex"`:
   - Orquestrador continua dono do worktree: `git worktree add` antes da dispatch, `git worktree remove` depois do merge-back.
   - Renderizar o prompt da task injetando `<task-spec>` no template de `CODEX-EXECUTOR-PROMPT.md` e gravar em `.hspec/tasks/<slug>/.prompts/codex-T-XX.md`.
   - Determinar effort: `bash plugins/engineering/scripts/codex-effort-ladder.sh initial_effort` para primeira dispatch; em re-dispatch via "Refazer task" (Step 2.3 major path), usar `next_effort` sobre o `last_effort[T-XX]` lido de `state.json`. Teto em `high` (exit 2 de `next_effort`) significa: NÃO redispatchar; reportar ao usuário "ceiling de effort atingido — intervenção manual necessária".
   - Invocar `plugins/engineering/scripts/codex-executor-dispatch.sh --task-id T-XX --worktree <path> --effort <tier> --slug <slug> --prompt-file <path> --attempt <n>`.
   - Coletar JSON de retorno; chamar `codex-executor-telemetry.sh record-run ...` e `codex-executor-telemetry.sh bump-state ...`.
   - No-op detection: após exit-code zero, rodar `git -C <worktree> log <base>..HEAD --oneline | wc -l`. Se zero commits novos sobre `<base>`, tratar como falha silenciosa: reportar como desvio major e abortar a wave (mesmo path do verifier major).
   - Exit-code não-zero do dispatch: tratar como falha de executor (mesmo path major). Sinais on-disk (`.hspec-rebase-conflict.json`) continuam sendo o canal canônico para conflito de rebase.
4. Adicionar nota explícita: stdout do `codex exec` está em `.hspec/tasks/<slug>/logs/codex-executor-T-XX.log`, NÃO é parseado.

Atualizar a seção "Executor subagent prompt" (referenciada no SKILL.md linha 142-144) para mencionar AMBOS os prompts: `EXECUTOR-PROMPT.md` (claude) e `CODEX-EXECUTOR-PROMPT.md` (codex).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md
  </files_to_touch>
  <depends_on>T-02,T-03,T-04,T-05</depends_on>
  <verification_criteria>
    - `grep -q 'implement_plan_executor' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`.
    - `grep -q 'codex-executor-dispatch.sh' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`.
    - `grep -q 'codex-executor-telemetry.sh' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`.
    - `grep -q 'codex-effort-ladder.sh' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`.
    - `grep -q 'CODEX-EXECUTOR-PROMPT.md' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`.
    - `grep -qi 'no-op' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md` OR `grep -q 'zero commits' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`.
    - `grep -q 'Refazer task' plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md`.
  </verification_criteria>
</task>

<task id="T-07">
  <name>Atualizar SKILL.md hspec-implement-plan</name>
  <description><![CDATA[
Editar `plugins/engineering/skills/hspec-implement-plan/SKILL.md`:

1. Na seção "Executor subagent prompt" (atualmente parágrafo único em torno da linha 142-144): mencionar que existe um prompt alternativo `CODEX-EXECUTOR-PROMPT.md` co-localizado, usado quando `agents.implement_plan_executor == "codex"`. Lazy-load ambos conforme o branch.
2. Em "Pre-conditions": adicionar item lendo `agents.implement_plan_executor` ANTES do dispatch da primeira wave, registrando no log do skill qual executor foi selecionado.
3. Em "File outputs": adicionar `codex-runs.jsonl` e `logs/codex-executor-*.log` quando o executor é codex.
4. Em "Hard rules": adicionar regra explícita — "O ownership do worktree (`git worktree add/remove`) é SEMPRE do orquestrador, independente do executor selecionado. O codex-executor opera apenas dentro do `cwd` recebido."
5. Em "Anti-patterns": adicionar — "❌ Deixar o codex-executor criar/remover worktree por conta própria. ❌ Parsear stdout do `codex exec` — o canal estruturado é exit-code + sinais on-disk."

NÃO mexer em Step 3 (conclusão), nem em verificações de `IMPLEMENTATION.md` (compartilhadas entre executores).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02,T-06</depends_on>
  <verification_criteria>
    - `grep -q 'CODEX-EXECUTOR-PROMPT.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -q 'implement_plan_executor' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -q 'codex-runs.jsonl' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -q 'codex-executor' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -qi 'orquestrador.*worktree\|worktree.*orquestrador' plugins/engineering/skills/hspec-implement-plan/SKILL.md` OR `grep -q 'git worktree add/remove' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
  </verification_criteria>
</task>

<task id="T-08">
  <name>Testes bats: branch codex, ladder, telemetria, state</name>
  <description><![CDATA[
Criar suíte bats em `tests/engineering/codex-executor-integration.bats` cobrindo:

1. **Reader → branch codex**: stub `hspec-config.sh` para retornar `agents.implement_plan_executor=codex` e asserir que a função/grep no `WORKTREE-LANE.md` referencia `codex-executor-dispatch.sh` no caminho codex. (Teste pode ser estrutural sobre o markdown — verifica que ambas as branches existem.)
2. **Ladder**: source `codex-effort-ladder.sh` e asserir `initial_effort=low`, `next_effort low=medium`, `next_effort medium=high`, `next_effort high` exit-code 2.
3. **Telemetria JSONL**: invocar `codex-executor-telemetry.sh record-run --slug demo-slug --task-id T-01 --model gpt-5.3-codex --effort low --exit-code 0 --duration-s 12 --attempt 1` em um tmpdir temporário (apontando `$HSPEC_ROOT` ou similar) e validar via `jq` que a linha apendada tem TODOS os campos do schema com tipos corretos.
4. **State bump**: invocar `bump-state` duas vezes para a mesma task e asserir que `executor_attempts.T-01 == 2` e `last_effort.T-01 == "medium"` (segunda chamada com effort=medium). Confirmar que outros campos pré-existentes em `state.json` foram preservados.
5. **Logs versionados**: asserir que `.gitignore` (tanto root quanto `.hspec/.gitignore`) NÃO contém padrões que bloqueiem `codex-runs.jsonl` ou `logs/codex-executor-*.log`.

Os testes 3 e 4 podem usar fixtures em `tests/engineering/fixtures/codex/`.
  ]]></description>
  <files_to_touch>
    - tests/engineering/codex-executor-integration.bats
    - tests/engineering/fixtures/codex/state-baseline.json
  </files_to_touch>
  <depends_on>T-04,T-05,T-06</depends_on>
  <verification_criteria>
    - `test -f tests/engineering/codex-executor-integration.bats`.
    - `test -f tests/engineering/fixtures/codex/state-baseline.json`.
    - `bash -n tests/engineering/codex-executor-integration.bats` retorna 0 (bats é compatível com lint shell básico).
    - `grep -q 'initial_effort' tests/engineering/codex-executor-integration.bats`.
    - `grep -q 'next_effort' tests/engineering/codex-executor-integration.bats`.
    - `grep -q 'record-run' tests/engineering/codex-executor-integration.bats`.
    - `grep -q 'bump-state' tests/engineering/codex-executor-integration.bats`.
    - `grep -q 'executor_attempts' tests/engineering/codex-executor-integration.bats`.
    - `grep -q 'codex-runs.jsonl' tests/engineering/codex-executor-integration.bats`.
    - Rodar suíte: comando equivalente a `bats tests/engineering/codex-executor-integration.bats` finaliza com exit-code 0 (todos os cenários passam).
  </verification_criteria>
  <notes>Se o repo já tem helper de runtime bats vendored (commit c5ad857 "Simplify vendored bats test runtime"), reutilizar o mesmo entrypoint.</notes>
</task>
