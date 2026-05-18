# Harness próprio pra rodar planejamento no DeepSeek com review do Codex

A gente queria parar de pagar token Anthropic pra carga pesada de planejamento. A ideia foi montar um harness em Python que fala com endpoint OpenAI-compatible (DeepSeek é o primeiro provider configurado, mas o módulo não carrega o nome "deepseek" — `llm_harness` mesmo, com config por provider), e plugar isso no `hspec-create-plan` como uma engine opcional. Quem escolhe Claude+gsd-planner continua com o caminho de hoje sem mudança nenhuma; quem escolhe a engine nova roda DeepSeek-v4-pro pra gerar o `PLAN.md` e depois passa pelo Codex pra revisar.

O harness mora em `plugins/engineering/shared/lib/llm_harness/` com um wrapper bash fino exposto como `hspec harness run <provider> <briefing.json>`. Ele faz tool loop com fs read-only (sob path allowlist), normaliza reasoning trace por provider, escreve o artefato final em disco e cospe só o path no stdout. Reasoning, content e tool calls saem em stream pelo stderr e em `live.txt` dentro do run dir, dá pra `tail -f` em outro terminal.

O caminho novo dentro do `hspec-create-plan` é um loop PASS/REVISE/BLOCK de até 3 iterações: harness gera, Codex revisa (via dispatcher que já existe), se vier REVISE replaneja, se vier PASS encerra, se vier BLOCK aborta. Tudo isso passa por path no disco — o orquestrador Claude nunca vê o `PLAN.md` cheio.

## O que pode pegar

### Por que provider-agnostic se o caso de uso é só DeepSeek?

A primeira versão da intenção falava em "deepseek harness", mas swap de provider (OpenRouter principalmente) é requisito real de curto prazo, não hipótese. A gente cogitou ficar com `deepseek_harness` hardcoded e refatorar depois, mas renomear módulo Python depois é caro (imports, paths, slug em todo lugar). Então o módulo nasceu como `llm_harness` com uma struct `{ name, base_url, api_key_env, default_model, capabilities }` por provider, e DeepSeek entrou como o primeiro registrado em `providers.py`. Custo de fazer agora foi praticamente zero porque o SDK `openai` já é o protocolo comum.

**Se perguntarem:** se vier "mas isso não é over-engineering pra um único provider?", a resposta é que o usuário declarou OpenRouter como próximo passo concreto, não como "talvez no futuro". E se vier "por que não classes herdadas em vez de struct de config?", é porque o comportamento é o mesmo entre providers OpenAI-compatible — o que muda é dado, não código. Herança aqui inflaria sem ganho.

### Stdout só com o path do artefato

O caso de uso é orquestrador Anthropic delegando pra DeepSeek/Codex. Se o harness cospe o `PLAN.md` no stdout, o Bash tool do Claude captura aquilo e o ganho de offload some — você paga token Anthropic pra ler de volta o que pediu pro DeepSeek escrever. Então a regra é: harness escreve o artefato em disco de forma determinística (código Python puro, zero token), valida contra `output_schema` opcional antes de gravar, e imprime APENAS o path. Os próximos passos do pipeline (Codex review) leem o arquivo direto do disco, no processo deles. Mesmo padrão do `hspec research dispatch` que já tá em produção.

**Se perguntarem:** se vier "e se eu precisar do conteúdo no orquestrador pra decidir próximo passo?", a saída é o harness ou um judge produzir um digest curto separado (estilo summary/gaps do web-research) — esse aí entra no contexto. O artefato cheio continua proibido. Se vier "e write_file como tool do agente?", a gente cortou de propósito: write é responsabilidade do harness, não do LLM. Reabre edit protocol, path safety, sandbox — escopo que não tinha demanda.

### Streaming em 3 canais (stdout / stderr / live.txt)

Streaming nativo do SDK contra DeepSeek é grátis tecnicamente, e UX de acompanhar plan generation em tempo real é valor real (um subagent ou humano olhando quer ver o reasoning acontecendo). Mas streaming pelo stdout fura a regra do contrato acima. A saída foi separar semanticamente: stdout fica com o path (protocolo), stderr recebe chunks human-readable prefixados (`[reasoning]`, `[content]`, `[tool_call]`, `[tool_result]`) que o Bash tool do orquestrador descarta, e `live.txt` no run dir mirror do stderr pra inspeção pós-mortem ou `tail -f` em outro terminal. Trajectory.jsonl continua sendo a fonte estruturada canônica; live.txt é a versão pra olho humano.

**Se perguntarem:** se vier "e se o Bash tool capturar stderr no resultado?", a gente documentou fallback: dropa o canal stderr e mantém só stdout-path + live.txt. Não trava implementação se a hipótese não se sustentar. Se vier "por que não mandar streaming pro orquestrador via síntese intermediária?", complexidade extra sem ganho de UX — o usuário não tá olhando o orquestrador, tá olhando o terminal onde o stream sai.

### Tool surface read-only e gated por allowlist

O caso de uso é gerar plano informado por leitura de código, não editar nada. Então o tool registry expõe só `read_file`, `list_dir`, `grep`, e cada chamada passa por um path allowlist configurado por harness/provider. Não tem `write_file`, não tem execução de bash, não tem sandbox Docker. Pesquisa codex sobre OpenHands/Aider/SWE-agent/etc mostrou consenso de que tool surface menor é melhor pra MVP — smolagents é o exemplo canônico. Se um caller futuro precisar de mais (git_log, git_diff), entra aditivo sem mudar fronteira.

**Se perguntarem:** se vier "e se o LLM tentar escapar do allowlist?", a checagem é no dispatcher Python antes de chamar a função do tool — não confia no model. Se vier "mas isso não limita o que o planner pode investigar?", o `allowlist_root` default é `os.getcwd()` (uma das deviations registradas em decisão #15), então em prática o planner enxerga o repo inteiro a partir de onde foi invocado.

### Engine selector opt-in no `hspec-create-plan` em vez de substituir o legacy

Tinha três caminhos: (1) script standalone só pra demo, (2) flag CLI persistida em config, (3) substituir o plan-builder. A gente foi numa quarta: AskUserQuestion no início da skill, escolha por execução, sem persistência. Claude+gsd-planner fica intocado como caminho A; DeepSeek+Codex via harness é o caminho B. Reduz risco porque o legacy continua disponível como fallback enquanto o caminho novo amadurece, e usuário não fica travado numa engine que parou de funcionar — escolhe a cada plan-phase. Ambos terminam no mesmo slot de `PLAN.md`, então o resto do fluxo (judges downstream, audit, plan-vs-code) não muda.

**Se perguntarem:** se vier "e quando deprecar o legacy?", a resposta honesta é "quando o caminho B tiver track record empírico melhor — hoje não tem dado pra justificar". Se vier "por que não flag persistida?", porque usuário esquece e quebra plan-phase silenciosamente; pergunta por execução é explícita.

### Codex review fica no dispatcher, não vira provider do harness

A simetria visual seria tentadora: Codex como mais um provider em `providers.py`. Mas Codex é CLI subprocess com JSON parsing, não endpoint OpenAI-compatible. Forçar via abstração do harness exigiria um adapter assimétrico (subprocess wrapper em vez de `openai.OpenAI` client) só pra ficar bonitinho. Aí a fronteira ficou natural: harness fala com endpoints HTTP OpenAI-compatible; dispatcher (`hspec research dispatch`) fala com CLIs externas. Ambos seguem o mesmo contrato briefing.json → path no stdout, então o pipeline trata os dois passos de forma uniforme — é só chamada de subprocess seguida de leitura de path.

**Se perguntarem:** se vier "e se o Codex ganhar API OpenAI-compatible?", aí vira provider do harness sem refactor do consumer, é só adicionar entrada em `providers.py`. Se vier "por que não reescrever o dispatcher dentro do harness?", escopo creep gigante sem demanda — dispatcher tá funcionando bem em produção.

### Loop de revisão N=3 PASS/REVISE/BLOCK em vez de advisory

Cogitamos advisory-only (review é só nota mental) e single-revision (uma rodada e acabou). Advisory desperdiça o gasto de Codex se nada é corrigido; single pode não ser suficiente. Multi-iteration com teto N=3 espelha o padrão dos outros judges do `hspec-create-plan` (plan-feasibility, plan-alignment) e usa o mesmo `VERDICT-FORMAT.md` — reduz carga cognitiva e não inventa formato novo. Re-plans caem em DeepSeek e re-reviews em Codex, então o custo cai exatamente onde a gente quer jogar carga (não-Anthropic). BLOCK aborta explícito pra não loopar infinitamente em plano inviável; se chegar em N=3 sem PASS, skill aborta e mostra os reviews acumulados pro usuário decidir.

**Se perguntarem:** se vier "por que 3 e não 5?", empiricamente as outras skills hspec validam N=3 como teto suficiente — acima disso o ganho não justifica o custo. Se vier "e o que acontece com o `PLAN.md` parcial em BLOCK?", fica em disco no slot canônico — usuário decide se aproveita ou descarta.

## Ficou em aberto

- **`reasoning_effort` default no `loop.py`.** A decisão #1 do grill cravou `'max'` pro `deepseek-v4-pro` em runs de planning, mas a library default em `loop.py` é `'high'` quando o briefing omite. O caso de uso do planejamento não é afetado porque a phase-02 do create-plan injeta `reasoning_effort='max'` explícito no briefing builder — então hoje, na prática, runs de plan rodam com o valor certo. O risco é um caller futuro (outro use-case, outra skill) que esqueça de setar e rode silenciosamente sub-ótimo. Soluções possíveis pra um follow-up: default por prefixo de modelo (`deepseek-v4-pro` → `'max'`), ou documentar a obrigação do caller no contrato do briefing. Sinalizado também na seção 5 do `AUDIT.md` como o único chain-break do trace.
- **Audit automático de trajectory/telemetry.** Os arquivos JSONL ficam materializados em `.hspec/tasks/<slug>/runs/<utc-ts>-<purpose>/` mas o `hspec-audit` hoje não lê eles — auditoria continua olhando `decisions.json` + `FINDINGS.md` + diff. Consumer audit dessas trilhas é task futura assumida, não esquecida.

## O agente decidiu sozinho

- **`tokens_in`/`tokens_out` = 0 no `telemetry.jsonl`.** Streaming não pede `include_usage` no SDK, então o agente registrou zero como placeholder em vez de fazer chamada extra pra pegar usage. Racional do código: telemetry schema aceita zeros, e introduzir chamada não-streaming só pra contar tokens dobraria latência por step.
- **`output_schema` validation rasa.** Em vez de puxar dep `jsonschema`, o agente reduziu a validação pra parse JSON + checagem de tipo de topo. Racional: o spec descreveu output como "text-as-JSON" sem detalhar schema profundo, então dep nova foi cortada.
- **`shutil.copy2` pro `run_dir` com falha silenciosa.** O artefato é gravado primeiro no `output_path` declarado pelo caller (autoritativo); a cópia espelhada pro run dir é conveniência pra debug. Se copy2 falha (permissão, disco), o run não quebra — só perde a cópia secundária.
