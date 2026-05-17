# GSD Comparison — Context Engineering & Progressive Disclosure

**Audit reference:** task `2026-05-17-optimize-hspec-context-engineering-and-progressiv`, axis 5 (External reference).
**GSD installation inspected:** `~/.claude/get-shit-done/` (VERSION `1.42.3`) + `~/.claude/skills/gsd-*/` + `~/.claude/agents/gsd-*.md`.
**hspec baseline:** `plugins/engineering/skills/*/` (14 skills) and `plugins/engineering/scripts/`.

---

## 1. Structural map of GSD relevant to hspec

GSD is laid out as **five parallel surfaces** under `~/.claude/`:

- `skills/gsd-*/SKILL.md` — one folder per command (e.g. `gsd-plan-phase`, `gsd-execute-phase`, `gsd-discuss-phase`, ~55 skills). Each `SKILL.md` is small (`gsd-plan-phase/SKILL.md` is 3.7K) and acts as a YAML-fronted thin entry point that delegates almost all body content to workflow files via `@$HOME/...` includes.
- `get-shit-done/workflows/*.md` — the actual orchestration bodies. `plan-phase.md` alone is 79 KB; `execute-phase.md` is 85 KB. Workflows are heavyweight and never loaded by the orchestrator directly; the skill's `<required_reading>` block + the `@`-include mechanism handle loading on demand. Subdirectories also exist (e.g. `workflows/discuss-phase/{modes,templates,steps}/`) for further chunking.
- `get-shit-done/references/*.md` — **shared instruction modules** that workflows pull in: `gates.md`, `gate-prompts.md`, `agent-contracts.md`, `context-budget.md`, `checkpoints.md`, `mandatory-initial-read.md`, `revision-loop.md`, `artifact-types.md`, `continuation-format.md`, `model-profiles.md`, etc. These are the "library" layer.
- `get-shit-done/templates/*.md` — durable artifact templates (`state.md`, `phase-prompt.md`, `project.md`, `roadmap.md`, `spec.md`, `requirements.md`, `research.md`, `discussion-log.md`, etc.). Templates are referenced, not inlined.
- `agents/gsd-*.md` — subagent definitions, ~30 of them (`gsd-planner`, `gsd-plan-checker`, `gsd-executor`, `gsd-phase-researcher`, `gsd-nyquist-auditor`, `gsd-security-auditor`, etc.). The orchestrator never reads these files itself — `subagent_type` auto-loads them (explicit rule in `context-budget.md`).
- `get-shit-done/bin/gsd-tools.cjs` (~1115 lines) + `bin/lib/` — a single Node CLI (`gsd-sdk query …`) that workflows shell out to for state load, model resolution, phase lookup, config gets, commits, etc. Centralizes scripting that hspec scatters across many small bash files.

State / memory lives in `.planning/STATE.md` (continuously updated tracker) and `.planning/config.json` (e.g. `context_window`, `workflow.tdd_mode`, `workflow.human_verify_mode`).

---

## 2. Patterns GSD uses that hspec does NOT (or uses weakly)

### 2.1 `@`-include progressive disclosure with a `<required_reading>` block
GSD skills are small shells; the workflow body declares a `<required_reading>` block listing shared modules to load on demand, e.g.:

```
@$HOME/.claude/get-shit-done/references/gate-prompts.md
@$HOME/.claude/get-shit-done/references/agent-contracts.md
@$HOME/.claude/get-shit-done/references/gates.md
```

That mechanism is governed by `references/mandatory-initial-read.md` ("If the prompt contains a `<required_reading>` block, you MUST use the `Read` tool to load every file listed there before performing any other actions."). hspec has a `shared/` folder (single file `VERDICT-FORMAT.md`, 3.8K) but no equivalent declarative include block — its `SKILL.md`s inline body content (`hspec-create-plan/SKILL.md` is **23.7 KB**, vs `gsd-plan-phase/SKILL.md` at 3.7 KB).

### 2.2 Canonical, named **gate taxonomy** + reusable gate prompts
`references/gates.md` defines exactly four gate types (Pre-flight, Revision, Escalation, Abort) with a "Gate Matrix" table mapping every workflow phase to a gate type and failure behavior. `references/gate-prompts.md` then defines reusable structured-prompt patterns (`approve-revise-abort`, `yes-no`, `stale-continue`) with constraints (≤4 options, header ≤12 chars). hspec has gate scripts (`check-gates.sh`, `hspec-state.sh assert --expect`) but no shared taxonomy file and no shared prompt patterns; gate UX is reinvented per skill.

### 2.3 Explicit **agent contracts** with completion markers
`references/agent-contracts.md` lists every agent and its mandatory completion marker strings (`## PLANNING COMPLETE`, `## VERIFICATION PASSED`, `## ISSUES FOUND`, …). Workflows pattern-match on these to detect handoff. The doc is even explicit about historical inconsistency ("Casing inconsistencies are documented as they appear"). hspec has dispatch scripts (`research-dispatch.sh`) but no centralized registry of subagent completion markers.

### 2.4 **Context-budget** policy as a named, citable reference
`references/context-budget.md` codifies five universal rules ("Never read agent definition files — `subagent_type` auto-loads them"; "Never inline large files into subagent prompts"; "Read depth scales with `context_window` from `.planning/config.json`"). It also has a table mapping context window size to allowed read depth per artifact type and a "Context Degradation Warning Signs" section (silent partial completion, increasing vagueness, skipped steps). hspec has no equivalent doctrine file; budget discipline is implicit per-skill.

### 2.5 **Decision ledger** stored once, referenced from STATE
`templates/state.md` keeps STATE.md lean: "Keep only 3-5 recent decisions in summary (full log in PROJECT.md)." The full decision log is durable in `PROJECT.md`, summarised in `STATE.md`. hspec persists decisions atomically per task in `decisions.json` (good) but doesn't expose a comparable two-tier "recent vs full log" summary surface.

### 2.6 Single shared CLI surface (`gsd-sdk query …`)
`bin/gsd-tools.cjs` centralizes ~50 inline bash patterns ("state load", "state json", "state update", "state patch", model resolution, config getters). Workflows call `gsd-sdk query init.plan-phase "$PHASE"` for a one-shot context bootstrap. hspec scatters this across `hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, `add-decision.sh`, `compute-waves.sh`, `extract-plan.sh`, etc. — more files, no single query registry, more duplication of arg-parsing and JSON handling.

### 2.7 Mode-aware behavior driven by config
`workflow.human_verify_mode` (`end-of-phase` vs `mid-flight`), `workflow.tdd_mode`, `workflow.auto_advance`, `context_window` all live in `.planning/config.json` and modulate the same workflow code path. `references/checkpoints.md` documents the cost rationale ("every mid-flight halt costs a full executor cold-start … tens of thousands of tokens"). hspec has fewer config-driven branches; behavior variation tends to be hard-coded per skill.

### 2.8 **Revision-loop with stall detection**, codified
Gates doc: "The loop also escalates early if issue count does not decrease between consecutive iterations (stall detection). After max iterations, escalates unconditionally." hspec has a 3-iteration revision loop in `hspec-create-plan` but stall detection (issue-count-non-decreasing → escalate) is not explicitly documented as a shared rule.

### 2.9 MCP-schema cost guidance as part of the framework
`context-budget.md` ships a "Pre-Phase MCP Audit" checklist (disable browser/platform-specific/stale MCPs before long phases) and explains the multiplier with `model_profile`. hspec's context engineering docs do not currently address MCP per-turn schema tax.

### 2.10 Standardized continuation / hand-off format
`references/continuation-format.md` defines a canonical "▶ Next Up" block printed at end of every command (project code, title, identifier, name, one-liner, `/clear` then …). Cross-skill consistency by convention. hspec ends each skill with bespoke output structure.

---

## 3. Patterns hspec uses that GSD does NOT (justified divergences)

### 3.1 Atomic per-task workspace under `.hspec/tasks/<slug>/`
hspec keeps **all** task artifacts (TASK.md, FINDINGS.md, RESEARCH.md, PLAN.md, AUDIT.md, DEBRIEFING.md, `decisions.json`, `state.json`, `notes/`, `plan-reviews/`, `.commit-bodies/`) in a single per-task directory. GSD spreads STATE/PROJECT/ROADMAP/REQUIREMENTS at `.planning/` root and uses milestones/phases as the partition. hspec's model is simpler for short-lived tasks and gives a clean archive unit; GSD's is better for long-lived projects with many concurrent phases.

### 3.2 Strict state machine on the task itself (`hspec-state.sh assert --expect <statuses>`)
Every hspec skill begins by asserting an expected pre-state (`grilled,planning`, `audited`, `shipped`, …) and ends by transitioning. GSD has STATE.md fields but transitions are softer; checkpoint enforcement is gate-based rather than state-machine based. hspec's invariant is mechanically enforced by a script.

### 3.3 First-class **grill** phase before planning
hspec has `hspec-grill` — a relentless one-question interview that captures decisions atomically and synthesizes FINDINGS.md. GSD's closest equivalent is `gsd-discuss-phase`, but discuss is more discovery-style; hspec's grill is harder, with atomic decision capture (`add-decision.sh`) into `decisions.json`. Justified: hspec aims at smaller, sharper tasks where ambiguity-killing pays off faster than milestone-scale discovery.

### 3.4 Per-decision atomic commits during grill
`commit-task.sh` + `add-decision.sh` produce one commit per locked decision, building a legible history. GSD commits are coarser (plan, execute summaries, milestone archive). hspec's choice gives forensic-quality history at the cost of commit volume.

### 3.5 Explicit pt-BR/en-US language policy with file-level enforcement
hspec's `LANGUAGE-POLICY.md` is referenced from skills (e.g. `hspec-create-plan/SKILL.md` quotes it: "Durable artifacts in this skill are authored in en-US per LANGUAGE-POLICY.md. pt-BR exceptions are listed there."). GSD has no equivalent policy file. Justified by hspec's bilingual user base.

### 3.6 Audit + debriefing as a built-in terminal phase
hspec has `hspec-audit` producing `AUDIT.md` (6-section causal trace from intent through code) and `DEBRIEFING.md` (PR defense doc validated by parallel judges). GSD has `gsd-eval-review`, `gsd-validate-phase`, `gsd-audit-milestone`, `gsd-code-review` but these are scattered commands rather than a single mandatory post-implementation gate.

### 3.7 Dedicated `web-research/SKILL.md` shared protocol with backend dispatch
hspec's `web-research/SKILL.md` + `research-dispatch.sh` defines a fixed briefing input / output schema and lets consumer skills (`hspec-grill`, `hspec-create-plan`, `hspec-audit`) delegate external questions to a Gemini-CLI / Codex-CLI / Claude-internal fallback. GSD has researcher subagents (`gsd-phase-researcher`, `gsd-project-researcher`, `gsd-domain-researcher`) but no documented swap-in/swap-out backend protocol with a fixed schema.

### 3.8 PR-comments-review loop as a first-class skill
`hspec-pr-comments-review` exists explicitly for post-PR feedback resolution with per-thread triage, validity classification, and rebuttal posting. GSD has `gsd-code-review` but no equivalent post-PR comment-resolution loop.

---

## 4. Citations

- `~/.claude/get-shit-done/VERSION:1` — GSD version `1.42.3`.
- `~/.claude/get-shit-done/references/gates.md:1-15` — canonical four-gate taxonomy (Pre-flight / Revision / Escalation / Abort).
- `~/.claude/get-shit-done/references/gates.md:42-52` — Gate Matrix mapping workflow steps to gate types and failure behavior.
- `~/.claude/get-shit-done/references/gates.md:23-25` — stall-detection rule on revision loop ("escalates early if issue count does not decrease").
- `~/.claude/get-shit-done/references/gate-prompts.md:1-30` — reusable `approve-revise-abort` / `yes-no` / `stale-continue` prompt patterns with ≤4 options and ≤12-char headers.
- `~/.claude/get-shit-done/references/agent-contracts.md:13-33` — agent registry with mandatory completion markers (`## PLANNING COMPLETE`, `## VERIFICATION PASSED`, `## ISSUES FOUND`, …).
- `~/.claude/get-shit-done/references/context-budget.md:11-18` — universal rules ("Never read agent definition files — `subagent_type` auto-loads"; "Never inline large files into subagent prompts"; "Read depth scales with `context_window`").
- `~/.claude/get-shit-done/references/context-budget.md:20-25` — read-depth table by context window (200k vs 1M).
- `~/.claude/get-shit-done/references/context-budget.md:42-46` — context degradation warning signs (silent partial completion, increasing vagueness, skipped steps).
- `~/.claude/get-shit-done/references/context-budget.md:50-80` — MCP-schema tax and pre-phase MCP audit checklist.
- `~/.claude/get-shit-done/references/mandatory-initial-read.md:1-3` — `<required_reading>` block contract.
- `~/.claude/get-shit-done/references/checkpoints.md:1-13` — checkpoint golden rules ("If Claude can run it, Claude runs it"; cold-start cost of mid-flight checkpoints).
- `~/.claude/get-shit-done/workflows/plan-phase.md:1-20` — `<required_reading>` listing `ui-brand.md` / `revision-loop.md` / `gate-prompts.md` / `agent-contracts.md` / `gates.md` as shared modules.
- `~/.claude/get-shit-done/workflows/plan-phase.md:24-37` — `gsd-sdk query init.plan-phase`, `agent-skills`, `config-get` one-shot bootstrap.
- `~/.claude/skills/gsd-plan-phase/SKILL.md:1-20` — thin skill shell with YAML frontmatter, `allowed-tools`, and orchestrator-only role.
- `~/.claude/get-shit-done/bin/gsd-tools.cjs:1-22` — central CLI replacing "~50 inline bash patterns across GSD command/workflow/agent files".
- `~/.claude/get-shit-done/templates/state.md:52, 154, 179` — recent-decisions summary in STATE.md vs full decision log in PROJECT.md (decision ledger two-tier pattern).
- `~/.claude/agents/` listing (28+ files) — agent definitions as separate, auto-loaded files; the orchestrator never reads them, per `context-budget.md` rule 1.
- Absence noted: there is **no** `~/.claude/get-shit-done/references/decision-ledger.md` and no single canonical decision-ledger schema file — the pattern exists only as a convention inside `templates/state.md` and `templates/project.md`. So GSD's decision-ledger discipline is weaker than hspec's `decisions.json` + per-decision commit history.
- Absence noted: no GSD analog to hspec's `web-research/` swap-in backend protocol was found under `~/.claude/get-shit-done/references/` or `~/.claude/get-shit-done/workflows/` — GSD instead uses dedicated researcher subagents (`agents/gsd-phase-researcher.md`, `agents/gsd-project-researcher.md`, `agents/gsd-domain-researcher.md`).
- Absence noted: no `LANGUAGE-POLICY.md` analog under `~/.claude/get-shit-done/` — GSD is en-US monolingual by default.

— end —
