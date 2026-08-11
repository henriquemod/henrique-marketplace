# Creating a ticket

Titles, the routine-ticket description arc, and the field rules. Read this when the request is to
open a ticket or card. High-stakes skeletons (production bug, incident, cross-team, epic) live in
`templates.md` → Tickets — the tier decision in `SKILL.md` says which you need.

The voice rules in `SKILL.md` apply to every line written here.

## Titles

- **Tag first**, naming the surface or the origin: `[DS]`, `[APP]`, `[TORRE]`, `[PAINEL]`, `[BACK]`, `[ML]`, `[LP]` — or the upstream ticket when the card derives from one: `[EDC-2841]`, `[CDAMP-03746]`. Max two tags, surface first.
- **Task / story / spike**: tag + infinitive verb + specific object. `[DS] - Criar componente RadioGroup`, `[APP] - Separar tipos de documentos de Experiências na tela de Qualificação`. Spikes announce the intent: `[APP] - Analisar viabilidade de publicar o Storybook em ambiente temporário`.
- **Bug (any tier)**: the symptom as a full clause, with the causal condition and the concrete entity when known. `[PAINEL] Cota semanal de dia livre é consumida por domingos liberados manualmente`, `NF com ano inválido no emission_date impede lançamento da fatura (contrato 348640)`.
- Target ≤80 characters. No dates, no names, no severity words ("URGENTE"). Two verbs = two tickets.

## Routine tickets

Description is 2-4 sentences of free prose, never empty, in this arc:

1. **Origin** — how the need appeared, crediting the source: `Foi identificado pelo Daniel…`, `Foi reportado pelo Lucas…`, `Durante o desenvolvimento de X foi identificado…`, `Uma dor que existe no momento é…`
2. **What and why** — the observed problem or motivation, with the concrete detail that makes it actionable: component, screen, flow, flag.
3. **Purpose** — close with the intent: `Atividade aberta para…`, `Ticket aberto para analisar a viabilidade de…`

Add only when they earn their place:

- **Screenshots**, labeled minimally: `Antes do ajuste:` / `Após o ajuste:`. The MCP cannot upload attachments — leave the labeled slot and tell the user to attach the image.
- **Multiple scenarios** → the `Cenário N` enumeration, not markdown headings: numbered scenarios, expected outcome in bold, per-line verdict (`OK` / `INDISPONÍVEL`) when validating.

Field rules: set the issue type; leave priority on Medium unless prod-blocking (priority is dead metadata on this instance — 85% of issues sit on Medium); set parent/epic when known; ignore the Components field (dead — the title tag does that job); never hand-type new labels (labels are automation-owned).

## Example — routine ticket

User says: *"Cria um ticket pro problema do checkbox que o Daniel achou no Dropdown."*

```
Título: [DS] - Corrigir cor do ícone de check aplicada pelo Dropdown

Foi identificado pelo Daniel um problema no Dropdown em que, devido a um classname, a cor cinza escura está sendo aplicada ao ícone de check do Checkbox, o que quebra a UI do componente.

Antes do ajuste:
(anexar screenshot)

Atividade aberta para realizar a correção no Dropdown.
```

Show it, then post via `jira_create_issue` after confirmation.

## Example — high-stakes bug

User says: *"Abre um card do bug da NF que tá travando o faturamento em produção."*

Production + billing → ALTO RISCO. Read `templates.md`, use the production bug skeleton (`## Problema` → `## Impacto` quantificado → `## Passos para reproduzir` → `## Causa raiz` → `## Fora de escopo` → `## Observações`), show, then post.
