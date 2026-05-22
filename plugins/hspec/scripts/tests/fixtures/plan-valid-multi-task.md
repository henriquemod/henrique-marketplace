---
plan_id: phase-test-multi
task_slug: 2026-05-16-fixture
mode: multi-phase
phase: "01"
generated: 2026-05-16
iteration: 1
---

# PLAN: multi-task fixture

## Summary

Three tasks with a small dep chain.

## Tasks

<task id="T-01">
  <name>Root task</name>
  <description>No dependencies.</description>
  <files_to_touch>
    - a.py
    - b.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - a.py exists
    - b.py exists
  </verification_criteria>
  <notes>Optional note here.</notes>
</task>

<task id="T-02">
  <name>Second task</name>
  <description>Depends on the first.</description>
  <files_to_touch>
    - c.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - c.py exists
  </verification_criteria>
</task>

<task id="T-03">
  <name>Third task</name>
  <description>Depends on both predecessors.</description>
  <files_to_touch>
    - d.py
  </files_to_touch>
  <depends_on>T-01, T-02</depends_on>
  <verification_criteria>
    - d.py exists
  </verification_criteria>
</task>
