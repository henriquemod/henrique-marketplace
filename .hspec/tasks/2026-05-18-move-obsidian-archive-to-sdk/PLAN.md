---
plan_id: 2026-05-18-move-obsidian-archive-to-sdk
task_slug: 2026-05-18-move-obsidian-archive-to-sdk
mode: single-plan
generated: 2026-05-18
iteration: 1
---

# PLAN: Move Obsidian archive to SDK

## Summary

Replace the fragile `archive_transpile.py` PreToolUse hook and the raw `git mv`
call in `hspec-audit` with a single explicit SDK command:
`hspec archive task [--local] [--force | --suffix=ts] [--no-commit] [<slug>]`.
The SDK is vault-first by default, errors hard when `SPEC_OBSIDIAN_VAULT` is
absent, applies a deny-list to both vault and local destinations via symmetric
filtered copytrees, rolls back populated destinations on mid-failure, and
chains `hspec commit run --stage archive` to land a clean working tree on the
standalone path. Hook, legacy script, and both skill call-sites are migrated
in this same task; the three shell tests covering the hook are rewritten
against the SDK contract. Module placement is locked: Python implementation
lives at `plugins/engineering/scripts/archive_impl.py`, the relocated helpers
at `plugins/engineering/scripts/lib/vault_paths.py`, and the Bash dispatcher
wrapper at `plugins/engineering/lib/cmd-archive.sh` (mirrors `cmd-vault.sh`).

## Tasks

<task id="T-01">
  <name>Promote _vault_paths.py to scripts/lib/vault_paths.py</name>
  <description><![CDATA[
Move the existing helper module from plugins/engineering/hooks/_vault_paths.py
to plugins/engineering/scripts/lib/vault_paths.py, dropping the leading
underscore (per decision #13). Preserve the public surface (detect_owner_repo,
vault_task_dst, env handling). Do NOT add new callers in this task — only
relocate and adjust any internal imports. The hook still references it
transiently during this task (T-02 introduces the new caller); since T-05
deletes the hook outright, no shim back-import is required as long as T-01,
T-02, T-05 land in the same wave-ordered set.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/vault_paths.py
    - plugins/engineering/hooks/_vault_paths.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - File plugins/engineering/scripts/lib/vault_paths.py exists and exposes detect_owner_repo and vault_task_dst (grep -q 'def detect_owner_repo' and grep -q 'def vault_task_dst' against the new path).
    - File plugins/engineering/hooks/_vault_paths.py no longer exists (test ! -e on that path).
    - python3 -c "import sys; sys.path.insert(0, 'plugins/engineering/scripts'); from lib import vault_paths; assert hasattr(vault_paths, 'detect_owner_repo') and hasattr(vault_paths, 'vault_task_dst')" exits 0.
  </verification_criteria>
  <notes><![CDATA[
Decision #13. Keep the module Python-stdlib-only (no new deps). This task is
a pure relocation; behaviour changes belong in T-02.
  ]]></notes>
</task>

<task id="T-02">
  <name>Implement scripts/archive_impl.py SDK module</name>
  <description><![CDATA[
Create plugins/engineering/scripts/archive_impl.py implementing the
"hspec archive task" subcommand end-to-end in Python (decisions #3, #4, #5,
#7, #8, #9, #10, #12, #15). Cannibalise the deny-list, copytree-with-ignore,
and env-handling logic from hooks/archive_transpile.py (which T-05 deletes).
Import vault_paths from scripts/lib/vault_paths.py (T-01).

CLI surface (argparse): positional optional <slug> (defaults to
active_task in .hspec/state.json); flags --local, --force, --suffix=ts
(mutually exclusive with --force), --no-commit.

Pipeline (default, vault-first):
  1. Validate: SRC=.hspec/tasks/<slug> exists; resolve SPEC_OBSIDIAN_VAULT
     (hard error en-US if unset and --local not passed); resolve vault
     destination via vault_paths; pre-check collisions on BOTH sides and
     resolve per --force / --suffix=ts; without either, exit non-zero with
     a canonical en-US message naming which side(s) collided.
  2. Filtered copytree SRC -> vault destination (deny-list applied).
  3. Filtered copytree SRC -> .hspec/tasks/archived/<slug>/ (deny-list applied).
  4. rm -rf SRC.
  5. Mutate .hspec/state.json clearing active_task (only if SRC slug matches
     the current active_task; otherwise leave state.json untouched).
  6. Unless --no-commit, exec "hspec commit run --stage archive".

Rollback contract (decision #4): track populated destinations in a list; on
any exception before step 4, rmtree each populated destination, then re-raise.
Steps 4 and 5 mutate local state; if step 4 succeeds but step 5 or 6 fails,
rollback is NOT attempted (SRC is gone) — surface the error with explicit
guidance. While SRC still exists, rollback is safe.

--local semantics (decision #7): completely skip vault validation, vault
copytree, and any vault rollback. --force / --suffix=ts still apply but only
to the local destination.

Deny-list (decision #8) — applied to BOTH sides:
  .commit-bodies/, .judge-cache/, PLAN-REVIEW-iter-*.md,
  feasibility-verdict-*.json, alignment-verdict-*.json, *.tmp, *.bak, *~

All script-emitted messages MUST be en-US (decision #15).

The module exposes a main(argv) entry point so the Bash wrapper can exec it
via python3 -m or via direct script invocation.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/archive_impl.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - File plugins/engineering/scripts/archive_impl.py exists and defines a main(argv) function (grep -q 'def main' on the file).
    - python3 plugins/engineering/scripts/archive_impl.py --help exits 0 and stdout mentions --local, --force, --suffix, --no-commit.
    - grep -q 'SPEC_OBSIDIAN_VAULT' plugins/engineering/scripts/archive_impl.py.
    - grep -q '.commit-bodies' plugins/engineering/scripts/archive_impl.py and grep -q '.judge-cache' plugins/engineering/scripts/archive_impl.py and grep -q 'PLAN-REVIEW-iter' plugins/engineering/scripts/archive_impl.py.
    - grep -q 'hspec commit run --stage archive' plugins/engineering/scripts/archive_impl.py.
    - Module imports vault_paths from scripts.lib (grep -E 'from lib(\.| import )vault_paths|import vault_paths' plugins/engineering/scripts/archive_impl.py).
    - All user-facing message strings inside the module are en-US (manual inspection prompt: open the file, confirm zero pt-BR strings).
  </verification_criteria>
  <notes><![CDATA[
Decisions #3, #4, #5, #7, #8, #9, #10, #12, #15. The "in same wave" rule with
T-05 (hook deletion) means archive_transpile.py may still exist on disk while
this task runs — copy what you need before T-05 lands. Use shutil.copytree
with an ignore= callable for the deny-list filter.
  ]]></notes>
</task>

<task id="T-03">
  <name>Add lib/cmd-archive.sh Bash wrapper</name>
  <description><![CDATA[
Create plugins/engineering/lib/cmd-archive.sh as a thin Bash dispatcher that
forwards "hspec archive task ..." invocations to scripts/archive_impl.py.
Structure mirrors lib/cmd-vault.sh: a case on $1 for the subcommand (only
"task" is implemented this phase per FINDINGS §Scope Out), with usage text
for unknown subcommands. Pass --local, --force, --suffix=ts, --no-commit, and
the optional positional <slug> through unchanged. The wrapper resolves the
absolute path to archive_impl.py relative to the plugin root and execs
python3 against it.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-archive.sh
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - File plugins/engineering/lib/cmd-archive.sh exists and is executable-readable (test -f on the path).
    - grep -q 'archive_impl.py' plugins/engineering/lib/cmd-archive.sh.
    - grep -q 'task)' plugins/engineering/lib/cmd-archive.sh (case branch for the only subcommand shipping in this task).
    - Shape mirrors cmd-vault.sh: diff-style sanity check shows both files share the same case/dispatch skeleton (manual diff inspection prompt).
  </verification_criteria>
  <notes><![CDATA[
Decision #3. Keep this wrapper minimal: it is glue, not logic. All branching
beyond the subcommand name lives in Python.
  ]]></notes>
</task>

<task id="T-04">
  <name>Register archive namespace in bin/hspec dispatcher</name>
  <description><![CDATA[
Extend the dispatcher at plugins/engineering/bin/hspec so "hspec archive ..."
routes to lib/cmd-archive.sh. Add "archive" to the HSPEC_NAMESPACES array
(currently state commit decision plan research vault tree, per FINDINGS) and
update the usage block / help text to list the new namespace. Follow the
exact pattern used for the other namespaces — no new dispatch idioms.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/bin/hspec
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - grep -q 'archive' plugins/engineering/bin/hspec inside the HSPEC_NAMESPACES declaration line.
    - bash plugins/engineering/bin/hspec --help (or equivalent) prints "archive" among the namespaces.
    - bash plugins/engineering/bin/hspec archive task --help exits 0 and shows the argparse usage from archive_impl.py.
  </verification_criteria>
</task>

<task id="T-05">
  <name>Delete archive_transpile hook and its registration</name>
  <description><![CDATA[
Delete plugins/engineering/hooks/archive_transpile.py outright (decision #2).
Remove its PreToolUse/Bash entry from plugins/engineering/hooks/hooks.json.
If hooks.json becomes empty (no remaining hook registrations), reduce it to a
minimal valid empty-hooks JSON document (do NOT delete the file — the loader
may require its presence). Update plugins/engineering/hooks/README.md to
remove the "Hook coverage" / "Contrato vivo" section describing the archive
transpile hook; do not introduce dead references to archive logic.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/hooks/archive_transpile.py
    - plugins/engineering/hooks/hooks.json
    - plugins/engineering/hooks/README.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - test ! -e plugins/engineering/hooks/archive_transpile.py.
    - grep -L 'archive_transpile' plugins/engineering/hooks/hooks.json (no occurrences).
    - grep -L 'archive_transpile' plugins/engineering/hooks/README.md (no occurrences).
    - plugins/engineering/hooks/hooks.json parses as valid JSON (python3 -c "import json; json.load(open('plugins/engineering/hooks/hooks.json'))" exits 0).
  </verification_criteria>
  <notes><![CDATA[
Decision #2. Hard delete; no shim, no regression marker.
  ]]></notes>
</task>

<task id="T-06">
  <name>Delete scripts/archive-task.sh</name>
  <description><![CDATA[
Delete plugins/engineering/scripts/archive-task.sh outright (decision #14).
Both known call-sites (skill hspec-archive in T-07 and skill hspec-audit in
T-08) are migrated to the SDK in the same plan, so no shim is needed.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/archive-task.sh
  </files_to_touch>
  <depends_on>T-07,T-08</depends_on>
  <verification_criteria>
    - test ! -e plugins/engineering/scripts/archive-task.sh.
    - grep -RL 'archive-task.sh' plugins/engineering/ (no remaining references after T-07 and T-08 land).
  </verification_criteria>
  <notes><![CDATA[
Decision #14. Sequenced after T-07/T-08 so the script is removed only once
both call-sites have been rewritten.
  ]]></notes>
</task>

<task id="T-07">
  <name>Rewrite hspec-archive skill to call hspec archive task</name>
  <description><![CDATA[
Rewrite plugins/engineering/commands/hspec-archive.md so the standalone path
invokes "hspec archive task [--local] [--force | --suffix=ts] [<slug>]"
directly (decisions #3, #11) instead of the deleted archive-task.sh.
Specifically:
  - Replace the "Step 2 — Invocar archive-task.sh" block with a step that
    invokes the SDK command. Surface en-US SDK errors to the user translated
    to pt-BR (per decision #15 / LANGUAGE-POLICY).
  - Remove (or replace) the "Sem commit terminal no caminho standalone"
    paragraph in Notes: the SDK now closes with hspec commit run --stage
    archive by default, so the standalone path leaves a clean working tree
    (decision #10). The new prose MUST state explicitly that the terminal
    commit is owned by the SDK.
  - Skill keeps owning AskUserQuestion interactions; SDK stays non-interactive
    (FINDINGS §Scope Out).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-archive.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - grep -q 'hspec archive task' plugins/engineering/commands/hspec-archive.md.
    - grep -L 'archive-task.sh' plugins/engineering/commands/hspec-archive.md (no occurrences).
    - grep -L 'Sem commit terminal no caminho standalone' plugins/engineering/commands/hspec-archive.md (the legacy paragraph is gone).
    - grep -q -E 'commit terminal|hspec commit run --stage archive' plugins/engineering/commands/hspec-archive.md (the new contract is documented).
  </verification_criteria>
  <notes><![CDATA[
Decisions #10, #11, #15. Translation pt-BR happens at the skill boundary.
  ]]></notes>
</task>

<task id="T-08">
  <name>Update hspec-audit skill to call SDK with --no-commit</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-audit/SKILL.md so the integrated
archive step calls "hspec archive task --no-commit ${SLUG}" instead of the
raw "git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}" (decisions
#11, #12). The replacement must preserve D2/D3 invariants of task
2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au: per-task
state.json must remain explicitly staged, and the working tree must be clean
at the end of audit. Concretely: the SDK with --no-commit leaves
archived/<slug>/, the removed SRC, and the mutated .hspec/state.json on
disk; the audit's existing stage-aware commit pipeline (audit/debrief/archive
stages) then absorbs them via its current "hspec commit run --stage archive"
call. Make the smallest viable edit — do not restructure the audit pipeline.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - grep -q 'hspec archive task --no-commit' plugins/engineering/skills/hspec-audit/SKILL.md.
    - grep -L 'git mv .hspec/tasks/' plugins/engineering/skills/hspec-audit/SKILL.md (the raw git mv line is removed).
    - grep -q 'state.json' plugins/engineering/skills/hspec-audit/SKILL.md (the D2/D3 contract about state.json staging is still referenced).
    - Manual inspection prompt: the surrounding step ordering (audit / debrief / archive stages) is unchanged.
  </verification_criteria>
  <notes><![CDATA[
Decisions #11, #12. Honor D2/D3 from task 2026-05-17-evitar-state-json-sujo.
  ]]></notes>
</task>

<task id="T-09">
  <name>Rewrite the three hook tests against the SDK contract</name>
  <description><![CDATA[
Rewrite the three shell tests at
plugins/engineering/scripts/tests/test_archive_transpile_hook.sh,
test_archive_transpile_hook_negative.sh, and
test_archive_transpile_hook_local_fallback.sh (decision #6) so they invoke
"hspec archive task" via the dispatcher (or directly call
scripts/archive_impl.py) and assert against the new SDK contract instead of
the deleted hook. Reuse the existing vault-fake / repo-fake fixtures already
present in each test (the FINDINGS calls these out as expensive to rebuild).

Required scenario coverage (FINDINGS §Scope In):
  1. Happy path: SPEC_OBSIDIAN_VAULT set, no --local — both vault and local
     destinations populated, SRC removed, active_task cleared.
  2. Hard error: env unset and --local NOT passed — non-zero exit, SRC
     untouched, active_task preserved, neither destination populated.
  3. --local: env set OR unset — only local destination populated, vault
     untouched.
  4. Collision default: destination exists pre-run, no --force/--suffix — non-
     zero exit naming which side collided, SRC untouched.
  5. Collision with --force: overwrites colliding side(s).
  6. Collision with --suffix=ts: appends UTC timestamp to colliding side(s).
  7. Rollback on mid-failure: induce a failure between vault copy and local
     copy (or local copy and rm) while SRC still exists, assert that any
     populated destination is cleaned up and SRC remains intact.
  8. Deny-list applied to BOTH destinations: seed SRC with .commit-bodies/,
     .judge-cache/, a PLAN-REVIEW-iter-01.md, *.tmp/*.bak/*~ files; assert
     none appear under vault OR archived/<slug>/.

Tests should pass --no-commit (or stub the commit command) so they don't
depend on real git state. Rename files appropriately (e.g. drop the "_hook"
suffix) and update test_archive_task.sh if relevant; the existing
test_archive_task.sh may already cover legacy paths and SHOULD be reviewed —
do not duplicate scenarios.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_archive_transpile_hook.sh
    - plugins/engineering/scripts/tests/test_archive_transpile_hook_negative.sh
    - plugins/engineering/scripts/tests/test_archive_transpile_hook_local_fallback.sh
    - plugins/engineering/scripts/tests/test_archive_task.sh
  </files_to_touch>
  <depends_on>T-02,T-04</depends_on>
  <verification_criteria>
    - Each of the three converted test files invokes "hspec archive task" (or python3 scripts/archive_impl.py) at least once (grep -q on each file).
    - No test file in plugins/engineering/scripts/tests/ references the deleted archive_transpile hook (grep -L 'archive_transpile' across that directory).
    - Running each converted test exits 0 (bash plugins/engineering/scripts/tests/[NAME].sh).
    - Scenarios 1-8 above are each represented by at least one assertion across the test suite (manual inspection prompt).
  </verification_criteria>
  <notes><![CDATA[
Decisions #6, #8, #4, #5, #7. Reuse fixtures; rewrite assertions.
  ]]></notes>
</task>
