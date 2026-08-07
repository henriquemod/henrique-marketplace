# Jira templates — high-stakes tickets and long-form comments

Skeletons for the ALTO RISCO tier and the structured comment genres. Everything here still obeys SKILL.md's voice rules: PT-BR, impersonal register, no social packaging, quantified evidence, honest hedging.

## Tickets

### Production bug / incident

```markdown
## Problema
<o sintoma como fato observado, com a mensagem de erro literal em code block se houver>

## Impacto
<quantificado: quantos registros/usuários/contratos afetados, desde quando, workaround sim/não>

## Passos para reproduzir
1. <passo a partir de um estado conhecido, incluindo flags e datas literais>
2. <passo>

**Resultado atual:** <neutro, verbatim>
**Resultado esperado:** <neutro>

## Causa raiz
<caminho/do/arquivo + trecho de código com o bug + correção sugerida, quando conhecidos>

<fato separado de hipótese — hipótese vai marcada: `a princípio`, `tudo indica`>

## Fora de escopo
- <problema adjacente deliberadamente não tratado — vale card próprio>

## Pós-deploy
- <passo manual necessário após o release, se houver — senão omitir a seção>

## Observações
Levantado em <data>, em <ambiente/url>, <company/tenant/registro concreto>.
```

Rules:

- `Impacto` carries real numbers (`É o único contrato de julho/2026 sem fatura; os outros 16.271 de 16.272 estão corretos`), never adjectives.
- `Causa raiz` quotes the actual offending code and proposes the diff when known. Unknown cause → state the strongest hypothesis, hedged, plus what was already ruled out.
- `Fora de escopo` names the adjacent broken things left alone, each with `vale card próprio`.

### Dev task / feature (house skeleton)

```markdown
Repositório: [<repo>](url) · Ticket de origem: [XXX-123](url) · Documentação: [<nome>](url)

## Escopo
- Com a flag `<feature_flag>` ligada: <regra comportamental>
- Quando <condição de borda — vazio, indisponível, erro>: <comportamento>
- Manter sem alteração: <o que explicitamente não muda>

## Known issues
- <armadilha conhecida, pré-registrada para quem for implementar>

## Roteiro de testes
1. <caminho feliz, verificável passo a passo>

## Critérios de aceitação
- [ ] <resultado observável, não atividade>
- [ ] <caso de erro/vazio/permissão>

## Pontos de impacto
- `caminho/do/arquivo.php`
- `caminho/do/teste.php`
- Não tocar: <o que fica fora>
```

### Epic

Title in house format: `Q<quarter>.<cycle> | TÍTULO EM CAPS` or `[Produto] Título`.

```markdown
**Objetivo** — <uma frase>
**Escopo** — <bullets>
**Fora de escopo** — <bullets>
**Critérios de aceite** — <checkboxes observáveis>
**Métrica-norte** — <se houver>

## História
Como <papel específico>, quero <capacidade>, para <benefício>.
```

### Cross-team ticket (cold pickup)

Use the bug or task skeleton above, then guarantee the receiving team can act without calling anyone:

- every internal codename or acronym expanded on first use
- the originating trigger linked: chamado, incidente ou ticket pai — also carried as title tag (`[SOL-####]`, `[EDC-2841]`)
- business impact plus the requesting side's named contact
- the ask stated as a verifiable outcome, never as an implementation in their codebase
- evidence in their terms: logs, IDs de request, payloads, ambiente e versão
- deadline with its consequence (`bloqueia o cutover de <data>`), never a bare "urgente"

## Comments

### QA verdict

```markdown
**QA — PASS**
Validado em <data> no <ambiente / preview do PR [#NNN](url)>, <company/tenant>.

**Cenários validados**
- **<cenário>** — <evidência concreta do comportamento correto> ✅
- **<cenário>** — <o que falhou, com evidência> 🔴

**Fica em aberto, e é de outro escopo:** <achado adjacente> — vale card próprio.
```

`**QA — FAIL**` uses the same shape; every 🔴 line states what blocks the merge. The verdict line is always first — the reader decides in one glance whether to keep reading.

### Release note for operators

For user-facing fixes, written for the reporter/operator — no code names, no jargon in the body.

```markdown
Ajuste aplicado ✅ — <o que voltou a funcionar, na linguagem do operador>.

O que acontecia: <o comportamento errado e seu efeito prático, incluindo por que parecia intermitente se for o caso>.

O que esperar agora:
- <mudança visível 1>
- <mudança visível 2>

<Reafirmação explícita do que NÃO mudou: regras, permissões, quem podia fazer o quê continua igual.>

PR técnico: <url>
```

When it ships, follow up with the one-liner: `Correção subindo em produção, em aprox 30 min já deve estar visível ao usuário`.

### Handoff

Pair with the assignee change and the status transition in the same action.

```markdown
@<Fulano> passando essa atividade para você.

**Estado:** <exatamente onde parou>
**Feito:** <bullets, com links de PR/branch>
**Falta:** <bullets>
**Onde estão as coisas:** <repo, branch, PR, ambiente, feature flag>
**Cuidados:** <o que não está na descrição e vai custar uma tarde descobrir>
**Perguntas em aberto:** <numeradas, se houver>
```

### Escalation

Escalate in writing on the ticket before any DM or channel ping. Never change priority on another team's board.

```markdown
@<dono> @<líder do dono> escalando <o quê>.

**Motivo:** <SLA, prazo ou impacto, com número>
**Pedido originalmente em:** <data do pedido anterior>
**Preciso até:** <data> — <consequência concreta se não>
```

### Retraction

When an earlier comment turns out wrong, publish the correction — never silently edit or delete.

```markdown
Retificando o comentário de <data>: <o que foi afirmado> estava incorreto — <o que se confirmou, com a evidência>. Desconsiderar as conclusões anteriores; <o estado real das coisas agora>.
```
