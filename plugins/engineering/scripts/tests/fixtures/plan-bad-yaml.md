---
plan_id: phase-test-badyaml
task_slug: [unclosed
mode: single-phase
phase: "01"
generated: 2026-05-16
iteration: 1
---

# PLAN: bad yaml fixture

## Tasks

<task id="T-01">
  <name>Whatever</name>
  <description>Should never be parsed.</description>
  <files_to_touch>
    - x.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - x.py exists
  </verification_criteria>
</task>
