---
name: jira-communication
description: Standard formats for writing Jira communication at PX (motoristapx.atlassian.net) — creating tickets, adding comments, and transition notes. Use whenever writing anything posted to Jira, be it opening a ticket or card, commenting on an issue, announcing a PR or deploy, posting a QA verdict, narrating a blocker, writing a release note for operators, or closing or rejecting an issue — including requests like "cria um ticket", "abre um card", "comenta na DEVX-123", "adiciona um comentário no Jira". Scales structure by stakes, with short free-prose PT-BR for routine work and structured document skeletons for production bugs, cross-team tickets, and epics. Not for analyzing or fixing the ticket's subject — do the work with an analysis or fix skill, then use this skill to write what gets posted; for GitHub text use gh-communication.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

# Jira Communication

Fixed formats for everything written to Jira, so tickets and comments read the same regardless of who or what produced them: Henrique's voice for routine work, the company's document skeletons when stakes are high.

## Rule 0 — never post without showing first

1. **Draft** the full text.
2. **Show** it rendered as raw markdown, with the exact tool call that will post it.
3. **Post** only after the user says to. "Resolve o ticket" is not permission to comment on it.

Single exception: the user explicitly said to post without asking in this conversation.

## Voice — applies to everything

- **PT-BR always.** The `US` project is the one exception — English there. Technical nouns stay in English inside Portuguese sentences: `feature flag`, `deploy`, `webview`, `PR`, `branch`, file paths, code identifiers, status names.
- **Impersonal register by default**: `Foi identificado…`, `Realizada a correção…`, `Aberto PR…`. First person only for judgment or commitment: `acredito que`, `a princípio`, `irei mover`, `moverei`.
- **Zero social packaging.** No greetings, no sign-offs, no thanks, no decorative emoji. Open on the fact, stop at the last fact. ✅/🔴 as verdict markers in QA comments are data, not decoration.
- **Hedge honestly, never overclaim.** Uncertain claims carry `a princípio`, `tudo indica`, `até onde sei`, `acredito que`. A failed investigation is a first-class update: report the negative result and the next step with a concrete date.
- **Credit people by first name**: `Foi identificado pelo Daniel…`, `como o Felipe fez no backend`.
- **Quantify and stamp evidence**: numbers over adjectives (`16.271 de 16.272 contratos`), and where/when it was seen (`staging, company 312, 07/08`).
- **Correct spelling and accents always** — reproduce the voice, not the typos.

## Route

| Request | Go to |
| --- | --- |
| Create a routine ticket | [Routine tickets](#routine-tickets) — below |
| Create a high-stakes ticket (prod bug, incident, cross-team, epic) | `references/templates.md` → Tickets |
| Comment: PR opened, deploy, blocker, progress, triage, question, decision | [Comments](#comments) — below |
| Comment: QA verdict, release note for operators, handoff, escalation, retraction | `references/templates.md` → Comments |

Read `references/templates.md` only when the request lands on it.

## Tier decision

**ALTO RISCO** when ANY holds:

- the bug is already in production or users are affected right now
- money, billing, or data integrity is involved
- another team will pick the ticket up cold
- epic or PRD-level scope
- there is a root cause with code worth documenting

Everything else is **ROTINA**: components, small fixes, tech debt, internal team tasks, spikes. When in doubt, routine — a short clear ticket beats a padded template.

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

## Comments

Comments here are rare and load-bearing — 82% of tickets never get one, and progress lives in status transitions, not prose. Post a comment only when it carries a verdict, a link, a blocker, or a decision. Route by intent:

| Intent | Format |
| --- | --- |
| PR opened | `Aberto [PR](url) para <propósito em uma oração>` — optionally `@Fulano PSC` as its own closing line |
| Deploy announced | `Correção subindo em produção, em aprox 30 min já deve estar visível ao usuário` |
| Blocker | The fact + the reason + the unblock condition, then move the card to blocked. See example below |
| Progress / negative result | What was tried, what resulted, the next step with a concrete date |
| Triage / closing / rejection | One line: verdict + reason or pointer. `Bug corrigido na QUAL-1266` · `Rejeitado — faltam informações para reproduzir; detalhe os passos e anexe prints` |
| Question | `@Fulano` as first token, the question in one sentence, why it blocks, and the default assumed if unanswered by a date |
| Decision | What was decided + why, ending with `Descrição atualizada.` — then actually fold it into the description via `jira_update_issue` |
| QA verdict, release note, handoff, escalation, retraction | `references/templates.md` → Comments |

Blocker shape:

> Atividade bloqueada aguardando ajuste no backend (AQ-1234); quando a subtask for concluída, esta atividade está pronta para ir para code review.

Mention rules:

- `@` only when the person has an action or is the addressed reader — never decoration, never more than 2 people.
- First token (addressing an ask) or last line (FYI: `@Sidney Carlini Junior PSC`). Never mid-sentence.
- Routine progress comments get no mention — watchers already see them.

Corrections are published, not edited away: a wrong earlier comment gets a follow-up retraction (`references/templates.md`), never a silent edit.

## Posting

Use the mcp-atlassian tools (load via ToolSearch if deferred): `jira_create_issue`, `jira_add_comment`, `jira_update_issue`, `jira_get_issue`, `jira_get_transitions`, `jira_transition_issue`.

- Write markdown; it converts to ADF. Safe: headings, bold, bullet/numbered lists, links, blockquotes, code blocks with a language, tables. Never rely on info panels or expand macros — they do not survive API creation; nothing load-bearing goes in them.
- Before any transition, call `jira_get_transitions` — status names vary wildly per project (`TO TEST`, `Ready to Test`, `Testar`). Show the transition and its comment together as one draft.
- Blocked state: narrate the blocker in a comment and transition the card — the Jira flag is not exposed through the MCP.

## Examples

### Example 1 — routine ticket

User says: *"Cria um ticket pro problema do checkbox que o Daniel achou no Dropdown."*

```
Título: [DS] - Corrigir cor do ícone de check aplicada pelo Dropdown

Foi identificado pelo Daniel um problema no Dropdown em que, devido a um classname, a cor cinza escura está sendo aplicada ao ícone de check do Checkbox, o que quebra a UI do componente.

Antes do ajuste:
(anexar screenshot)

Atividade aberta para realizar a correção no Dropdown.
```

Show it, then post via `jira_create_issue` after confirmation.

### Example 2 — PR comment

User says: *"Comenta na AQ-1968 que abri o PR."*

```
Aberto [PR](https://github.com/px-center/px-design-system/pull/42) para esse ajuste
```

Show it, then post via `jira_add_comment` after confirmation.

### Example 3 — high-stakes bug

User says: *"Abre um card do bug da NF que tá travando o faturamento em produção."*

Production + billing → ALTO RISCO. Read `references/templates.md`, use the production bug skeleton (`## Problema` → `## Impacto` quantificado → `## Passos para reproduzir` → `## Causa raiz` → `## Fora de escopo` → `## Observações`), show, then post.

## Anti-patterns

The failures this skill exists to prevent:

- **Social padding.** Greetings, thanks, sign-offs, decorative emoji. The instance has zero of these; one "Olá!" marks the text as foreign.
- **"Any update?"** and daily "still working on it" comments — transitions carry progress.
- **Narrating a status change** the transition already records.
- **Overclaiming.** Stating as fact what is inference. Hedge it or verify it.
- **Mention-bombing** and mid-sentence mentions.
- **Decisions buried in comment #23.** Fold them into the description, always.
- **Empty descriptions.** Even `Criar componente Divider` gets its two sentences.
- **Over-tagged titles.** `[Team] [Area] [Type] Assunto` — max two tags.
- **Padding routine work into full templates.** A RadioGroup component does not need Critérios de aceitação.
- **Priority theater.** Priority stays Medium unless prod-blocking; severity lives in the Impacto section, not the field.
- **Perfect-first-time theater.** When an earlier comment was wrong, retract it publicly; never silently edit or delete.
