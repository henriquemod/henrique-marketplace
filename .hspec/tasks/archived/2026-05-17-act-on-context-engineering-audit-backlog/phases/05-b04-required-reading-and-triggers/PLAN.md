---
plan_id: 2026-05-17-act-on-context-engineering-audit-backlog/phase-05
task_slug: 2026-05-17-act-on-context-engineering-audit-backlog
mode: multi-phase
phase: 05-b04-required-reading-and-triggers
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 05 — B-04 required_reading + doctrine + trigger-surface rewrite

This phase author four doctrine documents under `plugins/engineering/shared/` and rewrites
the `description:` frontmatter of every engineering skill into the trigger-surface shape
(WHAT + WHEN + positive triggers + negative triggers) while inserting a declarative
`<required_reading>` block at the top of each skill body. Per D9, this phase touches
**frontmatter only** — narrative body content stays as-is except for the `<required_reading>`
header. Body splits, trigger-diff fixture and skill-router-tester live in Phase 06 (B-05).

Per D8 this phase is calibrated at shared-doc + per-skill-frontmatter granularity. Final
count: **4 doctrine docs + 13 per-skill rewrites = 17 tasks** (D8 target ~16, +1 because
there are 13 engineering skills including `web-research/SKILL.md`, not 12). One task per
skill — no bundling — because each skill's description rewrite is independently reversible
and the trigger-surface decision (positive vs negative triggers) is non-trivial even for
small skills (`hspec-nuke`, `hspec-research`).

Wave layout:
- **Wave 1 (T-01..T-04)** — doctrine docs in `plugins/engineering/shared/`. Fully parallel.
- **Wave 2 (T-05..T-17)** — per-skill frontmatter rewrites. All depend on T-01..T-04 because
  every `<required_reading>` block cites the four doctrine docs and consistency-checks each
  description against the rubric in CONTEXT-BUDGET.md and the trigger-surface spec in
  REQUIRED-READING.md. Within Wave 2, tasks are mutually independent (different files).

## Tasks

<task id="T-01">
  <name>Author shared/CONTEXT-BUDGET.md doctrine with concrete thresholds</name>
  <description><![CDATA[
Create `plugins/engineering/shared/CONTEXT-BUDGET.md` as the citable context-budget doctrine
for the engineering plugin, per audit F-EXT-03 (§6, lines 577-583) and F-EXT-04 (§6, lines 585-591).

Structure (H2 sections, in order):

1. `## Purpose` — one paragraph: why a budget doctrine exists, what it constrains
   (every SKILL.md body, every shared/ reference, every required_reading citation),
   and how it is enforced (Phase 06 lint + trigger-diff + smoke).
2. `## Read-depth rules` — read-depth table indexed by `context_window`
   (200k Sonnet baseline assumed). Three tiers:
   - frontmatter-only (always-on, ≤ 500 chars description),
   - body (loaded when skill triggers, ≤ 250 lines hard cap),
   - companions (loaded on-demand via `<required_reading>` or workflow reference).
   Mirror GSD's `references/context-budget.md` shape (audit §6.E.1 row 4).
3. `## Alarm thresholds` — concrete numbers derived from current SKILL.md sizes
   (see `<notes>` for the derivation) plus Anthropic upstream
   (audit §6.E.2 item 5, RESEARCH.md:21,46). Lock these defaults:
   - `description` frontmatter field: alarm at 400 chars, hard cap at 600 chars.
   - SKILL.md body: alarm at 200 lines, hard cap at 250 lines (matches B-05 split target).
   - shared/ reference file: alarm at 300 lines, hard cap at 400 lines.
   - companions referenced from `<required_reading>`: alarm at 300 lines per file,
     no hard cap (companion expansion is the explicit relief valve for over-large bodies).
   - Skill count enabled simultaneously: alarm at 20, hard cap at 50 (Anthropic).
   - Function/tool surface up front: alarm at 20 (Anthropic; covered by SDK namespacing).
4. `## Never-inline rules` — bullet list:
   - never inline agent definition files into a prompt body,
   - never inline large fixtures or schemas — reference via `<required_reading>`,
   - never duplicate shared/ doctrine into a SKILL.md (cite by path).
5. `## Four-signal dead-weight rubric` — per F-EXT-04 (audit §6, lines 585-591). The four
   signals:
   - **Over-trigger** — skill loads on irrelevant queries (description too broad / WHAT+WHEN missing negative triggers).
   - **Under-trigger** — skill fails to load on relevant queries (description too narrow / missing positive triggers).
   - **Instruction-not-followed-despite-load** — instructions present in body but ignored
     in execution (signal: removal-without-loss eval).
   - **Removal-without-loss** — instruction can be deleted without behavioral change in
     downstream tasks (ablation supplement, RESEARCH.md:13,24,45).
   Each signal gets one paragraph explaining how to detect it (which artifact reveals it)
   and which remediation lever applies (description rewrite vs body split vs delete).
6. `## Degradation warning signs` — mirror GSD §6.E.1 row 4: revision loop thrashing,
   plan-feasibility judge repeatedly flagging the same issue, body line count crossing alarm.
7. `## How to apply the budget` — three-step procedure: (a) measure with
   `wc -l plugins/engineering/skills/*/SKILL.md`, (b) check description char count via
   `awk` over the frontmatter, (c) audit `<required_reading>` references for resolution
   (every cited path must exist). Cite Phase 06 lint as the mechanical enforcer.

End with provenance footer: `Provenance: derived from F-EXT-03, F-EXT-04 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.`
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/CONTEXT-BUDGET.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/CONTEXT-BUDGET.md` (file exists, non-empty).]]>
    - <![CDATA[`grep -q '^## Purpose' plugins/engineering/shared/CONTEXT-BUDGET.md` and the same for each of the six remaining H2 titles: Read-depth rules, Alarm thresholds, Never-inline rules, Four-signal dead-weight rubric, Degradation warning signs, How to apply the budget.]]>
    - <![CDATA[`grep -qE '250 lines|hard cap at 250' plugins/engineering/shared/CONTEXT-BUDGET.md` (SKILL.md body cap is present).]]>
    - <![CDATA[`grep -qE 'Over-trigger|Under-trigger|Removal-without-loss' plugins/engineering/shared/CONTEXT-BUDGET.md` (four-signal rubric named).]]>
    - <![CDATA[`grep -q 'F-EXT-03' plugins/engineering/shared/CONTEXT-BUDGET.md` and `grep -q 'F-EXT-04' plugins/engineering/shared/CONTEXT-BUDGET.md` (provenance recorded).]]>
    - <![CDATA[`wc -l plugins/engineering/shared/CONTEXT-BUDGET.md` is under 400 lines (the file enforces its own alarm threshold for shared/ references).]]>
  </verification_criteria>
  <notes><![CDATA[
Threshold derivation (executor reference): current SKILL.md line counts from
`wc -l plugins/engineering/skills/*/SKILL.md` snapshot at 2026-05-17 —
hspec-implement-plan 576, hspec-create-plan 415, hspec-grill 340,
hspec-pr-comments-review 297, hspec-update-ticket 283, hspec-audit 279,
hspec-new-task 274, hspec-open-ticket 167, hspec-ship 167, web-research 151,
hspec-research 122, hspec-ui-research 111, hspec-nuke 71. Five skills exceed
250 lines and are scheduled for split in B-05 (matches D8 SKILL.md-splitada-level
calibration). Hard cap of 250 lines aligns the doctrine with the B-05 split target;
alarm at 200 leaves headroom. Description char alarm at 400 / cap at 600 is derived
from Anthropic guidance that the frontmatter `description` is the primary trigger
surface and must remain scannable — current longest description is hspec-pr-comments-review
at ~870 chars and is a known violator that the rewrite in Wave 2 will fix.
  ]]></notes>
</task>

<task id="T-02">
  <name>Author shared/GATES.md gate taxonomy and reusable prompt patterns</name>
  <description><![CDATA[
Create `plugins/engineering/shared/GATES.md` per audit F-EXT-05 (§6, lines 593-599).

Structure (H2 sections, in order):

1. `## Purpose` — why a shared gate taxonomy exists (GSD's `references/gates.md` is the
   model, audit §6.E.1 row 2). Replace per-skill ad-hoc gate UX with named patterns.
2. `## Gate taxonomy` — the four-gate taxonomy adapted from GSD plus hspec-specific gates
   already present in the engineering plugin:
   - **Pre-flight** — blocks entry to a stage (e.g. `hspec-grill` refuses unless state is `initialized`;
     `hspec-create-plan` refuses unless state is `grilled`).
   - **Revision** — bounded iteration loop with judge feedback (3-iteration cap in
     `hspec-create-plan`, terminal escalation in `hspec-audit`).
   - **Escalation** — switch to user-controlled prompt when automated gate cannot resolve
     (alignment failures, stall detection).
   - **Abort** — destructive removal path (`hspec-nuke`).
   For each gate type list: trigger condition, allowed actions, exit transitions.
3. `## Gate Matrix` — table indexed by skill × gate-type, marking which gates each skill
   implements today (post-Phase 03 SDK + Phase 04 shared/). Used by Phase 06 lint to detect
   missing or contradictory gates.
4. `## Reusable gate-prompt patterns` — concrete prompt templates with hard constraints
   (≤ 4 options, ≤ 12-char option headers, default-safe option marked):
   - `approve-revise-abort` — three-option terminal gate.
   - `yes-no` — binary confirmation, default `No` for destructive paths.
   - `stale-continue` — resume vs restart after stale state.
   These are textual templates the skills cite, not new scripts.
5. `## Stall-detection rule` — per audit §6.E.1 row 6, RESEARCH.md:23-25:
   "If issue count does not decrease between consecutive iterations of a revision loop,
   escalate early." State the rule, name the artifacts that observe it
   (`hspec-create-plan` revision loop, `hspec-audit` debriefing judges), and the escalation
   action (switch to user gate, do not run another iteration).
6. `## Forbidden gate patterns` — short list:
   - free-form text input as default option of a destructive gate,
   - more than four options in any gate,
   - silent retry without iteration count.

End with provenance footer: `Provenance: derived from F-EXT-05 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.`
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/GATES.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/GATES.md`.]]>
    - <![CDATA[`grep -q '^## Gate taxonomy' plugins/engineering/shared/GATES.md` and the same for each of the five remaining H2 titles: Purpose, Gate Matrix, Reusable gate-prompt patterns, Stall-detection rule, Forbidden gate patterns.]]>
    - <![CDATA[`grep -qE 'Pre-flight|Revision|Escalation|Abort' plugins/engineering/shared/GATES.md` (four-gate taxonomy named).]]>
    - <![CDATA[`grep -qE 'approve-revise-abort|yes-no|stale-continue' plugins/engineering/shared/GATES.md` (three reusable prompt patterns present).]]>
    - <![CDATA[`grep -q 'issue count does not decrease' plugins/engineering/shared/GATES.md` (stall-detection rule codified).]]>
    - <![CDATA[`grep -q 'F-EXT-05' plugins/engineering/shared/GATES.md` (provenance recorded).]]>
  </verification_criteria>
</task>

<task id="T-03">
  <name>Author shared/REQUIRED-READING.md convention spec</name>
  <description><![CDATA[
Create `plugins/engineering/shared/REQUIRED-READING.md` to formally define the
`<required_reading>` declarative include convention adopted by every hspec skill in Wave 2
of this phase. Per audit F-EXT-01 (§6, lines 561-567).

Structure (H2 sections, in order):

1. `## Purpose` — declarative include block that lives at the top of a SKILL.md body
   (immediately after frontmatter, before any prose), enumerating shared/ references the
   skill assumes are loaded. Mirrors GSD's `mandatory-initial-read.md` model
   (audit §6.E.1 row 1).
2. `## Block syntax` — exact syntax:
   - tag: literal `<required_reading>` open + `</required_reading>` close.
   - body: markdown bullet list, one bullet per reference, each bullet a relative path
     from the plugin root (e.g. `- plugins/engineering/shared/COMMIT-PROTOCOL.md`).
   - placement: first non-frontmatter element in the SKILL.md body.
   - resolution: paths are resolved relative to the repo root; lint enforces existence.
3. `## Reference catalog` — table of shared/ files available for citation
   (post-Phase 04 + this phase):
   - `plugins/engineering/shared/COMMIT-PROTOCOL.md` (Phase 04, F-DUP-01),
   - `plugins/engineering/shared/COMMIT-FORBIDDEN.md` (Phase 04, F-DUP-02),
   - `plugins/engineering/shared/LANGUAGE-POLICY.md` (Phase 04, F-DUP-03),
   - `plugins/engineering/shared/PRECONDITIONS.md` (Phase 04, F-DUP-04/05/10),
   - `plugins/engineering/shared/lib/research-schema.json` (Phase 04, F-DUP-06),
   - `plugins/engineering/shared/CONTEXT-BUDGET.md` (this phase, T-01),
   - `plugins/engineering/shared/GATES.md` (this phase, T-02),
   - `plugins/engineering/shared/REQUIRED-READING.md` (this phase, T-03 — self-reference for the spec itself),
   - `plugins/engineering/shared/TRIGGER-SURFACE.md` (this phase, T-04).
4. `## Selection rules` — which references each skill type should cite. Default minimum
   for every skill: REQUIRED-READING.md (the convention itself) + CONTEXT-BUDGET.md +
   TRIGGER-SURFACE.md. Skills that commit cite COMMIT-PROTOCOL.md + COMMIT-FORBIDDEN.md.
   Skills with gates cite GATES.md. Skills with preconditions cite PRECONDITIONS.md.
   Bilingual skills cite LANGUAGE-POLICY.md. Research-consuming skills cite
   lib/research-schema.json.
5. `## Resolution and lint` — Phase 06 lint will:
   - parse each SKILL.md body, find the first `<required_reading>` block,
   - resolve every bullet path against the repo root,
   - fail the lint if any path does not exist,
   - fail the lint if a SKILL.md is missing the block entirely.
6. `## Worked example` — show the exact `<required_reading>` block for one small skill
   (e.g. `hspec-nuke`) and explain why each cited reference is appropriate. Use a fenced
   code block to display the literal XML-ish syntax.

End with provenance footer: `Provenance: derived from F-EXT-01 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.`
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/REQUIRED-READING.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/REQUIRED-READING.md`.]]>
    - <![CDATA[`grep -q '^## Purpose' plugins/engineering/shared/REQUIRED-READING.md` and the same for each of the five remaining H2 titles: Block syntax, Reference catalog, Selection rules, Resolution and lint, Worked example.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/shared/REQUIRED-READING.md` (tag name explicitly present).]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/CONTEXT-BUDGET.md' plugins/engineering/shared/REQUIRED-READING.md` (catalog cites Phase 5 docs).]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/COMMIT-PROTOCOL.md' plugins/engineering/shared/REQUIRED-READING.md` (catalog cites Phase 4 docs).]]>
    - <![CDATA[`grep -q 'F-EXT-01' plugins/engineering/shared/REQUIRED-READING.md` (provenance recorded).]]>
  </verification_criteria>
  <notes><![CDATA[
This file defines a convention that the SAME file uses (self-reference). The worked
example must show a real, executable block that lint can parse. Phase 06 implements
the lint script; this phase only writes the spec the lint will enforce.
  ]]></notes>
</task>

<task id="T-04">
  <name>Author shared/TRIGGER-SURFACE.md description rewrite spec</name>
  <description><![CDATA[
Create `plugins/engineering/shared/TRIGGER-SURFACE.md` per audit F-EXT-06 (§6, lines 601-607)
and RESEARCH.md item 4 / item 7 (§6.E.2). This is the spec every Wave 2 description
rewrite conforms to.

Structure (H2 sections, in order):

1. `## Purpose` — the `description:` frontmatter field of every skill is the recall+precision
   trigger surface (Anthropic guidance, audit §6.E.2 item 4). Treat it as four named parts.
2. `## The four parts of a description` —
   - **WHAT** — one short clause naming the artifact / state-change produced by the skill.
   - **WHEN** — explicit precondition or trigger state (e.g. "when an hspec task is in 'planned' state").
   - **Positive triggers** — concrete user phrases or contexts that SHOULD fire the skill,
     including pt-BR and en-US equivalents because the user mixes both.
   - **Negative triggers** — concrete user phrases or contexts that should NOT fire the
     skill (the "negate the sibling" rule — every skill names the next-most-similar skill
     it is not).
3. `## Length budget` — alarm at 400 chars, hard cap at 600 chars (mirror of CONTEXT-BUDGET.md
   T-01 alarm thresholds). Cite CONTEXT-BUDGET.md.
4. `## Anti-patterns` — bullet list with one-line examples:
   - "Use when …" with no WHEN clause.
   - WHAT bundled with implementation detail (mentioning subagent names, internal scripts).
   - Positive triggers all in one language.
   - No negative trigger at all (over-trigger risk per RESEARCH.md:13).
   - Length over 600 chars.
5. `## Rewrite procedure` — three-step procedure executors must follow:
   - read the current description and identify which of the four parts are missing,
   - draft replacement with WHAT clause first, then WHEN, then positive triggers (bilingual when applicable), then negative triggers,
   - validate against length budget and against the four-signal rubric in CONTEXT-BUDGET.md
     (over-trigger / under-trigger).
6. `## Worked example` — show one before/after pair. Use `hspec-nuke` as the example
   (current description is short and easy to refactor) — display both the existing
   description and the rewritten version inside fenced code blocks.

End with provenance footer: `Provenance: derived from F-EXT-06 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.`
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/TRIGGER-SURFACE.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/TRIGGER-SURFACE.md`.]]>
    - <![CDATA[`grep -q '^## Purpose' plugins/engineering/shared/TRIGGER-SURFACE.md` and the same for each of the five remaining H2 titles: The four parts of a description, Length budget, Anti-patterns, Rewrite procedure, Worked example.]]>
    - <![CDATA[`grep -qE 'WHAT|WHEN|Positive triggers|Negative triggers' plugins/engineering/shared/TRIGGER-SURFACE.md` (four-part shape named).]]>
    - <![CDATA[`grep -qE '600 chars|hard cap' plugins/engineering/shared/TRIGGER-SURFACE.md` (length budget present).]]>
    - <![CDATA[`grep -q 'F-EXT-06' plugins/engineering/shared/TRIGGER-SURFACE.md` (provenance recorded).]]>
  </verification_criteria>
</task>

<task id="T-05">
  <name>Rewrite hspec-new-task frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite the `description:` field in `plugins/engineering/skills/hspec-new-task/SKILL.md`
frontmatter into the four-part trigger surface (WHAT + WHEN + positive triggers + negative
triggers) per shared/TRIGGER-SURFACE.md (T-04), and insert a `<required_reading>` block
as the first element of the body per shared/REQUIRED-READING.md (T-03).

Frontmatter rewrite guidance:
- WHAT: captures raw intent + agent-interpreted goal into TASK.md so hspec-grill has a
  well-formed starting point.
- WHEN: no active task exists in `.hspec/state.json` AND user has a goal to spec out.
- Positive triggers (bilingual): "começar nova task hspec", "spec out a new engineering
  task", "create a new hspec task", "abrir uma task nova no hspec", "spin up a new task",
  user provides a raw goal description but state shows no `active_task`.
- Negative triggers: do NOT trigger when a task is already active (use hspec-grill or the
  appropriate stage skill); do NOT trigger to file a bug from a GitHub issue
  (use github-to-jira-bug); do NOT trigger when the user wants to resume an existing task.

Length budget: ≤ 600 chars (CONTEXT-BUDGET.md).

`<required_reading>` block: place immediately after the closing `---` of frontmatter,
before any other body content. Bullets to include (per REQUIRED-READING.md selection rules):
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md` (skill emits bilingual prompts)
- `plugins/engineering/shared/PRECONDITIONS.md` (skill is precondition-gated)

Body narrative stays untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Frontmatter parses: `awk '/^---$/{c++} c>=2{exit} c==1{print}' plugins/engineering/skills/hspec-new-task/SKILL.md | grep -q '^description:'`.]]>
    - <![CDATA[Description length ≤ 600 chars: `awk '/^---$/{c++} c==1 && /^description:/{sub(/^description: */, ""); print; exit}' plugins/engineering/skills/hspec-new-task/SKILL.md | wc -c` returns a value ≤ 601 (newline counted).]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-new-task/SKILL.md` (block present).]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/TRIGGER-SURFACE.md' plugins/engineering/skills/hspec-new-task/SKILL.md` (required-reading cites T-04 doc).]]>
    - <![CDATA[`grep -qE 'NÃO acione|do NOT trigger|Negative' plugins/engineering/skills/hspec-new-task/SKILL.md` (negative trigger present in description).]]>
  </verification_criteria>
</task>

<task id="T-06">
  <name>Rewrite hspec-grill frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-grill/SKILL.md` frontmatter
into the four-part trigger surface; insert `<required_reading>` block at top of body.

Frontmatter rewrite guidance:
- WHAT: run the grill phase — relentless one-question interview that captures decisions
  atomically and synthesizes FINDINGS.md.
- WHEN: active hspec task in `initialized` state.
- Positive triggers (bilingual): "rodar grill", "start grilling", "grill the task",
  "investigar TASK.md", "drill into the open questions", user asks to converge on
  decisions for the active task, user wants to produce FINDINGS.md.
- Negative triggers: do NOT trigger when state is not `initialized` (use the matching
  stage skill); do NOT trigger to brainstorm without an active task (use hspec-new-task);
  do NOT trigger to revise an already-grilled task (the right path is to nuke + restart).

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md` (skill has revision + escalation gates)
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md` (skill commits per decision)
- `plugins/engineering/shared/COMMIT-FORBIDDEN.md`
- `plugins/engineering/shared/PRECONDITIONS.md`
- `plugins/engineering/shared/lib/research-schema.json` (skill delegates to web-research)

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Frontmatter description ≤ 600 chars (same awk technique as T-05).]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-grill/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/GATES.md' plugins/engineering/skills/hspec-grill/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-grill/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger (regex match on `NÃO acione|do NOT trigger|Negative`).]]>
  </verification_criteria>
</task>

<task id="T-07">
  <name>Rewrite hspec-research frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-research/SKILL.md`; insert
`<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: Codex-only research gate that produces RESEARCH.md for an active hspec task.
- WHEN: invoked manually during initial phases; from phase 03 onward, hspec-create-plan
  blocks until this gate has run when `state.research.required` is true. Does not
  transition status.
- Positive triggers (bilingual): "rodar research gate", "run hspec research", "produce
  RESEARCH.md", "preciso de research externo", user asks to gather external context
  for the active task, user is preparing for hspec-create-plan and research is required.
- Negative triggers: do NOT trigger for UI-specific research (use hspec-ui-research);
  do NOT trigger for the generic codebase web-research backend (use web-research);
  do NOT trigger to skip the gate (use --skip-research on hspec-create-plan instead).

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/PRECONDITIONS.md`
- `plugins/engineering/shared/lib/research-schema.json`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-research/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-research/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/lib/research-schema.json' plugins/engineering/skills/hspec-research/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-08">
  <name>Rewrite hspec-ui-research frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-ui-research/SKILL.md`;
insert `<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: parallel UI research gate — Codex background pass for the programmatic vertente +
  foreground visual-companion subset for the visual vertente — synthesized into
  UI-RESEARCH.md.
- WHEN: active hspec task whose `state.ui.required` is true; from phase 03,
  hspec-create-plan blocks until this gate has run.
- Positive triggers (bilingual): "rodar ui research", "preciso de research visual",
  "kickoff ui-research", "investigar UI/design", user asks to gather UI research for
  the active task, user mentions design tokens / visual exploration / interface
  brainstorming for the task.
- Negative triggers: do NOT trigger for non-visual external research (use hspec-research);
  do NOT trigger for generic web-research backend; do NOT trigger when state.ui.required
  is false; do NOT trigger to author final UI components (use the implementation flow).

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/PRECONDITIONS.md`
- `plugins/engineering/shared/lib/research-schema.json`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-ui-research/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/TRIGGER-SURFACE.md' plugins/engineering/skills/hspec-ui-research/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-09">
  <name>Rewrite hspec-create-plan frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-create-plan/SKILL.md`;
insert `<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: generate an executable PLAN.md (auto-detects single vs multi-phase) for a grilled
  hspec task, running a 3-iteration revision loop with parallel feasibility + alignment judges.
- WHEN: active task in `grilled` state; research/ui gates must be satisfied unless
  `--skip-research` / `--skip-ui-phase` is passed.
- Positive triggers (bilingual): "criar plano", "create the plan", "build a plan",
  "rodar create-plan", "transformar findings em plano", user asks to convert FINDINGS.md
  into actionable tasks.
- Negative triggers: do NOT trigger when state is not `grilled` (the task must have been
  grilled first); do NOT trigger to execute the plan (use hspec-implement-plan); do NOT
  trigger to revise an already-completed plan (re-run create-plan only when explicitly
  asked).

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md`
- `plugins/engineering/shared/PRECONDITIONS.md`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-create-plan/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/GATES.md' plugins/engineering/skills/hspec-create-plan/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-10">
  <name>Rewrite hspec-implement-plan frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-implement-plan/SKILL.md`;
insert `<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: execute the active task's PLAN.md — build a dependency-ordered wave plan,
  dispatch executor subagents per wave, verify plan-vs-code per task, commit atomically.
- WHEN: active task in `planned` state.
- Positive triggers (bilingual): "executar plano", "implement the plan", "rodar
  implement-plan", "kickoff implementation", "start executing the waves", user asks to
  execute the tasks in PLAN.md, user wants to dispatch executors.
- Negative triggers: do NOT trigger when state is not `planned` (plan must exist first);
  do NOT trigger to create the plan (use hspec-create-plan); do NOT trigger to audit
  results (use hspec-audit); do NOT trigger to retry a single failed task in isolation
  (handle in conversation, not by re-running implement-plan).

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md`
- `plugins/engineering/shared/COMMIT-FORBIDDEN.md`
- `plugins/engineering/shared/PRECONDITIONS.md`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-11">
  <name>Rewrite hspec-audit frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-audit/SKILL.md`; insert
`<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: assemble AUDIT.md (6-section causal trace from intent through code) and
  DEBRIEFING.md (pt-BR PR defense doc validated by parallel judges) for an implemented task.
- WHEN: active task in `implemented` state.
- Positive triggers (bilingual): "rodar audit", "audit the task", "produce DEBRIEFING.md",
  "auditar implementação", user asks to validate the implemented task, user wants the
  debriefing document.
- Negative triggers: do NOT trigger when state is not `implemented`; do NOT trigger to
  open a PR (use hspec-ship); do NOT trigger for a code review of arbitrary code (audit
  is task-scoped); do NOT trigger to re-audit an archived task.

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/PRECONDITIONS.md`
- `plugins/engineering/shared/lib/research-schema.json`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-audit/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/GATES.md' plugins/engineering/skills/hspec-audit/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-12">
  <name>Rewrite hspec-ship frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-ship/SKILL.md`; insert
`<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: open the PR for an audited task — pre-flight checks, build title/body from hspec
  artifacts (honoring repo PR templates and `HSPEC:FILL` sentinels), confirm preview, then
  open via gh; persist pr_url + commit sha. Idempotent.
- WHEN: active task in `audited` state.
- Positive triggers (bilingual): "abrir PR", "ship the task", "rodar ship", "open the
  pull request", "submit for review", user asks to publish the implemented and audited
  work, user wants gh to create the PR.
- Negative triggers: do NOT trigger when state is not `audited`; do NOT trigger to handle
  PR review comments (use hspec-pr-comments-review); do NOT trigger to update the Jira
  ticket (use hspec-update-ticket); do NOT trigger to push commits without a PR.

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md`
- `plugins/engineering/shared/PRECONDITIONS.md`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-ship/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-ship/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-13">
  <name>Rewrite hspec-pr-comments-review frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`;
insert `<required_reading>` block.

Current description is ~870 chars (longest in the plugin) and is a known violator of
CONTEXT-BUDGET.md hard cap. The rewrite must compress to ≤ 600 chars while preserving
the bilingual trigger surface that the current description achieves.

Frontmatter rewrite guidance:
- WHAT: resolver comentários não-resolvidos do PR de uma task `shipped` — classifica cada
  thread com tier de confiança, aplica fixes e posta rebuttals em pt-BR sob confirmação
  explícita.
- WHEN: active task in `shipped` state, PR has unresolved review comments.
- Positive triggers (bilingual): "revisar comentários do PR", "resolver feedback", "tratar
  reviews", "passar pelo PR", "address PR comments", "triagem de comentários", user
  provides PR URL/number and asks to act on review feedback.
- Negative triggers: NÃO acione para abrir PR (use hspec-ship); NÃO acione para criar bug
  a partir de issue GitHub (use github-to-jira-bug); do NOT trigger when state is not
  `shipped`; do NOT trigger to merge the PR.

Length ≤ 600 chars (this is the critical compression task).

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md`
- `plugins/engineering/shared/PRECONDITIONS.md`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars (this is the most important regression check — the previous version was ~870 chars).]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.]]>
    - <![CDATA[`grep -qE 'NÃO acione|do NOT trigger' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` (explicit negative trigger preserved).]]>
    - <![CDATA[`grep -qE 'hspec-ship|github-to-jira-bug' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` (sibling-skill disambiguation preserved in description).]]>
  </verification_criteria>
  <notes><![CDATA[
This is the only Wave 2 task with a compression mandate (rest are mostly expansions to
add negative triggers). Pay extra attention to keeping the bilingual surface intact while
trimming verbose phrasing.
  ]]></notes>
</task>

<task id="T-14">
  <name>Rewrite hspec-open-ticket frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-open-ticket/SKILL.md`; insert
`<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: abrir um ticket Jira a partir do TASK.md ativo, persistir `jira.ticket` no state,
  e renomear a pasta para `<TICKET>-<slug>` num commit dedicado.
- WHEN: active hspec task has no Jira ticket yet AND the user wants to open one
  (scenario D4 B — ticket created from task).
- Positive triggers (bilingual): "abrir ticket Jira", "open a Jira ticket for this task",
  "create the Jira from this task", "preciso de ticket Jira", "spin up a Jira ticket
  from the current TASK.md".
- Negative triggers: do NOT trigger when the task already has a Jira ticket linked; do
  NOT trigger to update an existing ticket (use hspec-update-ticket); do NOT trigger to
  close/transition a ticket; do NOT trigger without an active task.

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md`
- `plugins/engineering/shared/PRECONDITIONS.md`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-open-ticket/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-open-ticket/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-15">
  <name>Rewrite hspec-update-ticket frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-update-ticket/SKILL.md`;
insert `<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: gancho pós-ship — traduz DEBRIEFING.md em comentário Jira pt-BR de 4 seções e move
  o ticket para "Ready to Test". Append-only, idempotente, supports `--no-transition`.
- WHEN: active task in `shipped` state with a Jira ticket linked and a DEBRIEFING.md
  artifact present.
- Positive triggers (bilingual): "atualizar Jira", "comentar no Jira", "rodar
  update-ticket", "move o ticket para Ready to Test", "post DEBRIEFING to Jira",
  "publish task debriefing to Jira".
- Negative triggers: do NOT trigger to open a Jira ticket (use hspec-open-ticket); do
  NOT trigger when no Jira ticket exists; do NOT trigger when DEBRIEFING.md is absent;
  do NOT trigger to comment arbitrary text on Jira (this is debriefing-specific).

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md`
- `plugins/engineering/shared/PRECONDITIONS.md`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-update-ticket/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
  </verification_criteria>
</task>

<task id="T-16">
  <name>Rewrite hspec-nuke frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/hspec-nuke/SKILL.md`; insert
`<required_reading>` block.

Frontmatter rewrite guidance:
- WHAT: destrutivamente remover a task hspec ativa antes de implementação — wipes
  `.hspec/tasks/<slug>/`, clears `active_task`, records a single dedicated commit.
- WHEN: active hspec task exists in an early stage (`initialized`, `grilled`, `planned`).
  Refuses on later statuses (`implementing`, `implemented`, `auditing`, `audited`,
  `shipped`).
- Positive triggers (bilingual): "abortar task", "nuke the task", "rodar nuke", "cancelar
  task hspec", "wipe a task without trace", "descartar essa task", user asks to abandon
  the active task irreversibly.
- Negative triggers: do NOT trigger when task is past `planned` (skill will refuse); do
  NOT trigger to archive a completed task (use the archive flow); do NOT trigger to
  pause work (no such concept — use a different branch); do NOT trigger when there is
  no active task.

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/GATES.md` (skill has an Abort gate)
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/COMMIT-PROTOCOL.md`
- `plugins/engineering/shared/PRECONDITIONS.md`

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-nuke/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/hspec-nuke/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/GATES.md' plugins/engineering/skills/hspec-nuke/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger.]]>
    - <![CDATA[Description still names the Cancelar default-safe behavior (regex match on `Cancelar|default-safe` is acceptable).]]>
  </verification_criteria>
  <notes><![CDATA[
hspec-nuke is the worked example cited in TRIGGER-SURFACE.md (T-04). The rewrite here and
the example there must end up consistent — executor of T-16 should treat T-04's example
as the canonical target.
  ]]></notes>
</task>

<task id="T-17">
  <name>Rewrite web-research frontmatter description + insert required_reading block</name>
  <description><![CDATA[
Rewrite `description:` in `plugins/engineering/skills/web-research/SKILL.md`; insert
`<required_reading>` block. This is the only non-hspec-prefixed engineering skill and
its trigger surface must clearly distinguish it from `hspec-research` and `hspec-ui-research`.

Frontmatter rewrite guidance:
- WHAT: shared protocol for hspec skills (hspec-grill, hspec-create-plan, hspec-audit) to
  delegate open external questions to a research backend (Gemini CLI, Codex CLI, or Claude
  internal fallback) with a fixed briefing input and the fixed output schema in
  shared/lib/research-schema.json.
- WHEN: a consumer skill (typically grill / create-plan / audit) needs current external
  facts that the codebase and the current conversation cannot provide.
- Positive triggers (bilingual): "preciso de research externo", "fetch external facts",
  "delegate to web-research", consumer skill invokes the protocol with a research briefing,
  user mentions checking current docs / current state of an external library.
- Negative triggers: do NOT trigger as the primary `research gate` artifact (use
  hspec-research for that); do NOT trigger for visual / UI research (use hspec-ui-research);
  do NOT trigger to read this codebase (use Read/Grep/Glob); do NOT trigger as a standalone
  user-facing skill (only consumer skills should invoke this protocol).

Length ≤ 600 chars.

`<required_reading>` bullets:
- `plugins/engineering/shared/REQUIRED-READING.md`
- `plugins/engineering/shared/CONTEXT-BUDGET.md`
- `plugins/engineering/shared/TRIGGER-SURFACE.md`
- `plugins/engineering/shared/LANGUAGE-POLICY.md`
- `plugins/engineering/shared/lib/research-schema.json` (the schema this skill enforces)

Body untouched (D9).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/web-research/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04</depends_on>
  <verification_criteria>
    - <![CDATA[Description ≤ 600 chars.]]>
    - <![CDATA[`grep -q 'required_reading' plugins/engineering/skills/web-research/SKILL.md`.]]>
    - <![CDATA[`grep -q 'plugins/engineering/shared/lib/research-schema.json' plugins/engineering/skills/web-research/SKILL.md`.]]>
    - <![CDATA[Description contains an explicit negative trigger AND names `hspec-research` as the disambiguation target.]]>
  </verification_criteria>
</task>
