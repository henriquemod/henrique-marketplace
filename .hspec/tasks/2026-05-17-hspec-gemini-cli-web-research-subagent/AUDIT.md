# AUDIT: 2026-05-17-hspec-gemini-cli-web-research-subagent

**Audited:** 2026-05-17
**Status:** audited
**Commits:** 13 (range: `4eaa0e7..8c81ce9`)

## 1. Intent

> O GSD tem uma etapa de research (olhe mais como o gsd faz vendo os arquivos em ~/.claude/), etapa que eu gosto deveras eu diria, mas eu queria explorar algo um pouco diferente, hoje, existem momentos em que uma busca na web é necessaria, hoje como nãõ temos muito criterio quanto a isso, principalmente na etapa de grill onde eu as vezes pego para ele fazer uma busca, o agente acaba fazendo a busca na propria sessão, o que eu tenho em mente, integrar com o Gemini CLI, eu tenho ele aqui instalado, resta saber se conseguimos usar ele de forma nãõ interativa em conjunto com minha subscription deles, e dai meu hspec pode ter essa capacidade de disparar um subagent wrapper que chama o gemini cli com instrucoes claras do que buscar na internet i o output esperado, de forma que se em uma grill session eu quiser explorar algo que exiga web research, nos podermos usar essa estrategia para aliviar o consumo de tokens do claude code.

**Goal (agent interpretation):** Give hspec (especially grill) an explicit *delegated web research* capability — runtime-detected external CLIs (Gemini → Codex), fallback to Claude internal, structured JSON output, persisted under the task dir, linkable from `decisions.json`. The point is offloading tokens, with the user always in control of the choice per invocation.

**Scope (TASK.md):** In-scope and out-of-scope were left deferred to grill; both were resolved there (see FINDINGS.md §2).

## 2. Grill phase

**Decisions locked:** 11 (see `decisions.json`, phase=grill: #1..#11)

- #1 — Hybrid AskUserQuestion trigger (agent proposes, user picks backend per invocation).
- #2 — Dynamic backend menu via `command -v`; Claude internal always present.
- #3 — Fixed output JSON schema (`summary`, `findings[{claim, source}]`, `confidence`, `gaps`) + 1 retry + Markdown fallback.
- #4 — Curated briefing input (question, sub-questions, context, success_criteria, output_schema embedded literally in the prompt).
- #5 — External backends must use 1M-context models; concrete IDs pinned at implementation time.
- #6 — Capability is transversal across hspec (grill, plan-phase, audit prioritized).
- #7 — On external backend failure, confirm fallback to Claude internal — no automatic cascade between external CLIs.
- #8 — Default option is the first available external backend in fixed order `gemini > codex > claude-internal`; no persisted config.
- #9 — Persist to `.hspec/tasks/<slug>/research/<timestamp>-<slug>.{json,md}`; reference via `links: "research:<basename>"` in `decisions.json`.
- #10 — Scripts only, no subagent layer (over-engineering avoided).
- #11 — Shared skill at `plugins/engineering/skills/web-research/SKILL.md`, referenced (not duplicated) from grill/plan/audit.

**Glossary deltas (CONTEXT.md):** no changes — task did not introduce new domain terminology.

**ADRs created:** none.

**Open-for-planner items deferred:** 8 (see FINDINGS.md §3) — model IDs, exact schema, dispatcher layout, AskUserQuestion template, SKILL.md content, consumer-skill edits, briefing file shape, testing approach.

## 3. Planning phase

**Decisions locked:** 0 — no new decisions were captured during planning; all eight open-for-planner items were resolved by structural choices inside `plan.md` rather than by new `decisions.json` entries.

**Plan mode:** single-plan (8 tasks, depends_on graph: T-01,T-02 are roots; T-03 ← T-01,T-02; T-04 ← T-03; T-05 ← T-04; T-06 ← T-05; T-07 ← T-02,T-05; T-08 ← T-07).

**Iterations to PASS:** 1 (of max 3).

- iter-1 — `plan-feasibility-judge`: PASS, no issues. `plan-alignment-judge`: PASS, no issues (all 11 grill decisions honored, all 8 open-for-planner items addressed, suggested entry points all used).

**Open-for-planner resolved vs. still open:**

| Open item (FINDINGS §3) | Resolved in plan? | Where |
|---|---|---|
| Model IDs (1M context) | Deferred to impl-time | T-03 (`GEMINI_MODEL_ID`/`CODEX_MODEL_ID` constants + refresh comment) |
| Final JSON schema | Yes | T-02 `CONTRACTS.md` |
| `research-dispatch.sh` layout | Yes | T-03/T-04/T-05 |
| `AskUserQuestion` template | Yes | T-07 (SKILL.md section 3) |
| `web-research/SKILL.md` content | Yes | T-07 |
| Consumer-skill edits | Yes | T-08 |
| Briefing JSON structure | Yes | T-02 (CONTRACTS.md) |
| Testing approach (fixtures vs manual) | Yes — fixtures + stubbed PATH | T-06 |

No items remain open.

## 4. Implementation phase

**Decisions locked:** 0 (see IMPLEMENTATION.md — verifier reported `severity: "none"` on all 8 tasks; no hybrid deviations were promoted to `decisions.json`).

**Waves executed:** 6 (user opted into worktree-paralleled mode; `compute-waves.sh` reported `max_wave_width = 2`).

| Wave | Tasks | Mode |
|------|-------|------|
| 1 | T-01, T-02 | parallel, isolated worktrees |
| 2 | T-03 | isolated worktree |
| 3 | T-04 | isolated worktree |
| 4 | T-05 | isolated worktree |
| 5 | T-06, T-07 | parallel, isolated worktrees |
| 6 | T-08 | isolated worktree |

**Verifier findings:** all eight tasks PASSED `engineering:plan-vs-code-verifier` with `severity: "none"`.

**Implementer-level shape choices** (not promoted to `decisions.json` per the verifier verdict, recorded in IMPLEMENTATION.md):
- T-03: single dispatcher with internal `invoke_*` functions over separate per-backend scripts (shared scaffolding dominates).
- T-04: retry reinforcement is appended to `briefing.context` rather than mutating `invoke_*` signatures.

**Cross-cutting deviations** (IMPLEMENTATION.md §Cross-cutting notes):
- Path-safety drift in worktrees (T-05, T-07, T-08 self-corrected; T-04 committed directly to `main` — net effect benign since the verifier confirmed code matches the plan, but worth flagging for future hardening of executor isolation).
- Body-file inclusion in task commits became the de facto pattern starting T-03.
- `cleanup_worktree_silent` swallowed `git worktree remove` failures on locked worktrees; manual unlock required between waves.
- Capability gate required creating `.claude/agent-runtime` marker (no `CLAUDE_CODE_AGENT_RUNTIME` env var present).

**Commits (filtered, in order):**

```
4eaa0e7 chore: scaffold gemini-cli research subagent
e75f8b8 docs: grill gemini-cli-web-research-subagent
39b1df3 docs: plan web-research subagent
03e860e chore: persist planned state
aa21836 feat: add research-dispatch.sh skeleton with briefing validation       [T-01]
b650b47 feat: document web-research briefing input and fixed output schema     [T-02]
da38f6a feat: add gemini/codex/claude-sentinel backends to research-dispatch   [T-03]
2bdacf8 feat: add schema validation with 1 retry and Markdown fallback         [T-04]
3bca4c6 feat: persist research artifact under task dir and echo absolute path  [T-05]
030da15 test: add test harness for research-dispatch.sh                        [T-06]
444dd86 feat: author shared web-research SKILL.md (protocol + briefing + …)    [T-07]
48386c4 feat: cross-reference shared web-research skill from grill/plan/audit  [T-08]
8c81ce9 docs: finalize implement-plan with IMPLEMENTATION.md and merged-state
```

## 5. Causal trace

Code → plan task → planning/grill decision → intent:

- `plugins/engineering/scripts/research-dispatch.sh` (argv parsing, briefing validation, `slugify_query`) → **T-01** → grill #6 (transversal), #10 (scripts only) → intent (single entry-point invoked by skills to delegate web research).
- `plugins/engineering/skills/web-research/CONTRACTS.md` (briefing input + fixed output schema, worked examples) → **T-02** → grill #3 (fixed schema), #4 (briefing keys), #5 (model-id deferred) → intent (structured, curated output back to the calling skill).
- `plugins/engineering/scripts/research-dispatch.sh` (`invoke_gemini`, `invoke_codex`, `invoke_claude` sentinel, pinned model-id constants, no inter-CLI cascade) → **T-03** → grill #5 (1M models), #6 (transversal), #7 (no cascade), #10 (scripts only) → intent (offload tokens via external CLIs while keeping Claude internal as guaranteed fallback).
- `plugins/engineering/scripts/research-dispatch.sh` (`validate_schema`, 1 retry, `.md` fallback, `--strict` flag) → **T-04** → grill #3 (schema + retry + fallback), #5 (1M models) → intent (structured output without bricking the flow when the backend slips).
- `plugins/engineering/scripts/research-dispatch.sh` (persistence path, UTC timestamp, last-line stdout = absolute path) → **T-05** → grill #9 (persist + linkable from `decisions.json`) → intent (audit can reconstruct intent → decision → research evidence → code).
- `plugins/engineering/scripts/tests/test_research_dispatch.sh` (six PATH-stubbed scenarios; host-independent) → **T-06** → plan-phase resolution of FINDINGS §3 testing item → intent (the dispatcher is the trust-bearing piece; testable in isolation).
- `plugins/engineering/skills/web-research/SKILL.md` (eight-section protocol: when to offer, detect, AskUserQuestion, briefing, invocation, failure, surface, link) → **T-07** → grill #1, #2, #3, #4, #6, #7, #8, #9, #10, #11 → intent (a single canonical place for the protocol consumed by all hspec phases).
- `plugins/engineering/skills/hspec-grill/SKILL.md`, `hspec-create-plan/SKILL.md`, `hspec-audit/SKILL.md` (6-line cross-reference subsection each) → **T-08** → grill #6 (transversal), #11 (DRY via referenced shared skill) → intent (capability available everywhere without protocol drift).

**Chain breaks identified:** 1

- **Decision unimplemented — partial:** Decision #2 specifies that "if no external CLI is available, the agent does the internal search directly *without asking*". The shared skill (`web-research/SKILL.md` §3) restates this rule, but `research-dispatch.sh` itself has no "no-CLI → no-prompt" short-circuit because the decision lives at the *consumer-skill* level (the dispatcher is always invoked once a backend is chosen). This is consistent with the design (the AskUserQuestion is a skill-side concern; the script is downstream) — not a defect, but worth flagging because it means correct enforcement of decision #2 depends on each consumer skill honoring SKILL.md §2–§3. A future task could centralize the detection helper to remove the room for drift.

Nothing in TASK.md remains unfulfilled. No code change lacks a linkable plan task. No plan task passed the verifier without producing diff.

## 6. Debrief summary

The task delivered exactly the capability the intent named — hspec can now delegate web research to an external CLI without burning Claude tokens, with the user choosing the backend per invocation, a fixed structured output that's safe for the orchestrator to consume, and an on-disk artifact that the audit chain can point at. The 11-decision grill front-loaded almost every shape question (schema, backend ordering, persistence path, no-subagent stance), which is why planning produced a clean PASS on iter-1 and implementation introduced zero new decisions.

The interesting friction was in the worktree mechanics, not the design: executor cwd drift, a `cleanup_worktree_silent` swallowing failures, T-04 committing on `main` instead of its worktree branch. None broke the deliverable — the verifier still saw the code match the plan — but together they argue that worktree-paralleled execution needs a tighter path-safety contract and louder failure surfaces. Worth a follow-up if this mode becomes the default.

One genuine chain seam to flag for DEBRIEFING: decision #2's "no external CLI → skip the menu" rule is enforced at the consumer-skill layer, not in the dispatcher itself. Today that's fine because the shared skill is the single canonical protocol. If a fourth consumer skill ever appears and forgets that rule, the dispatcher won't catch it. Cheap to centralize later if it becomes a real risk.
