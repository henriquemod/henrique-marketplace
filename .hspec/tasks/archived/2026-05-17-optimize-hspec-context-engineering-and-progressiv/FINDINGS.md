# FINDINGS: 2026-05-17-optimize-hspec-context-engineering-and-progressiv

**Generated:** 2026-05-17 | **Grilled decisions:** 11

## 1. Narrative thread

The task is a maturity audit of hspec's own internals — the user is satisfied with the framework's external behaviour and now wants to look inward at context-engineering quality. The grill's first move was to bound this ambition: we locked the cycle as **audit-only** (see decision #1). Any concrete refactor that surfaces becomes a separate downstream task, priorized by the audit itself. This separation keeps the deliverable a single legible artifact and the history honest about "what we discovered" vs "what we changed".

From that anchor we resolved coverage and shape. The audit covers all 14 hspec skills (including `shared/` and `web-research/`) plus the eight scripts that actually consume or enforce skill instructions — `hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, `grill_vault.py`, `research-dispatch.sh`, `add-decision.sh`, `compute-waves.sh`, `extract-plan.sh` (see decision #2). Smaller utilities (`jira-*.py`, `test_*.sh`, `build-*.sh`) stay out by default because they are deterministic glue that carries no LLM payload. The deliverable is a single `AUDIT-REPORT.md` (see decision #3) structured around five evaluation axes: four internal — duplication between skills, progressive-disclosure / lazy-loading gaps, dead weight, cross-skill inconsistency (see decision #4) — plus a fifth dedicated "External reference" axis comparing hspec side-by-side with GSD and surfacing best practices from web research (see decision #5). The fifth axis was kept distinct rather than dissolved into the others because the raw intent explicitly asked for the GSD side-by-side, and a dedicated section preserves the comparative argument.

Methodology and rigor were calibrated downward to match the audit-only scope: qualitative inspection by agent(s) with citations to `file:line`, no new durable tooling produced (see decision #6). Ad-hoc grep / wc / diff are allowed as inline evidence, but a reusable analyzer is itself a candidate finding, not part of this delivery. Each finding must carry severity (impact on token budget or error-induction), effort (S/M/L), file:line reference, and actionable recommendation; a quick-win score derived from severity+effort sorts the executive summary (see decision #7). The backlog at the report's tail is a list of TASKs phrased as ready-to-paste raw intents — `hspec-new-task` stays the single entry point for actually opening a task, so no `TASK.md` stubs are pre-materialized (see decision #8).

Two operational details closed the loop. First, the report lives twice: source-of-truth in `.hspec/tasks/<slug>/AUDIT-REPORT.md` (hspec convention) and a published copy under `docs/hspec/audits/2026-05-17-context-engineering.md` so downstream refactor tasks can still cite the audit after this task is archived (see decision #9). Second, the external axis splits delivery: GSD comparison is done inline by Read-ing `~/.claude/` directly (local, deep), while web research is delegated through the shared `web-research/SKILL.md` protocol (i.e. `research-dispatch.sh`) to avoid inflating the planner's context (see decision #10). The plan can declare "done" only when three conditions hold: every skill+critical-script appears in a coverage checklist, every one of the five axes has at least one finding or an explicit `no findings: <reason>` justification, and the backlog contains at least one prioritized TASK suggestion (see decision #11). This last criterion is the deliberate guardrail against silent eixos and against artificial quotas.

## 2. Scope (resolved)

**In:**

- Read-and-review pass over all 14 hspec skills (`plugins/engineering/skills/*/`) including `shared/` and `web-research/`, plus the eight critical scripts named in decision #2.
- Production of `AUDIT-REPORT.md` (and its published copy) with the structure locked in decisions #3, #4, #5, #7, #8 — executive summary, five-axis findings, prioritized backlog of follow-up TASKs.
- GSD comparative study (Read over `~/.claude/`) and a delegated web-research pass via the shared `web-research/` protocol, feeding the "External reference" section.
- Coverage checklist + per-axis fill-or-justify gate (decision #11) as the report's completion criterion.

**Out:**

- Any code or skill refactor — the report only recommends; refactors are downstream TASKs invoked through `hspec-new-task` from the backlog (decision #1, #8).
- Building durable analysis tooling (dedup-finder, disclosure-analyzer); if the report concludes such tooling is worth it, that becomes its own TASK (decision #6).
- Auditing minor utility scripts (`jira-*.py`, `test_*.sh`, `build-*.sh`); they are referenced only opportunistically (decision #2).
- Auto-creating `TASK.md` stubs for backlog items in `.hspec/tasks/` (decision #8).
- Performance/runtime tuning of scripts — not a context-engineering concern (decision #4).

## 3. Out of scope (for this task)

- **Audit + refactor in the same cycle.** Rejected to keep diagnosis and execution separate; history of "what we discovered" vs "what we changed" stays legible (decision #1).
- **Quick-wins inline during the audit.** Even trivial dedup edits stay out — they would pollute the diagnostic commit and blur the audit's authority (decision #1).
- **A separate durable `RESEARCH.md` artifact.** External research lives as a section/appendix inside `AUDIT-REPORT.md`; pulling it out would be premature unless the volume justifies it later (decision #3).
- **Multi-doc audit (one file per axis).** Pulverizes signal and blocks cross-axis prioritization (decision #3).
- **Quota-mínima per axis (e.g. ≥3 findings each).** Rejected to avoid synthetic findings to hit the bar (decision #11).
- **Wider lens including performance / runtime of scripts.** Not a context-engineering vector (decision #4).

## 4. Open for planner

- Number, role, and parallelism of agents executing the audit (single agent vs one per axis vs one per skill batch). Constraint already locked: audit is qualitative, no tooling produced, coverage checklist must be visible in the final report (decision #6, #11).
- Exact directory tree under `docs/hspec/audits/` (does it exist yet? does the publish step need to `mkdir -p`?) and naming convention if more audits land later. Constraint: 2026-05-17-context-engineering.md is the locked filename for this run (decision #9).
- How to bind the coverage checklist mechanically — embedded inside the report as a Markdown checklist, or a sidecar `COVERAGE.md`? Constraint: it must be visible by reading just `AUDIT-REPORT.md` (decision #11).
- Schema/fields of each finding entry (Markdown heading? front-matter table?). Constraint: must carry severity, effort, `file:line`, recommendation, and a deterministic ID so the backlog can reference it (decision #7, #8).

### Needs external research

- What current best practices exist for context engineering and progressive disclosure in spec-driven LLM agent frameworks (skills, agents, multi-stage workflows) — concretely, what techniques are used to keep individual instruction documents small and offload detail to referenced files loaded on demand?
- Are there well-known patterns (named or de-facto) for de-duplicating instruction blocks across sibling skills in an agent system — e.g. shared "library" files, includes, partials, or compositional prompts — and what are their tradeoffs?
- What signals or metrics do practitioners use to detect "dead weight" instructions in LLM prompts/skills (instructions that never fire, anti-patterns without real-world incidence, examples that don't change behavior)?
- For multi-skill systems comparable to hspec or GSD, what are the common failure modes that originate in cross-skill inconsistency (divergent vocabulary, contradictory gates, broken cross-references), and what conventions mitigate them?

## 5. Suggested entry points

- `plugins/engineering/skills/` — root of all 14 skills to audit; each subdirectory holds `SKILL.md` plus optional `*-FORMAT.md` companions, which is exactly the progressive-disclosure surface to evaluate.
- `plugins/engineering/skills/shared/` — current home of shared instruction blocks; baseline for measuring "what is already dedup'd" vs "what still duplicates inline in sibling skills".
- `plugins/engineering/skills/web-research/SKILL.md` — protocol the external axis will use; also a candidate audit target.
- `plugins/engineering/scripts/hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, `grill_vault.py`, `research-dispatch.sh`, `add-decision.sh`, `compute-waves.sh`, `extract-plan.sh` — the eight critical scripts in scope per decision #2.
- `~/.claude/` (user-local) — GSD installation; primary source for the side-by-side comparison in the external axis.
- `.hspec/tasks/<slug>/AUDIT-REPORT.md` (source of truth) and `docs/hspec/audits/2026-05-17-context-engineering.md` (published copy) — the two locations decision #9 mandates for the deliverable.
