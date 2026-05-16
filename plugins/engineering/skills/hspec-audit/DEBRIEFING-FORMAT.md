# Debriefing Format

Canonical structure and voice spec for `.hspec/tasks/<slug>/DEBRIEFING.md`. Written by `hspec-audit` alongside `AUDIT.md`. Content is **Brazilian Portuguese (pt-BR)**; this spec is in en-US.

Adapted from the original `pr-debrief` document format. The key change for hspec: the source of truth is `decisions.json` + `FINDINGS.md` + diff, not the raw chat. This makes the document more accurate and less prone to chat-noise drift.

## Top-level structure

```markdown
# <feature or branch name, in natural pt-BR>

<2-3 short paragraphs: narrative of WHAT WAS BUILT, told from the code.
Answers "me explica essa PR" in a dev voice. No file enumeration.
First-person plural. See "Voice rules" below.>

## O que pode pegar

### <Decision title in plain pt-BR>

<1-2 short paragraphs: what was at stake, what alternatives were
considered, what we chose and why. If it deviates from project pattern,
say so explicitly.>

**Se perguntarem:** <1-2 likely questions with ready answers, written as spoken speech.>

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

1. **3 to 7 decisions** under "O que pode pegar". Source: filter `decisions.json` by importance (skip mechanical/minor entries). If natural count is outside the range, adjust the questionability threshold.

2. **If it's not in the diff, it's not an event.** Approaches rejected during grill become *mentions inside* the surviving decision ("a gente cogitou X e Y, foi com Z porque…"). Never describe an unimplemented approach as a "tentativa" or "abordagem inicial".

3. **Cronologia is the code's** — order of commits, how the system was built. Not the order of decisions in `decisions.json` (those are chronological by capture, not by importance).

4. **"Se perguntarem:"** is the literal marker for the questions block. Always use exactly this phrase.

5. **Omit empty sections.** No placeholders like "Nada a destacar".

6. **No exhaustive file lists.** Mentioning `src/auth/` to anchor a decision is fine. Listing every file changed is forbidden.

7. **No "Próximos passos", "Como testar", "Screenshots", "Changelog", "Resumo executivo".** Those belong in the PR description.

8. **Implementation-phase decisions (deviations) deserve mention.** Find them in `decisions.json` filtered by `phase=implementation`. They become "**O agente decidiu sozinho**" items when minor and auto-recorded, or "**O que pode pegar**" items when major and user-approved.

## Voice rules

- **First-person plural.** "A gente decidiu", "nós optamos por", "fomos com". Never "o autor", "foi decidido por X", "this PR adds". Occasional "eu" is acceptable for personal preference, but plural is the default.

- **Short paragraphs.** 2-3 lines each, Slack-cadence.

- **Mixed pt-BR / en for technical terms:**
  - en: `cache`, `endpoint`, `rollback`, `trade-off`, `lock`, `queue`, `payload`, `idempotency`, `retry`, `timeout`, `mock`, `feature flag`, `migration`, `index`, `query`.
  - pt-BR: "decidimos", "abordagem", "preocupação", "caminho", "alternativa".
  - Rule of thumb: if a dev would say it in en in conversation, write it in en.

- **Dev-to-dev register.** Coffee-talk with a colleague, not a release note. Contractions are fine ("tá", "pra", "tava"). Sentence fragments are fine when natural. Avoid corporate hedging ("é importante notar que", "vale ressaltar que").

- **No invented decisions.** Every decision in the document must trace to an entry in `decisions.json` or a deviation in `implementation.md`. The narrative-judge will reject fabrications.

- **No fake confidence on agent-decided items.** Inside "O agente decidiu sozinho", say so plainly: "isso aqui o agente fez sem a gente discutir, o racional que dá pra inferir do código é…".

## Source of truth precedence

When two sources disagree, use this order:

1. **Git diff** — ground truth for what was implemented.
2. **`decisions.json`** — ground truth for what was decided.
3. **`FINDINGS.md`** — ground truth for narrative thread.
4. **`AUDIT.md`** — companion document; useful for chain-break callouts.
5. **`TASK.md`** — ground truth for original intent.

Chat transcripts are NOT a source of truth in hspec — by design, they are not preserved. If something matters, it lived in `decisions.json` before this document was generated.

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
carrinho.

**Se perguntarem:** se vier "mas e logout?", a resposta é que a gente emite
invalidação por pubsub e o worker dropa a entrada local. Se vier "e se o pubsub
falhar?", aí o pior caso é o cara continuar logado por até 30 segundos depois
do logout — aceitamos isso.
```

End of format spec.
