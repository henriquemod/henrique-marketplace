# Document Format

This is the canonical structure and voice spec for the pr-debrief document. The skill MUST produce output following this contract. The document content is written in **Brazilian Portuguese (pt-BR)**; this spec is in en-US.

## Top-level structure

```markdown
# <feature or branch name, in natural pt-BR>

<2-3 short paragraphs: narrative of WHAT WAS BUILT, told from the code.
Answers "me explica essa PR" in a dev voice. No file enumeration.
First-person plural. See "Voice rules" below.>

[OPTIONAL: italic note if any input was missing]
*Gerado sem chat de planejamento — a seção de alternativas pode estar mais fraca que o ideal.*

## O que pode pegar

### <Decision title in plain pt-BR>

<1-2 short paragraphs: what was at stake, what alternatives were
considered, what we chose and why. If it deviates from project pattern,
say so explicitly. Mention area/directory only when it anchors the
reader.>

**Se perguntarem:** <1-2 likely questions with ready answers, written as
spoken speech.>

### <Next decision title>

<...>

**Se perguntarem:** <...>

[repeat for 3 to 7 decisions total]

## Ficou em aberto

<Prose bullets. Each item is a real risk of being asked in review.
Omit this entire section if there are no real deferred items.>

## O agente decidiu sozinho

<Per item: what the agent did + the rationale the code suggests.
Marks where the user will need to improvise.
Omit this entire section if everything in the diff was discussed.>
```

## Hard rules

1. **3 to 7 decisions** under "O que pode pegar". Never fewer than 3, never more than 7. If natural count is outside the range, adjust the questionability threshold.

2. **If it's not in the diff, it's not an event.** Approaches debated and rejected in chat do NOT become decisions. They become *mentions inside* the surviving decision ("a gente cogitou X e Y, foi com Z porque..."). Never describe an unimplemented approach as a "tentativa" or "abordagem inicial".

3. **Cronologia, when present, is the code's** — the order of commits and how the system was built up. Never the order of the chat conversation.

4. **"Se perguntarem:"** is the literal marker for the questions block. Always use exactly this phrase. The questions are written as if spoken — "se vier 'mas e quando X?', a resposta é que...".

5. **Omit empty sections.** If "Ficou em aberto" has nothing real, the section header does not appear. Same for "O agente decidiu sozinho". Never include placeholder text like "Nada a destacar".

6. **No exhaustive file lists.** Mentioning `src/auth/` to anchor a decision is fine. Listing every file changed is forbidden.

7. **No "Próximos passos", no "Como testar", no "Screenshots", no "Changelog", no "Resumo executivo".** Those belong in PR description, not in this document.

## Voice rules

- **First-person plural.** "A gente decidiu", "nós optamos por", "fomos com". Never "o autor", "foi decidido por X", "this PR adds". Occasional "eu" is acceptable when describing a personal preference, but plural is the default.

- **Short paragraphs.** 2-3 lines each, Slack-cadence. Block of 8 lines is too long — break it up.

- **Mixed pt-BR / en for technical terms.** Connectives, reasoning, and abstract concepts in pt-BR. Established technical terms in en when consagrated:
  - en: `cache`, `endpoint`, `rollback`, `trade-off`, `lock`, `queue`, `payload`, `idempotency`, `retry`, `timeout`, `mock`, `feature flag`, `migration`, `index`, `query`.
  - pt-BR: "decidimos", "abordagem", "preocupação", "caminho", "alternativa", "fila" (when general), "consulta" (when general).
  - Rule of thumb: if a dev would say it in en in conversation, write it in en.

- **Dev-to-dev register.** This is what you'd tell a colleague over coffee, not what you'd put in a release note. Contractions are fine ("tá", "pra", "tava"). Sentence fragments are fine when natural. Avoid corporate hedging ("é importante notar que", "vale ressaltar que").

- **No invented decisions.** Never describe a trade-off, alternative, or rationale that has no support in the chats or the code. When uncertain, omit.

- **No fake confidence on agent-decided items.** Inside "O agente decidiu sozinho", say so plainly: "isso aqui o agente fez sem a gente discutir, o racional que dá pra inferir do código é...". Don't pretend it was a deliberate user decision.

## A worked example (excerpt)

```markdown
# Cache de sessão para reduzir round-trips no checkout

A gente tava vendo latência alta no checkout porque cada request batia no Redis pra
validar a sessão. Em horário de pico isso virava gargalo. A ideia foi cachear a
sessão em memória do próprio worker por uma janela curta — o suficiente pra
absorver o burst, curto o bastante pra não criar problema de invalidação.

Em `src/auth/` tem agora um wrapper que decide entre memória local e Redis. O
resto do código não muda — quem chama `get_session()` nem sabe.

## O que pode pegar

### TTL de 30 segundos é seguro?

A gente discutiu se ia ser 10, 30 ou 60 segundos. Foi com 30 porque é o ponto
onde o ganho de latência satura (medimos em staging) e a janela de
inconsistência ainda é menor que a janela em que um usuário típico revisita o
carrinho. Acima de 60s começa a aparecer reclamação de "saí e voltei e tava
diferente".

Se a sessão for invalidada por logout, o cache local não sabe — esse é o
trade-off conhecido. Tratamos forçando expiração em logout via mensagem no
Redis pubsub.

**Se perguntarem:** se vier "mas e logout?", a resposta é que a gente
emite invalidação por pubsub e o worker dropa a entrada local. Se vier
"e se o pubsub falhar?", aí o pior caso é o cara continuar logado por
até 30 segundos depois do logout — aceitamos isso.
```

End of format spec.
