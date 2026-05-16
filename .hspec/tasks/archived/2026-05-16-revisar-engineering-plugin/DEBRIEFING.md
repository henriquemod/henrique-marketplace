# Endurecer o plugin engineering com scripts determinísticos e formato canônico de plano

A gente fez uma revisão retroativa do plugin `engineering/` (hspec) com dois alvos: identificar onde o framework ainda dependia de raciocínio livre do agente e transformar esses pontos em scripts determinísticos. O achado estrutural foi que o `plan.md` vivia em prosa markdown — `id`, `depends_on`, `files_to_touch`, `verification_criteria` ficavam embutidos no texto, e tanto o `hspec-implement-plan` quanto os judges ficavam regexando texto livre.

A resposta foi reescrever o `PLAN-FORMAT.md` (YAML frontmatter pra metadata + blocos `<task id="T-NN">…</task>` XML-like pra cada task, espelhando o padrão do GSD) e criar 8 scripts novos: dois pesados em Python (`extract-plan.sh` que vira o plan em JSON canônico, `compute-waves.sh` que faz topo-sort com detecção de ciclos) e seis bash+jq simples (`hspec-state.sh`, `archive-task.sh`, `init-hspec.sh`, `gen-slug.sh`, `validate-verdict.sh`, `commit-task.sh`). Daí cabeamos os 6 commands, 4 skills e 3 agents pra usar os scripts em vez de raciocinar sobre estado, parsing ou waves.

O resultado fechou em 25 commits, 3 phases (`scripts-core` → `scripts-utils-and-format` → `integration-commands-skills-agents`), todos os planos passando nos judges em iter-1.

## O que pode pegar

### Plan canônico: YAML frontmatter + blocos `<task>` XML, num único arquivo

A gente cogitou três alternativas reais — `plan.json` espelho do `plan.md`, `plan.json` puro sem markdown, YAML-only sem XML, JSON inline em fenced code blocks — e foi com YAML+XML num arquivo só. Dois motivos: (a) o usuário foi explícito ("eu nao vejo o GSD criando 2 arquivos"), então arquivo espelho ficou fora; (b) YAML pega bem metadata mas é ruim pra estruturar campos de prosa por task, e XML inline resolve isso sem virar um arquivo `.xml` chato de editar à mão.

O ponto crítico é que a extração vira o `extract-plan.sh` em Python (PyYAML pro frontmatter, `xml.etree` pros blocos). Ele cospe JSON canônico, e tanto o orchestrator quanto os judges (`plan-feasibility-judge`, `plan-alignment-judge`) leem do mesmo lugar — sem drift.

**Se perguntarem:** se vier "por que não YAML puro?", a resposta é que YAML pra blocos de prosa multi-campo por task vira indentação frágil e a gente perderia legibilidade pro humano que edita o plano. Se vier "por que XML embutido em markdown?", é porque o GSD já validou esse padrão e ele preserva o markdown como artefato lido por humano enquanto formaliza só o que precisa ser parseado.

### `hspec-state.sh` emite a mensagem pt-BR canônica — não as skills

Aqui a gente foi *além* do padrão GSD. No GSD, o workflow markdown carrega o template das mensagens e cada command replica. A gente embutiu a tabela `status → próximo-comando` dentro do próprio `hspec-state.sh`, e `assert`/`transition` cospem o stderr formatado em pt-BR. As 6 skills e 6 commands só propagam stderr.

Foi decisão consciente — o usuário disse "estamos indo além". O ganho é que adicionar um estado novo significa editar uma tabela num lugar só, não 6.

**Se perguntarem:** se vier "e se uma skill quiser customizar a mensagem?", a resposta é que ela não deve — wording uniforme é meta do design. Se vier "isso não vira acoplamento pt-BR no script?", sim, e é proposital: o projeto inteiro é pt-BR-first, e o stderr canônico não é localizável por design.

### Matriz de transições estrita, archive ortogonal, um único backward

A máquina é forward-linear (`initialized → grilling → grilled → planning → planned → implementing → implemented → auditing → audited`) com um único backward: `planning → grilled`, acionado por verdict BLOCK ou aborto de planejamento. Archive não é estado — é o `archive-task.sh` que move pasta e zera `active_task`, rodando de qualquer estado.

`transition --to X` é estrita (sempre muda; nunca idempotente). Cogitamos no-op silencioso e descartamos: se uma skill chama transition errado, queremos que falhe alto, não que mascare bug. Re-entry é tratado por `assert --expect a,b` aceitando múltiplos valores.

**Se perguntarem:** se vier "e se eu rodar a mesma transition duas vezes?", segunda chamada falha com mensagem pt-BR. Se vier "por que archive não é estado?", porque archive é escape hatch — precisa rodar de qualquer ponto, inclusive estados intermediários após um abort.

### Split de linguagem: bash+jq pros 6 simples, Python pros 2 pesados

A gente considerou bash+jq+yq+xmlstarlet pra tudo, Python pra tudo, e Node/JS. Foi com híbrido: bash+jq nos 6 (`hspec-state`, `archive-task`, `init-hspec`, `gen-slug`, `validate-verdict`, `commit-task`) seguindo o precedente do `add-decision.sh`; Python (stdlib + PyYAML) pros 2 pesados (`extract-plan` parseia YAML+XML, `compute-waves` faz Kahn's topo-sort com detecção de ciclos).

A justificativa é que `yq + xmlstarlet + regex em bash` pra parsear YAML+XML embutido em markdown viraria pesadelo de manutenção, e topo-sort em bash idem. Python stdlib + PyYAML cobre tudo em poucas linhas e é universal em macOS/Linux.

**Se perguntarem:** se vier "duas linguagens não é overhead?", a resposta é que cada uma fica no terreno onde rende — não tem código compartilhado entre os dois mundos. Se vier "por que não Node?", porque a maioria do plugin já é bash e nenhum dev precisaria instalar runtime novo (`python3` é universal).

### `new-adr.sh` ficou explicitamente fora

Cogitamos incluir um script pra gerar `docs/adr/NNNN-*.md` sequencial, e rejeitamos. ADRs são oferecidos sparsely por design no hspec (são raros), e a fragilidade do agente raciocinar sobre o próximo número da sequência é marginal. Aceitamos o risco residual.

**Se perguntarem:** se vier "e se ADRs começarem a ser frequentes?", aí reabre numa task futura — não é decisão tatuada.

## O agente decidiu sozinho

- **`gen-slug.sh` faz post-strip das marcas que o próprio `iconv -t ASCII//TRANSLIT` introduz** — no macOS o `iconv` traduz `é` pra `'e` (idem `` ` ``, `^`, `"`, `~` em outras letras). O executor chama o `iconv` primeiro e logo depois remove essas marcas combinantes via `sed`, pra `café` virar `cafe` em vez de `caf-e`. Não foi discutido no grill, o racional do código é compatibilidade com macOS sem perder determinismo (o regex de verificação continua passando).
- **`extract-plan.sh` passa `default=str` no `json.dump`** — PyYAML decodifica `generated: 2026-05-16` como `datetime.date`, que não é serializável nativo em JSON. O executor escolheu stringificar via `default=str` em vez de mexer no schema do frontmatter. Decisão pragmática que mantém o YAML legível pra humano e o JSON consumível por downstream.
