# Plan-builder se auto-valida antes de chamar os judges

Toda iter-1 do `plan-feasibility-judge` tava caindo no mesmo erro besta: XML mal-formado dentro de `<task>` (um `&`, um `<`, um `>` literal no meio de `<description>`), e o `extract-plan.sh` derrubava a coisa toda. A gente queimava uma rodada inteira de review/LLM por um problema que tem oracle determinístico no repo. Essa PR fecha o loop nos dois lugares onde fazia sentido fechar.

A defesa principal vive dentro do próprio agente `plan-builder`: depois do `Write`, ele roda `extract-plan.sh --validate-only` via Bash e reescreve o `plan.md` até passar, com cap de 3 tentativas. Como rede de segurança barata, o orquestrador `hspec-create-plan` ganhou um gate entre o save-plan e o dispatch dos judges — em falha, escreve um `feasibility.json` sintético REVISE no shape canônico e pula a chamada dos dois judges aquela iteração. E pra atacar a causa raiz, a guidance do agente e o exemplo canônico em `PLAN-FORMAT.md` foram migrados pra `<![CDATA[...]]>` em campos de prosa — CDATA é o mecanismo nativo do XML pra "prosa, não escape nada", e o `xml.etree.ElementTree` lê transparentemente via `.text`.

## O que pode pegar

### Por que o loop fica no agente e não só no orquestrador?

A gente cogitou fazer o orquestrador re-dispatchar o `plan-builder` num mini-loop separado quando o XML quebrasse. Fomos com o loop dentro do agente porque o `plan-builder` já tem `Bash` no `tools:` — substituir o "mental walkthrough" da regra 8 ("Parseable or rejected") por uma checagem real no mesmo lugar custa zero infra. E uma invocação de LLM cobre múltiplas tentativas (Write + Bash + Edit + Bash), enquanto re-dispatch do orquestrador gastaria uma invocação por tentativa. Mantém o orquestrador declarativo.

**Se perguntarem:** se vier "mas e se o agente entrar em loop infinito?", a resposta é que tem cap de 3 (1 inicial + 2 retries), espelhando o cap externo dos judges. Se vier "por que não fazer só no orquestrador, que é mais simples?", a resposta é que orquestrador-only gasta uma chamada extra de LLM por tentativa de retry; in-agent é uma chamada só pra cobrir todas.

### Cap de 3 tentativas e o que rola no esgotamento

Cap em 3 (1 escrita inicial + até 2 retries). No esgotamento, o agente **entrega o último `plan.md` mesmo inválido** e retorna a confirmação normal — não aborta. O gate do orquestrador e o judge externo são a rede final; pior caso é a gente gastar a mesma iteração externa que já gastava antes desta PR, ou seja, regredir pro comportamento atual em vez de quebrar o contrato.

**Se perguntarem:** se vier "por que 3 e não 2 ou 5?", a resposta é que 3 espelha o cap do loop de judges (carga cognitiva uniforme); 2 é apertado pra erros encadeados (corrige um, aparece outro); acima de 3 indica problema estrutural que o judge externo precisa capturar mesmo. Se vier "e se o agente entregar plano inválido?", a gente cai no caminho B (gate sintético abaixo).

### Gate sintético no orquestrador: shape idêntico ao verdict de LLM

Entre o `save-plan` e o `dispatch-judges` do Step 2, o `hspec-create-plan` agora roda `extract-plan.sh --validate-only`. Em falha, escreve um `plan-reviews/iter-N/feasibility.json` sintético com **shape idêntico** ao verdict do LLM: `{verdict: "REVISE", summary: <primeira linha do stderr>, issues: [{severity: "major", message: <stderr completo + sugestão de CDATA>}]}` e pula os dois judges aquela iteração. A iteração conta normalmente no cap de 3.

Shape idêntico é o ponto chave: o `validate-verdict.sh` consome sem cláusula especial, e o próximo loop do `plan-builder` lê como `<previous-findings>` como se fosse verdict real. Zero divergência de pipeline.

**Se perguntarem:** se vier "por que só `feasibility.json` e não também `alignment.json` sintético?", a resposta é que o loop existente trata um único REVISE como REVISE pra iteração — não precisa fabricar o segundo. Se vier "isso não esconde quantas vezes o gate disparou?", a resposta é que não dá pra distinguir do verdict real lendo o JSON, mas isso é proposital: shape uniforme mantém o pipeline limpo, e se a gente precisar de telemetria depois, dá pra adicionar um campo extra sem quebrar nada.

### CDATA em vez de regras de escape manual

A causa raiz do XML quebrado é prompt gap: o agente trata `<description>` como bolsa de markdown porque o prompt não dá guidance de escape e o único exemplo (`&lt;name&gt;`) é fácil de generalizar errado. A gente cogitou enumerar regras de escape (`&` → `&amp;`, `<` → `&lt;`, `>` → `&gt;`) como rede secundária. Fomos com **CDATA puro**: o agente envolve prosa em `<![CDATA[...]]>` e não escapa nada.

CDATA é o mecanismo nativo do XML pra exatamente isso, o parser lê transparentemente via `.text`, e elimina a classe inteira do problema em vez de enumerar tokens (que é o erro de hoje — o agente esquece caso a caso). O exemplo canônico em `PLAN-FORMAT.md` mostra CDATA tanto em `<description>` quanto num `<verification_criteria>` com snippet de código contendo char especial — proof-of-concept que o exemplo é load-bearing.

**Se perguntarem:** se vier "e se o agente colocar o terminador de CDATA dentro do CDATA?", o prompt do agente avisa explicitamente: não coloque a sequência de três chars de fechamento dentro do corpo, refira em palavras. Se vier "isso quebra retrocompatibilidade com planos antigos?", não — `xml.etree.ElementTree` lê tanto entidades escapadas quanto CDATA via `.text`; planos legados continuam parseando.

## O agente decidiu sozinho

- **Renumeração das regras no `plan-builder.md`.** A regra 8 antiga ("Parseable or rejected") era walkthrough mental; foi substituída in-place pelo mecanismo real (write → validate → retry). O agente manteve a contagem original de regras em vez de renumerar todas — o racional inferível do diff é minimizar churn no prompt e preservar referências cruzadas em outros artefatos do hspec que citem a regra por número.
