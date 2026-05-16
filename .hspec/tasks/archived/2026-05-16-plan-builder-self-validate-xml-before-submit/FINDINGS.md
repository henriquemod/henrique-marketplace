# FINDINGS: 2026-05-16-plan-builder-self-validate-xml-before-submit

**Generated:** 2026-05-16 | **Grilled decisions:** 5

## 1. Narrative thread

A iter-1 do `plan-feasibility-judge` falha sistematicamente com `extract-plan.sh` reportando XML mal-formado no bloco `<task>` — tipicamente um `&`, `<` ou `>` literal injetado pelo agente dentro de `<description>`. A fix é cirúrgica e tem duas frentes complementares: fechar o loop de validação antes do plano sair do builder, e atacar a causa raiz no prompt do agente.

A defesa principal vive **dentro do próprio `plan-builder`** (decisão #1): após `Write`, o agente roda `extract-plan.sh --validate-only` via Bash e reescreve até passar, com cap de 3 tentativas (decisão #2) espelhando o cap externo dos judges. No esgotamento o agente entrega o último plano mesmo inválido — o judge externo segue como rede final, preservando o contrato com o orquestrador.

Como rede de segurança barata, o orquestrador `hspec-create-plan` ganha um gate que roda o mesmo `--validate-only` após o agente retornar; em falha ele escreve um verdict REVISE sintético em `plan-reviews/iter-N/feasibility.json` e pula o dispatch dos judges (decisão #3), economizando 2 chamadas de LLM no caso patológico. O shape do verdict sintético replica exatamente o formato canônico `{verdict, summary, issues}` para `validate-verdict.sh` e o próximo loop do builder consumirem sem cláusula especial; a iteração conta normalmente no cap de 3 (decisão #4).

A causa raiz é prompt gap: o agente trata `<description>` como bolsa de markdown porque o prompt não dá guidance de escape e o único exemplo (`&lt;name&gt;`) é fácil de generalizar errado. A correção é mudar a regra para usar **CDATA** em campos de prosa (decisão #5) — `xml.etree.ElementTree` lê CDATA transparentemente via `.text`, e CDATA elimina a classe inteira do problema em vez de enumerar tokens. O `message` do verdict sintético do gate reforça a sugestão de CDATA, fechando o loop pedagógico.

## 2. Out of scope (for this task)

- Regras explícitas de escape manual (`&`→`&amp;`, `<`→`&lt;`, `>`→`&gt;`) — redundantes com CDATA e propensas ao mesmo erro de hoje (agente esquece caso a caso).
- Trocar o formato XML por outro delimitador (TOML/YAML inline) — refactor grande, fora da fix cirúrgica.
- Telemetria/contador de quantas vezes o gate sintético disparou — não pedido; sem necessidade hoje.
- Re-dispatch do builder dentro do orquestrador como mini-loop extra (alternativa A da decisão #3) — duplica a lógica que já vive no agente.

## 3. Open for planner

- Localização exata da modificação no agente `plan-builder.md`: a regra 8 ("Parseable or rejected") é o ponto natural para transformar de walkthrough mental em mecanismo real; o planner decide se vira nova seção ou substitui a regra existente.
- Atualizar o exemplo canônico em `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (seção "Example") para mostrar `<![CDATA[...]]>` nos campos de prosa — constraint locked é que o exemplo precisa cobrir tanto `<description>` quanto `<verification_criteria>` com snippet de código.
- Localização do gate sintético no `hspec-create-plan/SKILL.md`: cabe dentro do bloco "For iteration N in 1..3" do Step 2, entre o passo 2 (save plan) e o passo 3 (dispatch judges). O planner decide se é prosa nova ou pseudo-código adicional.
- Se o gate sintético também escreve um `alignment.json` sintético ou apenas o `feasibility.json` — constraint é que `validate-verdict.sh` precisa aceitar e o loop precisa tratar como REVISE consistente.

## 4. Suggested entry points

- `plugins/engineering/agents/plan-builder.md` — prompt do agente; regra 8 + seção "Example" são os pontos de mudança principais (CDATA + auto-validação).
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` — Step 2, bloco "For iteration N in 1..3" — onde o gate sintético é inserido.
- `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` — seção "Example" precisa migrar para usar `<![CDATA[...]]>` em campos de prosa.
- `plugins/engineering/scripts/extract-plan.sh` — referência somente; já tem `--validate-only` (linha ~156). Não muda.
- `.hspec/tasks/archived/2026-05-16-hspec-jira-ticket-stages/phases/01-jira-foundation-and-intake/plan-reviews/iter-1/feasibility.json` — evidência do shape canônico do verdict REVISE a ser replicado pelo gate.
