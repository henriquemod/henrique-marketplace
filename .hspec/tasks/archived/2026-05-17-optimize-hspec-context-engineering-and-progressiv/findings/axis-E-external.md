#### E.1 GSD side-by-side

Patterns adopted in GSD that are absent (or weak) in hspec:

| # | GSD pattern | hspec gap | Citation |
|---|---|---|---|
| 1 | `<required_reading>` block + `@`-include progressive disclosure; skill bodies stay thin (gsd-plan-phase 3.7 KB vs hspec-create-plan 23.7 KB) | hspec inlines body content in `SKILL.md`; `shared/` has a single file and no declarative include mechanism | `~/.claude/get-shit-done/references/mandatory-initial-read.md:1-3`; `~/.claude/get-shit-done/workflows/plan-phase.md:1-20` |
| 2 | Canonical four-gate taxonomy (Pre-flight / Revision / Escalation / Abort) + Gate Matrix + reusable gate prompts (`approve-revise-abort`, `yes-no`, `stale-continue`, ≤4 options, ≤12-char headers) | hspec has gate scripts but no shared taxonomy file and no shared prompt patterns; gate UX reinvented per skill | `~/.claude/get-shit-done/references/gates.md:1-15,42-52`; `~/.claude/get-shit-done/references/gate-prompts.md:1-30` |
| 3 | Explicit agent-contracts registry with mandatory completion markers (`## PLANNING COMPLETE`, `## VERIFICATION PASSED`, `## ISSUES FOUND`) used for handoff pattern-match | hspec has dispatch scripts but no central registry of subagent completion markers | `~/.claude/get-shit-done/references/agent-contracts.md:13-33` |
| 4 | Named, citable context-budget doctrine: "never read agent definition files"; "never inline large files into subagent prompts"; read-depth table by context window; degradation warning signs; MCP pre-phase audit | No equivalent doctrine file in hspec; budget discipline is implicit per-skill | `~/.claude/get-shit-done/references/context-budget.md:11-18,20-25,42-46,50-80` |
| 5 | Single shared CLI surface `gsd-sdk query …` replacing ~50 inline bash patterns (state load, model resolution, config getters, init-bootstrap) | hspec scatters logic across `hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, `add-decision.sh`, `compute-waves.sh`, `extract-plan.sh` — no single query registry | `~/.claude/get-shit-done/bin/gsd-tools.cjs:1-22`; `~/.claude/get-shit-done/workflows/plan-phase.md:24-37` |
| 6 | Stall-detection rule codified ("escalates early if issue count does not decrease between consecutive iterations") | hspec has a 3-iteration revision loop but stall detection is not documented as a shared rule | `~/.claude/get-shit-done/references/gates.md:23-25` |
| 7 | Two-tier decision ledger: 3–5 recent decisions in STATE.md, full log in PROJECT.md | hspec persists `decisions.json` atomically (stronger raw discipline) but has no "recent vs full" summary surface | `~/.claude/get-shit-done/templates/state.md:52,154,179` |
| 8 | Standardized continuation/handoff block ("▶ Next Up", `/clear` then …) printed at end of every command | hspec ends each skill with bespoke output structure | `~/.claude/get-shit-done/references/continuation-format.md` (referenced in gsd-comparison T-03 §2.10) |
| 9 | Context monitor + read-guard hooks (warn at 35%/25% remaining; prevent edit-without-read loops) | hspec has no framework-level hook instrumentation for context or loop safety | `~/.claude/hooks/gsd-context-monitor.js:14-18,158-178`; `~/.claude/hooks/gsd-read-guard.js:3-19,82-93` (cited in RESEARCH.md:36) |

Patterns hspec has that GSD does not (justified divergences, listed for symmetry, no recommendation to drop): atomic per-task workspace `.hspec/tasks/<slug>/`; strict state-machine assertion via `hspec-state.sh assert --expect`; first-class `hspec-grill` phase with atomic per-decision commits; `LANGUAGE-POLICY.md` bilingual policy; mandatory `hspec-audit` + `DEBRIEFING.md` terminal gate; `web-research/SKILL.md` swap-in backend protocol with fixed schema; `hspec-pr-comments-review` first-class skill (T-03 §3.1–3.8).

#### E.2 Web research appendix

Named best practices for context engineering and progressive disclosure in spec-driven LLM frameworks (sourced from RESEARCH.md, which carries upstream URLs):

1. **Three-level progressive disclosure** (Anthropic Agent Skills + LangChain Deep Agents): frontmatter always-on; `SKILL.md` body when relevant; `references/`/`scripts/`/`assets/` on demand. Failure symptom: "all content loaded instead of progressive disclosure". Citations: `RESEARCH.md:7-8`; recommendation echoed at `RESEARCH.md:41`.

2. **Always-on minimal core + on-demand workflow modules** (LangChain Deep Agents): minimal `memory` for ever-relevant conventions; focused `skills` per capability; subagents for heavy-context isolation; filesystem offload to keep active context small. Citation: `RESEARCH.md:9`.

3. **Single source of truth in attached files, NOT textual includes** (LangSmith): contracts, schemas, templates, workflows, deterministic scripts live outside the main prompt and are referenced by name. Anti-pattern: one "shared monolithic" skill reintroduces eager loading. Citations: `RESEARCH.md:12`, `RESEARCH.md:25`, `RESEARCH.md:53`.

4. **Trigger-surface engineering for description/frontmatter** (Anthropic): treat `description` as recall+precision surface — WHAT + WHEN + concrete positive triggers + negative triggers. Under/over-trigger are the primary mis-design signals. Citations: `RESEARCH.md:13`, `RESEARCH.md:18`, `RESEARCH.md:43`.

5. **Context-budget alarms** (Anthropic + OpenAI): initial thresholds — `SKILL.md` > 5,000 words; >20–50 skills simultaneously enabled; >20 functions exposed up front (defer rest via tool search). Citations: `RESEARCH.md:21`, `RESEARCH.md:46`.

6. **Static-first ordering for cache + long-context reading** (Anthropic): static blocks at the prompt start to maximize prefix-cache reuse; long data at the top with the question at the end; wrap blocks in tags and anchor answers in quotes. Citations: `RESEARCH.md:11`, `RESEARCH.md:23`.

7. **Four-signal dead-weight rubric** (Anthropic + ablation supplement): over-trigger, under-trigger, instruction-not-followed-despite-load, removal-without-loss in eval/artifact. Citations: `RESEARCH.md:13`, `RESEARCH.md:24`, `RESEARCH.md:45`.

8. **Centralize vocabulary and gates in deterministic single sources** (cross-validated against local pattern): hspec `check-gates.sh` already exemplifies this; generalize to language policy, legal backward edges, recurring message formats. Citations: `RESEARCH.md:35`, `RESEARCH.md:49`.

---

### F-EXT-01 — Adopt GSD-style `<required_reading>` declarative include block for hspec skills

- **Evidence:** GSD skill bodies stay ≤3.7 KB by declaring `@$HOME/...` includes in a `<required_reading>` block governed by `mandatory-initial-read.md` (`~/.claude/get-shit-done/references/mandatory-initial-read.md:1-3`; `~/.claude/get-shit-done/workflows/plan-phase.md:1-20`). hspec inlines body content: `hspec-create-plan/SKILL.md` is 23.7 KB / 415 lines; `hspec-implement-plan/SKILL.md` is 576 lines (`RESEARCH.md:32`).
- **Impact:** Bodies that exceed Anthropic's 5,000-word alarm (`RESEARCH.md:21,46`) suffer "all content loaded instead of progressive disclosure" degradation (`RESEARCH.md:8`); every hspec skill invocation pays the full inline cost even when only a subset of the workflow applies.
- **Confidence:** HIGH — direct file-size comparison + named upstream best practice.
- **Recommendation:** Introduce a declarative `<required_reading>` (or equivalent) header convention for hspec skills. Move procedure detail, troubleshooting and format specs out of `SKILL.md` bodies into companion files loaded by reference. Cross-refs internal F-PD-* (progressive-disclosure axis) and F-DUP-* (duplication axis).
- **Cross-refs:** F-PD-*, F-DUP-*, F-XS-* (cross-skill consistency).

### F-EXT-02 — Extract transversal hspec policies into a shared `references/` library

- **Evidence:** Concrete textual duplication of language/diagnostics-relay policy across `hspec-create-plan` (10 occurrences: lines 18,26,42,56,64,191,215,271,279,312), `hspec-grill` (22,103,105,296), `hspec-audit` (12,157), plus `hspec-ship`, `hspec-new-task`, `hspec-implement-plan` (`RESEARCH.md:33`). LangSmith's "extract into a reusable skill repo" pattern (`RESEARCH.md:12`) and Anthropic's "buried instructions" anti-pattern (`RESEARCH.md:19`) both apply.
- **Impact:** Sibling-rule drift risk; audit cost grows linearly with skill count; any policy change requires N coordinated edits.
- **Confidence:** HIGH — file-line evidence plus named upstream pattern.
- **Recommendation:** Create `plugins/engineering/skills/shared/` reference files for: (a) language/diagnostics-relay policy, (b) state-transition semantics, (c) commit-body convention, (d) single-source-of-truth-for-state rule. Avoid the "shared monolithic" anti-pattern (`RESEARCH.md:53`) — keep each shared file domain-scoped. Cross-refs F-DUP-*.
- **Cross-refs:** F-DUP-*, F-XS-*.

### F-EXT-03 — Codify a context-budget doctrine file analogous to GSD's `context-budget.md`

- **Evidence:** GSD ships `references/context-budget.md` with universal rules, a read-depth table by `context_window`, degradation warning signs, and an MCP pre-phase audit (`~/.claude/get-shit-done/references/context-budget.md:11-18,20-25,42-46,50-80`). hspec has no equivalent doctrine file (T-03 §2.4). Upstream thresholds exist in literature: `SKILL.md` >5,000 words; >20–50 skills; >20 functions (`RESEARCH.md:21,46`).
- **Impact:** Without a citable budget doctrine, individual skills make ad-hoc decisions about read depth and inline-vs-reference; no shared alarm threshold to trigger refactor.
- **Confidence:** HIGH.
- **Recommendation:** Author `plugins/engineering/skills/shared/CONTEXT-BUDGET.md` with: (a) read-depth rules tied to context window, (b) named alarm thresholds from `RESEARCH.md:21,46`, (c) "never inline agent definition files" rule, (d) MCP per-turn schema tax guidance.
- **Cross-refs:** F-PD-*, F-DW-*.

### F-EXT-04 — Adopt four-signal dead-weight rubric per skill

- **Evidence:** Anthropic skills guide names three behavioral signals (under-trigger, over-trigger, instruction-not-followed-despite-load); ablation literature adds removal-without-loss as the fourth (`RESEARCH.md:13,24,45`). hspec currently has no codified rubric (T-04 §c.7).
- **Impact:** Dead-weight instructions persist by inertia; refactor work risks being aesthetic rather than measurable (`RESEARCH.md:24`).
- **Confidence:** MEDIUM-HIGH — upstream guidance cited; quantitative thresholds remain [ASSUMED] (`RESEARCH.md:14`).
- **Recommendation:** Add a "dead-weight rubric" section to the shared context-budget doctrine. Tie it to instrumentation (`RESEARCH.md:48` [ASSUMED]): size per skill, references-actually-read rate, retry/revision rate, sibling contradiction rate.
- **Cross-refs:** F-DW-*, F-PD-*.

### F-EXT-05 — Adopt GSD's canonical gate taxonomy and reusable gate-prompt patterns

- **Evidence:** GSD's `references/gates.md:1-15,42-52` defines four gate types + Gate Matrix; `gate-prompts.md:1-30` defines reusable prompt patterns with hard constraints (≤4 options, ≤12-char headers); stall-detection rule at `gates.md:23-25`. hspec has gate scripts but reinvents gate UX per skill (T-03 §2.2).
- **Impact:** Cross-skill inconsistency in gate prompts (one of OpenAI's three named failure modes — contradictions, unclear formats, instruction/example mismatch, `RESEARCH.md:22`); no stall-detection convention to short-circuit thrashing revision loops.
- **Confidence:** HIGH.
- **Recommendation:** Author `plugins/engineering/skills/shared/GATES.md` formalizing hspec's gate taxonomy and prompt patterns; codify stall-detection (issue-count-non-decreasing → escalate). Cross-refs F-XS-*.
- **Cross-refs:** F-XS-*, F-DW-*.

### F-EXT-06 — Rewrite skill `description` frontmatter as a trigger-surface (WHAT + WHEN + positive + negative triggers)

- **Evidence:** Anthropic guidance: vague metadata causes over-trigger; recommended shape is WHAT + WHEN + concrete positive triggers + negative triggers (`RESEARCH.md:18,43`). Under/over-trigger are primary mis-design signals (`RESEARCH.md:13`).
- **Impact:** Skills loaded on irrelevant queries inflate context; skills not loaded on relevant queries silently degrade output. Both are invisible without trigger telemetry.
- **Confidence:** HIGH.
- **Recommendation:** Audit each hspec skill's `description` field against the WHAT/WHEN/positive/negative-triggers schema; rewrite as part of the same refactor that introduces `<required_reading>` (F-EXT-01).
- **Cross-refs:** F-PD-*, F-DW-*.

### F-EXT-07 — Centralize the shell-script surface behind a single CLI (hspec-sdk) analogous to `gsd-tools.cjs`

- **Evidence:** GSD's `~/.claude/get-shit-done/bin/gsd-tools.cjs:1-22` replaces ~50 inline bash patterns; workflows call `gsd-sdk query init.plan-phase "$PHASE"` for one-shot bootstrap (`~/.claude/get-shit-done/workflows/plan-phase.md:24-37`). hspec scatters logic across `hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, `add-decision.sh`, `compute-waves.sh`, `extract-plan.sh` (T-03 §2.6).
- **Impact:** Each skill re-imports arg-parsing and JSON-handling boilerplate; no single registry of available operations; high duplication cost mirrors the F-DUP-* axis at the script layer.
- **Confidence:** MEDIUM — orthogonal to context engineering proper, but reduces per-skill body size by eliminating inline shell snippets that document script usage.
- **Recommendation:** Plan a `bin/hspec-sdk` consolidation as a follow-on phase; out of scope for the immediate context-engineering refactor but recorded as a directional finding.
- **Cross-refs:** F-DUP-*, F-PD-*.

### F-EXT-08 — Adopt context/loop instrumentation hooks analogous to GSD's `gsd-context-monitor.js` and `gsd-read-guard.js`

- **Evidence:** `~/.claude/hooks/gsd-context-monitor.js:14-18,158-178` injects warnings at 35% / 25% context remaining; `~/.claude/hooks/gsd-read-guard.js:3-19,82-93` prevents edit-without-read loops (`RESEARCH.md:36`).
- **Impact:** hspec has no framework-level safety net for context exhaustion or edit-loop pathologies; failures degrade silently per Anthropic's degradation warning signs (`~/.claude/get-shit-done/references/context-budget.md:42-46`).
- **Confidence:** MEDIUM — implementable but requires hook-system integration decisions outside this audit's scope.
- **Recommendation:** Record as a follow-on; the immediate refactor should leave hook entry points clean enough for a later instrumentation pass.
- **Cross-refs:** F-DW-*.
