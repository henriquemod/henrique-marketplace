---
name: jira-communication
description: Standard formats for Jira text at PX (motoristapx.atlassian.net) — tickets, comments, transition notes, QA verdicts, PR and deploy announcements, release notes. Use when writing anything posted to Jira. Not for analyzing or fixing the ticket's subject; for GitHub text use gh-communication.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 2.0.0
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

## Tier decision

**ALTO RISCO** when ANY holds:

- the bug is already in production or users are affected right now
- money, billing, or data integrity is involved
- another team will pick the ticket up cold
- epic or PRD-level scope
- there is a root cause with code worth documenting

Everything else is **ROTINA**: components, small fixes, tech debt, internal team tasks, spikes. When in doubt, routine — a short clear ticket beats a padded template.

## Route

Read the one reference file whose row matches the request. Nothing else.

| Request | Go to |
| --- | --- |
| Create a routine ticket | `references/tickets.md` — titles, the description arc, field rules |
| Create a high-stakes ticket (prod bug, incident, cross-team, epic) | `references/tickets.md` for the title, then `references/templates.md` → Tickets for the skeleton |
| Comment: PR opened, deploy, blocker, progress, triage, question, decision | `references/comments.md` |
| Comment: QA verdict, release note for operators, handoff, escalation, retraction | `references/templates.md` → Comments |

## Posting

Use the mcp-atlassian tools (load via ToolSearch if deferred): `jira_create_issue`, `jira_add_comment`, `jira_update_issue`, `jira_get_issue`, `jira_get_transitions`, `jira_transition_issue`.

- Write markdown; it converts to ADF. Safe: headings, bold, bullet/numbered lists, links, blockquotes, code blocks with a language, tables. Never rely on info panels or expand macros — they do not survive API creation; nothing load-bearing goes in them.
- Before any transition, call `jira_get_transitions` — status names vary wildly per project (`TO TEST`, `Ready to Test`, `Testar`). Show the transition and its comment together as one draft.
- Blocked state: narrate the blocker in a comment and transition the card — the Jira flag is not exposed through the MCP.
- The MCP cannot upload attachments. Leave a labeled slot (`Antes do ajuste:`) and tell the user to attach the image.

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
