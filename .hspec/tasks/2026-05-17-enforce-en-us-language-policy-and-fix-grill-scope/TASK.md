# TASK: 2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope

**Created:** 2026-05-17

## Raw Intent

Eu precisa fazer um ajuste na questao da lingua empregada no spec, dado o fato de eu estar me comunicando em portugues com o agente ele deve ter entendido que as skills, commads, etc pdoeriam ser em portugues, mas isso não é o caso, eu acho que esta faltando clares nesse aspecto, TUDO, eu quero dizer absolutamente TUDO que for interno do spec, precisam estar em enUS, ate mesmo os commits precisam estar em enUS, os UNICOS locais onde o ptBR é obrigatorio é nos PRs que serao abertos e as interações com o Jira, bem como o DEBREAFING que é um material mais em texto para uma leitura branda, de resto tudo em ingles. E ja vamos aproveitar o embalo e corrigir um pequeno bug, ao termino do grill o arquivo  TASK.md ainda continua com o IN e OUT como *A definir durante o grill.*, indicanto que o grill esta deixando de popular essas informacoes

## Goal (agent interpretation)

Two bundled changes to the `engineering` plugin (hspec framework):

1. **Language policy enforcement.** Make the spec explicit and rigid: all internal/durable artifacts of the framework MUST be authored in en-US — skill bodies, command definitions, scripts, commit messages, and hspec artifacts (`TASK.md`, `PLAN.md`, `RESEARCH.md`, `UI-RESEARCH.md`, `AUDIT.md`, `FINDINGS.md`, `decisions.json`, ADRs). pt-BR is allowed ONLY in human-facing surfaces: opened PR titles/bodies, Jira ticket interactions, `DEBRIEFING.md`, and direct agent↔user dialogue (chat + `AskUserQuestion` prompts + user-facing stderr). The agent currently mirrors the user's pt-BR into internal artifacts because the spec lacks an explicit rule.

2. **Grill scope-population bug fix.** At the end of `engineering:hspec-grill`, `TASK.md` still shows Scope **In** / **Out** as the placeholder `*A definir durante o grill.*` — the grill phase is not writing back the in/out scope decisions it collected. The grill must update `TASK.md` Scope sections (or document where the canonical scope lives if intentionally moved to `FINDINGS.md`).

Agent's recommended language split (refinable in grill — see Open Questions):

- **en-US:** code, comments, identifiers, commit messages, all internal hspec artifacts, ADRs, agent-internal logs.
- **pt-BR:** PR title/body, Jira comments/transitions, `DEBRIEFING.md`, agent→user chat messages, `AskUserQuestion` prompts, user-facing pedagogical stderr from scripts.

## Scope

**In:**
- _Resolved in FINDINGS.md §Scope._

**Out:**
- _Resolved in FINDINGS.md §Scope._

## Open Questions (for grill)

- Which skill files / shared docs need the language-policy rule embedded (every skill SKILL.md, or a single `LANGUAGE-POLICY.md` referenced from each)?
- Is `AskUserQuestion` prompt text pt-BR (UX) even when the surrounding skill is en-US? (Agent recommendation: yes.)
- Script stderr: split into agent-debug (en-US) vs user-pedagogical (pt-BR), or keep current pt-BR-everywhere convention?
- Inline code comments: always en-US, even in features whose UX is pt-BR-facing? (Agent recommendation: yes.)
- For the grill bug: should Scope In/Out be written back into `TASK.md`, or is the canonical post-grill scope owned by `FINDINGS.md` and `TASK.md` should be left as the immutable intake snapshot?
- Should existing hspec artifacts already authored in pt-BR (commit messages, prior TASK.md files in archived tasks) be retroactively translated, or does the policy apply only from this task forward?
- Are there other artifacts not yet enumerated (e.g., `state.json` free-text fields, judge verdict prose) that need a language ruling?
