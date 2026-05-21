---
plan_id: 2026-05-21-morpheus-cli-codebase-analyst-subagent/phase-03
task_slug: 2026-05-21-morpheus-cli-codebase-analyst-subagent
mode: multi-phase
phase: 03-caller-integration
generated: 2026-05-21
iteration: 2
---

# PLAN: Phase 03 — caller-integration

## Tasks

<task id="T-01">
  <name>Author shared direct-CLI snippet doc for narrow agents</name>
  <description><![CDATA[
Create a single co-located snippet file `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` that the four narrow agents (plan-builder, plan-decomposer, plan-vs-code-verifier, debriefing-code-judge) will reference and inline-quote from. This snippet is the authoritative wording of the direct-CLI block injected into each narrow agent in T-05..T-08 — single source of truth so the four agents stay in lock-step.

The snippet MUST:

- Open by stating the precondition is already enforced upstream: hspec doctor has run, Morpheus is installed, and per-repo `morpheus init` has completed (Phase 01 sealed this). The agent assumes `status:ready` and never runs `morpheus init` itself. Cite ADR-0001 and decision #11 (which supersedes decision #4) so reviewers see the contract.
- Enumerate the eight Morpheus commands the narrow agents are expected to call directly from Bash: `morpheus search`, `morpheus node`, `morpheus context`, `morpheus impact`, `morpheus callers`, `morpheus callees`, `morpheus status`, and `morpheus sync`. For each, give a one-sentence "use when" pointer.
- Spell out the per-agent decision rubric: "use direct Morpheus CLI here when the lookup is targeted and scoped (single symbol, single impact query, single search) — do NOT spawn the codebase-analyst subagent for these targeted lookups (decision #7)." Explicitly contrast with the broad-scope orchestrator skills, which DO delegate.
- Document the fallback budget: if `morpheus` exits non-zero or returns "no result" for a query whose language is outside Rust/TS/JS/PHP (Morpheus v2 coverage), the agent falls back to `Read`/`Grep`/`Glob` for that single lookup — matching decision #3's tool surface contract.
- Note that the snippet is consumed in two ways: (a) the four narrow-agent files inline-quote (or paraphrase) it inside their existing "What you receive / How you decide" sections without breaking those sections' contract, and (b) future narrow agents that need direct-CLI access link to this file rather than re-deriving the rubric.
- Be authored in en-US per LANGUAGE-POLICY (durable artifact) and the convention already established by the role-based agent files.

This task creates the new shared file only; T-05..T-08 reference it from each narrow agent.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` succeeds.
    - `grep -q 'morpheus search' plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.
    - `grep -q 'morpheus impact' plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.
    - `grep -q 'morpheus context' plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.
    - `grep -q 'morpheus node' plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.
    - `grep -q 'ADR-0001' plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` (cites the hard-requirement ADR).
    - `grep -q 'decision #7' plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` (cites the integration-mechanism split).
    - `grep -q 'codebase-analyst' plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` (explicit "do NOT spawn" contrast).
    - File body language is en-US (no pt-BR sentences in the rubric body).
  </verification_criteria>
  <notes><![CDATA[
AUTHORING-AFFORDANCE RATIONALE (sanctioned by FINDINGS §4, NOT a deviation from decision #8):

Decision #8 enumerates "1 novo + 8 modificados" where the single new file is the codebase-analyst agent itself (Phase 02) and the eight modified files are the four orchestrator skills plus the four narrow agents (this Phase 03). FINDINGS §4 explicitly leaves the shape of the direct-CLI instruction block to the planner: "The shape of the direct-CLI instruction block injected into each of the four narrow agents (single shared snippet vs per-agent custom block). Constraint: the four agents already have distinct 'What you receive / How you decide' sections; the snippet must respect each agent's existing flow."

This task selects the "single shared snippet" shape. The resulting file at `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` is an AUTHORING AFFORDANCE — a single source of truth that the four narrow agents reference to prevent drift — not a new behavioral surface. It does not expose any new caller-facing skill, command, or agent identity; it exists solely so the four narrow-agent edits in T-05..T-08 stay in lock-step.

This shape is preferred over Option A (inline the identical CLI rubric verbatim into each of the four narrow agents) because (i) duplicating the same direct-CLI rubric four times invites textual drift over future revisions, (ii) the user's recorded preference for rigid standards over flexibility favors a single canonical source, and (iii) the four narrow agents have distinct "What you receive / How you decide" sections per FINDINGS §4 — a short link-and-quote pattern respects those flows better than a verbatim block copied four ways.

A strict literal reading of decision #8 ("eight modified files") would not predict this file's existence; this <notes> block exists to make that visible so reviewers do not mistake it for scope creep. The file is sanctioned by FINDINGS §4's explicit planner-discretion grant, cited by ADR-0001's hard-requirement framing, and constrained to be NON-behavioral (it is read by humans editing the four narrow agents, not invoked by any skill or command at runtime).

Other locks still in force: decisions #7 (split: narrow agents get direct CLI), #11 (agent does not run morpheus init). Out of scope for this task: editing any narrow agent file (those are T-05..T-08).
  ]]></notes>
</task>

<task id="T-02">
  <name>Inject delegate-to-codebase-analyst waypoint into hspec-grill SKILL.md</name>
  <description><![CDATA[
Modify `plugins/engineering/skills/hspec-grill/SKILL.md` to add a delegate-to-`codebase-analyst` instruction at the grill's existing exploratory waypoint.

The current exploratory waypoint is the "How you grill" section, specifically the bullet at line 151 that reads: "Use codebase exploration aggressively. If a question can be answered by Read/Grep/Glob, do that first — don't ask the user what the code can tell you." That bullet stays, but is augmented to make `codebase-analyst` the canonical delegate.

The injection MUST:

- Replace or extend the existing exploration bullet so the canonical order becomes: (1) prefer dispatching the `codebase-analyst` subagent (file path: `plugins/engineering/agents/codebase-analyst.md`) for any multi-step or exploratory question that touches the codebase (anchoring vague intent in real symbols, finding entry points, mapping call chains, summarizing how a feature works today); (2) keep ad-hoc `Read`/`Grep`/`Glob` for trivial single-file confirmations where spawning a subagent is overhead.
- State that the orchestrator MUST send a rich, instructive prompt to `codebase-analyst` per decision #1 — not a vague one-liner. Give a short example of a rich prompt (e.g. "Locate the entry points where TASK X is currently handled today, including the dispatcher, the implementation modules, and any existing tests. Return prose with `file:line` references.").
- Reference decision #7 (delegate at exploratory waypoints — broad-scope skills) and decision #5 (caller is the framework, not user-facing) in the rationale so reviewers can trace the constraint.
- NOT change the "Step 1 — Validate state" `hspec state assert` block, NOT change the synthesis-check section, NOT change the commit-and-clean sequence in Steps 2-4. Only the "How you grill" exploration bullet (and immediate surrounding prose) is touched.
- NOT add `hspec doctor` calls here — Phase 01 already wired that universal preamble via PRECONDITIONS.md, and the skill inherits it. The injection here is delegate-only.

Preserve the existing required-reading block, the language-policy note, and the existing one-question-at-a-time hard rule.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'codebase-analyst' plugins/engineering/skills/hspec-grill/SKILL.md`.
    - `grep -q 'plugins/engineering/agents/codebase-analyst.md' plugins/engineering/skills/hspec-grill/SKILL.md` (canonical file path mentioned).
    - `grep -q 'decision #7' plugins/engineering/skills/hspec-grill/SKILL.md` OR `grep -q 'decision 7' plugins/engineering/skills/hspec-grill/SKILL.md`.
    - `grep -q 'file:line' plugins/engineering/skills/hspec-grill/SKILL.md` (rich-prompt example references the analyst's output contract from decision #2).
    - The bullet "Use codebase exploration aggressively" is still findable (preserved/augmented, not deleted): `grep -q 'codebase exploration aggressively' plugins/engineering/skills/hspec-grill/SKILL.md`.
    - Unchanged anchors still present: `grep -q 'hspec state assert --expect initialized,grilling' plugins/engineering/skills/hspec-grill/SKILL.md` AND `grep -q 'One question at a time' plugins/engineering/skills/hspec-grill/SKILL.md`.
  </verification_criteria>
  <notes><![CDATA[
Locked by decisions #1 (rich prompts), #2 (file:line prose output), #5 (framework-internal caller), #7 (skill ampla → delegate). FINDINGS §4 leaves "exact delegate waypoints" to the planner — the grill's exploration bullet is the natural single hook. Phase 01 already shipped the `hspec doctor` preamble via the shared PRECONDITIONS.md block (per FINDINGS §1 narrative and decision #9), so no doctor wiring is needed in this task.
  ]]></notes>
</task>

<task id="T-03">
  <name>Inject delegate-to-codebase-analyst waypoint into hspec-create-plan SKILL.md</name>
  <description><![CDATA[
Modify `plugins/engineering/skills/hspec-create-plan/SKILL.md` to add a delegate-to-`codebase-analyst` instruction at the exploratory waypoints inside the create-plan flow.

The create-plan skill itself orchestrates `plan-decomposer` and `plan-builder` subagents — those agents are touched separately in T-05 and T-06. The skill-level delegate injection here covers the exploratory work the create-plan orchestrator does directly (verifying file paths from FINDINGS, sizing the impact of a proposed decomposition before showing it to the user, sanity-checking that suggested entry points still exist).

The injection MUST:

- Add a short prose block — either inside or immediately adjacent to "## Inputs to load" (lines 36-42 in the current file) — stating that whenever the orchestrator needs to scan the codebase to confirm file paths, count modules, or anchor a proposed phase decomposition in real entry points, it dispatches `codebase-analyst` rather than running `Read`/`Grep`/`Glob` inline. Single-file existence confirmations (`test -f <path>`) remain inline.
- Send rich prompts per decision #1 (e.g. "List the call sites where `hspec plan extract` is invoked today, and identify which skill files would need updates if its signature changed.").
- Reference decision #7 (broad-scope skill → delegate) so the rationale is auditable.
- NOT touch Step 1 (decomposer dispatch), Step 1.5 (gatekeeper), Step 1.6 (engine selector), Step 2 / Step 2-B (judge loop), or Step 3 (commit). Those touch the narrow agents through their own files in later tasks.
- NOT add `hspec doctor` here — Phase 01 already wired that via PRECONDITIONS.md.

Preserve all existing anchors: the `hspec state assert --expect grilled,planning` line, the engine selector A/B AskUserQuestion text, the per-plan revision loop pseudocode, and the multi-phase commit policy.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'codebase-analyst' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'plugins/engineering/agents/codebase-analyst.md' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'decision #7' plugins/engineering/skills/hspec-create-plan/SKILL.md` OR `grep -q 'decision 7' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - Unchanged anchors still present: `grep -q 'hspec state assert --expect grilled,planning' plugins/engineering/skills/hspec-create-plan/SKILL.md` AND `grep -q 'plan-decomposer' plugins/engineering/skills/hspec-create-plan/SKILL.md` AND `grep -q 'Step 2-B' plugins/engineering/skills/hspec-create-plan/SKILL.md`.
    - `grep -q 'Inputs to load' plugins/engineering/skills/hspec-create-plan/SKILL.md` (the section header that anchors the injection still exists).
  </verification_criteria>
  <notes><![CDATA[
Locked by decisions #5, #7. FINDINGS §4 leaves the exact location to the planner; "## Inputs to load" is the natural single hook because that is where the orchestrator decides what codebase context to load before dispatching the decomposer. The narrow agents (plan-builder, plan-decomposer) get their own direct-CLI injection in T-05 and T-06 — this task is skill-level only.
  ]]></notes>
</task>

<task id="T-04">
  <name>Inject delegate-to-codebase-analyst waypoint into hspec-implement-plan and hspec-audit SKILL.md files</name>
  <description><![CDATA[
Modify two skill files in lockstep — both belong to the broad-scope orchestrator family per decision #7 and both have exploratory waypoints that benefit from delegating to `codebase-analyst`.

(a) `plugins/engineering/skills/hspec-implement-plan/SKILL.md`:

- Add a delegate instruction at the exploratory waypoint where the orchestrator inspects the codebase before dispatching the first wave — specifically the area around "## Inputs to load" (lines 111-115) and Step 1 ("## Step 1 — Build wave plan"). The text should say: whenever the orchestrator needs to anchor a wave plan in real symbols, locate an entry point named only abstractly in PLAN.md, or scope what `files_to_touch` actually exercises today, it dispatches `codebase-analyst` rather than scanning inline. The `hspec plan extract` / `hspec plan waves` invariant (Hard rule #7 — "No manual plan parsing") is NOT touched: the delegate covers code lookups, not plan parsing.
- The verifier (`plan-vs-code-verifier`) is a separate narrow agent and gets its own direct-CLI block in T-07; do not couple the two changes.

(b) `plugins/engineering/skills/hspec-audit/SKILL.md`:

- Add a delegate instruction at the exploratory waypoint in "## Step 1 — Write AUDIT.md" (line 51 onward), specifically where the audit subagent is dispatched to assemble the causal trace. The text should say: when the audit orchestrator (or the audit subagent it dispatches) needs to confirm where a decision landed in code, locate a chain break, or map a commit-range diff back to FINDINGS §5 entry points, it dispatches `codebase-analyst` rather than scanning inline. The `git log --oneline -- .hspec/tasks/<slug>` and `git diff <first-sha>..<last-sha>` invocations stay — those are deterministic diff retrieval, not exploratory scanning.
- The `debriefing-code-judge` narrow agent gets its own direct-CLI block in T-08; do not couple.

Both injections MUST:

- Reference decision #7 (broad-scope skill → delegate) so the constraint is auditable.
- Cite the rich-prompt expectation (decision #1) — the orchestrator sends scoped, instructive prompts, not vague one-liners.
- NOT add or remove `hspec doctor` invocations (Phase 01 already wired the universal preamble via PRECONDITIONS.md).
- NOT change any commit-protocol or state-transition steps; only the exploration prose changes.

Preserve all existing anchors: state-machine asserts, transition commands, commit invocations, and the hard rules in both files.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -q 'codebase-analyst' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -q 'codebase-analyst' plugins/engineering/skills/hspec-audit/SKILL.md`.
    - `grep -q 'plugins/engineering/agents/codebase-analyst.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - `grep -q 'plugins/engineering/agents/codebase-analyst.md' plugins/engineering/skills/hspec-audit/SKILL.md`.
    - (`grep -q 'decision #7' plugins/engineering/skills/hspec-implement-plan/SKILL.md` OR `grep -q 'decision 7' plugins/engineering/skills/hspec-implement-plan/SKILL.md`).
    - (`grep -q 'decision #7' plugins/engineering/skills/hspec-audit/SKILL.md` OR `grep -q 'decision 7' plugins/engineering/skills/hspec-audit/SKILL.md`).
    - implement-plan unchanged anchors: `grep -q 'hspec state assert --expect planned,implementing' plugins/engineering/skills/hspec-implement-plan/SKILL.md` AND `grep -q 'No manual plan parsing' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.
    - audit unchanged anchors: `grep -q 'hspec state assert --expect implemented,auditing' plugins/engineering/skills/hspec-audit/SKILL.md` AND `grep -q 'AUDIT.md before DEBRIEFING.md' plugins/engineering/skills/hspec-audit/SKILL.md`.
  </verification_criteria>
  <notes><![CDATA[
Locked by decisions #5, #7. FINDINGS §4 explicitly defers exact waypoint location to the planner; both injections target the "Inputs to load / Step 1" zone where each skill first reads the codebase. The plan keeps the two skill edits bundled because the injection rationale and shape are identical and they share zero risk surface — splitting them would inflate the wave count without independent verifiability. The narrow agents (plan-vs-code-verifier, debriefing-code-judge) are covered in T-07 and T-08 respectively, with their own direct-CLI blocks per decision #7.
  ]]></notes>
</task>

<task id="T-05">
  <name>Inject direct-CLI Morpheus block into plan-builder agent</name>
  <description><![CDATA[
Modify `plugins/engineering/agents/plan-builder.md` to embed direct Morpheus CLI instructions, sourced from and consistent with the shared snippet at `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` (created in T-01).

The plan-builder agent already has a "## What you receive" / "## Rules of operation" / "## How you write" flow. The injection MUST integrate without disrupting that flow:

- Add a new subsection — either as a new bullet under "## Rules of operation" or as a new short H3 (e.g. "### Codebase lookups during planning") immediately after rule 7 ("Reuse entry points from FINDINGS.md") — that states:
  - When the planner needs to confirm a file path mentioned in FINDINGS still exists, identify the symbol it exposes, or estimate the blast radius of a proposed edit, it calls `morpheus search`, `morpheus node`, `morpheus context`, or `morpheus impact` directly via Bash. It does NOT dispatch the `codebase-analyst` subagent for these targeted lookups (decision #7).
  - For multi-step or exploratory questions the planner does not handle itself — that is the caller skill's responsibility (hspec-create-plan, covered in T-03).
  - Fallback to `Read`/`Grep`/`Glob` when Morpheus has no result for the queried language or for non-code files (matches decision #3 and the shared snippet).
  - Cite ADR-0001 / decision #11: the agent assumes Morpheus is installed and the repo is initialized (gated upstream by `hspec doctor`); it NEVER runs `morpheus init` itself.
- Link from the plan-builder body to `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md` so future readers can find the canonical snippet, and keep the per-agent text terse enough that any drift from the shared rubric is easy to spot in review.
- Preserve all existing rules (1-8), the canonical output format, the example PLAN block, and the anti-patterns list. The frontmatter (`name`, `description`, `model`, `tools`) MUST remain unchanged — Bash is already in the tool list, so no tool addition is needed.

Do NOT alter the example task block in the body or the "CDATA is mandatory" parser-foot-gun rules — those are unrelated to the Morpheus injection.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/plan-builder.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q 'morpheus search' plugins/engineering/agents/plan-builder.md`.
    - `grep -q 'morpheus impact' plugins/engineering/agents/plan-builder.md`.
    - `grep -q 'morpheus node' plugins/engineering/agents/plan-builder.md`.
    - `grep -q 'plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md' plugins/engineering/agents/plan-builder.md` (link to canonical snippet).
    - `grep -q 'codebase-analyst' plugins/engineering/agents/plan-builder.md` (explicit "do NOT spawn" contrast).
    - `grep -q 'ADR-0001' plugins/engineering/agents/plan-builder.md` OR `grep -q 'decision #11' plugins/engineering/agents/plan-builder.md`.
    - Unchanged anchors: `grep -q 'name: plan-builder' plugins/engineering/agents/plan-builder.md` AND `grep -q 'tools: Read, Write, Bash, Grep, Glob' plugins/engineering/agents/plan-builder.md` AND `grep -q 'Reuse entry points from FINDINGS.md' plugins/engineering/agents/plan-builder.md`.
  </verification_criteria>
  <notes><![CDATA[
Locked by decisions #3 (Bash tool already present), #7 (narrow agent → direct CLI), #8 (plan-builder in the eight-file modify set), #11 (agent does not init). Depends on T-01 because this task quotes / links to the shared snippet authored there; if T-01 is not in place, the link target does not exist and the implementer cannot verify the reference.
  ]]></notes>
</task>

<task id="T-06">
  <name>Inject direct-CLI Morpheus block into plan-decomposer agent</name>
  <description><![CDATA[
Modify `plugins/engineering/agents/plan-decomposer.md` to embed direct Morpheus CLI instructions, sourced from the shared snippet at `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.

The plan-decomposer already has "## How to decide" with the five multi-phase signals and "## Multi-phase shape" with the per-phase rules. The injection MUST:

- Add a short subsection — natural placement is immediately after the "## How to decide" signals list (around line 30 in the current file), before "## Multi-phase shape" — titled "### Sizing via Morpheus (direct CLI)" or similar, that states:
  - Signal #1 ("Breadth — more than ~8 distinct files/modules") and signal #5 ("Mixed surface — backend + frontend + infra") are best answered by `morpheus search` + `morpheus impact` rather than by hand-counting. Concretely: `morpheus search <term>` for term-anchored breadth, `morpheus impact <symbol>` for blast-radius estimation across modules.
  - The agent does NOT dispatch `codebase-analyst` for these sizing queries — decomposition is a single-shot evaluation and a subagent spawn is overhead (decision #7).
  - Fallback to `Glob`/`Read` when the question is about non-code files (markdown, config) outside Morpheus v2's coverage (decision #3).
  - The agent assumes `status:ready` upstream (ADR-0001, decision #11) and never runs `morpheus init`.
- Add a Bash entry to the `tools:` frontmatter line. The current frontmatter is `tools: Read, Grep, Glob`. After this task it MUST be `tools: Read, Grep, Glob, Bash`. This is necessary because direct Morpheus calls run via Bash.
- Link to `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.
- Preserve the "## What you receive", the JSON output schema, the rules list (single→phases empty array, multi→2-5 phases, num sequential, depends_on array, name kebab-case), and the anti-patterns list.

Do NOT alter the output JSON schema or the "Lean toward single-plan by default" framing.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/plan-decomposer.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q 'morpheus search' plugins/engineering/agents/plan-decomposer.md`.
    - `grep -q 'morpheus impact' plugins/engineering/agents/plan-decomposer.md`.
    - `grep -q 'plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md' plugins/engineering/agents/plan-decomposer.md`.
    - `grep -q 'codebase-analyst' plugins/engineering/agents/plan-decomposer.md` (explicit "do NOT spawn" contrast).
    - Frontmatter updated: `grep -q '^tools: Read, Grep, Glob, Bash$' plugins/engineering/agents/plan-decomposer.md`.
    - Unchanged anchors: `grep -q 'name: plan-decomposer' plugins/engineering/agents/plan-decomposer.md` AND `grep -q 'Lean toward' plugins/engineering/agents/plan-decomposer.md`.
  </verification_criteria>
  <notes><![CDATA[
Locked by decisions #3 (Bash needed for direct CLI), #7 (narrow agent → direct CLI), #8 (plan-decomposer in the eight-file modify set), #11 (no init). Adding Bash to the tool list is a necessary side effect: the current frontmatter has only `Read, Grep, Glob`, but direct `morpheus ...` calls require Bash. This is the only frontmatter delta in Phase 03; flagged here explicitly so the implementer does not miss it. Depends on T-01 because the link target must exist before this file references it.
  ]]></notes>
</task>

<task id="T-07">
  <name>Inject direct-CLI Morpheus block into plan-vs-code-verifier agent</name>
  <description><![CDATA[
Modify `plugins/engineering/agents/plan-vs-code-verifier.md` to embed direct Morpheus CLI instructions, sourced from `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.

The verifier already has "## What you check" (4 numbered items) and "## How you check" (5 numbered steps using `git show`, `Read`, etc.). The injection MUST integrate at the verifier's existing code-inspection waypoint — "How you check" step 2-3 (where it locates evidence for each criterion in the diff).

The injection MUST:

- Add a new prose block (or a new sub-step) inside or immediately after "## How you check" stating that:
  - When verifying that a criterion like "exports function `bar`" or "files in `files_to_touch` are present in the diff" is satisfied, the verifier MAY call `morpheus node <symbol>` to confirm the symbol exists at the expected `file:line`, or `morpheus impact <symbol>` to check that callers were updated consistently. This is a targeted lookup, not exploratory scanning, so direct CLI fits per decision #7.
  - The verifier does NOT dispatch `codebase-analyst` — overhead per decision #7, and the verifier is itself a narrow inline check per the implement-plan hard rule "Verifier runs inline."
  - Fallback to `Read` for full file context when Morpheus has no node for the queried language (decision #3). The agent's existing `Read` usage in step 3 stays.
  - The agent assumes `status:ready` (ADR-0001, decision #11) and never runs `morpheus init`.
- Link to `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.
- Preserve the read-only contract ("Do NOT modify files, run tests, or trigger builds"), the severity calibration (minor / major), and the output JSON schema. Frontmatter (`tools: Read, Bash, Grep, Glob`) already includes Bash; no frontmatter change is needed.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/plan-vs-code-verifier.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q 'morpheus node' plugins/engineering/agents/plan-vs-code-verifier.md`.
    - `grep -q 'morpheus impact' plugins/engineering/agents/plan-vs-code-verifier.md`.
    - `grep -q 'plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md' plugins/engineering/agents/plan-vs-code-verifier.md`.
    - `grep -q 'codebase-analyst' plugins/engineering/agents/plan-vs-code-verifier.md` (explicit "do NOT spawn" contrast).
    - Unchanged anchors: `grep -q 'name: plan-vs-code-verifier' plugins/engineering/agents/plan-vs-code-verifier.md` AND `grep -q 'tools: Read, Bash, Grep, Glob' plugins/engineering/agents/plan-vs-code-verifier.md` AND `grep -q 'Do NOT modify files' plugins/engineering/agents/plan-vs-code-verifier.md`.
  </verification_criteria>
  <notes><![CDATA[
Locked by decisions #7, #8, #11. Bash is already in the verifier's tool list (`tools: Read, Bash, Grep, Glob`), so no frontmatter addition is needed (contrast with T-06 which adds Bash to plan-decomposer). Depends on T-01 for the shared-snippet link target.
  ]]></notes>
</task>

<task id="T-08">
  <name>Inject direct-CLI Morpheus block into debriefing-code-judge agent</name>
  <description><![CDATA[
Modify `plugins/engineering/agents/debriefing-code-judge.md` to embed direct Morpheus CLI instructions, sourced from `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.

The debriefing-code-judge already has "## What you check" (5 categories: existence claims, behaviour claims, decision claims, "O agente decidiu sozinho", "Ficou em aberto") and "## How to check" (which currently says "Use Read, Grep, Glob, and read-only Bash (e.g. git show, git log, git diff) to spot-check the codebase when the diff alone is ambiguous"). That existing "How to check" paragraph is the integration point.

The injection MUST:

- Augment the "## How to check" paragraph (line 43-46 region) so that, in addition to `git show` / `git log` / `git diff`, the judge calls `morpheus node <symbol>` and `morpheus search <term>` directly to confirm existence claims (category 1) and `morpheus impact <symbol>` to validate behaviour claims (category 2) when the diff alone is ambiguous. These are targeted lookups answering a single fabrication question — direct CLI per decision #7, NOT a `codebase-analyst` dispatch.
- State that the fallback for non-Rust/TS/JS/PHP languages or non-code files is the existing `Read`/`Grep`/`Glob` toolset (decision #3).
- Cite ADR-0001 / decision #11: the judge assumes `status:ready` and never runs `morpheus init`.
- Link to `plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md`.
- Preserve "## What you do NOT check" (the narrative-judge boundary), the severity calibration (blocker / major / minor), the verdict mapping (PASS / REVISE / BLOCK), and the read-only invariant ("Do not modify anything. Do not run tests or builds."). The frontmatter `tools: Read, Grep, Glob, Bash` already has Bash; no change needed there.
- Do NOT change the verdict output contract or the pt-BR-reading / en-US-responding rule.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/debriefing-code-judge.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q 'morpheus node' plugins/engineering/agents/debriefing-code-judge.md`.
    - `grep -q 'morpheus search' plugins/engineering/agents/debriefing-code-judge.md`.
    - `grep -q 'morpheus impact' plugins/engineering/agents/debriefing-code-judge.md`.
    - `grep -q 'plugins/engineering/agents/shared/MORPHEUS-DIRECT-CLI.md' plugins/engineering/agents/debriefing-code-judge.md`.
    - `grep -q 'codebase-analyst' plugins/engineering/agents/debriefing-code-judge.md` (explicit "do NOT spawn" contrast).
    - Unchanged anchors: `grep -q 'name: debriefing-code-judge' plugins/engineering/agents/debriefing-code-judge.md` AND `grep -q 'tools: Read, Grep, Glob, Bash' plugins/engineering/agents/debriefing-code-judge.md` AND `grep -q 'PASS' plugins/engineering/agents/debriefing-code-judge.md` AND `grep -q 'Do not modify anything' plugins/engineering/agents/debriefing-code-judge.md`.
  </verification_criteria>
  <notes><![CDATA[
Locked by decisions #7, #8, #11. Bash already present in frontmatter (`tools: Read, Grep, Glob, Bash`), so no tool addition needed (same as T-07, contrast with T-06). Depends on T-01 for shared-snippet link target. The "## How to check" paragraph is the natural single hook because that is where the judge enumerates its inspection toolkit today; augmenting that paragraph keeps the change in lockstep with the agent's existing flow per FINDINGS §4 constraint ("snippet must respect each agent's existing flow").
  ]]></notes>
</task>
