# Delegação de web research no hspec via CLI externa

A dor era concreta: no meio de uma grill session, quando aparece uma pergunta que exige busca na web, o agente abria browser dentro da própria sessão Claude e queimava tokens da subscription justamente no momento em que a inteligência do orquestrador valia mais do que recuperar fato externo. A gente tem Gemini CLI e Codex CLI instalados na máquina, cada um com subscription própria e modelo de 1M de contexto — perfeito pra absorver esse tipo de pesquisa.

A solução é uma capability transversal do hspec, não exclusiva do grill. Um script único em `plugins/engineering/scripts/research-dispatch.sh` recebe um briefing JSON curado pela skill consumidora, dispara o backend escolhido em modo headless, valida a resposta contra um schema fixo, persiste em `.hspec/tasks/<slug>/research/` e devolve o caminho absoluto pelo stdout. Em volta disso tem uma skill compartilhada (`plugins/engineering/skills/web-research/SKILL.md`) com o protocolo completo — quando oferecer, como montar o briefing, como tratar falha — referenciada pelas três skills consumidoras (`hspec-grill`, `hspec-create-plan`, `hspec-audit`).

O grill-agent é quem carrega o peso da curadoria: monta um briefing com pergunta principal, sub-perguntas, contexto inferido da conversa, critérios de boa resposta e o schema JSON colado literalmente no prompt. Isso é o que faz o token-saving valer a pena — backend externo sem briefing devolve resposta genérica e a economia evapora.

## O que pode pegar

### Por que script e não subagent

A gente cogitou três caminhos: um subagent genérico que encapsulasse a chamada do CLI, três subagents (um por backend), ou só scripts com as skills montando o briefing direto. Fomos com o terceiro. O argumento é que hoje não tem decisão *durante* a execução do research que precise de inteligência — a curadoria acontece upstream no grill-agent e o output já vem curado pelo modelo de 1M do backend. Subagent ficaria de andaime sem trabalho real pra fazer.

**Se perguntarem:** "e se amanhã eu precisar de lógica no meio da chamada?" — aí promove pra subagent. Adicionar a camada depois é trivial; o contrato I/O do script (briefing JSON in, arquivo persistido out) já está estável.

### Menu dinâmico em vez de menu fixo

O AskUserQuestion que aparece no meio do grill é montado em runtime via `command -v gemini` e `command -v codex`. Só aparecem as opções que existem na máquina; Claude interno está sempre presente. Se nenhum CLI externo estiver instalado, o menu não é nem mostrado — vai direto pra Claude interno.

**Se perguntarem:** "por que não menu fixo marcando indisponíveis?" — porque o objetivo da task é descarregar tokens, não ensinar instalação. No meio de um grill, ver uma opção desabilitada só causa atrito. "E se eu quiser forçar instalação?" — fora de escopo dessa task; é responsabilidade do usuário manter os CLIs configurados.

### Default é gemini, ordem hardcoded

A opção default no menu é o primeiro CLI externo disponível na ordem `gemini > codex > claude-internal`. Sem config persistente, sem override per-repo. Quem quiser outro backend move o cursor por invocação.

**Se perguntarem:** "por que gemini primeiro?" — alinhado ao objetivo central (descarregar tokens do Claude). "E se eu sempre preferir Codex?" — se aparecer demanda real, vira task separada pra introduzir config — não vale construir a superfície de configuração agora baseado em hipótese.

### Schema fixo + retry + Markdown fallback

O backend recebe o schema JSON colado literalmente no prompt e a flag `-o json` (ou equivalente). A resposta é validada contra `{summary, findings[{claim, source}], confidence, gaps}`. Se falhar, faz 1 retry com uma instrução reforçada do schema. Se falhar de novo, persiste o output cru como `.md` em vez de travar — o consumidor checa a extensão pra saber se a validação passou.

**Se perguntarem:** "por que aceitar Markdown se o ponto era output estruturado?" — porque o grill não pode travar por desobediência ocasional do modelo. Modelo de 1M errar schema duas vezes seguidas é raro; quando acontecer, o usuário ainda tem a informação, só sem o índice estruturado. "Por que não 3 retries?" — custo de token externo aumenta linear, ganho marginal cai rápido; 1 retry já cobre o caso típico de o modelo esquecer as crases.

### Sem cascata entre CLIs externos

Se o backend escolhido falha (auth, quota, modelo fora do ar), o wrapper captura o stderr e pergunta: "<backend> falhou: <motivo>. Tentar com Claude interno / Cancelar busca". Não tem cascata automática Gemini→Codex.

**Se perguntarem:** "por que não Gemini→Codex automático?" — cascata silenciosa consumiria a subscription do Claude que a task quer preservar (cascata externa também queima tokens — só que do outro provedor — e a gente perde controle de qual subscription foi gasta). Mostrar o stderr ajuda o usuário a corrigir auth/quota fora do grill. Claude interno é o único fallback garantido porque é o ambiente onde a gente já tá rodando.

### Persistência em research/ + link em decisions.json

Todo resultado é gravado em `.hspec/tasks/<slug>/research/<timestamp>-<slug>.json` (ou `.md` no fallback). Quando uma decisão travada se apoiou na pesquisa, ela referencia o arquivo via `links: ["research:<basename-sem-extensao>"]` em `decisions.json`.

**Se perguntarem:** "isso polui o histórico da task?" — entra no padrão de artefatos junto com FINDINGS e decisions; `archive-task.sh` já varre o diretório inteiro da task. "Por que o link em decisions?" — é o que faz o `hspec-audit` reconstruir cadeia causal intent → decisão → evidência externa → código sem chutar de onde veio a informação.

## O agente decidiu sozinho

- **Layout do dispatcher** — um único `research-dispatch.sh` com funções `invoke_gemini`/`invoke_codex`/`invoke_claude` internas, em vez de três scripts separados. O racional que dá pra inferir do código é que toda a estrutura compartilhada (parse de briefing, composição de prompt, validação de schema, persistência) é o grosso do código; separar forçaria sourcing entre arquivos ou duplicação. Testabilidade ficou preservada por outra via: o test harness invoca o dispatcher como subprocesso (`bash $DISPATCH_SH ...`) com `PATH` higienizado e stubs de `gemini`/`codex` num diretório temporário — exercita o fluxo ponta-a-ponta em vez de chamar as funções internas, e roda hermético sem precisar dos CLIs reais instalados.

- **Reforço de schema no retry via `briefing.context`** — quando o primeiro retorno falha o schema, o reforço ("ATENCAO: a tentativa anterior nao respeitou o schema...") é anexado ao campo `context` do briefing em vez de virar parâmetro novo nas funções `invoke_*`. Mantém as assinaturas estáveis e o reforço fica visível no prompt no mesmo lugar do contexto original.

## Ficou em aberto

- **Enforcement da regra "sem CLI externo → não pergunta".** A decisão de pular o menu quando nenhum CLI externo está disponível vive no protocolo da skill compartilhada (`web-research/SKILL.md`), não dentro do `research-dispatch.sh`. Funciona bem hoje porque os três consumidores apontam pro mesmo SKILL.md, mas o dispatcher não tem como pegar uma skill que esqueça da regra — se aparecer um quarto consumidor, dá pra um menu ser oferecido com só "Claude interno" como opção viável (atrito sem ganho). Centralizar a detecção num helper compartilhado é barato se virar problema real.

- **Re-execução / cache.** Hoje cada invocação roda o backend do zero e grava artefato novo em `research/`. Se a mesma pergunta voltar (revisitar uma decisão, retomar grill interrompido), a gente paga tokens externos de novo. Vale uma camada de cache por hash do briefing num próximo iteration se uso real mostrar repetição.
