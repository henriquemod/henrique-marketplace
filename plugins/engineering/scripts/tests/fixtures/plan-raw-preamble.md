Agora tenho uma compreensão completa do código. Vou gerar o PLAN.md.

---
plan_id: fixture-plan
task_slug: stub-task
mode: single-plan
generated: 2026-05-18
iteration: 1
---

# PLAN: Fixture plan

## Summary

Fixture PLAN.md with a plain-language preamble before frontmatter.

## Tasks

<task id="T-01">
  <name>Normalize preamble plan output</name>
  <description><![CDATA[The harness pipeline should strip prose before the first valid frontmatter.]]></description>
  <files_to_touch>
- README.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- <![CDATA[`true` exits 0]]>
  </verification_criteria>
</task>
