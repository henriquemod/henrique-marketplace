---
plan_id: 2026-05-16-fix-synthetic-verdict-message-field-to-problem
task_slug: 2026-05-16-fix-synthetic-verdict-message-field-to-problem
mode: single-phase
generated: 2026-05-16
iteration: 1
---

# PLAN: Fix synthetic verdict `message` field to `problem`

Surgical doc/spec rename to align two live sources of the verdict `issues[]` shape with the canonical schema enforced by `plugins/engineering/scripts/validate-verdict.sh` (which requires the field name `problem`, exit 14 on deviation). Two independent edits, no dependency between them.

## Tasks

<task id="T-01">
  <name>Rename `message` to `problem` in hspec-create-plan SKILL.md synthetic-REVISE example</name>
  <description><![CDATA[
In `plugins/engineering/skills/hspec-create-plan/SKILL.md` around line 119, inside the T-03 synthetic-REVISE gate JSON example, rename the key `"message"` to `"problem"` within the `issues[]` element. This is the example that the orchestrator literally writes to `plan-reviews/iter-N/feasibility.json` when plan-builder fails XML validation; the current shape is rejected by `validate-verdict.sh` (which requires `problem`, see lines 105–117 of that script). Do not change anything else in the block — preserve the surrounding `severity`, the stderr-derived value, and the CDATA suggestion text.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -n '"message"' plugins/engineering/skills/hspec-create-plan/SKILL.md` returns zero lines.
    - `grep -n '"problem"' plugins/engineering/skills/hspec-create-plan/SKILL.md` shows the renamed key inside the synthetic verdict example near the prior line 119.
    - The surrounding JSON block still parses as valid JSON structure (keys `verdict`, `summary`, `issues[].severity`, `issues[].problem` present, no stray commas).
  </verification_criteria>
  <notes><![CDATA[
Reference canonical shape: `plugins/engineering/skills/shared/VERDICT-FORMAT.md` and `plugins/engineering/scripts/validate-verdict.sh:105-117`. Do not edit those — consult only.
  ]]></notes>
</task>

<task id="T-02">
  <name>Rename `message` to `problem` in plan-feasibility-judge output contract</name>
  <description><![CDATA[
In `plugins/engineering/agents/plan-feasibility-judge.md` around line 78, inside the fenced ```json block documenting the agent's required output shape, rename the key `"message"` to `"problem"` in the `issues[]` element. The current spec instructs the judge to emit `message`, which `validate-verdict.sh` rejects — meaning a strictly spec-compliant feasibility verdict would fail validation. Preserve everything else: the `verdict` enum, `summary` description, severity enum, and the trailing prose paragraph about `validate-verdict.sh`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/agents/plan-feasibility-judge.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -n '"message"' plugins/engineering/agents/plan-feasibility-judge.md` returns zero lines.
    - `grep -n '"problem"' plugins/engineering/agents/plan-feasibility-judge.md` shows the renamed key in the output contract JSON block.
    - The fenced JSON block still contains `severity` and the new `problem` key inside `issues[]`.
  </verification_criteria>
  <notes><![CDATA[
Independent of T-01 — different file, no shared lines. Can run in the same wave.
  ]]></notes>
</task>

<task id="T-03">
  <name>Repo-wide sweep confirming no stray verdict `message` keys remain</name>
  <description><![CDATA[
After T-01 and T-02 land, run a final sweep across `plugins/engineering/` to confirm no other live file documents or emits the wrong key in a verdict / `issues[]` context. Per FINDINGS, the only two live offenders are SKILL.md:119 and plan-feasibility-judge.md:78; this task is the guard ensuring nothing else slipped through (e.g. an unnoticed copy in another agent or skill). If any new hit appears in `issues[]`/verdict context, fail the task and report the file:line — do not silently fix (escalate via task notes).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/agents/plan-feasibility-judge.md
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
    - `grep -rn '"message"' plugins/engineering/` returns no occurrences inside a verdict / `issues[]` shape context (matches inside unrelated prose, if any, must be explicitly justified in the wave summary).
    - `plugins/engineering/scripts/validate-verdict.sh` and `plugins/engineering/skills/shared/VERDICT-FORMAT.md` remain untouched (already canonical with `problem`).
    - `plugins/engineering/scripts/tests/fixtures/verdict-revise-with-issues.json`, `verdict-block.json`, and `verdict-issue-bad-severity.json` remain untouched.
  </verification_criteria>
  <notes><![CDATA[
This task does NOT modify files in the normal case — `files_to_touch` lists the two files only as the audit surface re-checked. If the grep surfaces a third offender, the executor must stop and surface it rather than expanding scope unilaterally (per FINDINGS out-of-scope rule).
  ]]></notes>
</task>
