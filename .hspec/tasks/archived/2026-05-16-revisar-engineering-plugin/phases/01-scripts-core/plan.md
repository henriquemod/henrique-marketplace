# PLAN: Phase 01 — scripts-core

**Mode:** multi-phase phase 01
**Generated:** 2026-05-16
**Iteration:** 1

## Summary

Cria os 3 scripts fundacionais do hspec — `extract-plan.sh` (Python; parseia o novo formato YAML frontmatter + blocos `<task>` em JSON canônico), `compute-waves.sh` (Python; consome esse JSON e emite waves por topo-sort com detecção de ciclos) e `hspec-state.sh` (bash+jq; subcomandos `get`/`assert`/`transition` com matriz de transições e mensagens pt-BR embutidas). Esta fase resolve os três itens de "Open for planner" relevantes (schema dos blocos `<task>`, shape do JSON de saída, onde mora a tabela de mensagens) e entrega cada script com fixtures + harness de verificação executável, sem ainda tocar em PLAN-FORMAT.md, skills ou commands (Phases 02 e 03).

## Pre-conditions

- `.hspec/state.json` e `.hspec/tasks/<slug>/state.json` já existem no padrão usado por `add-decision.sh` (campo `active_task` em root, campo `status` em task state).
- `plugins/engineering/scripts/add-decision.sh` está em produção como precedente de estilo (bash+jq, walk-up `.hspec/`, atomic write via `.tmp` + `mv`).
- `python3` (>= 3.9, stdlib `xml.etree`, `json`, `sys`, `argparse`, `re`) e `jq` disponíveis no PATH.
- `PyYAML` será uma dependência runtime declarada do plugin engineering; se ausente, os scripts Python falham com mensagem explicativa em pt-BR.
- O formato atual de `plan.md` (prosa em PLAN-FORMAT.md) **não** é o que `extract-plan.sh` lê — Phase 02 reescreve PLAN-FORMAT.md. Phase 01 define o schema-alvo e implementa o parser contra ele; as fixtures de teste seguem esse schema-alvo.

## Schema-alvo do `plan.md` lido por `extract-plan.sh` (resolve open-for-planner #1)

```markdown
---
plan_id: phase-01-scripts-core
task_slug: 2026-05-16-revisar-engineering-plugin
mode: multi-phase
phase: "01"
generated: 2026-05-16
iteration: 1
---

# PLAN: ...

## Summary
...

## Pre-conditions
...

## Tasks

<task id="T-01">
  <name>Short imperative name</name>
  <description>One paragraph.</description>
  <files_to_touch>
    - path/to/a.py
    - path/to/b.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - Criterion 1 (mechanically checkable)
    - Criterion 2
  </verification_criteria>
  <notes>Optional.</notes>
</task>

<task id="T-02">
  ...
  <depends_on>T-01</depends_on>
  ...
</task>
```

Regras sintáticas dentro de cada `<task>`:
- `id` é atributo obrigatório no formato `T-NN`.
- Filhos `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>` são obrigatórios; `<notes>` é opcional.
- `<files_to_touch>` e `<verification_criteria>` contêm listas markdown (`- item`) — o parser extrai bullets, faz `strip()`, ignora linhas vazias.
- `<depends_on>` é CSV de ids (ex: `T-01, T-02`) ou vazio. Whitespace ignorado.
- `<description>` e `<notes>` são texto livre; o parser preserva quebras de linha e faz `strip()` nas extremidades.

## Schema-alvo do JSON emitido por `extract-plan.sh` (resolve open-for-planner #2)

```json
{
  "plan": {
    "plan_id": "phase-01-scripts-core",
    "task_slug": "2026-05-16-revisar-engineering-plugin",
    "mode": "multi-phase",
    "phase": "01",
    "generated": "2026-05-16",
    "iteration": 1
  },
  "tasks": [
    {
      "id": "T-01",
      "name": "...",
      "description": "...",
      "files_to_touch": ["path/a.py", "path/b.sh"],
      "depends_on": [],
      "verification_criteria": ["...", "..."],
      "notes": "..."
    }
  ]
}
```

Array plano (não aninhado por fase — fase já vive no `plan.phase`). Frontmatter incluído porque os judges precisam validar `iteration <= 3`, `mode`, e cross-check com `ROADMAP.md`.

## Tasks

### T-01 — Criar layout do diretório `scripts/` e helpers compartilhados

- **Description:** Cria o diretório `plugins/engineering/scripts/lib/` para helpers reutilizáveis e o diretório `plugins/engineering/scripts/tests/` para fixtures/harnesses. Adiciona `lib/hspec_common.py` (helper Python com `find_hspec_root()`, `load_active_task_state()`, `die(msg, code)` para mensagens pt-BR em stderr) e `lib/hspec_common.sh` (versão bash com `find_hspec_root()`, `die()`, espelhando o padrão de `add-decision.sh` linhas 49-65). Esses helpers são sourced/imported pelos 3 scripts subsequentes para evitar duplicação de walk-up de `.hspec/`.
- **Files to touch:** `plugins/engineering/scripts/lib/hspec_common.py`, `plugins/engineering/scripts/lib/hspec_common.sh`, `plugins/engineering/scripts/tests/README.md`, `plugins/engineering/scripts/tests/fixtures/.gitkeep`
- **Depends on:** []
- **Verification criteria:**
  - `test -f plugins/engineering/scripts/lib/hspec_common.py` retorna 0.
  - `test -f plugins/engineering/scripts/lib/hspec_common.sh` retorna 0.
  - `python3 -c "import sys; sys.path.insert(0,'plugins/engineering/scripts/lib'); import hspec_common; assert callable(hspec_common.find_hspec_root) and callable(hspec_common.die)"` exit 0.
  - `bash -c "source plugins/engineering/scripts/lib/hspec_common.sh && declare -F find_hspec_root && declare -F die"` exit 0.
  - `test -d plugins/engineering/scripts/tests/fixtures` retorna 0.
- **Notes:** Helpers não fazem parse de plan/state — só localização de `.hspec/` e morte com mensagem. Mantemos baixo para não inchar o lib antes da Phase 02.

### T-02 — Implementar `extract-plan.sh` (Python)

- **Description:** Implementa o parser do novo formato `plan.md` (YAML frontmatter delimitado por `---` + blocos `<task id="T-NN">...</task>` no corpo). Usa `PyYAML` para o frontmatter e `xml.etree.ElementTree` para os blocos `<task>` (cada bloco é tratado como fragment XML isolado para tolerar markdown em volta). Emite o JSON canônico definido na seção "Schema-alvo do JSON" no stdout; erros vão para stderr em pt-BR e exit code non-zero. Argumentos: `extract-plan.sh <path-to-plan.md>` (path absoluto ou relativo). Aceita também `--validate-only` (exit 0 se parseável, sem emitir JSON). Lista markdown dentro de `<files_to_touch>`/`<verification_criteria>` é extraída por regex `^\s*-\s+(.+?)\s*$` linha a linha; `<depends_on>` é CSV.
- **Files to touch:** `plugins/engineering/scripts/extract-plan.sh`, `plugins/engineering/scripts/tests/fixtures/plan-valid-minimal.md`, `plugins/engineering/scripts/tests/fixtures/plan-valid-multi-task.md`, `plugins/engineering/scripts/tests/fixtures/plan-missing-field.md`, `plugins/engineering/scripts/tests/fixtures/plan-bad-yaml.md`, `plugins/engineering/scripts/tests/test_extract_plan.sh`
- **Depends on:** [T-01]
- **Verification criteria:**
  - `test -x plugins/engineering/scripts/extract-plan.sh` (shebang `#!/usr/bin/env python3`, mode 755).
  - `plugins/engineering/scripts/extract-plan.sh plugins/engineering/scripts/tests/fixtures/plan-valid-minimal.md | jq -e '.plan.plan_id and (.tasks | length == 1) and (.tasks[0].id == "T-01")'` exit 0.
  - `plugins/engineering/scripts/extract-plan.sh plugins/engineering/scripts/tests/fixtures/plan-valid-multi-task.md | jq -e '.tasks | length == 3 and (.[1].depends_on == ["T-01"])'` exit 0.
  - `plugins/engineering/scripts/extract-plan.sh plugins/engineering/scripts/tests/fixtures/plan-missing-field.md; test $? -ne 0` (mensagem stderr em pt-BR menciona o campo faltante e o id da task).
  - `plugins/engineering/scripts/extract-plan.sh plugins/engineering/scripts/tests/fixtures/plan-bad-yaml.md 2>&1 >/dev/null | grep -qi "frontmatter"` (mensagem stderr pt-BR identifica problema no frontmatter).
  - `bash plugins/engineering/scripts/tests/test_extract_plan.sh` (harness que executa todos os casos acima sequencialmente) exit 0.
- **Notes:** Não usa `xmlstarlet`. PyYAML ausente → mensagem pt-BR explícita ("Dependência ausente: PyYAML. Instale com `pip install pyyaml`.") e exit 3. Schema do JSON e do plan.md estão fixados nas seções acima deste documento.

### T-03 — Implementar `compute-waves.sh` (Python)

- **Description:** Lê o JSON canônico de `extract-plan.sh` (via stdin ou via `--from-plan <path>` que internamente invoca `extract-plan.sh`) e emite waves de execução por topological sort sobre o DAG `depends_on`. Algoritmo: Kahn's — calcula in-degree, drena nós com in-degree 0 em ondas sucessivas. Detecta ciclos (se sobrarem nós após o sort completar) e referências inválidas (`depends_on` apontando para id inexistente); ambos saem com exit non-zero e mensagem pt-BR. Saída padrão (stdout) é JSON: `{"waves": [["T-01"], ["T-02","T-03"], ["T-04"]], "total_tasks": 4, "total_waves": 3}`. Modo `--format text` imprime `Wave 1: T-01\nWave 2: T-02, T-03\n...` para uso humano.
- **Files to touch:** `plugins/engineering/scripts/compute-waves.sh`, `plugins/engineering/scripts/tests/fixtures/waves-linear.json`, `plugins/engineering/scripts/tests/fixtures/waves-parallel.json`, `plugins/engineering/scripts/tests/fixtures/waves-cycle.json`, `plugins/engineering/scripts/tests/fixtures/waves-bad-ref.json`, `plugins/engineering/scripts/tests/test_compute_waves.sh`
- **Depends on:** [T-02]
- **Verification criteria:**
  - `test -x plugins/engineering/scripts/compute-waves.sh`.
  - `cat plugins/engineering/scripts/tests/fixtures/waves-linear.json | plugins/engineering/scripts/compute-waves.sh | jq -e '.total_waves == 3 and (.waves[0] == ["T-01"])'` exit 0.
  - `cat plugins/engineering/scripts/tests/fixtures/waves-parallel.json | plugins/engineering/scripts/compute-waves.sh | jq -e '.waves[1] | length >= 2'` exit 0 (verifica que tasks paralelas caem na mesma wave).
  - `cat plugins/engineering/scripts/tests/fixtures/waves-cycle.json | plugins/engineering/scripts/compute-waves.sh; test $? -ne 0` (stderr pt-BR contém "ciclo" e lista os ids envolvidos).
  - `cat plugins/engineering/scripts/tests/fixtures/waves-bad-ref.json | plugins/engineering/scripts/compute-waves.sh 2>&1 >/dev/null | grep -qi "referência inválida\|depends_on"` (pt-BR identifica id inexistente).
  - `plugins/engineering/scripts/compute-waves.sh --from-plan plugins/engineering/scripts/tests/fixtures/plan-valid-multi-task.md | jq -e '.total_waves >= 1'` exit 0 (modo conveniente plan→waves).
  - `bash plugins/engineering/scripts/tests/test_compute_waves.sh` exit 0.
- **Notes:** Ordenação dentro de uma wave é alfabética por id para determinismo entre runs. Algoritmo é Kahn (mais simples para detectar ciclo via "sobraram nós").

### T-04 — Implementar `hspec-state.sh` (bash+jq) com matriz de transições e mensagens pt-BR

- **Description:** Único script bash+jq com 3 subcomandos resolvendo as decisões #2/#3/#4. Localiza task ativa via `find_hspec_root` + `.hspec/state.json` (mesmo padrão de `add-decision.sh`). Subcomandos: (a) `get` — imprime status atual no stdout; (b) `assert --expect <s1[,s2,...]>` — exit 0 se `status` ∈ lista; senão emite no stderr `Estado atual: <X>. Esperado: <Y>. Próximo passo: /engineering:<Z>` e exit 10; (c) `transition --to <status>` — valida que (status_atual, status) ∈ matriz legal; se sim, atualiza `state.json` atomicamente (jq + `.tmp` + `mv`) setando `status` e `updated_at` (ISO-8601 UTC); se não, stderr pt-BR explica de qual estado vem e quais transições são legais, exit 11. A matriz de transições é uma função bash `legal_transitions()` (case statement); a tabela `status → próximo-comando` para mensagens é uma função `next_command_for()` (case statement) — **ambas vivem no mesmo arquivo, em seção comentada `# ===== STATE MACHINE TABLES =====` perto do topo, após o parsing de flags e antes do dispatch de subcomandos** (resolve open-for-planner #3). Matriz legal (decisão #4): `initialized→grilling`, `grilling→grilled`, `grilled→planning`, `planning→planned`, `planning→grilled` (único backward), `planned→implementing`, `implementing→implemented`, `implemented→auditing`, `auditing→audited`.
- **Files to touch:** `plugins/engineering/scripts/hspec-state.sh`, `plugins/engineering/scripts/tests/fixtures/state-initialized/.hspec/state.json`, `plugins/engineering/scripts/tests/fixtures/state-initialized/.hspec/tasks/demo/state.json`, `plugins/engineering/scripts/tests/fixtures/state-planning/.hspec/state.json`, `plugins/engineering/scripts/tests/fixtures/state-planning/.hspec/tasks/demo/state.json`, `plugins/engineering/scripts/tests/test_hspec_state.sh`
- **Depends on:** [T-01]
- **Verification criteria:**
  - `test -x plugins/engineering/scripts/hspec-state.sh`.
  - `cd plugins/engineering/scripts/tests/fixtures/state-initialized && bash $OLDPWD/../../hspec-state.sh get` imprime `initialized`.
  - `cd plugins/engineering/scripts/tests/fixtures/state-initialized && bash $OLDPWD/../../hspec-state.sh assert --expect initialized,grilling` exit 0.
  - `cd plugins/engineering/scripts/tests/fixtures/state-initialized && bash $OLDPWD/../../hspec-state.sh assert --expect planned 2>&1 | grep -qE "Estado atual: initialized.*Esperado: planned.*Próximo passo:"` exit 0 e exit code do assert == 10.
  - `cd plugins/engineering/scripts/tests/fixtures/state-initialized && bash $OLDPWD/../../hspec-state.sh transition --to grilling && jq -re '.status' .hspec/tasks/demo/state.json | grep -qx grilling`.
  - Após o transition acima, `jq -re '.updated_at' .hspec/tasks/demo/state.json` retorna string ISO-8601 (regex `^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$`).
  - `cd plugins/engineering/scripts/tests/fixtures/state-planning && bash $OLDPWD/../../hspec-state.sh transition --to grilled` exit 0 (testa backward legal `planning→grilled`).
  - `cd plugins/engineering/scripts/tests/fixtures/state-initialized && bash $OLDPWD/../../hspec-state.sh transition --to audited; test $? -eq 11` (transição ilegal) e stderr em pt-BR menciona "ilegal" ou "não permitida" e lista as transições legais a partir do estado atual.
  - `grep -q "STATE MACHINE TABLES" plugins/engineering/scripts/hspec-state.sh` (a seção comentada existe).
  - `bash plugins/engineering/scripts/tests/test_hspec_state.sh` exit 0 (harness reseta fixtures via git checkout/cópia antes de cada caso para reprodutibilidade).
- **Notes:** Mensagem canônica do `assert`: `Estado atual: <X>. Esperado: <Y>. Próximo passo: /engineering:<Z>`. Quando `--expect` tem múltiplos valores, `<Y>` é a lista separada por " ou ". Para `transition` ilegal, formato: `Transição ilegal: <from> → <to>. Transições legais a partir de <from>: <lista> ou nenhuma`. O harness de teste **deve restaurar** fixtures após mutação (cópia para tmpdir antes de cada caso) — não confiar em `git checkout` durante testes.

### T-05 — Documentar dependências e padrões dos scripts no diretório `scripts/`

- **Description:** Cria um `plugins/engineering/scripts/README.md` curto (não é doc do usuário — é referência interna para futuros scripts) listando: (a) dependências runtime (`bash`, `jq`, `python3>=3.9`, `PyYAML`); (b) convenções (walk-up de `.hspec/`, atomic write `.tmp`+`mv`, mensagens pt-BR em stderr, exit codes padronizados: 2=usage, 3=missing dep, 4=no .hspec, 5-9=state errors, 10=assert fail, 11=illegal transition); (c) como rodar os harnesses de teste (`bash plugins/engineering/scripts/tests/test_*.sh`). Isso ancora as Phase 02 e 03 num contrato compartilhado.
- **Files to touch:** `plugins/engineering/scripts/README.md`
- **Depends on:** [T-02, T-03, T-04]
- **Verification criteria:**
  - `test -f plugins/engineering/scripts/README.md`.
  - `grep -qE "jq|python3|PyYAML" plugins/engineering/scripts/README.md`.
  - `grep -qE "exit code|exit codes" plugins/engineering/scripts/README.md`.
  - `grep -qE "test_extract_plan|test_compute_waves|test_hspec_state" plugins/engineering/scripts/README.md`.
- **Notes:** Único arquivo `.md` desta fase. Não é doc voltada ao usuário final — é contrato interno para Phase 02/03. Mantido curto (≤ 80 linhas).
