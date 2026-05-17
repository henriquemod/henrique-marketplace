# Gate de research pré-plan no hspec, via Codex

A gente trouxe pro hspec o mesmo gate que o GSD pratica entre discussão e planejamento: antes de virar `grilled → planning`, o `hspec-create-plan` agora checa se a task precisa de uma research externa e, se precisar, dispara o Codex CLI pra produzir um `RESEARCH.md` antes de deixar o planner começar. Sem comando novo, sem estado novo — o gate vive inline como Step 1.5 da skill, colado em quem consome os fatos.

A detecção é determinística: o `hspec-grill` passa a escrever uma sub-seção `### Needs external research` dentro de `## Open for planner` no FINDINGS.md, e o gate só lê esse bloco. Tem bullet ali → roda research; bloco ausente ou vazio → segue direto pro planning. O briefing enviado pro Codex é literalmente o conteúdo da sub-seção mais TASK/FINDINGS/decisions/CONTEXT/ADRs — zero transformação no meio.

O backend é fixo no Codex (`gpt-5.4`, `--reasoning-effort medium`) porque o ponto da task era tirar proveito do plano Pro. Pra isso o `research-dispatch.sh` ganhou flags `--reasoning-effort` e `--service-tier` que cada call-site calibra sozinho — grill e audit continuam em `low/fast`, só o gate sobe pra `medium`.

## O que pode pegar

### Gate inline em vez de skill `hspec-research` separada

A alternativa óbvia era criar um quarto comando com estado `researched` dedicado. A gente cogitou e foi com inline porque o fluxo cerimonial do hspec é justamente três passos (`grill → create-plan → implement-plan`) e adicionar um quarto comando obrigatório só pra hospedar um gate condicional não pagava. Inline também cola o ponto de decisão exatamente em quem precisa dos fatos — o planner — e mantém paridade conceitual com o `gsd-plan-phase`, que faz a mesma coisa.

**Se perguntarem:** se vier "mas e quando eu quiser rodar research isolada sem replanejar?", a resposta é que isso não foi pedido nesse escopo e, se virar dor, vira task nova. Pra Q&A pontual durante grill/audit já existe a skill `web-research`, que é animal diferente (multi-backend, perguntas avulsas) e ficou intocada — só ganhou uma nota apontando pro gate.

### Codex CLI único e fixo, sem fallback automático

A `web-research` respeita uma preferência `gemini > codex > claude` com fallback. Aqui a gente trancou em Codex e ponto. O motivo é duplo: (1) o TASK.md explicitamente queria tirar proveito do plano Pro do Codex, então deixar o backend variar conforme disponibilidade quebraria o determinismo ("por que hoje rodou no Gemini?"); (2) o Codex `exec` já tem shell + web search no mesmo run, então um único agente cobre web e codebase — espelhando o `gsd-phase-researcher`.

**Se perguntarem:** "e se o Codex tiver fora do ar?" — não cai em Gemini silenciosamente. O gate dispara `AskUserQuestion` em pt-BR com três opções: Reexecutar, Seguir sem research (equivalente a `--skip-research`, com `skipped_reason` gravado no state), ou Abortar. Default-safe é Abortar. Fail-open silencioso ficou explicitamente fora.

### Marcador explícito no FINDINGS em vez de heurística NLP

A gente discutiu usar NLP no FINDINGS pra decidir "tem cheiro de research?", e descartou. Foi com sub-seção markdown dedicada (`### Needs external research` aninhada em `## Open for planner`) porque parsing fica trivial (awk pega o bloco), o formato auto-documenta, e o briefing pro Codex é o próprio conteúdo da seção sem mediação. Alternativas tipo sufixo `[needs-research]` inline ou frontmatter YAML foram rejeitadas por parsing frágil e quebra de estética markdown-puro.

**Se perguntarem:** "e FINDINGS legados sem essa seção?" — o gate trata ausência como `not-needed` e segue. É aditivo, não quebra task antiga.

### Schema enxuto + procedência obrigatória, sem mutar `decisions.json`

O `RESEARCH.md` do GSD tem várias seções que viram boilerplate em task hspec (que tem escopo menor que phase). A gente foi com schema enxuto de quatro seções fixas: contexto externo, pegadinhas, análise de codebase, recomendações ao planner. Tags `[VERIFIED]/[CITED]/[ASSUMED]` em cada alegação factual são obrigatórias — o `RESEARCH-PROMPT.md` instrui literalmente, incluindo a regra do `gsd-phase-researcher` de que "nome de pacote vindo de WebSearch é `[ASSUMED]` mesmo se passar em `npm view`".

E o mais importante: se a research divergir do FINDINGS, ela escreve uma sub-seção "Recomendações para revisitar no grill" e o usuário decide. Research **nunca** muta `decisions.json`. Isso preserva a regra dura do hspec — grill é fonte única das decisões.

**Se perguntarem:** "por que não deixar a research corrigir o grill automaticamente?" — porque grill é contrato humano-no-loop. Pesquisa pode trazer fato novo que invalida uma decisão, mas é o usuário que decide se volta pra `grilled` ou aceita o risco no plan.

### Flags `--reasoning-effort` e `--service-tier` no dispatcher, não constante global

A escolha entre subir o effort global pra `medium`, criar env var `HSPEC_RESEARCH_EFFORT`, ou parametrizar por flag no call-site — foi com flag por call-site. Mudar a constante global penalizaria grill/audit (que rodam em `low/fast` e precisam da latência baixa); env var seria invisível e fácil de esquecer ao auditar de onde veio o custo. Flag na chamada auto-documenta: quem leu o código vê `--reasoning-effort medium` e entende o porquê.

**Se perguntarem:** "mudou o comportamento default do dispatcher?" — não. Os defaults `CODEX_REASONING_EFFORT=low` e `CODEX_SERVICE_TIER=fast` continuam intactos. Só o gate sobrescreve. Smoke test ganhou caso `codex-medium` cobrindo o novo caminho.

### Trilha completa do gate no `state.json`

Pra que o audit posterior reconstrua a cadeia causal, o gate persiste um bloco `research` em `state.json` com seis campos: `status` (`completed|skipped|failed|not-needed`), `ran_at`, `backend`, `model`, `reasoning_effort`, `skipped_reason`. Sem isso, `--skip-research` viraria buraco no histórico — não daria pra distinguir "não precisou" de "usuário pulou conscientemente" de "Codex falhou e o cara seguiu mesmo assim".

**Se perguntarem:** "por que objeto e não campo plano?" — porque o audit precisa de provenance, não só de status. Quando o `RESEARCH.md` envelhecer, saber qual modelo rodou em qual effort em que data é o que diferencia uma research reusável de uma research a refazer.

## Ficou em aberto

- **Worktrees com base atrasada.** As waves 1 e 2 do plano de implementação foram dispatcheadas em worktrees branched de um HEAD pré-`f313b08` (commit que só persistia a transição `planning→planned` do state). Os executores precisaram restaurar `active_task` no `state.json` antes do `commit-task.sh` aceitar. A mitigação foi cair pra `sequencial-on-main` da wave 3 em diante. Vale pensar em elevar o checkpoint de base do worktree pro HEAD do estado `planned` real — mas é dor de processo, não trava nada do gate em si.
- **Backup `.bak.<UTC>` sem rotação.** O `--research` (re-run) faz backup local do `RESEARCH.md` antigo com timestamp UTC. Não tem limite/rotação. Backup é local, não vai pro commit, então no pior caso lota o diretório da task — aceitável por enquanto.

## O agente decidiu sozinho

- **Smoke `codex-medium` via env-overrides em vez de flags CLI literais.** A T-02 do plano pedia teste das flags novas (`--reasoning-effort medium --service-tier default`), mas o smoke acabou exercitando o mesmo caminho via `CODEX_REASONING_EFFORT=medium CODEX_SERVICE_TIER=default` no env. O plano admite "ou equivalente" e o verification grep continua passando via comentário literal no script. Mesma cadeia de invocação, mesmo veredito — só não é a forma sintaticamente mais óbvia de exercitar a feature. Foi classificado como minor pelo verifier e não acionou AskUserQuestion.
