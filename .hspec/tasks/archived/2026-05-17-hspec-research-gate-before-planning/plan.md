---
plan_id: 2026-05-17-hspec-research-gate-before-planning
task_slug: 2026-05-17-hspec-research-gate-before-planning
mode: single-plan
generated: 2026-05-17
iteration: 2
---

# PLAN: hspec research gate before planning

## Summary

Insere o gate de research entre `grilled` e `planning` como pre-condicao inline do skill `hspec-create-plan`. Auto-deteccao via sub-secao `### Needs external research` no FINDINGS.md (escrita pelo grill), execucao via Codex CLI com `--reasoning-effort medium`, artefato `.hspec/tasks/<slug>/RESEARCH.md` com schema enxuto, fallback humano em falha, trilha em `state.json`, e smoke test extendido. Cada task abaixo materializa uma decisao locked ou um Open-for-planner do FINDINGS.

Iter 2 fecha lacunas apontadas pelo alignment-judge: (a) valida empiricamente sandbox/permissoes do `codex exec --cd $PWD` antes de produzir o gate (T-07); (b) redige explicitamente o system prompt enviado ao Codex, incluindo regra literal de procedencia espelhada de `~/.claude/agents/gsd-phase-researcher.md` (T-08); (c) trava a escolha "ADRs = todos sob docs/adr/" com rationale em T-04 e notes.

## Tasks

<task id="T-01">
  <name>Adicionar flags --reasoning-effort e --service-tier ao research-dispatch.sh</name>
  <description><![CDATA[
Materializa a decisao #3: parametrizar effort e tier por call-site para que o gate de planning invoque Codex em medium sem afetar grill/audit (que continuam em low/fast). Adicionar parse das flags `--reasoning-effort <minimal|low|medium|high>` e `--service-tier <fast|priority|default>` ao argparse atual do script, com fallback aos defaults das constantes `CODEX_REASONING_EFFORT` e `CODEX_SERVICE_TIER`. Os valores parseados sobrescrevem as constantes apenas para a invocacao corrente. Validar enum dos valores em pt-BR; erro de validacao = exit 2 (uso invalido) com mensagem clara. Propagar os valores para `invoke_codex` via variaveis locais (nao mutar as constantes globais). Para `gemini` e `claude`, as flags sao aceitas mas ignoradas com aviso em stderr ("flag ignorada para backend X").
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q -- '--reasoning-effort' plugins/engineering/scripts/research-dispatch.sh`
    - `grep -q -- '--service-tier' plugins/engineering/scripts/research-dispatch.sh`
    - Rodar `bash plugins/engineering/scripts/research-dispatch.sh --reasoning-effort foo codex /tmp/x.json` retorna exit 2 com mensagem pt-BR sobre enum invalido
    - Defaults preservados: invocacao sem as flags mantem o comportamento atual (codex em low/fast)
  </verification_criteria>
  <notes><![CDATA[Decisao #3 do FINDINGS. Cuidado para nao quebrar contrato existente de `--strict` (filtro de argumentos posicionais). As novas flags sao key/value e devem ser filtradas antes do parse posicional, semelhante ao tratamento de `--strict`.]]></notes>
</task>

<task id="T-02">
  <name>Extender smoke test com caso Codex medium sem fast tier</name>
  <description><![CDATA[
Materializa a constraint locada em "Open for planner" sobre smoke: adicionar caso de teste live que invoca `research-dispatch.sh codex --reasoning-effort medium --service-tier default` (ou equivalente) para validar que a combinacao de flags introduzida em T-01 funciona ponta-a-ponta com a CLI real do Codex. Manter o caso atual (low/fast) intacto. O novo caso deve aparecer no relatorio tabular ao lado dos existentes, com o mesmo formato de linha (BACKEND/VERDICT/REASONS/FINDINGS/CONF/SOURCES/SUM_LEN/ARTIFACT). Sugestao: identificar o caso novo como `codex-medium` na coluna BACKEND para distinguir do `codex` default.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/research-dispatch-smoke.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q 'reasoning-effort medium' plugins/engineering/scripts/tests/research-dispatch-smoke.sh`
    - Script continua executavel (`test -x plugins/engineering/scripts/tests/research-dispatch-smoke.sh`)
    - Caso `codex` original (low/fast implicito) ainda presente no array de backends/cases
    - Tabela final inclui linha do novo caso quando codex CLI esta instalado
  </verification_criteria>
</task>

<task id="T-03">
  <name>Atualizar FINDINGS-FORMAT.md com a sub-secao Needs external research</name>
  <description><![CDATA[
Materializa a decisao #7 e a constraint da secao 3 do FINDINGS: documentar formalmente que o grill pode (e deve, quando aplicavel) adicionar uma sub-secao markdown `### Needs external research` aninhada dentro de `## 3. Open for planner`. Cada bullet eh uma pergunta concreta destinada ao Codex; sub-questions opcionais como bullets aninhados. Ausencia da sub-secao (ou secao vazia) significa que nenhuma research externa eh necessaria. Update eh aditivo: FINDINGS legados sem a sub-secao continuam validos (gate trata como `not-needed`). Incluir exemplo curto no template e mencionar nas Hard rules que o conteudo da sub-secao eh literalmente o briefing enviado ao backend, sem transformacao.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'Needs external research' plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md`
    - Documento menciona explicitamente que a sub-secao eh opcional/aditiva (FINDINGS legados continuam validos)
    - Exemplo presente mostrando bullets de pergunta dentro da sub-secao sob `## 3. Open for planner`
  </verification_criteria>
  <notes><![CDATA[Decisao #7. Nao tocar em hspec-grill/SKILL.md neste plan — a propagacao para o agente grill em si fica para futura task de polimento; o formato canonico fica aqui ja, e o gate em T-04 ja pode ler arquivos novos.]]></notes>
</task>

<task id="T-07">
  <name>Validar empiricamente sandbox/permissoes do codex exec --cd $PWD</name>
  <description><![CDATA[
Fecha o Open-for-planner #1 (sandbox/permissoes). Antes de T-04 declarar o gate "pronto", precisamos confirmar empiricamente que `codex exec --cd "$PWD" ...` consegue Read/Grep arquivos do workdir sem prompt interativo de permissao por run. A validacao roda como um sub-caso ja no smoke test extendido em T-02: criar um briefing minimo cuja `question` peca explicitamente "leia o arquivo `plan.md` (caminho relativo) e cite a primeira linha"; o output deve mostrar que o Codex leu de fato (resposta nao-vazia com a primeira linha) E o smoke nao deve ter exigido confirmacao interativa (stderr sem prompts tty). Se a validacao falhar (Codex pediu permissao OU nao leu), a remediacao locada eh: documentar no SKILL.md (T-04) o flag/config exata do `codex exec` necessario para leitura nao-interativa do workdir (ex.: `--full-auto`, `--sandbox workspace-write`, ou variavel de ambiente equivalente) e incluir esse flag no invoke do gate via `research-dispatch.sh` (ou via variavel de ambiente exportada antes do invoke). Constraint locado do FINDINGS: o gate NAO pode pedir confirmacao interativa de permissoes a cada run. O resultado dessa task eh: (a) caso de smoke novo `codex-read-workdir` que prova leitura nao-interativa, (b) bloco curto de "Validated" em notes/comentario no proprio `research-dispatch.sh` (ou em comentario topo no smoke script) registrando o veredito empirico, (c) se foi necessario flag extra, registro do flag na invocacao real do gate (sera consumido por T-04).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/research-dispatch-smoke.sh
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
    - `grep -q 'codex-read-workdir\|sandbox\|workdir' plugins/engineering/scripts/tests/research-dispatch-smoke.sh` (existe caso/comentario provando o cenario)
    - Rodar o smoke localmente com Codex CLI instalado completa sem prompt tty interativo (stdin nao-bloqueante; redirecionar `/dev/null` para o stdin do invoke nao causa falha por permissao)
    - Se houver necessidade de flag extra, ela esta documentada em comentario no `research-dispatch.sh` (na funcao `invoke_codex`) E sera referenciada em T-04
    - Caso a validacao confirme que defaults atuais ja bastam, isso fica registrado em comentario explicito ("validated: codex exec --cd $PWD le workdir sem prompt interativo em data-ISO")
  </verification_criteria>
  <notes><![CDATA[Esta task eh empirica — o "deliverable" eh tanto o caso de smoke quanto o registro do veredito (sim/nao precisa de flag). Se a CLI do Codex nao estiver instalada no ambiente do executor, o caso de smoke deve ficar idempotente (skip com aviso, sem falhar) — mesmo padrao dos outros casos do smoke. A remediacao "flag extra" (se necessaria) eh um delta no `invoke_codex` que vale para todos os call-sites; documentar bem para nao quebrar grill/audit.]]></notes>
</task>

<task id="T-08">
  <name>Redigir system prompt do gate (com regra de procedencia do gsd-phase-researcher)</name>
  <description><![CDATA[
Fecha o Open-for-planner #2 (conteudo exato do system prompt). Decisao #5 fixou o schema do output (4 secoes + tags de procedencia); esta task materializa o prompt que extrai isso do Codex. Onde mora: arquivo dedicado `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` (markdown puro, sem frontmatter), lido pelo gate em T-04 e injetado como `context` ou `system_prompt` no briefing JSON enviado ao `research-dispatch.sh`. Justificativa para arquivo dedicado (vs. inline no SKILL.md): o prompt tende a crescer e versionar separado facilita revisao/diff; o SKILL.md cita o arquivo por caminho.

Conteudo obrigatorio do RESEARCH-PROMPT.md:
1. Papel: "Voce eh o phase researcher do hspec — equivalente direto do `gsd-phase-researcher` do GSD, adaptado a tasks focadas."
2. Entradas que o Codex recebera (TASK.md, FINDINGS.md, decisions.json, CONTEXT.md se existir, ADRs sob docs/adr/, briefing-question literal da sub-secao `### Needs external research`).
3. Schema fixo de saida com as 4 secoes da decisao #5: (a) Contexto externo, (b) Pegadinhas e armadilhas, (c) Analise de codebase, (d) Recomendacoes para o planner — com sub-secao opcional "Recomendacoes para revisitar no grill" se divergir do FINDINGS.
4. Regras de procedencia LITERAIS espelhadas de `~/.claude/agents/gsd-phase-researcher.md` (referencia read-only):
   - Tag `[VERIFIED]` = afirmacao confirmada por execucao local (codigo lido, comando rodado).
   - Tag `[CITED]` = afirmacao com link/URL/cita direta de fonte externa confiavel.
   - Tag `[ASSUMED]` = afirmacao que voce esta inferindo ou que nao conseguiu validar deterministicamente.
   - Regra dura literal (copiar palavra-por-palavra do espirito do gsd-phase-researcher): "Nome de pacote vindo de WebSearch eh `[ASSUMED]` mesmo se passar em `npm view`" — porque WebSearch pode retornar typo-squatters que tambem existem no registry. Para virar `[VERIFIED]`, eh preciso conferir docs oficiais + repo + downloads recentes.
   - Toda alegacao factual em qualquer das 4 secoes precisa ter exatamente uma tag.
5. Regra dura: "voce NUNCA muta `decisions.json` — se divergir do grill, escreva na sub-secao `Recomendacoes para revisitar no grill` e o usuario decide".
6. Confianca HIGH/MEDIUM/LOW por bullet na secao (d) Recomendacoes.
7. Idioma: pt-BR (matching o resto do hspec).

`files_to_touch` lista o arquivo a criar; o caminho canonico do gsd-phase-researcher (`~/.claude/agents/gsd-phase-researcher.md`) eh apenas referencia read-only (NAO eh para ser editado — esta fora do repo do plugin), mas o conteudo de procedencia deve ser espelhado/parafraseado dentro do RESEARCH-PROMPT.md para que o prompt seja auto-suficiente.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - Arquivo `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` existe
    - `grep -q 'VERIFIED' plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md`
    - `grep -q 'CITED' plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md`
    - `grep -q 'ASSUMED' plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md`
    - `grep -q 'WebSearch' plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` (a regra literal sobre WebSearch + npm view)
    - `grep -q 'npm view' plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md`
    - Prompt menciona as 4 secoes fixas do output (Contexto externo / Pegadinhas / Analise de codebase / Recomendacoes para o planner)
    - Prompt diz explicitamente "nao muta decisions.json"
    - Prompt menciona confianca HIGH/MEDIUM/LOW na secao de Recomendacoes
    - Prompt eh em pt-BR
  </verification_criteria>
  <notes><![CDATA[Referencia canonica das regras de procedencia: `~/.claude/agents/gsd-phase-researcher.md` (read-only, fora do repo). Nao tente editar esse caminho — apenas inspirar-se. O RESEARCH-PROMPT.md deve ser auto-contido para que o Codex nao dependa de arquivo externo ao briefing.]]></notes>
</task>

<task id="T-04">
  <name>Inserir gate de research como Step 1.5 inline em hspec-create-plan/SKILL.md</name>
  <description><![CDATA[
Coracao do plan. Materializa decisoes #1, #2, #4, #5, #6, #8, #9 em prosa executavel dentro do SKILL.md de hspec-create-plan. O gate vive entre o `assert --expect grilled,planning` (Step 1 atual) e o `transition --to planning` (Step 2 atual). Adicionar uma nova secao "Step 1.5 — Research gate (pre-planning)" descrevendo o algoritmo:

1. Parse das flags do comando: `--research` (force re-run) e `--skip-research` (pula gate independente de marcador).
2. Politica de reuse: se `.hspec/tasks/<slug>/RESEARCH.md` ja existe e nenhuma flag foi passada, reusa (escreve `status: completed` no state.json se ainda nao tiver sido escrito) e segue.
3. Se `--skip-research`: escreve bloco `research` em state.json com `status: skipped`, `skipped_reason: flag` e segue.
4. Caso contrario: parsing automatico de FINDINGS.md procurando a sub-secao `### Needs external research` sob `## Open for planner` (use awk/sed; tolerar variacoes `## 3. Open for planner`). Se ausente/vazia: escrever `status: not-needed`, `skipped_reason: no-marker-in-findings`, seguir.
5. Se presente e nao-vazia (ou `--research` forcado): montar briefing JSON conforme schema do `research-dispatch.sh` (question/sub_questions/context/success_criteria/output_schema). Conteudo a injetar:
   - `question` + `sub_questions`: conteudo literal da sub-secao `### Needs external research`.
   - `context`: o RESEARCH-PROMPT.md (criado em T-08) + concatenacao dos arquivos do briefing.
   - Arquivos de briefing (lista deterministica e fixa, NAO negociada por run):
     - `.hspec/tasks/<slug>/TASK.md`
     - `.hspec/tasks/<slug>/FINDINGS.md`
     - `.hspec/tasks/<slug>/decisions.json`
     - `.hspec/CONTEXT.md` (se existir)
     - **Todos os arquivos `docs/adr/*.md` se o diretorio existir** (escolha travada nesta linha — ver paragrafo de rationale abaixo)
   - Invocar `research-dispatch.sh codex <briefing.json> --reasoning-effort medium` (a flag `--service-tier` permanece no default ate que medicao indique necessidade).
   - Aplicar o flag/config validado em T-07 para garantir leitura nao-interativa do workdir pelo `codex exec`. Constraint locado e re-afirmado no proprio SKILL.md: "o gate NAO pode pedir confirmacao interativa de permissoes a cada run; se o `codex exec` exigir tal prompt, a invocacao deve usar o flag de sandbox apropriado registrado em research-dispatch.sh em T-07".
   - Backup: se `RESEARCH.md` ja existir e estiver sob `--research`, renomeie para `RESEARCH.md.bak.<UTC-ISO>` antes de sobrescrever (backup local, nao commitado).
6. O output do Codex deve conformar ao schema enxuto: 4 secoes fixas — (a) Contexto externo, (b) Pegadinhas e armadilhas, (c) Analise de codebase, (d) Recomendacoes para o planner — com tags de procedencia `[VERIFIED]/[CITED]/[ASSUMED]` em cada alegacao factual (regras espelhadas do gsd-phase-researcher, definidas no RESEARCH-PROMPT.md de T-08). Se a research divergir do FINDINGS, ela escreve uma sub-secao "Recomendacoes para revisitar no grill"; o usuario decide. Research nunca muta `decisions.json`.
7. Falha do Codex (exit nao-zero, timeout, output malformado): AskUserQuestion pt-BR com 3 opcoes — "Reexecutar", "Seguir sem research" (equivalente a `--skip-research`, com nota em state.json `skipped_reason: user-aborted-after-failure` quando aplicavel), "Abortar create-plan". Default-safe = Abortar (abortar = exit do skill; nao transiciona para planning).
8. Persistir bloco `research` em `.hspec/tasks/<slug>/state.json` com os 6 campos: `status` (completed|skipped|failed|not-needed), `ran_at` (UTC ISO ou null), `backend` (codex ou null), `model` (gpt-5.4 ou null), `reasoning_effort` (medium ou null), `skipped_reason` (flag|no-marker-in-findings|user-aborted-after-failure ou null).
9. Mencionar explicitamente em prosa que web-research skill permanece intocada e tem proposito distinto (Q&A avulso multi-backend), enquanto este gate eh Codex-only pre-plan.

**Rationale travado sobre ADRs (fecha Open-for-planner #3):** dois caminhos foram considerados — (A) glob `docs/adr/*.md` (todos) vs. (B) subset linkado por `decisions.links_to`. Escolha: **(A) todos os ADRs sob `docs/adr/` quando o diretorio existir; se nao existir, skip silencioso**. Razao: simplicidade > heuristica de selecao; o Codex em effort medium aguenta o volume tipico de ADRs de um repo hspec (uma dezena no maximo); selecao por link arrisca omitir ADR transversal relevante que nao foi explicitamente linkado. Plan atual nao tem `docs/adr/` no repo (ver `ls docs/adr/` no momento da redacao); a logica eh defensiva ("if dir exists, glob; else skip").

Tambem atualizar a secao "External web research" final do SKILL.md para refletir a nova distincao semantica.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-03,T-07,T-08</depends_on>
  <verification_criteria>
    - `grep -q 'Step 1.5' plugins/engineering/skills/hspec-create-plan/SKILL.md` (ou equivalente claro como "Research gate")
    - `grep -q 'Needs external research' plugins/engineering/skills/hspec-create-plan/SKILL.md`
    - `grep -q -- '--reasoning-effort medium' plugins/engineering/skills/hspec-create-plan/SKILL.md`
    - `grep -q -- '--research' plugins/engineering/skills/hspec-create-plan/SKILL.md` e `grep -q -- '--skip-research' plugins/engineering/skills/hspec-create-plan/SKILL.md`
    - `grep -q 'RESEARCH.md' plugins/engineering/skills/hspec-create-plan/SKILL.md`
    - `grep -q 'RESEARCH-PROMPT.md' plugins/engineering/skills/hspec-create-plan/SKILL.md` (referencia ao arquivo criado em T-08)
    - `grep -q '\.bak\.' plugins/engineering/skills/hspec-create-plan/SKILL.md` (politica de backup com timestamp UTC)
    - `grep -q 'docs/adr' plugins/engineering/skills/hspec-create-plan/SKILL.md` (lista deterministica do briefing inclui ADRs)
    - `grep -q 'sandbox\|confirmacao interativa\|nao-interativa' plugins/engineering/skills/hspec-create-plan/SKILL.md` (constraint de sandbox/permissao reafirmado)
    - SKILL.md menciona os 4 status possiveis: completed, skipped, failed, not-needed
    - SKILL.md menciona AskUserQuestion com 3 opcoes em falha e default-safe Abortar
    - SKILL.md menciona explicitamente que research nao muta decisions.json
    - SKILL.md menciona as 4 secoes fixas do RESEARCH.md e as tags VERIFIED/CITED/ASSUMED
  </verification_criteria>
  <notes><![CDATA[Decisoes #1, #2, #4, #5, #6, #8, #9 + Open-for-planner #1/#2/#3. Esta task eh prosa em markdown — nao adiciona codigo bash inline alem dos comandos ja convencionados nas outras steps do skill. O algoritmo de parsing da sub-secao do FINDINGS pode ser descrito como pseudocodigo (awk para extrair bloco entre `### Needs external research` e a proxima `### ` ou `## `). O briefing JSON passado ao research-dispatch.sh deve respeitar o schema atual do script (question/sub_questions/context/success_criteria/output_schema). A escolha "todos ADRs" esta travada no corpo da task — alignment-judge nao deve mais ver isso como aberto.]]></notes>
</task>

<task id="T-05">
  <name>Adicionar nota de distincao semantica em web-research skill</name>
  <description><![CDATA[
Constraint locada em "Suggested entry points": nao alterar comportamento da skill `web-research`, mas adicionar nota curta (1-2 paragrafos) em `SKILL.md` deixando claro que este skill eh Q&A avulso multi-backend (gemini/codex/claude) durante grill/audit, enquanto o gate de research pre-plan implementado em hspec-create-plan eh canal separado, Codex-only, com schema fixo. A nota deve apontar o leitor para `plugins/engineering/skills/hspec-create-plan/SKILL.md` para entender o gate. Nenhuma mudanca em CONTRACTS.md alem desta referencia cruzada (se aplicavel ao tom do arquivo). Decisao #4.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/web-research/SKILL.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - `grep -q 'hspec-create-plan' plugins/engineering/skills/web-research/SKILL.md`
    - Nota explicita que web-research nao eh o gate pre-plan
    - Nenhuma mudanca no comportamento documentado da skill (apenas adicao informativa)
  </verification_criteria>
</task>

<task id="T-06">
  <name>Documentar o bloco research no schema do state.json da task</name>
  <description><![CDATA[
Decisao #9. O `hspec-state.sh` ja le/escreve `state.json` de forma opaca para campos que nao toca, entao o gate em T-04 pode escrever o bloco `research` diretamente via `jq` (semelhante ao que ja eh feito para `pr_url`/`shipped_at`/`implementation`). Esta task formaliza o schema do bloco no cabecalho de comentarios do `hspec-state.sh` (junto com a documentacao ja existente de campos como `pr_url`, `ticket`, etc.), para que futuros leitores saibam que o campo existe e qual sua semantica. Nao adicionar subcomando dedicado — o gate escreve direto via jq inline no skill (mantido em T-04). Apenas a documentacao do shape entra aqui:

  research              objeto opcional escrito pelo gate de research em hspec-create-plan
    status              completed | skipped | failed | not-needed
    ran_at              ISO-8601 UTC ou null
    backend             "codex" ou null
    model               id do modelo (ex: "gpt-5.4") ou null
    reasoning_effort    "medium" ou null
    skipped_reason      flag | no-marker-in-findings | user-aborted-after-failure ou null
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - `grep -q 'research' plugins/engineering/scripts/hspec-state.sh` no bloco de cabecalho de documentacao
    - Documentacao lista os 6 campos do objeto research
    - Documentacao lista os 4 status possiveis
    - Nenhum subcomando novo adicionado (script continua aceitando o mesmo conjunto de subcomandos)
  </verification_criteria>
  <notes><![CDATA[Decisao #9. Mantemos a escrita do bloco fora do hspec-state.sh para evitar inflar o script com subcomando especifico; o gate em T-04 escreve via jq inline (padrao ja usado em outros pontos do projeto). Se no futuro surgir necessidade de validacao formal, vira task nova.]]></notes>
</task>
