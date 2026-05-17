# web-research contracts

Define os dois contratos de dados que atravessam o skill `web-research`: o **briefing** (entrada que o skill consumidor monta e o dispatcher consome) e o **output schema** (formato fixo que o backend deve produzir e que o validador do dispatcher exige). Chaves técnicas em inglês; narrativa em pt-BR.

> Nota: o `model id` do backend é fixado em tempo de implementação (ver T-03), conforme decisão 5 do FINDINGS — não é parametrizável pelo briefing.

## Briefing input

O briefing é um documento JSON construído pelo skill consumidor e passado para `plugins/engineering/scripts/research-dispatch.sh`. Cinco chaves, todas obrigatórias:

- `question` (string, required) — pergunta principal a ser pesquisada.
- `sub_questions` (array of strings, required, pode ser vazio) — decomposição da pergunta principal em sub-perguntas exploráveis.
- `context` (string, required) — narrativa curada pelo skill consumidor: por que a pergunta surgiu, o que já foi descartado, qual estado do mundo o consumidor já conhece. Evita que o backend repita trilhas mortas.
- `success_criteria` (array of strings, required) — o que caracteriza uma boa resposta para esse caso de uso (ex.: "cobrir fontes de pelo menos dois fornecedores diferentes", "incluir versão e data").
- `output_schema` (string, required) — texto literal do schema de saída, copiado verbatim da seção **Output schema (fixed)** abaixo. É embutido no prompt enviado ao backend. O skill consumidor copia esse bloco no momento da construção do briefing; não há derivação dinâmica.

### Exemplo de briefing

```json
{
  "question": "Quais flags do Gemini CLI permitem desabilitar telemetria em runs não-interativos?",
  "sub_questions": [
    "Existe variável de ambiente equivalente?",
    "Há diferença entre modo --json e modo padrão?"
  ],
  "context": "Estamos integrando o Gemini CLI como backend de um subagent de pesquisa rodando em CI. Já descartamos usar API direta (decisão 2 do FINDINGS). Precisamos garantir que telemetria opcional não seja enviada em runs automatizados.",
  "success_criteria": [
    "Listar nome exato da flag e/ou env var",
    "Citar versão do CLI em que se aplica",
    "Incluir link para documentação oficial"
  ],
  "output_schema": "<conteúdo literal da seção 'Output schema (fixed)' colado aqui>"
}
```

## Output schema (fixed)

JSON que o backend deve produzir e que o validador (T-04) enforça. Quatro chaves, todas obrigatórias:

- `summary` (string) — síntese curta da resposta.
- `findings` (array) — cada elemento é um objeto com:
  - `claim` (string) — afirmação atômica.
  - `source` (string) — URL ou citação verificável.
- `confidence` (string) — um de `"high" | "medium" | "low"`.
- `gaps` (array of strings) — o que **não** foi respondido (sub-perguntas em aberto, dados não encontrados).

### Texto canônico do schema (reutilizado verbatim por T-04 e T-07)

```text
The response MUST be a single JSON object with exactly these top-level keys:

- "summary": string. Short synthesis of the answer.
- "findings": array. Each element is an object with exactly two keys:
    - "claim": string. An atomic factual claim.
    - "source": string. A URL or verifiable citation supporting the claim.
- "confidence": string. One of "high", "medium", "low".
- "gaps": array of strings. Each string describes a sub-question or aspect that was NOT answered.

No additional top-level keys. No prose outside the JSON object. No markdown fences around the JSON.
```

### Exemplo de output esperado

```json
{
  "summary": "O Gemini CLI desabilita telemetria via --telemetry=false ou GEMINI_TELEMETRY=0 a partir da versão 0.4.x.",
  "findings": [
    {
      "claim": "A flag --telemetry=false desativa envio de telemetria em runs não-interativos.",
      "source": "https://github.com/google-gemini/gemini-cli/blob/main/docs/cli/flags.md"
    },
    {
      "claim": "A variável de ambiente GEMINI_TELEMETRY=0 tem efeito equivalente e prevalece sobre o default do config file.",
      "source": "https://github.com/google-gemini/gemini-cli/blob/main/docs/configuration.md#telemetry"
    }
  ],
  "confidence": "medium",
  "gaps": [
    "Não foi confirmado se o modo --json altera o comportamento de telemetria em relação ao modo padrão."
  ]
}
```
