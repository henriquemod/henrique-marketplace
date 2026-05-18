---
name: hspec-research
description: Codex-only research gate producing RESEARCH.md for active hspec task; invoked manually in early phases; from phase 03, hspec-create-plan blocks until run when state.research.required is true; does not transition status. Triggers "rodar research gate", "run hspec research", "produce RESEARCH.md", "preciso de research externo", gather external context, prep for hspec-create-plan. NOT for UI research (use hspec-ui-research); NOT for generic web-research backend; NOT to skip gate (use --skip-research on hspec-create-plan).
---

<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/PRECONDITIONS.md
- plugins/engineering/shared/lib/research-schema.json
</required_reading>

> Language policy: see `plugins/engineering/shared/LANGUAGE-POLICY.md`.

> Web-research scope: see `plugins/engineering/shared/PRECONDITIONS.md` (Web-research scope disclaimer).

## Overview

`hspec-research` é uma skill satélite cujo único output é `RESEARCH.md` para a task hspec ativa. Ela executa o gate de pesquisa Codex-only que antes vivia inline em `## Step 1.5 — Research gate (pre-planning)` da skill `hspec-create-plan` — relocação fiel, sem alterar comportamento.

Pontos-chave:

- Esta skill **NÃO transiciona o status da task** (decisão D11). A task permanece em `grilled` antes e depois da execução.
- A skill `web-research` (`plugins/engineering/skills/web-research/SKILL.md`) é **ortogonal**: Q&A ad-hoc multi-backend para perguntas pontuais em qualquer fase. Não substitui nem chama este gate; este gate não substitui nem chama ela.
- `decisions.json` é tratado como **read-only**: este gate nunca muta o arquivo. Divergências viram input advisory para o planner via sub-seção opcional em `RESEARCH.md`.

## Pré-condições

1. Existe uma task ativa registrada em `.hspec/state.json` no campo `active_task`.
2. O status da task ativa deve ser `grilled`. A skill valida via:

   ```bash
   hspec state assert --expect grilled
   ```

   Em caso de assert falho, propaga stderr e sai sem efeito colateral.

3. **NÃO** é executada nenhuma transição de status nesta skill (D11). Em todos os caminhos (sucesso, skip, falha, abort) a task permanece em `grilled`.

## Parâmetros

- `--research`: força re-execução mesmo que `RESEARCH.md` já exista. Antes de sobrescrever, faz backup local em `RESEARCH.md.bak.<UTC-ISO>` (não commitado).
- `--skip-research`: bypass total do gate, independente de marker em `FINDINGS.md` ou de `RESEARCH.md` existente.

## Algoritmo

1. **Reuso por default.** Se `.hspec/tasks/<slug>/RESEARCH.md` já existe e nenhuma flag foi passada, reusa o arquivo e encerra. Garante que `state.json` tem `research.status: completed` (escreve se ainda não estiver).

2. **Bypass explícito.** Se `--skip-research` foi passada, persiste o bloco `research` em `state.json` com `status: skipped` e `skipped_reason: flag`, e encerra.

3. **Auto-detecção de marker em FINDINGS.md.** Caso contrário, faz parsing do `FINDINGS.md` da task procurando a sub-seção `### Needs external research` aninhada sob `## Open for planner` (tolerar variação `## 3. Open for planner`). Pseudocódigo de extração via awk:

   ```
   awk '
     /^## ([0-9]+\. )?Open for planner/ { in_section=1; next }
     in_section && /^### Needs external research/ { in_block=1; next }
     in_block && /^(### |## )/ { in_block=0 }
     in_block { print }
   ' FINDINGS.md
   ```

   Se o bloco está ausente ou vazio (e `--research` NÃO foi forçada), persiste `status: not-needed`, `skipped_reason: no-marker-in-findings`, encerra.

4. **Briefing JSON para o dispatcher.** Se o bloco está presente e não-vazio (ou `--research` foi forçada), monta o briefing conforme schema de ``hspec research dispatch``:

   - `question` + `sub_questions`: conteúdo literal extraído da sub-seção `### Needs external research`.
   - `context`: o arquivo `plugins/engineering/skills/hspec-research/RESEARCH-PROMPT.md` (home desta skill, D10) concatenado com os arquivos de briefing abaixo.
   - `success_criteria` + `output_schema`: conforme contrato do dispatcher.

   **Lista determinística de arquivos de briefing** (fixa, NÃO negociada por execução):

   - `.hspec/tasks/<slug>/TASK.md`
   - `.hspec/tasks/<slug>/FINDINGS.md`
   - `.hspec/tasks/<slug>/decisions.json` (apenas leitura — nunca mutado por esta skill)
   - `.hspec/CONTEXT.md` (se existir)
   - **Todos os arquivos `docs/adr/*.md` se o diretório existir** (escolha travada: glob completo, não subset linkado; se o diretório não existir, skip silencioso).

5. **Invocação do dispatcher.** Chama:

   ```
   hspec research dispatch codex <briefing.json> --reasoning-effort medium
   ```

   `--service-tier` permanece no default até que medição empírica justifique alteração.

   **Restrição de modo não-interativo.** O gate NÃO PODE pedir confirmação interativa por execução. Se `codex exec` exigir tal prompt, a invocação deve usar a flag de sandbox registrada em ``hspec research dispatch``.

   **Backup antes de sobrescrever.** Se `RESEARCH.md` já existe e `--research` foi passada, renomeia para `RESEARCH.md.bak.<UTC-ISO>` antes de sobrescrever. Backup é local — não entra em commit.

## Contrato de saída — `RESEARCH.md`

Escrito em `.hspec/tasks/<slug>/RESEARCH.md`. Contém exatamente **4 seções fixas**:

1. **Contexto externo** — fatos, APIs, comportamentos de bibliotecas, refs documentais.
2. **Pegadinhas e armadilhas** — edge cases, deprecations, incompatibilidades.
3. **Analise de codebase** — pontos do repo afetados, dependências internas relevantes.
4. **Recomendacoes para o planner** — ações concretas que o `plan-builder` deve considerar.

Cada afirmação factual carrega tag de proveniência: `[VERIFIED]` (checado em fonte primária), `[CITED]` (citado de doc/spec linkada), `[ASSUMED]` (inferência do modelo, não verificada).

Se o research divergir de decisões já registradas, escreve uma sub-seção adicional opcional `Recomendacoes para revisitar no grill` — o usuário decide se volta para grill via backward edge legal a partir do consumer skill. **`decisions.json` NUNCA é mutado por esta skill**; divergências são input advisory.

## Tratamento de falha

Se ``hspec research dispatch` codex` retorna exit não-zero, timeout, ou output malformado, a skill apresenta `AskUserQuestion` em pt-BR com 3 opções:

- **Reexecutar** — nova tentativa do dispatcher com o mesmo briefing.
- **Seguir sem research** — equivalente a `--skip-research`, persiste `state.json` com `status: skipped` e `skipped_reason: user-aborted-after-failure`.
- **Abortar** — sai da skill sem tocar no status da task (D11: nenhuma transição). Default-safe.

Default-safe da pergunta: **Abortar**.

## Persistência em `state.json`

Após o gate (qualquer caminho — completed, skipped, failed, not-needed), persiste o bloco `research` plano de 6 campos no topo de `.hspec/tasks/<slug>/state.json` (schema D3):

- `status`: `completed` | `skipped` | `failed` | `not-needed`
- `ran_at`: UTC ISO timestamp ou `null`
- `backend`: `codex` ou `null`
- `model`: `gpt-5.4` ou `null`
- `reasoning_effort`: `medium` ou `null`
- `skipped_reason`: `flag` | `no-marker-in-findings` | `user-aborted-after-failure` ou `null`

Nota: o campo `required` (booleano de gating) **não é gravado nesta fase** — deferido para a fase 03, quando `hspec-create-plan` passa a bloquear até este gate ter rodado.

## Hard rules

1. **`decisions.json` é read-only.** Esta skill nunca muta `decisions.json` — divergências viram sub-seção advisory em `RESEARCH.md`.
2. **Nenhuma transição de status.** A skill não invoca ``hspec state` transition` em nenhum caminho (D11). A task permanece em `grilled`.
3. **`RESEARCH.md` é o único artefato de saída.** Nenhum outro arquivo do repositório é modificado pela skill (além do bloco `research` em `state.json`).
4. **`web-research` permanece intocada.** Esta skill não chama nem substitui a skill `web-research`; são caminhos ortogonais.
