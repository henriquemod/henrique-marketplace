# LANGUAGE-POLICY — en-US emit / translate-on-surface rule

Single source of truth for the hspec language policy. Skills MUST cite
this file with a one-line pointer rather than restating the mantra
inline (the audit counted 60+ inline copies across the stage skills,
all minor variants of the same paragraph).

## Policy

Durable artifacts authored by hspec — script `stderr`, script
`stdout`, JSON keys and values written to `state.json`, `decisions.json`,
PLAN canonical JSON, AUDIT findings, and committed Markdown bodies of
shared/ and `*-FORMAT.md` references — are written in **en-US**. When
the agent surfaces such output back to the user during an interactive
session and the user's working language is pt-BR, the agent
**translates** the message in the conversation channel only; the
underlying artifact stays en-US. The pt-BR exceptions are: the raw
intent block in `TASK.md` (captured verbatim from the user), any
user-authored prose the agent is asked to preserve unchanged, and the
ceremonial `Próximo passo: ...` line emitted at the end of stage
orchestrations. Decision text inside `decisions.json` stays en-US even
when the underlying conversation was pt-BR — decisions are durable
artifacts, not transient chat.

## When this applies

- All stage orchestration skills: `hspec-new-task`, `hspec-grill`,
  `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit`,
  `hspec-ship`, `hspec-update-ticket`, `hspec-pr-comments-review`,
  `hspec-archive`, `hspec-nuke`, `hspec-open-ticket`.
- Research-flavoured skills: `hspec-research`, `hspec-ui-research`,
  `web-research`.
- Any script under `plugins/engineering/scripts/` or
  `plugins/engineering/lib/` whose `stderr` or `stdout` the orchestrator
  surfaces back to the user.

## How to cite this file

Skills MUST cite this policy with the single canonical line below
(adjusted only for the relative path used by the citing file):

```
Language policy: see plugins/engineering/shared/LANGUAGE-POLICY.md.
```

When a skill emits the "scripts emit en-US, translate when surfacing"
pattern near a specific script invocation, the canonical phrasing is:

```
On non-zero exit, relay its diagnostic output to the user — scripts
emit en-US; translate when surfacing (see
plugins/engineering/shared/LANGUAGE-POLICY.md).
```

## Provenance

This document resolves the following finding from the
`2026-05-17-context-engineering` audit
(`docs/hspec/audits/2026-05-17-context-engineering.md`):

- **F-DUP-03** — "Scripts emit en-US / translate when surfacing"
  boilerplate repeated 60+ times across stage SKILL.md files. Audit
  cites inline copies in `hspec-audit/SKILL.md:12,14,42,103-105,157,191`;
  `hspec-create-plan/SKILL.md:18,26,42,56,64,191,215,271,279,312`; plus
  equivalent lines in every other stage SKILL.md
  (`hspec-grill`, `hspec-implement-plan`, `hspec-update-ticket`,
  `hspec-pr-comments-review`, `hspec-research`, `web-research`).
  Tie-breaker: the most recent committed phrasing — found verbatim in
  `hspec-create-plan/SKILL.md:18` — `"relay its diagnostic output to
  the user — scripts emit en-US; translate when surfacing it to the
  user"`. The decision text rule (decisions stay en-US) is the
  reconciled wording; no contradicting variant was found in the
  sources, so no contradiction is flagged per the FINDINGS Scope
  guidance.
