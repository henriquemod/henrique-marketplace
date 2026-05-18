---
plan_id: 2026-05-18-offload-execucao-codex-gemini/phase-03
task_slug: 2026-05-18-offload-execucao-codex-gemini
mode: multi-phase
phase: "03-codex-auditor-integration"
generated: 2026-05-18
iteration: 1
---

# PLAN: Phase 03 — codex-auditor integration

Pre-condições (assumidas, NÃO incluídas como tasks):

- Phase 01 concluída: `.hspec/config.json` expõe `agents.audit` (default `"claude"`); leitor de config retorna o valor.
- Phase 02 estabelece o padrão de localização para agents Codex em `plugins/engineering/agents/` (ex.: `codex-executor.md`). Esta fase segue o mesmo padrão, mas NÃO depende de phase 02 estar concluída.

## Tasks

<task id="T-01">
  <name>Criar agent definition codex-auditor</name>
  <description><![CDATA[
Criar `plugins/engineering/agents/codex-auditor.md` espelhando o papel de `debriefing-code-judge.md` (basis), porém adaptado para invocação via Codex CLI.

Conteúdo obrigatório do prompt:
- Mesmo escopo de avaliação que `debriefing-code-judge` (code-quality audit; produz seção compatível com o schema atual de `AUDIT.md`).
- Modelo fixo `gpt-5.5`.
- Effort fixo `"high"` via flag `-c model_reasoning_effort=high` (D3: auditor SEM escalation ladder; attempt sempre `1`).
- Output do agente DEVE ser texto que se encaixe no schema existente consumido pelo orquestrador `hspec-audit` (mesmas seções/headings que o `debriefing-code-judge` produz hoje).
- Sem pre-flight auth check (D9); falhas propagam como exit-code não-zero.

DECISÃO-DE-PLANEJADOR-A-VERIFICAR-EM-IMPLEMENT-TIME (FINDINGS §4, open-for-planner):
preferir `codex review` se seu output couber no schema de `AUDIT.md`; caso contrário usar `codex exec` com prompt review-style. A escolha deve ser documentada no próprio agent file e validada em T-03.

Não duplicar a resolução do diretório de agents — seguir o mesmo path usado por phase 02 para `codex-executor`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/codex-auditor.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/agents/codex-auditor.md`.
    - `grep -q 'gpt-5.5' plugins/engineering/agents/codex-auditor.md`.
    - `grep -q 'model_reasoning_effort=high' plugins/engineering/agents/codex-auditor.md`.
    - `grep -Eq 'codex (review|exec)' plugins/engineering/agents/codex-auditor.md`.
    - `grep -qi 'attempt' plugins/engineering/agents/codex-auditor.md` e confirma que descreve attempt fixo `1` (sem escalation).
  </verification_criteria>
  <notes><![CDATA[
Basis: `plugins/engineering/agents/debriefing-code-judge.md`. NÃO alterar `debriefing-narrative-judge.md` (D8).
  ]]></notes>
</task>

<task id="T-02">
  <name>Branch agents.audit no orquestrador hspec-audit</name>
  <description><![CDATA[
Atualizar `plugins/engineering/skills/hspec-audit/SKILL.md` (e quaisquer helpers que ele referencie no mesmo diretório) para:

1. Ler `agents.audit` via o leitor de config entregue em phase 01.
2. Quando `agents.audit == "codex"`: despachar `codex-auditor` (em vez de `debriefing-code-judge`) EM PARALELO com `debriefing-narrative-judge` — espelhando exatamente a shape de dispatch paralelo atualmente usada para code-judge + narrative-judge.
3. Quando `agents.audit == "claude"` (default) ou ausente: comportamento atual preservado (dispatch `debriefing-code-judge` + `debriefing-narrative-judge`).
4. `debriefing-narrative-judge` permanece em Claude em AMBOS os branches (D8).
5. Consolidação final em `AUDIT.md` mantém o formato atual (ver `AUDIT-FORMAT.md`); o verdict do `codex-auditor` substitui 1-para-1 a seção que o `debriefing-code-judge` produzia.

Sem pre-flight auth check (D9): falhas do Codex propagam exit-code não-zero ao usuário.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q 'agents.audit' plugins/engineering/skills/hspec-audit/SKILL.md`.
    - `grep -q 'codex-auditor' plugins/engineering/skills/hspec-audit/SKILL.md`.
    - `grep -q 'debriefing-narrative-judge' plugins/engineering/skills/hspec-audit/SKILL.md` (continua presente em ambos branches).
    - `grep -qi 'paralel' plugins/engineering/skills/hspec-audit/SKILL.md` (dispatch paralelo documentado).
    - Inspeção manual: branch `"codex"` despacha `codex-auditor` + `debriefing-narrative-judge`; branch default mantém `debriefing-code-judge` + `debriefing-narrative-judge`.
    - `plugins/engineering/skills/hspec-audit/AUDIT-FORMAT.md` permanece inalterado (schema consumer-side preservado).
  </verification_criteria>
  <notes><![CDATA[
Se SKILL.md referenciar helpers (scripts/sub-docs) no mesmo diretório que precisem de edição para o branch, incluí-los aqui — auditar via `ls plugins/engineering/skills/hspec-audit/` antes de editar.
  ]]></notes>
</task>

<task id="T-03">
  <name>Telemetria: log stdout e JSONL run-record</name>
  <description><![CDATA[
Garantir que a invocação do `codex-auditor` (via T-01 + T-02) emita telemetria conforme D11:

1. Capturar stdout do `codex review` (ou `codex exec`, conforme decisão verificada em T-01) para:
   `.hspec/tasks/<slug>/logs/codex-auditor-<task-id>.log`.
2. Append de UMA linha JSONL em `.hspec/tasks/<slug>/codex-runs.jsonl` (MESMO arquivo usado pelo executor de phase 02) com schema EXATO:
   `{"task_id": "...", "agent": "codex-auditor", "model": "gpt-5.5", "effort": "high", "exit_code": <int>, "duration_s": <number>, "attempt": 1}`.
3. `attempt` SEMPRE `1` (auditor não tem escalation — D3).
4. Diretório `logs/` criado se não existir.

A lógica pode viver no agent file (T-01), no SKILL.md (T-02) ou em helper dedicado — escolher o local que minimize duplicação com phase 02; documentar a escolha.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/codex-auditor.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
    - `grep -q 'codex-auditor-.*\.log' plugins/engineering/agents/codex-auditor.md plugins/engineering/skills/hspec-audit/SKILL.md`.
    - `grep -q 'codex-runs.jsonl' plugins/engineering/agents/codex-auditor.md plugins/engineering/skills/hspec-audit/SKILL.md`.
    - `grep -q '"agent": "codex-auditor"' plugins/engineering/agents/codex-auditor.md plugins/engineering/skills/hspec-audit/SKILL.md` (schema literal documentado).
    - `grep -q '"attempt": 1' plugins/engineering/agents/codex-auditor.md plugins/engineering/skills/hspec-audit/SKILL.md`.
    - Inspeção: schema JSONL contém exatamente as chaves `task_id, agent, model, effort, exit_code, duration_s, attempt`.
  </verification_criteria>
</task>

<task id="T-04">
  <name>Testes: branch codex em hspec-audit + telemetria</name>
  <description><![CDATA[
Adicionar/atualizar testes (seguir convenção bats vendored já usada no repo — inspecionar `tests/` ou diretório equivalente antes de criar) cobrindo:

1. `agents.audit == "codex"` no config → orquestrador `hspec-audit` toma o branch codex (despacha `codex-auditor`).
2. No mesmo cenário, `debriefing-narrative-judge` AINDA é despachado em paralelo (não foi substituído).
3. `agents.audit` ausente ou `"claude"` → branch default (despacha `debriefing-code-judge`); regressão preservada.
4. Quando o codex-auditor roda, uma linha JSONL é apendada a `.hspec/tasks/<slug>/codex-runs.jsonl` com schema exato `{task_id, agent: "codex-auditor", model: "gpt-5.5", effort: "high", exit_code, duration_s, attempt: 1}`.
5. Stdout é redirecionado para `.hspec/tasks/<slug>/logs/codex-auditor-<task-id>.log`.

Codex CLI deve ser stubado/mockado (não exige binário real em CI).
  ]]></description>
  <files_to_touch>
    - tests/hspec-audit/codex-auditor-branch.bats
  </files_to_touch>
  <depends_on>T-02,T-03</depends_on>
  <verification_criteria>
    - `test -f tests/hspec-audit/codex-auditor-branch.bats`.
    - Suite roda e passa (comando de teste padrão do repo; ex. `bats tests/hspec-audit/codex-auditor-branch.bats`).
    - Suite contém asserts para: branch codex tomado; narrative-judge dispatched em paralelo; branch default preservado; JSONL line com schema correto; log file criado.
    - `grep -q 'codex-runs.jsonl' tests/hspec-audit/codex-auditor-branch.bats`.
    - `grep -q 'debriefing-narrative-judge' tests/hspec-audit/codex-auditor-branch.bats`.
  </verification_criteria>
  <notes><![CDATA[
Se o caminho `tests/hspec-audit/` não existir, criar o diretório seguindo o layout já vigente para outros testes bats do plugin engineering. Confirmar localização real antes de escrever o arquivo.
  ]]></notes>
</task>
