---
plan_id: 2026-05-16-plan-builder-self-validate-xml-before-submit
task_slug: 2026-05-16-plan-builder-self-validate-xml-before-submit
mode: single-plan
generated: 2026-05-16
iteration: 2
---

# PLAN: plan-builder self-validates XML before submit

## Summary

Three coupled documentation/prompt edits that close the XML-validity loop inside the plan-builder agent and add a cheap orchestrator-side safety net, eliminating the systematic iter-1 feasibility-judge failure caused by malformed task-block XML. No changes to extract-plan.sh (it already supports --validate-only).

Iteration 2 note: this plan.md itself is the proof-of-concept of decision #5 — prose fields below are wrapped in CDATA sections. Note that no CDATA terminator sequence (right-bracket right-bracket greater-than) appears literally inside any CDATA body, because that would close the section prematurely; references to it are spelled out in words. Also: no raw task-opener token appears in prose outside the real task blocks, because the parser's regex would otherwise mistake it for a real task opener.

## Tasks

<task id="T-01">
  <name>Migrate PLAN-FORMAT.md example to CDATA-wrapped prose fields</name>
  <description><![CDATA[
Update the canonical copyable example in plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md so that prose-bearing children (the description tag, the notes tag, and the verification_criteria tag when it carries inline snippets) are wrapped in CDATA sections. This is the reference example every plan-builder invocation generalizes from, so it must demonstrate the escape-free idiom. Per decision #5, CDATA is the chosen mechanism — xml.etree.ElementTree reads CDATA transparently via .text, so the parser contract in extract-plan.sh is unchanged. The constraint locked in FINDINGS section 3 is that the example must cover both the description tag and a verification_criteria entry that contains a code snippet (for example a grep with a less-than or ampersand char), so future builders see CDATA used in both contexts. Also add a brief mention near the Tasks section spec (around the existing required-children paragraph) that prose fields SHOULD use CDATA sections to avoid escaping ampersand, less-than, greater-than. Do not remove the existing Anti-pattern bullet about embedded XML/markup — sharpen it to instruct using CDATA sections for prose and never injecting raw less-than or ampersand outside CDATA. Important meta-rule for the executor writing this example: do NOT place the literal CDATA terminator (the three-character sequence right-bracket right-bracket greater-than) inside any CDATA body, because that closes the section prematurely; refer to it descriptively in prose when needed.
  ]]></description>
  <files_to_touch>
- plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- grep -c CDATA plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md returns at least 3 (spec mention plus two example uses).
- The fenced markdown block contains the opener CDATA token inside at least one description tag and one verification_criteria tag.
- Running awk to extract the markdown block and piping into plugins/engineering/scripts/extract-plan.sh --validate-only exits 0.
- The verification snippet inside the example contains a literal less-than or ampersand char that would break parsing if not wrapped in a CDATA section (proves the example is load-bearing).
  </verification_criteria>
  <notes>Decision #5. FINDINGS section 3 locks the dual-context coverage constraint.</notes>
</task>

<task id="T-02">
  <name>Add internal validate-and-retry loop and CDATA guidance to plan-builder agent prompt</name>
  <description><![CDATA[
Modify plugins/engineering/agents/plan-builder.md to (a) replace the mental walkthrough of rule 8 (Parseable or rejected) with a real mechanism: after the Write of the output-path, the agent MUST run plugins/engineering/scripts/extract-plan.sh --validate-only against the output-path via Bash; if it exits non-zero, the agent reads stderr, rewrites the output-path to fix the reported XML error, and re-runs --validate-only. Cap the loop at 3 total write attempts (1 initial plus up to 2 retries) per decision #2. On exhaustion, the agent delivers the last-written plan anyway (does NOT abort) and returns the normal confirmation line — the orchestrator gate (T-03) and external judge serve as the final net. (b) Add explicit CDATA guidance: prose-bearing children (the description tag, the notes tag, and any verification_criteria bullet containing less-than, greater-than, or ampersand) MUST be wrapped in CDATA sections. Remove or rewrite the existing per-token escape example hint that today encourages enumerating tokens. Update the Anti-patterns list to flag raw less-than or ampersand outside CDATA. Keep all other existing rules (1-7, 9) intact. The new mechanism replaces rule 8 in place; renumber if needed but preserve count. Important meta-rule the prompt MUST surface to future plan-builder runs: do not place the literal CDATA terminator three-character sequence inside any CDATA body, because that closes the section prematurely; and do not place raw task-opener tokens in plan prose outside the real task blocks, because the parser regex will misidentify them as task starts.
  ]]></description>
  <files_to_touch>
- plugins/engineering/agents/plan-builder.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
- grep -q 'extract-plan.sh --validate-only' plugins/engineering/agents/plan-builder.md.
- grep -q CDATA plugins/engineering/agents/plan-builder.md returns at least one match describing prose-field wrapping.
- grep -qE '(3 attempts|cap.*3|up to 2 retries)' plugins/engineering/agents/plan-builder.md (retry cap documented).
- Agent prompt explicitly states that on exhaustion it still writes the file and returns the confirmation (no abort).
- The old per-token escape hint is removed or rewritten to point at CDATA.
- The prompt warns against placing the literal CDATA terminator three-character sequence inside a CDATA body.
  </verification_criteria>
  <notes>Decisions #1, #2, #5. FINDINGS section 3 says rule 8 is the natural insertion point.</notes>
</task>

<task id="T-03">
  <name>Insert synthetic-REVISE XML gate between save-plan and dispatch-judges in hspec-create-plan SKILL.md</name>
  <description><![CDATA[
Modify plugins/engineering/skills/hspec-create-plan/SKILL.md Step 2 (the For iteration N in 1..3 block). Between the existing sub-step that saves the plan returned by plan-builder and the sub-step that dispatches the feasibility plus alignment judges, insert a new sub-step that runs plugins/engineering/scripts/extract-plan.sh --validate-only against the plan path and:

- On exit 0: proceeds to dispatch the judges normally.
- On non-zero exit: SKIPS dispatching both judges this iteration, captures stderr, and writes a synthetic REVISE verdict to plan-reviews/iter-N/feasibility.json with the canonical shape — a JSON object whose verdict key is the string REVISE, whose summary key is the first line of stderr, and whose issues key is a list of one object with severity major and a message containing the full stderr plus a suggestion to wrap prose fields (description, notes, verification_criteria) in CDATA sections to avoid escaping ampersand, less-than, greater-than. The iteration counts normally against the cap of 3 (decision #4). Per decision #4, only feasibility.json is written synthetically — no synthetic alignment.json; the loop existing logic treats a single REVISE as REVISE for the iteration. The CDATA suggestion in the issue message is the pedagogical loop-closer from decision #5. The shape MUST be identical to a real LLM verdict so validate-verdict.sh and the next plan-builder invocation previous-findings consume it without special-casing.
  ]]></description>
  <files_to_touch>
- plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
- grep -q 'extract-plan.sh --validate-only' plugins/engineering/skills/hspec-create-plan/SKILL.md.
- grep -qE 'synthetic|REVISE' plugins/engineering/skills/hspec-create-plan/SKILL.md and the new step references plan-reviews/iter-N/feasibility.json (or equivalent template path).
- The SKILL.md text shows the canonical verdict shape with all three keys: verdict, summary, issues (each issue has severity and message).
- The SKILL.md text states the gate skips both judges on failure and that the iteration still counts toward the cap of 3.
- The synthetic verdict message field instructs the next iteration to use CDATA.
- The gate sits AFTER the save-plan sub-step and BEFORE the judge-dispatch sub-step inside the existing iteration loop block.
  </verification_criteria>
  <notes>Decisions #3, #4, #5. FINDINGS confirms validate-verdict.sh must accept the shape unchanged.</notes>
</task>
