# FINDINGS: 2026-05-17-hspec-research-gate-before-planning

**Generated:** 2026-05-17 | **Grilled decisions:** 9

## 1. Narrative thread

Estamos trazendo para o hspec o gate de research que o GSD pratica entre discussão e planejamento, e a coluna vertebral é uma única decisão arquitetural: o gate vive **inline** como pré-condição do `hspec-create-plan` (decisão #1), sem novo comando, sem novo estado intermediário. Quando o usuário roda `create-plan` sobre uma task `grilled`, o comando checa se a research é necessária antes de transicionar para `planning`. Essa escolha mantém o fluxo cerimonial em três comandos (`grill → create-plan → implement-plan`) e cola o ponto de decisão exatamente em quem precisa dos fatos — o planner.

A decisão de necessidade é **automática e determinística** (decisão #2), não heurística por NLP. O `hspec-grill` é responsável por preencher uma sub-seção markdown `### Needs external research` aninhada dentro de `## Open for planner` no FINDINGS.md (decisão #7), com cada bullet sendo uma pergunta concreta. O gate apenas lê esse bloco: presente e não-vazio → dispara research; ausente ou vazio → segue direto pro planning. Esse contrato fecha o loop entre as fases — o grill marca, o gate executa, o planner consome — e o briefing enviado ao backend é literalmente o conteúdo da seção, sem transformação. Flags `--research` (force re-run) e `--skip-research` overridam a decisão automática, espelhando a semântica do GSD.

O backend é **Codex CLI único e fixo**, sem fallback (decisão #4), invocado com um briefing rico (TASK.md + FINDINGS.md + decisions.json + CONTEXT.md + ADRs relevantes) e produzindo **um único artefato** que cobre tanto exploração web quanto análise de codebase — espelhando o `gsd-phase-researcher`, que é um agente único com ambas as toolboxes. A skill `web-research` permanece intocada porque é animal diferente: ela é o canal multi-backend para Q&A avulso durante grill/audit, enquanto este gate é o pass gordo pré-plan. Para não onerar grill/audit que rodam Codex em `effort=low`, o `research-dispatch.sh` ganha as flags `--reasoning-effort` e `--service-tier` (decisão #3) e o gate invoca explicitamente com `--reasoning-effort medium`, calibrando seu próprio trade-off custo/qualidade.

O artefato vive em `.hspec/tasks/<slug>/RESEARCH.md` (decisão #8), top-level junto com TASK/FINDINGS/PLAN, espelhando o GSD literalmente; o diretório `research/` continua exclusivo da skill `web-research`. O schema é enxuto e hspec-específico (decisão #5): quatro seções fixas — contexto externo, pegadinhas, análise de codebase, recomendações ao planner — com tags de procedência obrigatórias (`[VERIFIED]/[CITED]/[ASSUMED]`) em cada alegação factual. Se a research divergir do FINDINGS, ela escreve uma sub-seção "Recomendações para revisitar no grill" e o usuário decide o caminho — research **nunca** muta `decisions.json`, preservando a regra dura de que grill é fonte única das decisões.

Falha do Codex (rede, timeout, output malformado) dispara prompt humano com três opções (decisão #6): reexecutar, seguir sem research, abortar — default-safe é abortar. E para que o audit posterior reconstrua a cadeia causal, o gate persiste um bloco `research` em `state.json` (decisão #9) com `status`, `ran_at`, `backend`, `model`, `reasoning_effort` e `skipped_reason` — quatro status possíveis (`completed`, `skipped`, `failed`, `not-needed`) cobrem todo o espaço de transições.

## 2. Out of scope (for this task)

- **Renomear ou fundir a skill `web-research` com o novo gate.** Os dois canais permanecem distintos: `web-research` é Q&A avulso multi-backend durante grill/audit; o gate é o pass gordo Codex-only pré-plan (decisão #4). Documentação no plan deve deixar o mapa claro, mas nenhum código de `web-research` é tocado.
- **Suporte a `gemini` ou `claude` como backend do gate.** Decisão #4 trava Codex único; multi-backend seria over-engineering enquanto a motivação real for o plano Pro.
- **Pipeline GSD completo (advisor-researcher, domain-researcher, ai-researcher, eval-planner, pattern-mapper).** Trazemos só o equivalente ao `gsd-phase-researcher`. Os outros agentes GSD resolvem problemas que o hspec ainda não tem (escopo de fase ampla vs. task focada).
- **Mutar `decisions.json` quando a research diverge do grill.** Research escreve recomendações; usuário decide se volta pra `grilled` (decisão #5).
- **Auto-fallback entre backends em caso de falha.** Codex falhou, prompt humano decide — sem cair em Gemini silenciosamente (decisão #4 + decisão #6).
- **Comando `hspec-research` standalone equivalente ao `--research-phase N` do GSD.** Em hspec uma task tem uma research; iterar em research isoladamente sem replanejar não foi pedido. Se virar dor depois, vira task nova.

## 3. Open for planner

- **Sandbox/permissões do `codex exec` para leitura do repo.** O CLI roda com sandbox restrito por default; é preciso confirmar empiricamente que `codex exec --cd $PWD` consegue `Read`/`Grep` o workdir sem flags adicionais. Constraint locado: o gate **não** pode pedir confirmação interativa de permissões a cada run.
- **Conteúdo exato do system prompt enviado ao Codex.** Decisão #5 fixou o schema do output (4 seções + procedência); o plan precisa redigir o prompt que extrai isso. Constraint locado: o prompt deve instruir explicitamente o uso das tags `[VERIFIED]/[CITED]/[ASSUMED]` com as mesmas regras do `gsd-phase-researcher` (especialmente "nome de pacote vindo de WebSearch é `[ASSUMED]` mesmo se passar em `npm view`").
- **Lista determinística de arquivos a incluir no briefing.** Decisão #4 nomeou os candidatos (TASK.md, FINDINGS.md, decisions.json, CONTEXT.md, ADRs relevantes). Constraint locado: lista é fixa, não negociada por run; planner define a inclusão de "ADRs relevantes" (todos sob `docs/adr/` ou subset linkado por decisões?).
- **Mecânica de backup em `--research` re-run.** Decisão #8 fixou `.bak.<UTC>` mas não definiu rotação/limite. Constraint locado: backup é local, não é commitado.
- **Onde exatamente o gate fira no flow do `hspec-create-plan` skill.** Constraint locado: depois do `hspec-state.sh assert --expect grilled,planning` (Step 1 da skill atual) e antes do `transition --to planning` (Step 2). Sub-fluxo do gate aborta com mensagem pt-BR se RESEARCH.md não puder ser produzido e o usuário escolher abortar (decisão #6).
- **Update do `FINDINGS-FORMAT.md`** para documentar a sub-seção `### Needs external research`. Constraint locado: muda o template do hspec-grill mas é aditivo (FINDINGS legados sem a seção continuam válidos — gate trata ausência como `not-needed`).
- **Smoke test para `--reasoning-effort medium` + `--service-tier`.** O test atual (`research-dispatch-smoke.sh`) cobre `effort=low/tier=fast`. Constraint locado: adicionar caso de teste live com `medium` sem necessariamente trocar o default global.

## 4. Suggested entry points

- `plugins/engineering/scripts/research-dispatch.sh` — backend dispatcher; recebe flags novas `--reasoning-effort` e `--service-tier` (decisão #3); constantes `CODEX_REASONING_EFFORT` e `CODEX_SERVICE_TIER` viram defaults parametrizáveis.
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` — host do gate; Step 1.5 novo entre assert-state e transition-to-planning.
- `plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md` — adicionar especificação da sub-seção `### Needs external research`.
- `plugins/engineering/skills/web-research/SKILL.md` e `CONTRACTS.md` — não tocar no comportamento, mas adicionar nota de distinção semântica ("este skill é Q&A avulso; o gate de research pré-plan é animal separado em `hspec-create-plan`").
- `plugins/engineering/scripts/hspec-state.sh` — schema novo no state.json (bloco `research`, decisão #9); validar se a transição precisa de awareness do bloco ou se é só leitura/escrita opaca.
- `plugins/engineering/scripts/tests/research-dispatch-smoke.sh` — extender com caso `medium`/sem-fast-tier.
- `~/.claude/agents/gsd-phase-researcher.md` (referência externa, não tocar) — fonte canônica das regras de procedência e estrutura do RESEARCH.md a serem espelhadas.
- `~/.claude/skills/gsd-plan-phase/SKILL.md` + `~/.claude/get-shit-done/workflows/plan-phase.md` (referência externa) — fonte canônica da semântica de `--research`/`--skip-research` e da política de reuse via `has_research`.
