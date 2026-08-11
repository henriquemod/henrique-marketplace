# Commenting on a ticket

Read this when the request is to comment on an issue — a PR or deploy announcement, a blocker, a
triage verdict, a question, a decision. QA verdicts, release notes for operators, handoffs,
escalations and retractions have skeletons in `templates.md` → Comments.

The voice rules in `SKILL.md` apply to every line written here.

Comments here are rare and load-bearing — 82% of tickets never get one, and progress lives in status transitions, not prose. Post a comment only when it carries a verdict, a link, a blocker, or a decision. Route by intent:

| Intent | Format |
| --- | --- |
| PR opened | `Aberto [PR](url) para <propósito em uma oração>` — optionally `@Fulano PSC` as its own closing line |
| Deploy announced | `Correção subindo em produção, em aprox 30 min já deve estar visível ao usuário` |
| Blocker | The fact + the reason + the unblock condition, then move the card to blocked |
| Progress / negative result | What was tried, what resulted, the next step with a concrete date |
| Triage / closing / rejection | One line: verdict + reason or pointer. `Bug corrigido na QUAL-1266` · `Rejeitado — faltam informações para reproduzir; detalhe os passos e anexe prints` |
| Question | `@Fulano` as first token, the question in one sentence, why it blocks, and the default assumed if unanswered by a date |
| Decision | What was decided + why, ending with `Descrição atualizada.` — then actually fold it into the description via `jira_update_issue` |
| QA verdict, release note, handoff, escalation, retraction | `templates.md` → Comments |

Blocker shape:

> Atividade bloqueada aguardando ajuste no backend (AQ-1234); quando a subtask for concluída, esta atividade está pronta para ir para code review.

Mention rules:

- `@` only when the person has an action or is the addressed reader — never decoration, never more than 2 people.
- First token (addressing an ask) or last line (FYI: `@Sidney Carlini Junior PSC`). Never mid-sentence.
- Routine progress comments get no mention — watchers already see them.

Corrections are published, not edited away: a wrong earlier comment gets a follow-up retraction (`templates.md`), never a silent edit.

## Example — PR comment

User says: *"Comenta na AQ-1968 que abri o PR."*

```
Aberto [PR](https://github.com/px-center/px-design-system/pull/42) para esse ajuste
```

Show it, then post via `jira_add_comment` after confirmation.
