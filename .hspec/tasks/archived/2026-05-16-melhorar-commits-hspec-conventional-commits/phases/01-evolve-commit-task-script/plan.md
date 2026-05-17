---
plan_id: 2026-05-16-melhorar-commits-hspec-conventional-commits/phase-01
task_slug: 2026-05-16-melhorar-commits-hspec-conventional-commits
mode: multi-phase
phase: 01-evolve-commit-task-script
generated: 2026-05-16
iteration: 2
---

# PLAN: Phase 01 — Evolve commit-task.sh + helpers + tests

## Summary

This phase rebuilds `commit-task.sh` around structured flags (`--stage`, `--type`, `--subject`, `--body-file`, `--plan-task`, optional `--no-task`), adds Conventional Commits validation, injects `Spec-*` trailers, and keeps legacy `-m`/`-F` for non-hspec commits. It also creates `assert-clean-tree.sh`, factors shared logic into `lib/hspec_commit.sh`, and adds tests. Phase 02 (wiring skills) is out of scope.

Note: the exact body-content templates per stage (FINDINGS section 3, bullet 1 — "conteúdo exato do body por etapa") are explicitly deferred to phase 02, where skills are migrated and each stage's `.commit-bodies/<step>.md` template will be authored alongside its caller. Phase 01 only enforces that a body file is required for body-bearing stages and that it is read verbatim into the commit message; it does not prescribe the body's prose shape.

## Tasks

<task id="T-01">
  <name>Add shared commit helpers in lib/hspec_commit.sh</name>
  <description><![CDATA[
Create a new sourceable library at plugins/engineering/scripts/lib/hspec_commit.sh that exposes the pure helper functions used by commit-task.sh. Functions to expose:

- hspec_valid_types — echoes the canonical set: feat fix chore docs refactor test perf build ci style revert (decision #2 universe plus build|ci|style|revert per planner confirmation).
- hspec_stage_default_type <stage> — maps stages to default types per decisions #2 and #7: grill|create-plan|audit -> docs; new-task|archive|update-ticket -> chore; implement-plan -> empty (caller must pass --type). Stage enum exactly: new-task, grill, create-plan, implement-plan, audit, archive, update-ticket.
- hspec_stage_requires_body <stage> — returns 0 if body required (grill, create-plan, implement-plan, audit, update-ticket), 1 otherwise (new-task, archive) per decision #3.
- hspec_build_subject <type> <slug> <subject_text> — echoes the final subject line in the form type(slug): subject_text.
- hspec_build_trailers <slug> <stage> [plan_task] — echoes a trailer block (one trailer per line) with Spec-Task, Spec-Stage, and optionally Spec-Plan-Task (decision #3).
- hspec_validate_subject <subject_line> — returns 0 if length is 1..100 (no warning), 10 to signal soft-warn range (>100, <=200), 11 if >200 (hard fail), 12 if ends with a period (decision #11). The caller decides how to react.
- hspec_pedagogical_error <code> <context> — writes a pt-BR stderr block listing the problem, the corrected commit-task.sh invocation, and the explicit reminder NAO use git commit direto, re-invoque commit-task.sh com a correcao (decision #6).

The library MUST be sourceable without side effects (no top-level commands that mutate state). Reuse die from hspec_common.sh where useful.
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/lib/hspec_commit.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- File plugins/engineering/scripts/lib/hspec_commit.sh exists and is sourceable (bash -n exits 0).
- `grep -q '^hspec_valid_types' plugins/engineering/scripts/lib/hspec_commit.sh` succeeds.
- `grep -q '^hspec_stage_default_type' plugins/engineering/scripts/lib/hspec_commit.sh` succeeds.
- `grep -q '^hspec_stage_requires_body' plugins/engineering/scripts/lib/hspec_commit.sh` succeeds.
- `grep -q '^hspec_build_subject' plugins/engineering/scripts/lib/hspec_commit.sh` succeeds.
- `grep -q '^hspec_build_trailers' plugins/engineering/scripts/lib/hspec_commit.sh` succeeds.
- `grep -q '^hspec_validate_subject' plugins/engineering/scripts/lib/hspec_commit.sh` succeeds.
- `grep -q '^hspec_pedagogical_error' plugins/engineering/scripts/lib/hspec_commit.sh` succeeds.
- Sourcing the file in a fresh shell does not invoke git or produce output.
  </verification_criteria>
  <notes><![CDATA[Decisions #2, #3, #6, #7, #11 are all anchored here. Keep the file pure; commit-task.sh is the only orchestrator.]]></notes>
</task>

<task id="T-02">
  <name>Evolve commit-task.sh with structured flags and Conventional Commits</name>
  <description><![CDATA[
Rewrite plugins/engineering/scripts/commit-task.sh to support two coexisting modes:

1. Structured hspec mode (new, primary):
   commit-task.sh --stage=<stage> [--type=<type>] --subject=<text> --body-file=<path> [--plan-task=T-XX]
   - Resolves slug from .hspec/state.json active_task (existing behavior).
   - If --type omitted, derives from stage via hspec_stage_default_type. If stage is implement-plan and no --type provided, exit 2 with pedagogical pt-BR stderr.
   - Validates --type against hspec_valid_types; reject unknown with pedagogical error.
   - Builds final subject via hspec_build_subject; rejects trailing period (decision #11); enforces hard cap 200; warns on stderr but continues if subject between 101 and 200.
   - If hspec_stage_requires_body returns true and --body-file missing or empty, exit with pedagogical error pointing at .hspec/tasks/<slug>/.commit-bodies/<step>.md.
   - Reads body from --body-file, appends a blank line and the trailer block emitted by hspec_build_trailers (Spec-Task, Spec-Stage, Spec-Plan-Task when applicable).
   - Composes final commit message (subject + blank + body + blank + trailers when body present; subject + blank + trailers otherwise) and runs git commit -F <tmpfile>.
   - After git commit succeeds, runs git status --porcelain; if non-empty, writes pedagogical pt-BR warning to stderr listing pending files and reminding agent to re-stage and re-invoke commit-task.sh (decision #10 part C). Still exits 0 (commit succeeded), but the message is loud.

2. Legacy mode (preserved, narrowed):
   commit-task.sh -m "<msg>" | -F <file> [--no-task]
   - Without --no-task and with an active task: keep behavior of prepending [hspec/<slug>] for backward compatibility ONLY within already-running flows (will be removed when phase 02 completes migration of skills). Document with stderr warning DEPRECATED: legacy mode; use --stage=... whenever possible.
   - With --no-task: skip slug resolution entirely; pass the message through raw (for hotfix/admin commits outside hspec flow). State file is not required in this mode.

Forbidden flags preserved: --amend, --no-verify, --no-gpg-sign, -c. Stage enum (exact): new-task, grill, create-plan, implement-plan, audit, archive, update-ticket. Source lib/hspec_common.sh and lib/hspec_commit.sh. Exit codes preserved (2 usage, 4 no .hspec, 5 state missing, 6 no active task, 9 mismatched legacy slug); add 20 for invalid type, 21 for invalid subject (length/period), 22 for missing required body, 23 for unknown stage.
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/commit-task.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
- `bash -n plugins/engineering/scripts/commit-task.sh` exits 0.
- `grep -q -- '--stage' plugins/engineering/scripts/commit-task.sh` succeeds.
- `grep -q -- '--body-file' plugins/engineering/scripts/commit-task.sh` succeeds.
- `grep -q -- '--plan-task' plugins/engineering/scripts/commit-task.sh` succeeds.
- `grep -q -- '--no-task' plugins/engineering/scripts/commit-task.sh` succeeds.
- `grep -q 'Spec-Task' plugins/engineering/scripts/commit-task.sh` succeeds.
- `grep -q 'lib/hspec_commit.sh' plugins/engineering/scripts/commit-task.sh` succeeds.
- Running with no args prints pt-BR usage to stderr and exits 2.
- Running `commit-task.sh --stage=grill --subject="x" --body-file=/dev/null` inside a repo with active_task=demo produces a commit whose subject is `docs(demo): x` and whose body ends with trailers `Spec-Task: demo` and `Spec-Stage: grill`.
  </verification_criteria>
  <notes><![CDATA[Decisions #1, #2, #3, #6, #7, #9, #10C, #11 all converge here. Legacy mode is the cliff-edge fallback per decision #9 and only survives because phase 02 has not migrated skills yet.]]></notes>
</task>

<task id="T-03">
  <name>Create assert-clean-tree.sh helper</name>
  <description><![CDATA[
Create plugins/engineering/scripts/assert-clean-tree.sh. Behavior:

- Must be executable (chmod +x).
- Verifies we are inside a git work tree (else exit 7, message pt-BR).
- Runs git status --porcelain.
- If output empty: exit 0 silently.
- If non-empty: write to stderr a pt-BR pedagogical block that:
  (a) explains a etapa hspec nao pode terminar com working tree sujo;
  (b) lists each pending file (one per line, indented);
  (c) instructs explicitly: rode commit-task.sh --stage=<stage> com --body-file apontando para .hspec/tasks/<slug>/.commit-bodies/<step>.md; NAO use git add + git commit direto;
  (d) exits 30.

No flags required. Source lib/hspec_common.sh for die helper if useful. The script does NOT commit anything itself (decision #6 keeps mechanical scripts orthogonal).
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/assert-clean-tree.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- File plugins/engineering/scripts/assert-clean-tree.sh exists and is executable (`test -x` succeeds).
- `bash -n plugins/engineering/scripts/assert-clean-tree.sh` exits 0.
- In a clean git repo, the script exits 0 with no stdout/stderr.
- In a repo with an untracked file, the script exits 30 and stderr contains the substring `commit-task.sh --stage=`.
- Stderr in the dirty case contains the substring `NAO use git add` or `NÃO use git add`.
  </verification_criteria>
  <notes><![CDATA[Decision #10 part A. The stage placeholder in the stderr message is literal text the agent must replace; the script does not know which stage invoked it.]]></notes>
</task>

<task id="T-04">
  <name>Extend test_commit_task.sh with structured-mode coverage</name>
  <description><![CDATA[
Add new cases to plugins/engineering/scripts/tests/test_commit_task.sh covering the structured API. Existing legacy cases (1 through 8) MUST continue to pass. New cases to append:

- Case 9: --stage=grill --subject="add findings" --body-file=BODY produces subject `docs(<slug>): add findings` and the commit body contains `Spec-Task: <slug>` and `Spec-Stage: grill` trailers.
- Case 10: --stage=implement-plan --type=feat --subject="x" --body-file=BODY --plan-task=T-03 produces subject `feat(<slug>): x` and trailer `Spec-Plan-Task: T-03`.
- Case 11: --stage=implement-plan WITHOUT --type exits non-zero (code 2 or 23) and stderr contains pt-BR text mentioning `--type` and the corrected commit-task.sh invocation.
- Case 12: --stage=grill without --body-file exits non-zero (code 22) and stderr mentions `.commit-bodies` path.
- Case 13: --stage=grill --subject="ends with period." exits with code 21 (or 2) and stderr mentions ponto final.
- Case 14: --type=bogus rejected with code 20 (or 2) and stderr lists valid types.
- Case 15: --stage=unknown rejected with code 23 (or 2) and stderr lists valid stages.
- Case 16: --no-task -m "raw subject" commits the literal subject (no [hspec/...] prefix, no Spec-* trailer) and exits 0 even if .hspec/state.json is missing.
- Case 17: structured commit that leaves an unstaged extra file emits stderr warning containing `status --porcelain` or `pendentes` after the commit; commit still exits 0.

Each case follows the existing setup_repo pattern. Pass/fail counters and the final summary line must continue to work.
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/tests/test_commit_task.sh
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
- `bash plugins/engineering/scripts/tests/test_commit_task.sh` exits 0.
- The output contains the literal strings `Case 9`, `Case 10`, `Case 11`, `Case 12`, `Case 13`, `Case 14`, `Case 15`, `Case 16`, `Case 17`.
- The final summary line still matches the pattern `Total: N | PASS: N | FAIL: 0`.
- `grep -c '^echo "Case ' plugins/engineering/scripts/tests/test_commit_task.sh` returns at least 17.
  </verification_criteria>
  <notes><![CDATA[Existing legacy cases 1-8 are preserved verbatim because phase 02 has not yet retired legacy mode.]]></notes>
</task>

<task id="T-05">
  <name>Create test_assert_clean_tree.sh</name>
  <description><![CDATA[
New test harness plugins/engineering/scripts/tests/test_assert_clean_tree.sh covering assert-clean-tree.sh. Cases:

- Case 1: clean repo (no changes) -> exit 0, no stderr.
- Case 2: repo with an untracked file -> exit 30, stderr contains `commit-task.sh --stage=` and the file name.
- Case 3: repo with a modified-but-staged file -> exit 30 (porcelain non-empty), stderr lists the file.
- Case 4: not inside a git repo -> exit 7, stderr pt-BR mentions `repositorio` or `repositório`.

Follow the same pass/fail counter and final summary line conventions as the other test scripts.
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/tests/test_assert_clean_tree.sh
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
- File plugins/engineering/scripts/tests/test_assert_clean_tree.sh exists and is executable.
- `bash plugins/engineering/scripts/tests/test_assert_clean_tree.sh` exits 0.
- Output contains `Case 1`, `Case 2`, `Case 3`, `Case 4`.
- Final summary line matches `Total: N | PASS: N | FAIL: 0`.
  </verification_criteria>
  <notes><![CDATA[Mirrors style of test_commit_task.sh; uses mktemp -d sandboxes.]]></notes>
</task>

<task id="T-06">
  <name>Add unit tests for lib/hspec_commit.sh helpers</name>
  <description><![CDATA[
New harness plugins/engineering/scripts/tests/test_hspec_commit_lib.sh that sources lib/hspec_commit.sh and asserts pure-function behavior, isolated from commit-task.sh. Cases:

- hspec_valid_types output contains feat, fix, chore, docs, refactor, test, perf, build, ci, style, revert (one assertion per token).
- hspec_stage_default_type grill -> docs.
- hspec_stage_default_type new-task -> chore.
- hspec_stage_default_type implement-plan -> empty string.
- hspec_stage_requires_body grill -> exit 0; hspec_stage_requires_body new-task -> exit non-zero; hspec_stage_requires_body archive -> non-zero; hspec_stage_requires_body implement-plan -> 0.
- hspec_build_subject feat my-slug "add x" -> `feat(my-slug): add x`.
- hspec_build_trailers my-slug grill -> output contains `Spec-Task: my-slug` and `Spec-Stage: grill` and no Spec-Plan-Task.
- hspec_build_trailers my-slug implement-plan T-03 -> output contains all three trailers including `Spec-Plan-Task: T-03`.
- hspec_validate_subject for a 50-char string -> exit 0.
- hspec_validate_subject for a 250-char string -> exit 11.
- hspec_validate_subject for `ends with period.` -> exit 12.

Same pass/fail conventions as siblings.
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/tests/test_hspec_commit_lib.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
- File exists and is executable.
- `bash plugins/engineering/scripts/tests/test_hspec_commit_lib.sh` exits 0.
- Final summary line matches `Total: N | PASS: N | FAIL: 0`.
- `grep -q hspec_build_subject plugins/engineering/scripts/tests/test_hspec_commit_lib.sh` succeeds.
- `grep -q hspec_build_trailers plugins/engineering/scripts/tests/test_hspec_commit_lib.sh` succeeds.
  </verification_criteria>
  <notes><![CDATA[Sourcing the lib must not require an .hspec/ directory; this is what guarantees the lib is pure (decision-supporting check, no specific decision id).]]></notes>
</task>
