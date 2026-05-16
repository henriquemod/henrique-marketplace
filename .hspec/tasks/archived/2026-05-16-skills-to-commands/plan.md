---
plan_id: 2026-05-16-skills-to-commands
task_slug: 2026-05-16-skills-to-commands
mode: single-plan
generated: 2026-05-16
iteration: 2
---

# PLAN: Collapse hspec command-wrappers into their skills

## Summary

Five hspec command files are thin wrappers around homonymous skills. Per locked decisions (#2, #4, #5), absorb the state-gating logic from each of the five command-wrappers into a "Pre-conditions and state transitions" section at the top of the corresponding SKILL.md, then delete the five command files. The hspec-archive command remains untouched (decision #4). Each migration is split into two tasks (absorb-into-skill, then delete-command) so verification is concrete per phase; a final task runs the smoke test and manual slash-resolution check.

## Tasks

<task id="T-01">
  <name>Absorb state-gating from hspec-grill command into the hspec-grill skill</name>
  <description>Read plugins/engineering/commands/hspec-grill.md and lift its pre-conditions, state-assert, and state-transition logic (calls to hspec-state.sh assert --expect ... and transition --to ...) into a new section titled "Pre-conditions and state transitions" placed at the top of plugins/engineering/skills/hspec-grill/SKILL.md (immediately after the YAML frontmatter). Preserve the exact script invocations and surrounding instructions from the command file so the skill becomes self-contained per decision #5. Do not modify the skill frontmatter description in this task unless the command frontmatter description is more action-oriented than the skill current description, in which case copy it into the skill frontmatter as part of this task.</description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - grep -q "Pre-conditions and state transitions" plugins/engineering/skills/hspec-grill/SKILL.md
    - grep -q "hspec-state.sh" plugins/engineering/skills/hspec-grill/SKILL.md
    - The new section appears before the first other H2/H3 heading in the skill body (manual inspection)
    - Every assert/transition call present in plugins/engineering/commands/hspec-grill.md is present verbatim (or as a clearly equivalent invocation) in the new section
  </verification_criteria>
  <notes>Implements decisions #2 and #5 for the grill phase.</notes>
</task>

<task id="T-02">
  <name>Absorb state-gating from hspec-create-plan command into the hspec-create-plan skill</name>
  <description>Same pattern as T-01 applied to plugins/engineering/commands/hspec-create-plan.md and plugins/engineering/skills/hspec-create-plan/SKILL.md. Add a "Pre-conditions and state transitions" section at the top of the skill body (after frontmatter) containing the assert/transition invocations and surrounding guidance from the command file. Migrate the command frontmatter description into the skill frontmatter only if it is more action-oriented than the skill current description.</description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - grep -q "Pre-conditions and state transitions" plugins/engineering/skills/hspec-create-plan/SKILL.md
    - grep -q "hspec-state.sh" plugins/engineering/skills/hspec-create-plan/SKILL.md
    - Section appears immediately after the YAML frontmatter (manual inspection)
    - All assert/transition calls from the command file appear in the new section
  </verification_criteria>
</task>

<task id="T-03">
  <name>Absorb state-gating from hspec-implement-plan command into the hspec-implement-plan skill</name>
  <description>Same pattern as T-01 applied to plugins/engineering/commands/hspec-implement-plan.md and plugins/engineering/skills/hspec-implement-plan/SKILL.md. Add the "Pre-conditions and state transitions" section at the top with the migrated assert/transition logic.</description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - grep -q "Pre-conditions and state transitions" plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - grep -q "hspec-state.sh" plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - Section appears immediately after the YAML frontmatter (manual inspection)
    - All assert/transition calls from the command file appear in the new section
  </verification_criteria>
</task>

<task id="T-04">
  <name>Absorb state-gating from hspec-audit command into the hspec-audit skill</name>
  <description>Same pattern as T-01 applied to plugins/engineering/commands/hspec-audit.md and plugins/engineering/skills/hspec-audit/SKILL.md.</description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - grep -q "Pre-conditions and state transitions" plugins/engineering/skills/hspec-audit/SKILL.md
    - grep -q "hspec-state.sh" plugins/engineering/skills/hspec-audit/SKILL.md
    - Section appears immediately after the YAML frontmatter (manual inspection)
    - All assert/transition calls from the command file appear in the new section
  </verification_criteria>
</task>

<task id="T-05">
  <name>Absorb state-gating from hspec-new-task command into the hspec-new-task skill</name>
  <description>Same pattern as T-01 applied to plugins/engineering/commands/hspec-new-task.md and plugins/engineering/skills/hspec-new-task/SKILL.md. Note: hspec-new-task is the entry point of the flow (no prior phase), so the section may consist mostly of the bootstrap and transition --to grilling logic rather than an assert.</description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - grep -q "Pre-conditions and state transitions" plugins/engineering/skills/hspec-new-task/SKILL.md
    - grep -q "hspec-state.sh" plugins/engineering/skills/hspec-new-task/SKILL.md
    - Section appears immediately after the YAML frontmatter (manual inspection)
    - All assert/transition (and bootstrap) calls from the command file appear in the new section
  </verification_criteria>
</task>

<task id="T-06">
  <name>Delete the five hspec command-wrapper files (keep hspec-archive)</name>
  <description>Remove plugins/engineering/commands/hspec-grill.md, hspec-create-plan.md, hspec-implement-plan.md, hspec-audit.md, and hspec-new-task.md from the repository (git rm). Do NOT touch plugins/engineering/commands/hspec-archive.md (decision #4 keeps it as a command). After this task, the commands/ directory should contain exactly one file: hspec-archive.md. This task depends on T-01..T-05 so absorption is committed before deletion.</description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-grill.md
    - plugins/engineering/commands/hspec-create-plan.md
    - plugins/engineering/commands/hspec-implement-plan.md
    - plugins/engineering/commands/hspec-audit.md
    - plugins/engineering/commands/hspec-new-task.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04,T-05</depends_on>
  <verification_criteria>
    - test ! -f plugins/engineering/commands/hspec-grill.md
    - test ! -f plugins/engineering/commands/hspec-create-plan.md
    - test ! -f plugins/engineering/commands/hspec-implement-plan.md
    - test ! -f plugins/engineering/commands/hspec-audit.md
    - test ! -f plugins/engineering/commands/hspec-new-task.md
    - test -f plugins/engineering/commands/hspec-archive.md
    - ls plugins/engineering/commands/ | wc -l returns exactly 1
  </verification_criteria>
</task>

<task id="T-07">
  <name>Run smoke test and verify slash-resolution of /engineering:hspec-grill</name>
  <description>Run plugins/engineering/scripts/tests/polir-flow-smoke.sh and confirm it passes end-to-end with no regression after the command-wrapper deletions (FINDINGS section 3 acceptance criterion). Additionally perform a manual check that the slash invocation /engineering:hspec-grill (and the other four migrated phases) resolves directly to the skill now that the command file is gone. Capture both results in the task IMPLEMENTATION notes.</description>
  <files_to_touch>
    - .hspec/tasks/2026-05-16-skills-to-commands/IMPLEMENTATION.md
  </files_to_touch>
  <depends_on>T-06</depends_on>
  <verification_criteria>
    - bash plugins/engineering/scripts/tests/polir-flow-smoke.sh exits with code 0
    - IMPLEMENTATION.md records the smoke-test stdout tail and a one-line confirmation that /engineering:hspec-grill resolves to the skill (e.g. by listing plugins/engineering/skills/hspec-grill/SKILL.md as the resolved target)
    - grep -q "polir-flow-smoke" .hspec/tasks/2026-05-16-skills-to-commands/IMPLEMENTATION.md
  </verification_criteria>
  <notes>If smoke fails, fix forward — do not revert the deletions. Failure most likely indicates a missed assert/transition during absorption (T-01..T-05).</notes>
</task>
