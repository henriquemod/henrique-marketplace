# Web Research Fold — External axis raw material

Source: `.hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/RESEARCH.md` (codex backend, 2026-05-17T20:40:35Z).
Folds FINDINGS.md §4 "Needs external research" against RESEARCH.md and prepares drop-in material for the AUDIT-REPORT external axis.

## (a) Coverage of the 4 open questions

### Q1 — Best practices for context engineering and progressive disclosure in spec-driven LLM agent frameworks; techniques to keep instruction documents small and offload detail to referenced files loaded on demand

**Verdict: covered-by-RESEARCH.md**

Citations:
- `RESEARCH.md:7` — three-level progressive disclosure (frontmatter always-on, SKILL body when relevant, `references/`/`scripts/`/`assets/` on-demand) attributed to Anthropic Agent Skills guide and LangChain Deep Agents.
- `RESEARCH.md:8` — keep prompt focused on role/triggers/critical steps/contracts; move long doc to referenced files; Anthropic flags "all content loaded instead of progressive disclosure" as degradation symptom.
- `RESEARCH.md:9` — "always-on minimal core + on-demand workflow modules" decomposition; subagents for heavy context isolation; filesystem/offloading to keep active context small.
- `RESEARCH.md:11` — long-prompt structure: static blocks first (cache/prefix reuse), long data before the question, tags around blocks, quote-anchored answers.
- `RESEARCH.md:41` — explicit recommendation (HIGH) to adopt three-level architecture for hspec skills, aligned with Anthropic + LangChain.

### Q2 — Named or de-facto patterns for de-duplicating instruction blocks across sibling skills (shared library files, includes, partials, compositional prompts); tradeoffs

**Verdict: covered-by-RESEARCH.md (partial on tradeoffs — addressed but not exhaustively)**

Citations:
- `RESEARCH.md:12` — de-facto pattern is "single source of truth in attached files" (contracts, schemas, templates, workflows, deterministic scripts referenced nominally), NOT textual includes in the prompt itself; LangSmith: extract repeated context into a reusable skill repo.
- `RESEARCH.md:25` — tradeoff captured: includes/partials reduce duplication but spread critical rules across files, raising audit cost and broken-cross-reference risk; better balance = centralize stable contract, keep decision policy near the consumer skill.
- `RESEARCH.md:53` — anti-pattern: a single "shared monolithic" skill reintroduces eager loading and becomes a new fat prompt; preferred shape is small core + specific contracts/shared files + domain references.

### Q3 — Signals/metrics for detecting "dead weight" instructions (instructions that never fire, anti-patterns without real incidence, examples that don't change behavior)

**Verdict: covered-by-RESEARCH.md**

Citations:
- `RESEARCH.md:13` — accepted signals are behavioral, not semantic: under-trigger, over-trigger, paraphrased-query failure, instructions-not-followed, oversized context, too many skills enabled at once, verbosity degradation; Anthropic guide recommends testing obvious/paraphrased/non-triggers and monitoring under/over-trigger post-upload.
- `RESEARCH.md:14` — [ASSUMED] additional hspec/GSD-class operational metrics: correct skill-load rate, revision-changed-output rate, size/tokens per skill, cache-hit rate on static prefixes, actually-read referenced-file rate, sibling-rule contradiction rate, A/B ablation quality delta.
- `RESEARCH.md:24` — [ASSUMED] dead weight only reveals itself via ablation (remove a section, check trigger precision / eval pass rate / retry rate / artifact delta); without that test, teams preserve text by inertia.
- `RESEARCH.md:45` — recommendation: 4-signal dead-weight rubric (over-trigger, under-trigger, instruction-not-followed-despite-load, removal-without-loss).

### Q4 — Common failure modes from cross-skill inconsistency (divergent vocabulary, contradictory gates, broken cross-references) and mitigating conventions

**Verdict: covered-by-RESEARCH.md**

Citations:
- `RESEARCH.md:22` — OpenAI Prompt Optimizer names exactly three recurring failure modes: contradictions, unclear formats, instruction/example mismatch.
- `RESEARCH.md:19` — "instructions buried" is a non-adherence cause when everything is moved to `references/`; mitigate by putting critical rules at top and repeating key points when needed.
- `RESEARCH.md:18` — vague metadata causes over-trigger; mitigation = WHAT + WHEN + concrete triggers + negative triggers.
- `RESEARCH.md:42` — mitigation pattern: extract transversal policies (language/diagnostics relay, state-transition semantics, commit body convention, single-source-of-truth-for-state) into named library files.
- `RESEARCH.md:49` — centralize vocabulary and gates in single sources consumed by skills (e.g. `check-gates.sh` model), not retold in prose.

## (b) Material gaps and dispatch decision

No material gaps identified. All four questions are covered with citations sufficient to anchor the external axis. Two soft edges noted:

- Q2 tradeoff coverage leans on a single `RESEARCH.md:25` [ASSUMED] line and one anti-pattern at `RESEARCH.md:53`; coverage is adequate for an audit-only deliverable, not a refactor decision.
- Q3 quantitative thresholds beyond Anthropic's ">5,000 words" / ">20–50 skills" and OpenAI's "<20 functions" (`RESEARCH.md:21`, `RESEARCH.md:46`) are largely [ASSUMED]; acceptable because the audit only needs to surface signals, not calibrate thresholds.

**Decision: NO incremental dispatch.** Rationale: per T-04 instructions the default is no dispatch unless a gap blocks a finding's recommendation. The external axis of AUDIT-REPORT.md is comparative + signal-surfacing, not threshold-prescriptive; the existing RESEARCH.md material is sufficient to support every Q1–Q4 recommendation the planner will draft. Re-dispatching would inflate context for marginal precision gain and contradicts decision #10 (delegate research, do not re-run it inline).

## (c) Named patterns / best practices — drop-in for the external axis

Each item is ready to paste into the AUDIT-REPORT "External reference" section. Citations point to `RESEARCH.md` (which carries the upstream URLs).

1. **Three-level progressive disclosure** (Anthropic Agent Skills + LangChain Deep Agents). Frontmatter/metadata is always loaded; `SKILL.md` body is loaded only when relevant; `references/`, `scripts/`, `assets/` are loaded on demand. Symptom of failure: "all content loaded instead of progressive disclosure". Citation: `RESEARCH.md:7-8`, recommendation echoed at `RESEARCH.md:41`.

2. **Always-on minimal core + on-demand workflow modules** (LangChain Deep Agents). Keep `memory` minimal for ever-relevant conventions; keep `skills` focused per capability; use subagents to isolate heavy context; offload to filesystem to keep the active context small. Citation: `RESEARCH.md:9`.

3. **Single source of truth in attached files, not textual includes** (LangSmith). Contracts, schemas, templates, workflows, deterministic scripts live outside the main prompt and are referenced by name; if you find yourself copying the same block across agents, extract it into a reusable skill repo. Tradeoff: avoid a "shared monolithic" file — it reintroduces eager loading. Citations: `RESEARCH.md:12`, `RESEARCH.md:25`, `RESEARCH.md:53`.

4. **Trigger-surface engineering for description/frontmatter** (Anthropic). Treat `description` as a recall+precision surface: WHAT + WHEN + concrete positive triggers + negative triggers. Under-trigger and over-trigger are the primary signals that the trigger surface is mis-designed. Citations: `RESEARCH.md:13`, `RESEARCH.md:18`, `RESEARCH.md:43`.

5. **Context-budget alarms** (Anthropic + OpenAI). Initial alarm thresholds: `SKILL.md` > 5,000 words; many skills enabled simultaneously (>20–50); initial tool surface too large (>20 functions exposed up front); defer the rest via tool search. Citations: `RESEARCH.md:21`, `RESEARCH.md:46`.

6. **Static-first ordering for cache and long-context reading** (Anthropic). Place static blocks at the start of the prompt to maximize prefix-cache reuse; place long data at the top with the question at the end; wrap blocks in tags and anchor answers in quotes to cut noise. Citations: `RESEARCH.md:11`, `RESEARCH.md:23`.

7. **Four-signal dead-weight rubric** (Anthropic core + ablation supplement). Per skill, watch: over-trigger, under-trigger, instruction-not-followed-despite-load, and removal-without-loss in eval/artifact (the ablation test). The first three come straight from Anthropic's skills guide; the fourth is the practical ablation that complements it. Citation: `RESEARCH.md:13`, `RESEARCH.md:24`, `RESEARCH.md:45`.

8. **Centralize vocabulary and gates in deterministic single sources** (local pattern validated against literature). The hspec `check-gates.sh` already demonstrates this: gates declared once (`GATES=(ui research)`), mapped via lookup functions, and consumed — never retold in prose across skills. Generalize this to language policy, legal backward edges, recurring message formats. Citation: `RESEARCH.md:35`, `RESEARCH.md:49`.

T-04 done.
