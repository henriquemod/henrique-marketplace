# AUDIT: 2026-05-16-plan-builder-self-validate-xml-before-submit

**Audited:** 2026-05-16
**Status:** audited
**Commits:** 5 (range: `fef3df2..5d3b02b`)

## 1. Intent

> Eu quero atuar em um fix cirurgico em um aspecto do meu hspec, eu estou vendo um padrao se repetirm todo review de um plano, o primeiro deles, sempre esta falhando na etapa de feasibility, um erro besta de formatação, veja mais detalhes em `.hspec/tasks/archived/2026-05-16-hspec-jira-ticket-stages/phases/01-jira-foundation-and-intake/plan-reviews/iter-1/feasibility.json`, e isso gera curstos, mais chamadas para a llm, mais uma rodada de review, so pq o agente que fez esse plano não validou se o formato estava de acordo, nãõ temos um script justamente para assegurar isso?

**Goal:** close the XML-validity loop inside `plan-builder` (validate `plan.md` via `extract-plan.sh --validate-only` before delivery), so the systematic iter-1 feasibility-judge failure on malformed `<task>` XML stops costing a full LLM round.

**Scope:** in-scope items deferred to grill (TASK.md) — became three coupled doc/prompt edits + a CDATA migration of the canonical example. No script changes.

## 2. Grill phase

**Decisions locked:** 5 (see `decisions.json`, `phase=grill`)

- #1: Loop de auto-validação vive **dentro** do `plan-builder` (após `Write`, roda `extract-plan.sh --validate-only` via Bash) — agente já tem Bash; orquestrador permanece declarativo.
- #2: Cap de 3 tentativas internas (1 + 2 retries). No esgotamento, entrega último plano mesmo inválido — judge externo é rede final.
- #3: Gate barato no orquestrador `hspec-create-plan` como rede de segurança: em falha do `--validate-only`, escreve `feasibility.json` sintético REVISE e pula dispatch dos judges.
- #4: Shape do verdict sintético é o canônico `{verdict: "REVISE", summary, issues:[{severity:"major", message}]}`. Iteração conta no cap de 3.
- #5: Causa raiz é prompt gap — fix é instruir **CDATA** em campos de prosa (`<description>`, `<notes>`, `<verification_criteria>` com snippets). Sem regras de escape manual.

**Glossary deltas (CONTEXT.md):** no changes.

**ADRs created:** no ADRs created.

**Open-for-planner items deferred:** 4 — ver FINDINGS.md §3 (localização exata da modificação no `plan-builder.md`, escopo da atualização do exemplo em `PLAN-FORMAT.md`, posicionamento do gate no `SKILL.md`, decisão sobre `alignment.json` sintético).

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, `phase=planning`) — nenhuma decisão nova precisou ser capturada; o plano apenas materializou as 5 decisões do grill.

**Plan mode:** single-plan.

**Iterations to PASS:** 2 (of max 3).

- **iter-1** — `feasibility.json` REVISE (gate sintético? não — esta é a versão antiga do `plan-builder`, então o erro veio do próprio agente: `not well-formed (invalid token): line 8, column 737`, exatamente o bug que esta task corrige). `alignment.json` PASS. Auto-referencial: o plano que conserta o erro caiu no erro durante a própria construção.
- **iter-2** — ambos PASS. `plan-builder` regenerou o plano com CDATA wrapping (proof-of-concept do decision #5; ver header da `## Summary` do `plan.md`).

**Open-for-planner items resolved vs. still open:**

| Open-for-planner item                                          | Resolução |
| -------------------------------------------------------------- | --------- |
| Localização da modificação no `plan-builder.md` (regra 8)      | Resolvido em T-02 (substitui regra 8 in place). |
| Atualizar exemplo do `PLAN-FORMAT.md` com CDATA dual-context   | Resolvido em T-01. |
| Posição do gate sintético no `SKILL.md` Step 2                 | Resolvido em T-03 (entre save-plan e dispatch-judges). |
| `alignment.json` sintético?                                    | Resolvido: só `feasibility.json` (decision #4). |

## 4. Implementation phase

**Decisions locked:** 0 (see `decisions.json`, `phase=implementation`) — nenhuma deviation real.

**Waves executed:** 3 (sequenciais por `depends_on`: T-01 → T-02 → T-03).

- **Wave 1** — T-01 (PLAN-FORMAT.md exemplo CDATA).
- **Wave 2** — T-02 (plan-builder prompt: validate-and-retry + CDATA guidance).
- **Wave 3** — T-03 (SKILL.md gate sintético).

**Verifier findings:** todos `severity: none`. O verifier de T-01 inicialmente flaggeu "minor — uncommitted state", o que é misread do contrato executor↔orquestrador (executors não commitam); IMPLEMENTATION.md registra a discordância e não capturou decisão de deviation.

**Commits:**

```
5d3b02b IMPLEMENTATION.md — wave summary
6008a8a T-03 — Insert synthetic-REVISE XML gate between save-plan and dispatch-judges
7fc245f T-02 — Add internal validate-and-retry loop and CDATA guidance to plan-builder
4d05bcb T-01 — Migrate PLAN-FORMAT.md example to CDATA-wrapped prose fields
fef3df2 planning artifacts — TASK, FINDINGS, plan, decisions
```

## 5. Causal trace

- `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (16 linhas alteradas) → task **T-01** → grill decision **#5** (CDATA é o mecanismo) → intent "agente não validou se o formato estava de acordo".
- `plugins/engineering/agents/plan-builder.md` (27 linhas alteradas) → task **T-02** → grill decisions **#1** (loop vive no agente), **#2** (cap 3), **#5** (CDATA guidance) → intent "fechar esse loop dentro do próprio builder em vez de pagar uma iteração extra de judges".
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` (30 linhas alteradas) → task **T-03** → grill decisions **#3** (gate sintético) e **#4** (shape canônico do verdict) → intent "não temos um script justamente para assegurar isso?" (resposta: temos, e agora o orquestrador o usa).

**Chain breaks identified:** 0

*Nenhum chain break identificado.* Toda mudança de código rastreia para uma task do plano e cada task rastreia para ≥1 decisão de grill e para o intent original. Toda decisão de grill produziu código (nenhuma decisão unimplemented). Nenhuma intenção do TASK.md ficou sem cobertura — `extract-plan.sh` foi confirmado como oracle único (decision #1), localização da validação foi confirmada como interna ao agente, cap definido (decision #2), gate no orquestrador implementado (decision #3).

## 6. Debrief summary

A entrega bateu o intent exato: o `plan-builder` agora se auto-valida com `extract-plan.sh --validate-only` em loop de até 3 tentativas, e o orquestrador `hspec-create-plan` ganhou um gate barato que, em falha residual, escreve um `feasibility.json` sintético REVISE no shape canônico e pula o dispatch dos dois judges — economizando 2 chamadas de LLM no caso patológico. A causa raiz (prompt gap em torno de escape de XML) foi atacada via migração para CDATA no exemplo canônico e na guidance do agente.

A surpresa boa: o próprio plano caiu no bug durante a iter-1 da feasibility — `not well-formed (invalid token): line 8, column 737`. A iter-2 (já com o agente forçado a usar CDATA pelo próprio prompt da task ou pelo feedback do judge anterior) passou. Isso é proof-of-concept involuntário do valor da fix: o erro é recorrente o suficiente para reaparecer dentro da task que o corrige.

Lição para tasks futuras: quando o fix é cirúrgico e o oracle de validação já existe, vale checar se cabe um gate sintético no orquestrador antes de empurrar para o agente — mesmo padrão é replicável para outros pontos onde um script determinístico pode pré-filtrar dispatch de LLM. Detalhe pequeno: o verifier de T-01 inicialmente confundiu "uncommitted state" com deviation real; a heurística do verifier sobre o contrato executor/orquestrador merece revisita em alguma task futura, mas não pesou aqui.
