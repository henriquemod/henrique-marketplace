# AUDIT: 2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope

**Audited:** 2026-05-17
**Status:** audited
**Commits:** 14 (range: `5bfbd56..96b0799`)

## 1. Intent

**Raw Intent (verbatim from TASK.md):**

> Eu precisa fazer um ajuste na questao da lingua empregada no spec, dado o fato de eu estar me comunicando em portugues com o agente ele deve ter entendido que as skills, commads, etc pdoeriam ser em portugues, mas isso não é o caso, eu acho que esta faltando clares nesse aspecto, TUDO, eu quero dizer absolutamente TUDO que for interno do spec, precisam estar em enUS, ate mesmo os commits precisam estar em enUS, os UNICOS locais onde o ptBR é obrigatorio é nos PRs que serao abertos e as interações com o Jira, bem como o DEBREAFING que é um material mais em texto para uma leitura branda, de resto tudo em ingles. E ja vamos aproveitar o embalo e corrigir um pequeno bug, ao termino do grill o arquivo TASK.md ainda continua com o IN e OUT como *A definir durante o grill.*, indicanto que o grill esta deixando de popular essas informacoes

**Goal summary.** Two bundled changes to the `engineering` plugin: (a) codify a strict en-US language policy for all durable hspec artifacts, allowing pt-BR only on human-facing surfaces (DEBRIEFING.md, PR text, Jira, chat, AskUserQuestion prompts); (b) fix the grill bug where `TASK.md` Scope In/Out remained as the `*A definir durante o grill.*` placeholder after the grill concluded.

**Scope (from TASK.md, post-grill pointer):** Resolved in FINDINGS.md §Scope. The In list covers authoring `plugins/engineering/LANGUAGE-POLICY.md`, inserting a pointer into every consuming `SKILL.md` / `*-FORMAT.md`, sweeping pt-BR-stderr prose in hspec skills, adding `## Scope (resolved)` to `FINDINGS-FORMAT.md`, and teaching `hspec-grill` to rewrite the two `TASK.md` placeholder lines. The Out list excludes retroactive translation, mechanical enforcement, cross-plugin changes, and any modification of `hspec-ship` / Jira flows.

## 2. Grill phase

**Decisions locked:** 8 (see `decisions.json`, phase=grill)

- #1: Single canonical `LANGUAGE-POLICY.md` in `plugins/engineering/`, pointer references from each consumer — mirrors `*-FORMAT.md` precedent, prevents drift.
- #2: AskUserQuestion prompt text stays pt-BR — treated as ephemeral chat UX, not durable artifact.
- #3: Shell-script stderr is en-US, agent translates when relaying — user overrode the "stderr is UX" framing; strict consistency wins.
- #4: Policy is forward-only — no retroactive rewrite of archived artifacts, historical commits, existing ADRs, or `CONTEXT.md`.
- #5: Prose-only enforcement for this task — no regex / language-detection added to `commit-task.sh` / `assert-clean-tree.sh`; mechanical enforcement deferred.
- #6: Resolved Scope lives in `FINDINGS.md` via new `## Scope (resolved)` section; `TASK.md` placeholder is rewritten to a literal pointer line.
- #7: TASK.md rewrite is two literal Edit-tool calls driven by SKILL.md prose — no new script, no `grill_vault.py` subcommand.
- #8: Canonical artifact→language matrix locked, with the explicit pt-BR exception list (DEBRIEFING.md, PR title+body, Jira interactions, agent↔user chat, AskUserQuestion text, source-mirroring `state.json` free-text fields).

**Glossary deltas (CONTEXT.md):** No changes — no new term introduced; the policy reuses existing artifact names.

**ADRs created:** No ADRs created — the canonical policy lives in a new top-level `LANGUAGE-POLICY.md` (not under `docs/adr/`) per decision #1, modeled on the existing `*-FORMAT.md` siblings.

**Open-for-planner items deferred:** 8 — see `FINDINGS.md` §4 (file enumeration, pointer-line phrasing/placement, stderr-prose sweep targets, FINDINGS-FORMAT.md section placement, grill closing-checklist wording, self-reference rule for `LANGUAGE-POLICY.md`, commit ordering).

## 3. Planning phase

**Decisions locked:** 0 (see `decisions.json`, phase=planning) — no planner-time decisions were captured; the planner answered all 8 open-for-planner items inline in `PLAN.md` rather than promoting them to `decisions.json` entries.

**Plan mode:** single-plan.

**Iterations to PASS:** 1 (of max 3). The first iteration cleared both judges:

- `plan-reviews/iter-1/feasibility.json` — PASS, no concerns. Plan is mechanically executable; dependencies form a clean DAG.
- `plan-reviews/iter-1/alignment.json` — PASS, no concerns. Plan covers all 8 open-for-planner items and contradicts no locked decision.

No revision iterations were run.

**Open-for-planner items resolved vs. still open:**

| Item | Resolution |
|------|-----------|
| File enumeration | T-01 produces `.scratch/policy-pointer-targets.txt` via `find`. |
| Pointer phrasing / placement | T-03 locks both in `.scratch/pointer-spec.md`. |
| Stderr-prose sweep | T-05 sweeps 12 files. |
| FINDINGS-FORMAT.md section | T-06 adds `## 2. Scope (resolved)` with In/Out sub-headings. |
| Grill closing-checklist wording | T-07 adds the two literal-Edits step with citations to decisions #6 / #7. |
| `LANGUAGE-POLICY.md` self-reference | T-02 authors the doc with its own pointer line at the top per the en-US matrix. |
| Commit ordering | Resolved inline by single-commit-per-task convention. |
| Template-byte alignment | T-08 aligns the `hspec-new-task` template to match the rewrite source. |

All 8 items closed; none still open.

## 4. Implementation phase

**Decisions locked:** 0 (see `decisions.json`, phase=implementation) — no deviations were recorded as decisions. Plan was executed as written.

**Waves executed:** 7 (sequential-on-main, `max_wave_width=2`, user opted out of worktree overhead).

| Wave | Tasks | Commits |
|------|-------|---------|
| W1 | T-01 | `0ab707b` |
| W1 | T-02 | `d0bb25a` |
| W2 | T-03 | `cb8269e` |
| W3 | T-04 | `422affd` |
| W4 | T-05 | `51fb675` |
| W4 | T-06 | `84b41af` |
| W5 | T-07 | `7c6bb29` |
| W6 | T-08 | `6184c9e` |
| W7 | T-09 | `cc36342` |

**Verifier findings.** Two execution-time observations from `IMPLEMENTATION.md`, neither escalated to a decision:

- T-01's authoritative `find` returned 22 targets; the plan's grill-time estimate of ~18 was extended in T-04's `files_to_touch` (explicitly authorized by the plan). Added: `AUDIT-FORMAT.md`, `DEBRIEFING-FORMAT.md`, `PLAN-FORMAT.md`, `PR-BODY-FORMAT.md`, `VERDICT-FORMAT.md`. Removed: `shared/SKILL.md` (does not exist).
- T-04 needed a frontmatter-aware pointer placement for four files with no top-level H1 (`hspec-nuke`, `hspec-open-ticket`, `hspec-research`, `web-research`) — pointer landed immediately after the closing `---` of the YAML frontmatter.

No major deviations; no user-prompted pauses.

**Commits (filtered to this task):**

```
5bfbd56 chore(hspec): scaffold language-policy and grill-scope-fix task
423d485 docs(language-policy): lock en-US rule and scope-pointer rewrite
2c4a017 docs(language-policy): plano para consolidar política en-US e corrigir intake scope-population
1b8f42b docs(language-policy): adicionar PLAN.md e artefatos de revisão
0ab707b chore(language-policy): enumerate skill targets for pointer insertion
d0bb25a docs(language-policy): author canonical en-US policy document
cb8269e docs(language-policy): lock pointer-line phrasing and placement
422affd docs(language-policy): insert pointer line into all skill artifacts
51fb675 refactor(skills): reframe stderr passages as en-US with agent-side translation
84b41af docs(findings-format): add Scope (resolved) section
7c6bb29 docs(hspec-grill): instruct two literal TASK.md scope-pointer Edits
6184c9e docs(hspec-new-task): align scope placeholder bytes with rewrite source
cc36342 docs(language-policy): record final consistency-sweep verification
96b0799 chore(language-policy): close implementation stage
```

Note: the three pt-BR commit subjects (`2c4a017`, `1b8f42b`, and the plan-author commits) predate the en-US commit-subject rule landing on disk and are protected by the forward-only retroactivity locked in decision #4.

## 5. Causal trace

- `plugins/engineering/LANGUAGE-POLICY.md` (new, 51 lines) → task `T-02` → grill decisions #1 / #8 → intent "TUDO que for interno do spec, precisam estar em enUS … os UNICOS locais onde o ptBR é obrigatorio são PRs, Jira, e DEBRIEFING".
- `plugins/engineering/skills/**/SKILL.md` and `**/*-FORMAT.md` pointer lines (22 files via T-04, commit `422affd`) → task `T-04` driven by `.scratch/pointer-spec.md` (T-03) and `.scratch/policy-pointer-targets.txt` (T-01) → grill decision #1 ("pointer, never inline duplication") → intent "TUDO interno em en-US".
- pt-BR-stderr prose rewrite across 12 skill files (commit `51fb675`) → task `T-05` → grill decision #3 ("en-US stderr, agent translates") → intent "absolutamente TUDO que for interno … precisam estar em enUS".
- `plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md` `## 2. Scope (resolved)` section (commit `84b41af`) → task `T-06` → grill decision #6 ("resolved scope lives in FINDINGS.md") → intent "corrigir … TASK.md ainda continua com IN e OUT como *A definir durante o grill.*".
- `plugins/engineering/skills/hspec-grill/SKILL.md` closing-checklist update with two literal-Edits step (commit `7c6bb29`) → task `T-07` → grill decisions #6 / #7 ("rewrite is two literal Edits, no new script") → intent "corrigir o grill que deixa de popular as informações".
- `plugins/engineering/skills/hspec-new-task/SKILL.md` template-byte alignment (commit `6184c9e`) → task `T-08` → grill decision #7 (rewrite source must match template byte-for-byte for the two literal Edits to apply) → intent (grill-bug fix).
- Final consistency sweep `.scratch/final-sweep.md` (commit `cc36342`) → task `T-09` → covers all 7 plan invariants → intent (verification gate).

**Chain breaks identified:** 1

- **Decision unimplemented — decision #5 (no mechanical enforcement).** This is a "decided to *not* do" item: `commit-task.sh` and `assert-clean-tree.sh` were left untouched on purpose; no regex / `langdetect` was added. The diff therefore shows no enforcement code, which is the correct outcome per decision #5. Flagged here only because the AUDIT-FORMAT rule requires "decision unimplemented" callouts even when the unimplementation is deliberate.

No other chain breaks. Every plan task produced a diff; every diff traces to a plan task and a grill decision; every grill decision is reflected either in code (decisions #1, #2, #3, #6, #7, #8) or in deliberate non-action documented in `LANGUAGE-POLICY.md` (decisions #4, #5).

## 6. Debrief summary

The task delivered exactly what the raw intent asked for, in one cohesive plugin-level change. `LANGUAGE-POLICY.md` is now the single canonical home for the en-US rule and the explicit pt-BR exception list; 22 skill artifacts carry a one-line pointer to it; the existing pt-BR-stderr prose inside hspec skills was rewritten so the policy and the skill bodies stop contradicting each other. The grill bug is fixed by a two-pronged change: `FINDINGS-FORMAT.md` gained the `## 2. Scope (resolved)` section, and `hspec-grill/SKILL.md` was taught to rewrite the two `TASK.md` placeholder lines via literal Edit calls — no new script, no helper. The `hspec-new-task` template was byte-aligned with the rewrite source so the literal Edits actually match.

The interesting friction was decision #3 — the user explicitly overrode the agent's "stderr is human pedagogical UX, keep it pt-BR" framing and locked stderr at en-US with agent-side translation. This had a concrete downstream consequence: every place in hspec skill prose that said "propagate the script's stderr to the user as-is" became wrong overnight, and T-05 swept 12 files to fix it. The decision is worth preserving because it's the one place where the agent's instinct was wrong and the user's call shaped the implementation.

The other lesson is the value of the `*-FORMAT.md` precedent: by mirroring it for `LANGUAGE-POLICY.md` and using pointer lines instead of inline copies, the policy is structurally protected against drift in a way that an inline-rule-per-skill approach would not have been. That same pattern is what makes the `FINDINGS-FORMAT.md` Scope section feel native — it slotted into an existing shape rather than inventing a new one.

The pt-BR companion to this audit lives in `DEBRIEFING.md`.
