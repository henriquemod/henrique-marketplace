Agora tenho contexto suficiente para gerar o plano.

```yaml
---
plan_id: fixture-plan
task_slug: stub-task
mode: single-plan
generated: 2026-05-18
iteration: 1
---

# PLAN: Fixture plan

## Summary

Fixture PLAN.md wrapped in a markdown fence to emulate chatty model output.

## Tasks

<task id="T-01">
  <name>Normalize fenced plan output</name>
  <description><![CDATA[The harness pipeline should extract this fenced PLAN.md before Codex review.]]></description>
  <files_to_touch>
- README.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- <![CDATA[`true` exits 0]]>
  </verification_criteria>
</task>
```
