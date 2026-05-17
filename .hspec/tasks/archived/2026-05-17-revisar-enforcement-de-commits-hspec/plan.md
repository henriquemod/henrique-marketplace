---
plan_id: 2026-05-17-revisar-enforcement-de-commits-hspec
task_slug: 2026-05-17-revisar-enforcement-de-commits-hspec
mode: single-plan
generated: 2026-05-17
iteration: 1
---

# PLAN: Revisar enforcement de commits hspec

## Summary

Lean commit policy across the hspec workflow. Strip trailers, slug-from-scope, stage-name-from-subject, and H2-heavy bodies. Enforce mechanically in `commit-task.sh` (subject + body regex) and update the four ceremonial skill templates to the new 0-3 bullet format. Resolve six planner-open items from FINDINGS section 3.

Planner resolutions (binding for executors):

- PR1 (subject delivery): orchestrating skills MUST pass a thematic subject via `--subject "<text>"`. `commit-task.sh` no longer derives subject from stage or slug. Stage flag (`--stage`) is kept only to (a) select default Conventional Commits `type`, (b) drive state transition.
- PR2 (regex location): all body/subject validation lives in `plugins/engineering/scripts/lib/hspec_commit.sh` exposed as `hspec_validate_subject` and `hspec_validate_body`. `commit-task.sh` only sources and calls them. Rationale: testability.
- PR3 (.commit-bodies fate): the on-disk `.hspec/tasks/<slug>/.commit-bodies/<stage>.md` files are KEPT as the primary input channel (skills already write them). `commit-task.sh` additionally accepts `--body "inline text"` as an override when no file is needed. Rationale: zero-DX-regression for the existing skill prompts.
- PR4 (template migration): each of the four ceremonial skill prompts gets its H2-heavy body block replaced with the new 0-3 bullet block (described inline in T-05..T-08).
- PR5 (legacy modes): `-m` and `-F --no-task` legacy modes of `commit-task.sh` are REMOVED. Every commit goes through the structured path so enforcement is uniform.
- PR6 (regex limits): body validation hard caps and the file-bullet detector are codified as: hard cap 5 bullets (reject), warn at >3 bullets, reject `^## ` lines, reject bullets matching `^- [^ ]*/[^ ]+$` (any path-with-slash) OR `^- [^ ]+\.(ts|tsx|js|jsx|sh|md|json|py|yml|yaml|toml|rs|go|java|rb)$` (bare filename with code-ish extension).

## Tasks

<task id="T-01">
  <name>Refactor hspec_commit.sh: drop trailers, drop slug-in-subject, add body validator</name>
  <description><![CDATA[
Modify `plugins/engineering/scripts/lib/hspec_commit.sh` per decisions #4, #5, #6, #7 and planner resolution PR2.

Concrete changes:

1. Delete (or stub to no-op returning empty string) `hspec_build_trailers`. No `Spec-Task`, `Spec-Stage`, `Spec-Plan-Task` trailers ever again.
2. Rewrite `hspec_build_subject` so it does NOT inject the task slug into the scope and does NOT inject the stage name into the description. Signature becomes `hspec_build_subject <raw_subject>` — it ONLY normalizes whitespace and returns the subject the caller passed in. The caller is responsible for Conventional Commits formatting (skills will pass full `type(scope): description`).
3. Keep `hspec_validate_subject` (length checks). Confirm it warns at >72 chars and hard-rejects >200 chars. Add a hard reject if subject contains the task slug substring (cheap leak guard for decision #5) and a hard reject if the subject contains the literal stage names `grill`, `plan`, `audit`, `implement-plan`, `implement`, `debrief` as standalone whitespace-delimited tokens (decision #6 leak guard).
4. Add new function `hspec_validate_body <body_file_path>` that reads the body file and applies:
   - reject any line matching `^## ` (no H2 section headings).
   - count lines matching `^- ` (bullets); reject if count > 5 (hard cap, PR6); print warning to stderr if count > 3.
   - reject any bullet line matching `^- [^ ]*/[^ ]+$` (path-with-slash) OR matching `^- [^ ]+\.(ts|tsx|js|jsx|sh|md|json|py|yml|yaml|toml|rs|go|java|rb)$` (bare filename with code-ish extension).
   - all rejections return non-zero with a stderr message of the form `hspec_validate_body: <reason> on line <N>: <content>`.
5. Both validators must be safe to source independently (no top-level side effects).

Do NOT modify `commit-task.sh` in this task — only the lib.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/hspec_commit.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`grep -n 'hspec_build_trailers' plugins/engineering/scripts/lib/hspec_commit.sh` shows either no occurrences or only a no-op stub that returns the empty string.]]>
    - <![CDATA[`grep -nE 'Spec-(Task|Stage|Plan-Task)' plugins/engineering/scripts/lib/hspec_commit.sh` returns zero matches.]]>
    - <![CDATA[`grep -n 'hspec_validate_body' plugins/engineering/scripts/lib/hspec_commit.sh` finds the new function definition.]]>
    - <![CDATA[Sourcing the file from a fresh bash and running `hspec_validate_body /tmp/empty` on an empty file exits 0; running it on a file containing the single line `## Outcome` exits non-zero with a stderr message naming line 1.]]>
    - <![CDATA[`hspec_validate_subject 'feat(commits): refactor body validator'` exits 0; `hspec_validate_subject 'feat(commits): grill 2026-05-17-revisar-enforcement-de-commits-hspec'` exits non-zero (slug + stage-name leak).]]>
  </verification_criteria>
  <notes><![CDATA[Decisions #4, #5, #6, #7 are all load-bearing here. The validator regexes are the single source of truth — `commit-task.sh` must not duplicate them.]]></notes>
</task>

<task id="T-02">
  <name>Refactor commit-task.sh: accept thematic --subject, validate body, drop legacy modes</name>
  <description><![CDATA[
Rewrite `plugins/engineering/scripts/commit-task.sh` to match planner resolutions PR1, PR3, PR5.

Concrete changes:

1. New required flag set for the structured path:
   - `--stage <stage>` (one of: grill, plan, audit, implement-plan, implement, debrief). Used to choose default Conventional Commits type and drive state transition. NEVER written into the commit message.
   - `--subject "<text>"`. Required. Passed verbatim through `hspec_build_subject`. Must already be a full Conventional Commits header (e.g. `feat(commits): replace H2 templates with bullet bodies`). The script does NOT prepend the stage or the slug.
   - Body source: exactly one of (a) `--body "<inline text>"` or (b) reads `.hspec/tasks/<slug>/.commit-bodies/<stage>.md` if present. If neither is provided, the body is empty (0-bullet body is legal — decision #3 allows 0-3 bullets).
2. Validation pipeline before invoking `git commit`:
   - Call `hspec_validate_subject "$SUBJECT"`. Abort on non-zero.
   - Materialize the body to a temp file (whether from `--body` or from the `.commit-bodies` file) and call `hspec_validate_body "$TMP_BODY"`. Abort on non-zero.
3. Commit invocation MUST NOT pass any `--trailer` flag and MUST NOT append `Spec-*:` lines via heredoc.
4. Remove the legacy paths: any branch that handled `-m <msg>` direct passthrough or `-F <file> --no-task` shortcuts is deleted (PR5). The only entry point is the structured `--stage`/`--subject`/(`--body`|file) flow.
5. Preserve the existing state-transition / worktree-aware behavior (`assert-clean-tree.sh` integration, state file update). Those code paths stay; only the message-construction layer changes.

Source `hspec_commit.sh` exactly once; do NOT re-implement the regex.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/commit-task.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE -- '-m|--no-task' plugins/engineering/scripts/commit-task.sh` returns no occurrences of the removed legacy modes (it may still match unrelated long-options, but the legacy branches must be gone — manual inspection of the script confirms a single structured code path).]]>
    - <![CDATA[`grep -nE 'Spec-Task|Spec-Stage|Spec-Plan-Task|--trailer' plugins/engineering/scripts/commit-task.sh` returns zero matches.]]>
    - <![CDATA[`grep -n 'hspec_validate_body' plugins/engineering/scripts/commit-task.sh` shows at least one call site.]]>
    - <![CDATA[`grep -n 'hspec_validate_subject' plugins/engineering/scripts/commit-task.sh` shows at least one call site.]]>
    - <![CDATA[Running `commit-task.sh --stage grill --subject 'feat(commits): refactor body validator'` on a clean test repo produces a commit whose `git log -1 --format=%B` output contains the subject and no `Spec-` trailer and no stage-name token in the subject.]]>
    - <![CDATA[Running `commit-task.sh --stage grill --subject 'docs(x): valid' --body $'- one\n- two\n- three\n- four\n- five\n- six'` exits non-zero with a stderr message from `hspec_validate_body` mentioning bullet count.]]>
  </verification_criteria>
  <notes><![CDATA[Stage stays as an internal trigger (decision #6). The script is the mechanical freio recommended by decision #7.]]></notes>
</task>

<task id="T-03">
  <name>Update commit-task tests to the new structured-only contract</name>
  <description><![CDATA[
Update the test suite under `plugins/engineering/scripts/tests/` so it exercises the new flag surface from T-02 and the new validators from T-01.

Concrete changes:

1. In `test_commit_task_in_worktree.sh` (and any sibling test files that invoke `commit-task.sh`): replace any usage of `-m`, `-F --no-task`, or stage-derived subject construction with the new `--stage X --subject "type(scope): desc"` form.
2. Add NEW positive assertions:
   - Commit produced has no `Spec-Task`, `Spec-Stage`, or `Spec-Plan-Task` trailer (`git log -1 --format=%B | grep -E '^Spec-' ` must be empty).
   - Commit subject contains neither the task slug substring nor the stage name as a standalone token.
   - Commit body has zero `^## ` lines.
3. Add NEW negative assertions (validator must reject):
   - Subject containing the slug → non-zero exit.
   - Body file with `## Outcome` heading → non-zero exit.
   - Body file with 6 bullets → non-zero exit.
   - Body file with a bullet `- src/foo.ts` → non-zero exit.
4. Keep existing worktree-integration assertions intact (clean tree, state transition).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - <![CDATA[Running `bash plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` exits 0 against the refactored scripts.]]>
    - <![CDATA[`grep -nE 'Spec-Task|Spec-Stage|Spec-Plan-Task' plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` shows ONLY negative assertions (i.e. assertions that those strings are absent from the produced commit), not positive expectations.]]>
    - <![CDATA[`grep -n 'hspec_validate_body\|## Outcome\|6 bullets\|src/foo.ts' plugins/engineering/scripts/tests/test_commit_task_in_worktree.sh` shows at least three of the four negative-assertion fixtures present.]]>
  </verification_criteria>
</task>

<task id="T-04">
  <name>Add a focused unit-test harness for hspec_validate_subject and hspec_validate_body</name>
  <description><![CDATA[
Create a new test file `plugins/engineering/scripts/tests/test_hspec_commit_validators.sh` that sources `lib/hspec_commit.sh` directly and exercises both validators in isolation (no git, no worktree).

Cases to cover:

Subject validator:
- accepts `feat(commits): replace H2 templates with bullet bodies`.
- warns (exit 0, stderr non-empty) for a 75-char subject.
- hard-rejects a 210-char subject.
- hard-rejects a subject containing `2026-05-17-revisar-enforcement-de-commits-hspec` anywhere.
- hard-rejects a subject containing the standalone token `grill`, `plan`, `audit`, `implement-plan`, `implement`, or `debrief`.

Body validator:
- accepts an empty file.
- accepts a file with 1, 2, and 3 bullets respectively.
- warns (exit 0, stderr non-empty) for a 4-bullet file.
- hard-rejects a 6-bullet file.
- hard-rejects a file with any `^## ` line.
- hard-rejects a bullet `- src/foo.ts`.
- hard-rejects a bullet `- path/with/slashes`.
- hard-rejects a bullet `- script.sh`.
- accepts a bullet `- explains why the change matters in prose without filenames`.

Each case asserts exit code and (where relevant) presence of a stderr substring.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_hspec_commit_validators.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - <![CDATA[The file `plugins/engineering/scripts/tests/test_hspec_commit_validators.sh` exists and is executable.]]>
    - <![CDATA[Running `bash plugins/engineering/scripts/tests/test_hspec_commit_validators.sh` exits 0.]]>
    - <![CDATA[`grep -c '^# CASE\|^test_\|assert' plugins/engineering/scripts/tests/test_hspec_commit_validators.sh` shows at least 12 test cases.]]>
  </verification_criteria>
</task>

<task id="T-05">
  <name>Migrate hspec-grill SKILL.md body template to the 0-3 bullet format</name>
  <description><![CDATA[
Edit `plugins/engineering/skills/hspec-grill/SKILL.md`. Locate the section that defines the template written to `.hspec/tasks/<slug>/.commit-bodies/grill.md` and the section that documents the subject the skill passes to `commit-task.sh`.

Required changes:

1. The subject the skill emits MUST be `docs(<thematic-scope>): <thematic-description>` — never `grill <slug>`, never includes the slug, never includes the word `grill` as a token. Document an explicit example with placeholder scope drawn from the task topic (e.g. `docs(commits): registrar decisões sobre filosofia de commit bodies`).
2. The body template MUST be replaced with the new format: 0 to 3 bullets max, each bullet is prose explaining WHY a decision was made, never a filename, never an H2 heading. Include a concrete example body of 2-3 bullets.
3. Explicitly forbid in skill prose: H2 sections (`## Outcome`, `## Decisions`, `## Files touched`, `## Wave summary`), bulleted file lists, PASS/PASS/PASS lists, `Spec-Task:` / `Spec-Stage:` trailers, slug-in-scope, stage-name-in-subject.
4. Update the example `commit-task.sh` invocation to use `--stage grill --subject "..."` and either `--body "..."` or the `.commit-bodies/grill.md` file path.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'Spec-Task|Spec-Stage|Spec-Plan-Task' plugins/engineering/skills/hspec-grill/SKILL.md` returns zero matches.]]>
    - <![CDATA[`grep -nE '^## Outcome|^## Files touched|^## Wave summary|^## Decisions' plugins/engineering/skills/hspec-grill/SKILL.md` returns zero matches inside any commit-body template block (manual confirmation: those H2s only appear in skill body prose if at all, never in a template fence).]]>
    - <![CDATA[`grep -n -- '--stage grill' plugins/engineering/skills/hspec-grill/SKILL.md` shows the new invocation example.]]>
    - <![CDATA[`grep -n 'grill 2026-' plugins/engineering/skills/hspec-grill/SKILL.md` returns zero matches (no slug+stage example survives).]]>
    - <![CDATA[The SKILL.md contains an explicit "Forbidden" or "Anti-patterns" list mentioning H2 sections and trailers.]]>
  </verification_criteria>
</task>

<task id="T-06">
  <name>Migrate hspec-create-plan SKILL.md body template to the 0-3 bullet format</name>
  <description><![CDATA[
Same migration as T-05 applied to `plugins/engineering/skills/hspec-create-plan/SKILL.md`.

Required changes:

1. Subject form: `docs(<thematic-scope>): <thematic-description>` (never `plan <slug>`, never includes the slug, never includes the standalone word `plan` as the operation).
2. Body template: 0-3 bullets, prose-only, no H2 sections, no file lists.
3. Explicit forbidden list mirroring T-05.
4. Updated invocation example with `--stage plan --subject "..."` and body source via `.commit-bodies/plan.md` or `--body`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'Spec-Task|Spec-Stage|Spec-Plan-Task' plugins/engineering/skills/hspec-create-plan/SKILL.md` returns zero matches.]]>
    - <![CDATA[`grep -n -- '--stage plan' plugins/engineering/skills/hspec-create-plan/SKILL.md` shows the new invocation example.]]>
    - <![CDATA[The SKILL.md contains an explicit Forbidden/Anti-patterns list mentioning H2 sections and trailers.]]>
    - <![CDATA[`grep -nE '^## (Outcome|Files touched|Wave summary)' plugins/engineering/skills/hspec-create-plan/SKILL.md` does not appear inside any commit-body template fence.]]>
  </verification_criteria>
</task>

<task id="T-07">
  <name>Migrate hspec-audit SKILL.md body template to the 0-3 bullet format</name>
  <description><![CDATA[
Same migration as T-05 applied to `plugins/engineering/skills/hspec-audit/SKILL.md`.

Required changes:

1. Subject form: `docs(<thematic-scope>): <thematic-description>` derived from the audit verdict subject matter — never `audit <slug>`.
2. Body template: 0-3 bullets, prose-only. Audit verdicts that previously rendered as `## Verdict` + `## Findings` + `## Recommendations` collapse to 1-3 bullets of the form "verdict X because Y" / "blocker Z" / "follow-up W".
3. Explicit forbidden list mirroring T-05.
4. Updated invocation example with `--stage audit --subject "..."`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'Spec-Task|Spec-Stage|Spec-Plan-Task' plugins/engineering/skills/hspec-audit/SKILL.md` returns zero matches.]]>
    - <![CDATA[`grep -n -- '--stage audit' plugins/engineering/skills/hspec-audit/SKILL.md` shows the new invocation example.]]>
    - <![CDATA[The SKILL.md contains an explicit Forbidden/Anti-patterns list mentioning H2 sections and trailers.]]>
  </verification_criteria>
</task>

<task id="T-08">
  <name>Migrate hspec-implement-plan SKILL.md body template to the 0-3 bullet format</name>
  <description><![CDATA[
Same migration as T-05 applied to `plugins/engineering/skills/hspec-implement-plan/SKILL.md`.

Required changes:

1. Subject form: `<type>(<thematic-scope>): <thematic-description>` where type is whatever Conventional Commits type best matches the wave content (feat, fix, refactor, test, docs, chore). NEVER includes the slug, NEVER includes the standalone word `implement` or `implement-plan`.
2. Body template: 0-3 bullets, prose-only. Anything resembling a "Wave summary" block, a PASS/FAIL list, or a touched-files list MUST be removed. Replace with 1-3 bullets explaining WHY the change matters.
3. Explicit forbidden list mirroring T-05, with special emphasis on dropping `## Wave summary` and `## Files touched`.
4. Updated invocation example with `--stage implement-plan --subject "..."` (or `--stage implement` if that variant exists).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'Spec-Task|Spec-Stage|Spec-Plan-Task' plugins/engineering/skills/hspec-implement-plan/SKILL.md` returns zero matches.]]>
    - <![CDATA[`grep -nE '## Wave summary|## Files touched' plugins/engineering/skills/hspec-implement-plan/SKILL.md` does not appear inside any commit-body template fence.]]>
    - <![CDATA[`grep -nE -- '--stage implement(-plan)?' plugins/engineering/skills/hspec-implement-plan/SKILL.md` shows the new invocation example.]]>
    - <![CDATA[The SKILL.md contains an explicit Forbidden/Anti-patterns list mentioning H2 sections and trailers.]]>
  </verification_criteria>
</task>

<task id="T-09">
  <name>Cross-cutting sweep: purge residual Spec-* and slug-in-scope references across plugins/engineering</name>
  <description><![CDATA[
After T-01..T-08 land, do a repository-wide sweep to make sure no orphan reference to the old enforcement contract survives in `plugins/engineering/`.

Concrete actions:

1. Search for `Spec-Task`, `Spec-Stage`, `Spec-Plan-Task` across `plugins/engineering/` and remove or rewrite each occurrence (skills, scripts, docs, ADRs). Any historical mention that must be kept (e.g. CHANGELOG entry recording the removal) is allowed but should be explicitly flagged as historical.
2. Search for the legacy invocation pattern `commit-task.sh.*-m ` and `commit-task.sh.*--no-task` and replace with the new structured form.
3. Search for any remaining template that builds a subject like `"<stage> <slug>"` and rewrite to the thematic form.
4. Do NOT touch `.hspec/tasks/**` — past task artifacts are historical record and out of scope (FINDINGS section 2).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/hspec_common.sh
    - plugins/engineering/skills/hspec-grill/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/scripts/commit-task.sh
  </files_to_touch>
  <depends_on>T-05,T-06,T-07,T-08</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -rnE 'Spec-Task|Spec-Stage|Spec-Plan-Task' plugins/engineering/` returns zero matches OR only matches inside files explicitly marked as historical changelog entries (manual inspection confirms intent).]]>
    - <![CDATA[`grep -rnE 'commit-task\.sh[^\n]*(-m |--no-task)' plugins/engineering/` returns zero matches.]]>
    - <![CDATA[`grep -rnE '"(grill|plan|audit|implement-plan|implement|debrief) [0-9]{4}-' plugins/engineering/` returns zero matches (no `<stage> <slug>` subject templates survive).]]>
    - <![CDATA[The `.hspec/tasks/` tree was not modified by this task (`git diff --name-only HEAD -- '.hspec/tasks/' | wc -l` returns 0 for this commit's scope, excluding the current task's own artifacts).]]>
  </verification_criteria>
  <notes><![CDATA[Final-pass cleanup. Depends on the four skill migrations so it can verify the global invariant after each skill has been individually updated.]]></notes>
</task>
