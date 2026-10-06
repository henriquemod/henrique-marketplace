# php-speed checks

Profile: light
Plan: `.specs/features/php-speed/plan.md`

57 checks in 5 slices · 3 one-way doors · 0 open

Proof commands, from the henrique-marketplace root unless a check says otherwise:

- php-speed unit proofs: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k <test name>`. Each runs `speed.py` as a subprocess in a throwaway git repo, as `test_ledger.py` does, with the PHPUnit runner, `check.py` and the scan replaced by stubs, so no container is needed.
- px-cover unit proofs: `python3 -m unittest discover -s plugins/px/px-cover/skills/px-cover/scripts -k <test name>`.
- Container proofs run from the px-torre-core root with `DEBLOAT_EXEC` and `PX_COVER_EXEC` set to `docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app`.

## Checks

### A squeezed file on a local branch · 16 files · 188 KB · ~47k

**C1** - `speed.py start tests/Unit/XTest.php` on a clean tree creates the branch `debloat/speed-x-test` from `HEAD`, switches to it, and records the start commit's sha in the run record (plan criterion 1)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_start_creates_kebab_branch_from_head`

**C2** - With one modified tracked file, `speed.py start` exits 3, prints that path, and `git branch --list 'debloat/*'` prints nothing (plan criterion 2)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_dirty_tree_exits_3_and_creates_no_branch`

**C3** - When `debloat/speed-x-test` exists and its run record holds one accepted and one rejected candidate, `speed.py start` switches to it, and the next candidate offered is the third. The two with an outcome are never offered again (plan criterion 3)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_existing_branch_resumes_with_untried_candidates`

**C4** - The baseline calls the runner 3 times with `--log-junit`. A test case timed 0.3, 0.1 and 0.2 s is recorded at 0.2 s, and each file records its test cases, test methods and line count (plan criterion 4)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_baseline_records_median_of_three_runs_and_file_counts`

**C5** - When a test case fails or errors in any one of the 3 baseline runs, `speed.py start` exits 4 and names that test. The working tree is unchanged, and the branch has no commit beyond the start commit (plan criterion 5)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_red_baseline_exits_4_and_edits_nothing`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_an_erroring_case_in_the_baseline_counts_as_red`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_one_red_run_of_three_counts_as_red`

**C6** - The path gate passes a candidate whose diff touches only the target file and a new `tests/Unit/NewTest.php`. It rejects with `outside_tests`, table-driven over 7 paths: `app/X.php`, `tests/TestCase.php`, `tests/Traits/T.php`, `tests/Helper.php`, `phpunit.xml`, `composer.json`, `.github/workflows/x.yml` (plan criteria 6 and 7)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_path_gate_rejects_every_path_outside_tests`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_path_gate_passes_the_target_and_a_new_test_file`

**C7** - Candidates given in shuffled order are tried in this order: `delete`, `fold`, `move`, `push_down`, `observers`, `fixture`, `sleep`, then `merge`. No `merge` candidate is offered while a speed candidate has no outcome (plan criteria 8 and 24)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_candidates_are_tried_in_lever_order`

**C8** - From scan facts, `speed.py` proposes four candidates on its own (plan criterion 8):
- `observers` for a class on `Tests\TestCase` without `DisableModelObserver`
- `fixture` for a property that `setUp` assigns and that more than half of the class's test methods never read. It is one candidate per class, not one per test
- `move` for a test with no database or HTTP fact in a class on a database base class
- `sleep` for a test that calls `sleep` or `usleep`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_scan_facts_yield_observers_fixture_move_and_sleep_candidates`

**C9** - `speed.py` refuses a candidate from the squeezer agent that names an unknown lever or no tests to remove or change, and prints the reason. It accepts `delete`, `fold` and `push_down` candidates from the agent (plan criterion 8)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_candidate_file_schema_refuses_unknown_lever_and_missing_fields`

**C10** - A candidate after which one test case of the touched files fails in any of the gate's runs is rejected with `red` (plan criterion 9)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_any_failing_case_rejects_red`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_an_erroring_case_rejects_red`

**C11** - Suppose the removed or changed tests kill mutants m1 and m2, and their replacements kill only m1. Then the lost kills are [m2], and the candidate is rejected with `lost_kill`, listing m2's mutator, file and line. If the replacements kill m1, m2 and m3, the lost kills are empty. Mutants match on file, mutator, line and diff hash, read from each side's `infection.json`. A mutant counts as killed when it is listed under `killed` or `errored`, as Infection's own score counts it. A mutant on a boot line of its file is never counted as lost (plan criteria 10 and 11)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_lost_kill_is_r_kills_minus_n_kills`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_no_lost_kill_when_replacements_kill_more`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_mutants_on_one_line_match_on_mutator_and_diff`

**C12** - The mutation gate makes two `check.py` calls:
- the removed-or-changed side gets a copy of the test file from the last accepted commit, and `--without` lists every method not in that set;
- the replacement side gets the current file, and `--without` lists every method that is neither a replacement nor a named destination.
(plan criterion 10)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_r_side_uses_old_file_and_n_side_current_file`

**C13** - A candidate that changes the body of `setUp`, the class's trait list or its base class puts every test method of the class on both sides of the mutation gate (plan criterion 10)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_setup_trait_or_base_change_puts_every_method_in_r`

**C14** - The sources the gate mutates are exactly the `app/` files where the removed or changed tests cover at least one line that an empty test on the same base class does not cover (the boot lines, measured once per base class). A clover fixture where the tests cover `app/A.php`, `app/B.php`, `app/C.php` and one `vendor/` file, and the boot clover covers every covered line of `app/C.php`, gives `app/A.php,app/B.php` (plan criterion 10; amended 2026-10-06: one pure-logic test on `Tests\TestCase` covers 370 `app/` files through Laravel's boot)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_mutated_sources_are_app_files_r_covers`

**C15** - The gate rejects with `mutation_inconclusive` when either side has any of these: an Infection error, a non-empty `timeouted` list, zero test cases run, or a left-out test credited with a kill. Table-driven over the 4 causes (plan criterion 12)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_inconclusive_mutation_rejects_each_cause`

**C16** - With before totals 10.0, 10.4 and 10.2 s, after totals 9.8, 9.9 and 9.95 s (median 9.9) pass. After totals 9.9, 10.0 and 10.1 s (median 10.0) are rejected with `not_faster`. Once a candidate is accepted, its after totals are the reference for the next one (plan criterion 13)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_speed_change_must_beat_lowest_before_run`

**C17** - An accepted fold of `test_a` and `test_b` makes one commit on `debloat/speed-x-test`. The commit holds every touched file, and its message is `test(debloat): fold test_a,test_b 10.2s -> 9.9s` (plan criterion 14)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_accepted_candidate_commits_with_lever_tests_and_seconds`

**C18** - After a rejected candidate, `git status --porcelain` is empty and `HEAD` is unchanged. The run record shows `rejected` with the reason and that gate's numbers (plan criterion 15)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_rejected_candidate_restores_files_and_records_reason`

**C19** - With three candidates that the stubs reject, accept and reject in turn, all three end with an outcome and the run exits 0 (plan criterion 16)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_rejection_does_not_end_the_run`

**C20** - With a bare remote configured as `origin`, a full stubbed run leaves every ref on the remote unchanged and leaves `main` at its start sha. Only `debloat/speed-x-test` gains commits (plan criterion 17)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_run_never_pushes_or_commits_elsewhere`

**C21** - Moving a test from `tests/Feature/A/XTest.php` (testsuite Feature) to `tests/Unit/XTest.php` (testsuite Unit) is rejected with `suite_changed`. Moving it to `tests/Feature/B/YTest.php` passes (plan criterion 18)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_move_to_another_testsuite_is_rejected`

**C22** - When the runner fails with the container-unreachable message, `speed.py` restores the touched files to the last accepted commit, exits 5 and prints that message. It records no outcome for the current candidate. `git status --porcelain` is empty afterwards, so the next start is not refused by C2 and tries that candidate again (sweep: dependency failure)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_unreachable_container_exits_5_without_an_outcome`

**C23** - A second `speed.py` command, run while another holds `storage/coverage/debloat/speed.lock`, exits 6 and prints `speed busy` (sweep: concurrency)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_second_command_on_a_locked_run_exits_6`

**C24** - Each gate prints one line per candidate with its lever, outcome, reason, and median seconds before and after. Before each Infection run it prints the number of source files it will mutate (sweep: observability)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_gate_prints_one_line_per_candidate`

**C25** - `check.py app/A.php,app/B.php tests/XTest.php` does three things. It writes a `phpunit.xml` with one source `<file>` per listed path. It writes an `infection.json5` whose source directories include the parent of each path. It runs Infection with `--filter=app/A.php,app/B.php` (Landing door: `check.py` takes several sources)
Proof: `python3 -m unittest discover -s plugins/px/px-cover/skills/px-cover/scripts -k test_comma_list_sources_reach_phpunit_and_infection`

**C26** - One source path behaves as before: the existing single-source proofs of `check.py` pass unchanged (Landing door: `check.py` takes several sources)
Proof: `python3 -m unittest discover -s plugins/px/px-cover/skills/px-cover/scripts -k test_clover_reads_only_the_target_file_with_the_container_root_stripped`
Proof: `python3 -m unittest discover -s plugins/px/px-cover/skills/px-cover/scripts -k test_removes_only_the_named_data_set_when_the_id_carries_one`
Proof: `python3 -m unittest discover -s plugins/px/px-cover/skills/px-cover/scripts -k test_one_source_reaches_phpunit_and_infection_as_before`

**C27** - In px-torre-core, `check.py app/PHP8/Helpers/BrazilianPhoneHelper.php,app/PHP8/Helpers/UtmParametersHelper.php tests/Unit/BrazilianPhoneHelperTest.php tests/Unit/Helpers/UtmParametersHelperTest.php` exits 0. Its `infection.json` holds mutants whose `originalFilePath` covers both helper files (Landing door: `check.py` takes several sources)
Proof: `PX_COVER_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 ~/Development/henrique-marketplace/plugins/px/px-cover/skills/px-cover/scripts/check.py app/PHP8/Helpers/BrazilianPhoneHelper.php,app/PHP8/Helpers/UtmParametersHelper.php tests/Unit/BrazilianPhoneHelperTest.php tests/Unit/Helpers/UtmParametersHelperTest.php --out storage/coverage/px-cover/two-sources`, then `jq -r '[.killed[],.escaped[],.uncovered[]] | map(.mutator.originalFilePath) | unique | length' storage/coverage/px-cover/two-sources/infection.json` prints 2

**C28** - In px-torre-core, `speed.py start tests/PHP8/Feature/CompanyFreight/CompanyFreightWaitingGrModalTest.php` exits 0 and creates `debloat/speed-company-freight-waiting-gr-modal-test`. Its run record holds 7 test methods, each with 3 timings. Afterwards, switch back and delete the branch (plan criteria 1 and 4)
Proof: `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 ~/Development/henrique-marketplace/plugins/debloat/skills/php-speed/scripts/speed.py start tests/PHP8/Feature/CompanyFreight/CompanyFreightWaitingGrModalTest.php`, then `git switch - && git branch -D debloat/speed-company-freight-waiting-gr-modal-test`

**C57** - In px-torre-core, `speed_gate_check.py` runs the gate for real on a shipped `move` candidate. The candidate moves `test_canonicaliza_telefone` out of `tests/Unit/BrazilianPhoneHelperTest.php` into a new `tests/Unit/BrazilianPhoneHelperCanonicalizeTest.php` on `PHPUnit\Framework\TestCase`. The script exits 0 when the gate ran Infection on both sides over `app/PHP8/Helpers/BrazilianPhoneHelper.php`, printed the lost kills and an outcome, and left the px-torre-core checkout on its starting branch with no `debloat/speed-*` branch left behind (plan criteria 9, 10, 13)
Proof: `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' PX_COVER_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 ~/Development/henrique-marketplace/plugins/debloat/skills/php-speed/scripts/speed_gate_check.py`

### Fold under a written exception · 6 files · 34 KB · ~9k

**C29** - A fold whose originals have different entry points is rejected with `fold_mixed_entry`. Examples: `GET /a` against `GET /b`, or a route against a public method. Two calls to the same path with different query strings count as one entry point (plan criterion 19)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_fold_with_different_entry_points_is_rejected`
Proof: `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 ~/Development/henrique-marketplace/plugins/debloat/skills/php-test/scripts/scan_check.py` (from the px-torre-core root: `GET /api/freights?status=1` reads as the entry point `GET /api/freights`)

**C30** - In a folded test, each assertion call must be either a `$this->assert*` call with its `$message` filled, or a response assertion with the same text in every original. Any other call is rejected with `fold_unlabelled`. That covers a `$this->assert*` call without a message, and a response assertion found in only some originals, such as `$response->assertJsonCount(1)` in one of them. Table-driven over those 2 cases (plan criterion 20)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_fold_assert_without_message_is_rejected`

**C31** - A fold is rejected with `fold_lost_assertion` when the folded test has fewer assertion calls than the originals have distinct ones. Calls with identical text count once (plan criterion 20)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_fold_with_fewer_assertions_is_rejected`

**C32** - In px-torre-core, `scan.php` reports these facts per test method on its fixture classes, and `scan_check.py` exits 0 with each named fact passing (plan criteria 8, 19, 20 and 27):
- `assert_calls`: each assertion's name, and whether its `$message` parameter is filled, found by reflection on `PHPUnit\Framework\Assert`
- `entry_points`: each HTTP call's verb and path without the query string, and each public method called on the class under test
- `setup_props`: the properties `setUp` assigns
- `reads_props`: the properties the method reads
- `sleeps`: whether it calls `sleep` or `usleep`
- `provider_keys`: whether every case of its provider has a string key

Proof: `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 ~/Development/henrique-marketplace/plugins/debloat/skills/php-test/scripts/scan_check.py`

**C33** - `speed.py record-verifier` refuses, naming the gap, a verifier file that has no row for an accepted change. It also refuses one with a `disagree` row on a fold change whose `quote` is empty (plan criteria 21 and 33)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_verifier_file_needs_a_row_per_accepted_change_and_a_quote_on_fold_disagree`

**C34** - `agents/speed-verifier.md` tells the verifier two things: for a fold, compare every assertion of the original tests with the folded test, and when one is missing, write `disagree` with that assertion quoted (plan criterion 21)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_verifier_agent_quotes_a_missing_fold_assertion`

**C35** - `plugins/debloat/skills/php-speed/references/levers.md` has one paragraph on the fold exception. It names `engineer:test-principles` rule 5, and it states four conditions: the same route or public method, fixtures that can exist together in one database state, a failure message on every assertion, and no lost kill (plan criterion 22)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_reference_states_the_fold_exception_with_its_conditions`

**C36** - `plugins/debloat/skills/php-test/references/verdicts.md` says that a folded test meeting those conditions is not a rule-5 finding (plan criterion 23)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_verdicts_says_a_folded_test_is_not_a_rule_5_finding`

### Fewer lines and tests after speed · 2 files · 64 KB · ~16k

**C37** - Two bodies whose 4-token shingles reach Jaccard 0.8 are grouped as near-copies; at 0.79 they are not. Variables become `$V`, strings `S` and numbers `N`, so bodies that differ only in those score 1.0 (plan criterion 24)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_near_copy_groups_at_jaccard_point_eight`
Proof: `DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 ~/Development/henrique-marketplace/plugins/debloat/skills/php-test/scripts/scan_check.py` (from the px-torre-core root: two bodies that differ only in a variable name and literals get equal `struct_tokens`)

**C38** - A merge that leaves the touched file with as many lines as before, or more, is rejected with `no_line_saving` (plan criterion 25)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_merge_without_fewer_lines_is_rejected`

**C39** - With before totals 10.0, 10.4 and 10.2 s, a merge whose after median is 10.5 s is rejected with `slower`. One whose after median is 10.3 s passes, because a merge does not have to beat the lowest earlier run (plan criterion 26)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_merge_may_not_be_slower_than_highest_before_run`

**C40** - A merge whose new provider has a case without a string key is rejected with `provider_unnamed` (plan criterion 27)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_provider_case_without_string_key_is_rejected`

**C41** - A delete is rejected with `no_destination` when any deleted assertion's destination is not an existing `path:line` inside a test method at the candidate's commit. An accepted delete keeps one destination per deleted assertion in the run record (plan criterion 28)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_delete_needs_an_existing_destination_per_assertion`

### Other scope forms · 2 files · 60 KB · ~15k

**C42** - With the scope `tests/Unit/XTest.php::test_b`, every candidate offered includes `test_b` in its removed or changed tests (plan criterion 29)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_method_scope_offers_only_candidates_touching_it`

**C43** - With the scope `tests/Unit/Group`, the branch is `debloat/speed-group`. The files are processed one at a time in path order, and each timing gate runs only the file the candidate touches (plan criterion 30)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_directory_scope_uses_one_branch_and_one_file_at_a_time`

**C44** - On branch `feat/x` with the scope `branch`, the branch is `debloat/speed-feat-x`. Every candidate offered removes or changes only methods whose lines the branch adds or changes against its merge base with `origin/main` (plan criterion 31)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_branch_scope_limits_candidates_to_changed_methods`

**C45** - The scopes `nonsense`, `repo` and the empty string each make `speed.py start` exit 2 and print the four forms: `<file>`, `<file>::<method>`, `<dir>`, `branch` (plan criterion 32)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_unknown_scope_exits_2_and_prints_four_forms`

### Report and independent check · 6 files · 86 KB · ~22k

**C46** - `SKILL.md` says to dispatch `debloat:speed-verifier` as a fresh agent once every candidate has an outcome. It says the verifier is never the `debloat:squeezer` agent that wrote the changes (plan criterion 33)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_skill_dispatches_a_fresh_verifier_not_the_squeezer`

**C47** - `speed.py report` refuses with a non-zero exit, naming the accepted changes without a verifier row, when the verifier file is missing or incomplete (plan criterion 34)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_refuses_without_a_complete_verifier_file`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_refuses_without_a_verifier_file`

**C48** - The report header gives the target's total median seconds, test cases, test methods and lines, before and after. A run record with 25.5 → 20.1 s, 141 → 120 cases, 141 → 120 methods and 5048 → 4310 lines prints those 8 numbers (plan criterion 34)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_header_has_before_and_after_totals`

**C49** - Each accepted change is listed with its lever, its commit sha, its median seconds before and after, and its mutation counts: killed by the removed or changed tests, killed by the replacements, lost (plan criterion 35)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_lists_each_accepted_change_with_numbers`

**C50** - Each rejected candidate is listed with its gate reason and that gate's numbers (plan criterion 36)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_lists_each_rejected_candidate_with_its_gate`
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_rejected_inconclusive_mutation_names_its_cause`

**C51** - A change the verifier disagreed with is listed under `## Disputed`, and the branch's `HEAD` is the same sha before and after `speed.py report` (plan criterion 37)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_disputed_change_is_listed_and_not_reverted`

**C52** - A fastest test case of 0.09 s with 120 test cases after, and an after total of 20.1 s, give a floor of 10.8 s and a share of 53.7%. The line says that no test edit removes this cost (plan criterion 38)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_states_the_floor_share`

**C53** - The report contains `measured locally in the app container`. No line holds the string `CI` together with a number of seconds (plan criterion 39)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_labels_local_times_and_prints_no_ci_time`

**C54** - A run with zero candidates writes a report that says `no lever found` and still prints the floor line (plan criterion 40)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_with_no_candidate_says_no_lever_found`

**C55** - The report's last two lines are the branch name and `git diff <start sha>..debloat/speed-<slug>` (plan criterion 41)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_report_ends_with_branch_and_diff_command`

**C56** - `npm run test:debloat` discovers both `plugins/debloat/skills/php-test/scripts` and `plugins/debloat/skills/php-speed/scripts` (the proofs above run in the repo's test command)
Proof: `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -k test_package_json_runs_php_speed_tests`

## Coverage

| Set (size) | Member -> proof | Unproven |
| --- | --- | --- |
| `speed.py` exit codes (6) | 0 C19 · 2 C45 · 3 C2 · 4 C5 · 5 C22 · 6 C23 | - |
| speed levers, in order (7) | `delete` C9, C41 · `fold` C9, C29 · `move` C8, C21 · `push_down` C9 · `observers` C8, C13 · `fixture` C8, C13 · `sleep` C8 | - |
| lines lever (1) | `merge` C37 | - |
| gate reject reasons (14) | `outside_tests` C6 · `red` C10 · `lost_kill` C11 · `mutation_inconclusive` C15 · `not_faster` C16 · `suite_changed` C21 · `fold_mixed_entry` C29 · `fold_unlabelled` C30 · `fold_lost_assertion` C31 · `no_line_saving` C38 · `slower` C39 · `provider_unnamed` C40 · `no_destination` C41 · restore after any reject C18 | - |
| `mutation_inconclusive` causes (4) | C15, table-driven over all 4 | - |
| paths outside the edit boundary (7) | C6, table-driven over all 7 | - |
| scope forms (4) | `<file>` C1 · `<file>::<method>` C42 · `<dir>` C43 · `branch` C44 | - |
| rejected scopes (3) | `nonsense` C45 · `repo` C45 · empty C45 | - |
| class-wide changes (3) | `setUp` body C13 · trait list C13 · base class C13 | - |
| candidate outcomes (3) | none yet C3 · `accepted` C17 · `rejected` C18 | - |
| report sections (8) | header totals C48 · accepted C49 · rejected C50 · `Disputed` C51 · floor C52 · local label C53 · `no lever found` C54 · branch and diff C55 | - |
| Landing doors (3) | fold exception C35, C36 · commits on a local branch C17, C20 · `check.py` several sources C25, C26, C27 | - |
| new scan facts (6) | `assert_calls` C32 · `entry_points` C32 · `setup_props` C32 · `reads_props` C32 · `sleeps` C32 · `provider_keys` C32 | - |
| mutation gate sides (2) | removed-or-changed side C12, C57 · replacement side C12, C57 | - |
| startup config: where speed.py finds the app (2 assemblies) | `DEBLOAT_EXEC` stub in the unit proofs C4 · real container C28 | - |

- Claims about the real container: C27, C28, C32, C57. Each proof runs against `px-app` in px-torre-core. The rest use stubs.
- No other check claims more than the single case its proof exercises.

## Swept

- validation: C9, C45
- failure modes: C5, C15, C18
- idempotency: C3
- authorization: n/a - a local tool that runs with the person's own git and container rights and serves no caller. The blast radius is C20
- concurrency: C23
- data lifecycle: n/a - run folders are gitignored local evidence under `storage/coverage/debloat/speed/`, and nothing prunes them, as with php-test's runs
- dependency failure: C22, C15
- state transitions: C3, C17, C18, C51
- observability: C24

## Handoff

Sizes from `wc -c` on the files each slice touches, divided by 4. The new files are estimated at `speed.py` 30 KB, `test_speed.py` 45 KB, `SKILL.md` 10 KB, `references/levers.md` 6 KB, and two agents at 5 KB each.

- A squeezed file on a local branch: `speed.py`, `test_speed.py`, `scan.php` 12 KB, `audit.py` 13 KB, `ledger.py` 25 KB (read for the lock and harness), `check.py` 12 KB, `test_check.py` 7 KB, `SKILL.md`, `agents/squeezer.md`, `package.json` 1 KB, plus `scan_check.py` 3 KB, `test_ledger.py` 20 KB of the harness read, and `speed_gate_check.py` with its candidate fixture, about 6 KB. That is about 188 KB, or about 47k tokens
- Fold under a written exception adds `references/levers.md`, `agents/speed-verifier.md`, `verdicts.md` 11 KB and `test_docs.py` 5 KB, with `speed.py` and `scan.php` again. That brings the total to about 56k
- Fewer lines and tests after speed: `speed.py` and `test_speed.py` again. Total about 72k
- Other scope forms: `speed.py`, `test_speed.py` and `audit.py`'s scope code. Total about 87k
- Report and independent check: `speed.py`, `test_speed.py`, `SKILL.md`, `README.md` 15 KB and `plugin.json` 1 KB. Total about 109k, under the 150k budget, so one builder

Mechanism: one builder (the orchestrator). The Verifier is a fresh Opus agent, and any other sub-agent is Sonnet (user, 2026-10-06).
