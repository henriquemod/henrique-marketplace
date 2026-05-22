---
plan_id: fixture-plan
task_slug: stub-task
mode: single-plan
generated: 2026-05-18
iteration: 1
---

# PLAN: Fixture plan

## Summary

Fixture PLAN.md used by harness-pipeline normalization tests.

## Tasks

<task id="T-01">
  <name>Keep fixture parseable</name>
  <description><![CDATA[Keep this fixture small while exercising the canonical XML task block.]]></description>
  <files_to_touch>
- README.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- <![CDATA[`true` exits 0]]>
  </verification_criteria>
</task>
