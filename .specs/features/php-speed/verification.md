# php-speed verification

**Verdict**: PASS
**Profile**: light
**Diff range**: f8a1cbb..08e8f08 (`main..feat/debloat-php-speed`)
**Round**: 1 - full
**Verifier**: independent sub-agent (author != verifier)

57 of 57 checks proven at `08e8f08`, each with a located assertion. 0 fail, 0 unproven. Light profile, so this report has no recomputed coverage, no fault injection and no binding-source step (see the sections below). Observations on proofs that would also pass under a wrong implementation are listed after the table. They do not change the verdict.

## Binding sources

Not run under `light`. The plan marks no binding source: its `Sources` are the user's request, a timing measurement and `engineer:test-principles` rule 5, and none is a design or a contract.

## Checks

Unit proofs ran at HEAD in two invocations (see Gate). Each of the 56 named tests appears once in the verbose output as `ok`. No pattern matched zero tests and none matched two. Container proofs ran from `/home/henrique/Development/PX/px-torre-core` with `DEBLOAT_EXEC`/`PX_COVER_EXEC` = `docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app`. Paths: `T` = `plugins/debloat/skills/php-speed/scripts/test_speed.py`, `TC` = `plugins/px/px-cover/skills/px-cover/scripts/test_check.py`, `SC` = `plugins/debloat/skills/php-test/scripts/scan_check.py`, `GC` = `plugins/debloat/skills/php-speed/scripts/speed_gate_check.py`.

| Check | Claim | Proof run | Evidence | Result |
| --- | --- | --- | --- | --- |
| C1 | start creates `debloat/speed-x-test` from HEAD, records start sha | `-k test_start_creates_kebab_branch_from_head` ok | `test_speed.py:227` `assertEqual(branch --show-current, "debloat/speed-x-test")`; `:228` branch sha == head; `:229` `record()["start_sha"] == head` | PASS |
| C2 | dirty tree: exit 3, path printed, no `debloat/*` branch | `-k test_dirty_tree_exits_3_and_creates_no_branch` ok | `test_speed.py:234` `returncode == 3`; `:235` `assertIn(X, got.stderr)`; `:236` `branch --list "debloat/*" == ""` | PASS |
| C3 | existing branch resumes; next offered is the third | `-k test_existing_branch_resumes_with_untried_candidates` ok | `test_speed.py:250` back on `debloat/speed-x-test`; `:251` `next_candidate()["id"] == "c03"` | PASS |
| C4 | 3 runs with `--log-junit`; 0.3/0.1/0.2 -> 0.2; per-file cases, methods, lines | `-k test_baseline_records_median_of_three_runs_and_file_counts` ok | `test_speed.py:260` `len(runs) == 3`; `:262` `--log-junit=` in each; `:264` median `0.2`; `:265` `{"cases": 3, "methods": 2, "lines": 20}` | PASS |
| C5 | red baseline: exit 4, names test, tree unchanged, no commit; one red run of 3 counts | `-k test_red_baseline_exits_4_and_edits_nothing` ok, `-k test_one_red_run_of_three_counts_as_red` ok | `test_speed.py:271` `returncode == 4`; `:272` `XTest::test_b` in stderr; `:273` status `""`; `:275` no log past head; `:280-281` exit 4 naming `test_c` when only run 1 fails | PASS (sampling gap: stub emits only `<failure>`; `<error>` path read at `speed.py:158`, unexercised) |
| C6 | path gate rejects 7 paths `outside_tests`, passes target + new test | `-k test_path_gate_rejects_every_path_outside_tests` ok, `-k test_path_gate_passes_the_target_and_a_new_test_file` ok | `test_speed.py:286-287` the 7 paths; `:299` `("rejected", "outside_tests")` per subTest; `:309` `status == "accepted"` with `tests/Unit/NewTest.php` | PASS |
| C7 | lever order, `merge` last, none while a speed candidate is open | `-k test_candidates_are_tried_in_lever_order` ok | `test_speed.py:327` exact order list; `:323` `open_speed == []` when merge offered | PASS |
| C8 | scan facts yield observers, fixture (one per class), move, sleep | `-k test_scan_facts_yield_observers_fixture_move_and_sleep_candidates` ok | `test_speed.py:347-352` exact set of 4 candidates incl. `("fixture", everyone, ["company"])`; second class with 1-of-2 unread prop yields none | PASS |
| C9 | refuses unknown lever / no tests with reason; accepts delete, fold, push_down | `-k test_candidate_file_schema_refuses_unknown_lever_and_missing_fields` ok | `test_speed.py:363-365` non-zero, reason in stderr, nothing added; `:371` levers `["delete", "fold", "push_down"]` | PASS |
| C10 | a failing case in any gate run rejects `red` | `-k test_any_failing_case_rejects_red` ok | `test_speed.py:381` `("rejected", "red")` with a failure only in gate run 1 | PASS (same `<error>` sampling gap as C5) |
| C11 | lost = R kills - N kills; errored counts; boot line never lost | `-k test_lost_kill_is_r_kills_minus_n_kills` ok | `test_speed.py:395` `("rejected", "lost_kill")`; `:396` `lost == [{"file": "app/A.php", "mutator": "Plus", "line": 4}]` (m2 errored on R; m5 on boot line 9 not listed). Empty case: sibling `test_speed.py:401`, run and ok | PASS (see observations) |
| C12 | R side: old file copy, `--without` all but R; N side: current file, `--without` all but replacement/destination | `-k test_r_side_uses_old_file_and_n_side_current_file` ok | `test_speed.py:419-420` R file is `r-side/` copy with HEAD text; `:421` R without `[test_b, test_c]`; `:422` N files `[X]`; `:423` N without `[test_b]` | PASS |
| C13 | setUp / trait / base change puts every method on both sides | `-k test_setup_trait_or_base_change_puts_every_method_in_r` ok | `test_speed.py:438` `call["without"] == []` for both sides, over the 3 changes (`:426-427`) | PASS |
| C14 | sources = `app/` files with a covered line beyond the boot clover | `-k test_mutated_sources_are_app_files_r_covers` ok | `test_speed.py:441-442` fixture (C fully boot, B boot line differs, vendor); `:447` both sides `"app/A.php,app/B.php"` | PASS |
| C15 | `mutation_inconclusive` for each of 4 causes | `-k test_inconclusive_mutation_rejects_each_cause` ok | `test_speed.py:463` `("rejected", "mutation_inconclusive")` per subTest over `:451-454` | PASS (see observations) |
| C16 | median must beat lowest before run; reference moves after accept | `-k test_speed_change_must_beat_lowest_before_run` ok | `test_speed.py:467-468` cases; `:473` `not_faster` for 9.9/10.0/10.1, `accepted` for 9.8/9.9/9.95, `not_faster` for 9.85 x3 against the new reference | PASS |
| C17 | one commit, all touched files, exact message | `-k test_accepted_candidate_commits_with_lever_tests_and_seconds` ok | `test_speed.py:490` message `"test(debloat): fold test_a,test_b 10.2s -> 9.9s"`; `:491` files `[X]`; `:489` on `debloat/speed-x-test` | PASS |
| C18 | reject restores tree, HEAD unchanged, reason and numbers recorded | `-k test_rejected_candidate_restores_files_and_records_reason` ok | `test_speed.py:510` porcelain `""` (new untracked file gone too); `:511` HEAD == head; `:512` `("rejected", "not_faster")`; `:513` `(10.2, 10.2)` | PASS |
| C19 | reject, accept, reject: all have outcomes, exit 0 | `-k test_rejection_does_not_end_the_run` ok | `test_speed.py:521` `["rejected", "accepted", "rejected"]`; `:522` next is none; `:170` exit 0 on each gate via `ok()` | PASS |
| C20 | remote refs and `main` unchanged; only the speed branch gains a commit | `-k test_run_never_pushes_or_commits_elsewhere` ok | `test_speed.py:531` `ls-remote` unchanged; `:532` main sha; `:533` 1 commit on branch; `:534` branches `["debloat/speed-x-test", "main"]` | PASS |
| C21 | move to another testsuite `suite_changed`; same suite passes | `-k test_move_to_another_testsuite_is_rejected` ok | `test_speed.py:552` `(reason == "suite_changed") == rejected` over Unit (True) and `tests/Feature/B/YTest.php` (False) | PASS |
| C22 | unreachable container: exit 5, message, clean tree, no outcome, retried next start | `-k test_unreachable_container_exits_5_without_an_outcome` ok | `test_speed.py:560` exit 5; `:561` message; `:562` porcelain `""`; `:563` status None; `:566` next is `c01` after restart | PASS |
| C23 | locked run: exit 6, `speed busy` | `-k test_second_command_on_a_locked_run_exits_6` ok | `test_speed.py:574` exit 6; `:575` `"speed busy"` in stderr | PASS |
| C24 | one line per candidate; source count printed before Infection | `-k test_gate_prints_one_line_per_candidate` ok | `test_speed.py:587` `"c01 push_down: accepted, median 10.20 s -> 9.90 s"`; `:588` rejected line with `(not_faster)`; `:585-586` `"mutating 1 source files"` before outcome | PASS (see observations) |
| C25 | comma list reaches phpunit sources, infection dirs, `--filter` | `-k test_comma_list_sources_reach_phpunit_and_infection` ok | `test_check.py:184` two `<file>` sources; `:186` dirs `["/var/www/html/app", "/var/www/html/app/Sub"]`; `:188` `"--filter=app/A.php,app/Sub/B.php"` | PASS |
| C26 | single-source proofs pass unchanged | `-k test_clover_reads_only_the_target_file_with_the_container_root_stripped` ok, `-k test_removes_only_the_named_data_set_when_the_id_carries_one` ok | `test_check.py:40` `parse_clover(...) == ([11, 12], [11])`; `:112` `{11}`. Diff only appends to `test_check.py` (both tests untouched). Single-source `main()` at HEAD: C57 ran `check.py` with one source on both sides | PASS (see observations) |
| C27 | real two-source `check.py`: exit 0, mutants in both helper files | container command, `check.py` exit 0 (18:57:41-18:58:50); `jq ... length` printed `2` | jq output: `/var/www/html/app/PHP8/Helpers/BrazilianPhoneHelper.php`, `/var/www/html/app/PHP8/Helpers/UtmParametersHelper.php`; code at `check.py:239` (dirs per source) and `check.py:247` (`--filter={a.source}`) | PASS |
| C28 | real `speed.py start`: exit 0, branch, 7 methods x 3 timings | container command exit 0; `git switch - && git branch -D ...` exit 0 | printed `debloat/speed-company-freight-waiting-gr-modal-test: 1 files, 7 test cases, median 1.52 s`; `run.json` baseline `"methods": 7`, `"cases": 7`, 7 entries under `cases` each with 3 `times` (e.g. 0.840528, 0.813495, 0.837344); `speed.py:338` `cmd_start` | PASS |
| C57 | real gate on shipped `move`: Infection both sides on BrazilianPhoneHelper, lost kills and outcome printed, checkout restored | container command exit 0 (18:58:55-19:00:25, ~90 s), first run | stdout `mutating 1 source files: app/PHP8/Helpers/BrazilianPhoneHelper.php`, `lost kills: none`, `c03 move: accepted, median 3.02 s -> 2.03 s`, `killed by the removed test 42, by the moved one 42`, `checkout back on main`; assertions `speed_gate_check.py:94` (sources), `:98` (both sides), `:101` (lost kills), `:104` (outcome), `:115`/`:117` (branch restored, none left) | PASS |
| C29 | fold with different entry points `fold_mixed_entry`; query strings count once | `-k test_fold_with_different_entry_points_is_rejected` ok | `test_speed.py:610` rejected for `GET /a` vs `GET /b` and route vs method, not for one route. Query-string clause: `scan_check.py:119` expects `"GET /api/freights"` from `getJson('/api/freights?status=1')` (`scan_check.py:75`), ok in C32 run; code `scan.php:249` | PASS (see observations) |
| C30 | unlabelled `$this->assert*` or partial response assertion `fold_unlabelled` | `-k test_fold_assert_without_message_is_rejected` ok | `test_speed.py:620` `("rejected", "fold_unlabelled")` over the 2 cases at `:614-615` | PASS |
| C31 | fewer assertions than distinct originals `fold_lost_assertion` | `-k test_fold_with_fewer_assertions_is_rejected` ok | `test_speed.py:631` rejected with 2 labelled calls for 3 distinct originals (shared `assertOk` counted once), accepted with 3 | PASS |
| C32 | `scan.php` reports the 6 facts; `scan_check.py` exits 0 | container command, `scan_check.py` exit 0 | printed `ok` for each fact; expectations `scan_check.py:114-128` (`assert_calls` with message True/False/None, `entry_points` `["GET /api/freights"]` and `["POST /api/freights", "BrazilianPhoneHelper::canonicalize"]`, `setup_props`, `reads_props` `["user"]` via helper, `sleeps`, `provider_keys` True/False/None); compare at `:155`; reflection at `scan.php:200-202` | PASS |
| C33 | `record-verifier` refuses missing row and empty fold-disagree quote | `-k test_verifier_file_needs_a_row_per_accepted_change_and_a_quote_on_fold_disagree` ok | `test_speed.py:648-649` non-zero naming `c02`; `:653-654` `"quotes no missing assertion"`; `:658` exit 0 when complete | PASS |
| C34 | `speed-verifier.md` says compare every assertion, `disagree` with quote | `-k test_verifier_agent_quotes_a_missing_fold_assertion` ok | `test_speed.py:664` `every assertion of the original tests`; `:665` `missing[^.]*\`disagree\`[^.]*quot` | PASS |
| C35 | `levers.md` one paragraph, rule 5, four conditions | `-k test_reference_states_the_fold_exception_with_its_conditions` ok | `test_speed.py:670` exactly 1 paragraph naming `rule 5` and `engineer:test-principles`; `:673` each of the 4 condition strings | PASS |
| C36 | `verdicts.md`: folded test is not a rule-5 finding | `-k test_verdicts_says_a_folded_test_is_not_a_rule_5_finding` ok | `test_speed.py:677` paragraph with `folded test` and `not a rule-5 finding` | PASS |
| C37 | Jaccard 0.8 groups, 0.79 not; abstraction gives 1.0 | `-k test_near_copy_groups_at_jaccard_point_eight` ok; container `scan_check.py` exit 0 | `test_speed.py:710` groups `[a,b]` (0.8) and `[e,f]` (1.0), not `[c,d]` (0.79); `scan_check.py:160` twins' `struct_tokens` equal and contain `$V`, `S`, `N`, printed `ok test_twin_one, test_twin_two` | PASS |
| C38 | merge with same or more lines `no_line_saving` | `-k test_merge_without_fewer_lines_is_rejected` ok | `test_speed.py:725` `("rejected", "no_line_saving")` at 20 and 21 lines | PASS |
| C39 | merge 10.5 `slower`, 10.3 passes | `-k test_merge_may_not_be_slower_than_highest_before_run` ok | `test_speed.py:732` reason `slower` for 10.5, `None` for 10.3 | PASS |
| C40 | provider case without string key `provider_unnamed` | `-k test_provider_case_without_string_key_is_rejected` ok | `test_speed.py:736` `("rejected", "provider_unnamed")` | PASS |
| C41 | delete needs an existing in-method destination per assertion; kept in record | `-k test_delete_needs_an_existing_destination_per_assertion` ok | `test_speed.py:754` `no_destination` for line outside a method and for a missing destination, `None` for both valid; `:755` `kept_destinations == both` | PASS |
| C42 | method scope offers only candidates with that method | `-k test_method_scope_offers_only_candidates_touching_it` ok | `test_speed.py:771` 2 offered; `:773` each includes `test_b` | PASS |
| C43 | dir scope: `debloat/speed-group`, files in path order, gate times only touched file | `-k test_directory_scope_uses_one_branch_and_one_file_at_a_time` ok | `test_speed.py:785` branch; `:787` files `[a, b]` (written b first); `:789`/`:792` one file at a time; `:800` gate runs `files == [b]` | PASS |
| C44 | branch scope: `debloat/speed-feat-x`, only changed methods | `-k test_branch_scope_limits_candidates_to_changed_methods` ok | `test_speed.py:812` branch name; `:815` every candidate is `test_b` (the method the branch added) | PASS |
| C45 | `nonsense`, `repo`, empty: exit 2, four forms | `-k test_unknown_scope_exits_2_and_prints_four_forms` ok | `test_speed.py:821` exit 2; `:823` each of `<file>`, `<file>::<method>`, `<dir>`, `branch` | PASS |
| C46 | SKILL.md: fresh `debloat:speed-verifier` once all outcomes, never the squeezer | `-k test_skill_dispatches_a_fresh_verifier_not_the_squeezer` ok | `test_speed.py:681-683` the three regexes | PASS |
| C47 | `report` refuses, naming accepted changes without a verifier row | `-k test_report_refuses_without_a_complete_verifier_file` ok | `test_speed.py:862` non-zero; `:863` `c03` in stderr; `:864` `c01 ` not | PASS (sampling gap: "missing file" case not run; `speed.py` routes `verifier: None` through the same `verifier_gaps` with an empty list) |
| C48 | header 25.5 -> 20.1, 141 -> 120 twice, 5048 -> 4310 | `-k test_report_header_has_before_and_after_totals` ok | `test_speed.py:870` each pair; `:871` `count("141 -> 120") == 2` | PASS |
| C49 | accepted change: lever, sha, seconds, 3 mutation counts | `-k test_report_lists_each_accepted_change_with_numbers` ok | `test_speed.py:876-877` `fold`, `abcdef1234`, `10.20 s -> 9.90 s`, `removed or changed tests 12`, `replacements 13`, `lost 0` | PASS |
| C50 | rejected candidate: gate reason and numbers | `-k test_report_lists_each_rejected_candidate_with_its_gate` ok | `test_speed.py:882-883` `move`, `lost_kill`, `9.90 s`, `9.50 s`, `Plus app/A.php:7` | PASS |
| C51 | disputed listed; HEAD unchanged by report | `-k test_disputed_change_is_listed_and_not_reverted` ok | `test_speed.py:890-891` sha and quote under `## Disputed`; `:892` HEAD unchanged | PASS |
| C52 | floor 0.09 x 120 = 10.8 s of 20.1 s, 53.7% | `-k test_report_states_the_floor_share` ok | `test_speed.py:897-898` `0.09 s`, `120 test cases`, `10.8 s of 20.1 s`, `53.7%`, `no test edit removes this cost` | PASS |
| C53 | local label; no CI line with seconds | `-k test_report_labels_local_times_and_prints_no_ci_time` ok | `test_speed.py:903` label; `:905` no line with `\bCI\b` and `\d\s*s\b` | PASS |
| C54 | zero candidates: `no lever found` plus floor | `-k test_report_with_no_candidate_says_no_lever_found` ok | `test_speed.py:910-911` | PASS |
| C55 | last two lines: branch, `git diff <start>..branch` | `-k test_report_ends_with_branch_and_diff_command` ok | `test_speed.py:916` exact last two lines | PASS |
| C56 | `test:debloat` discovers both script dirs | `-k test_package_json_runs_php_speed_tests` ok; `npm run test:debloat` ran 66 + 56 tests OK | `test_speed.py:687-688` both paths in the script | PASS |

### Observations (light profile: no fault injection, so these are not verdict findings)

1. **C11** - The named proof pins only the non-empty case. The claim's second sentence ("m1, m2 and m3 give an empty list") is pinned by `test_no_lost_kill_when_replacements_kill_more` (`test_speed.py:398-401`), which the proof line does not name. I ran it separately: ok. Matching on diff hash and on mutator is not discriminated by any test. Every fixture mutant has a distinct line, so a key without diff hash or mutator would pass. File discrimination is pinned by `test_a_mutant_in_another_file_does_not_stand_in_for_a_lost_one` (`:403-405`, ok).
2. **C15** - The subtests assert only the reason, not which cause fired, so a branch that wrongly fires on another cause would be masked. I patched a scratch copy to print `why` per subtest: `removed side: Infection error`, `replacement side: 1 mutants timed out`, `removed side: zero test cases ran`, `replacement side: left-out tests credited with a kill`. Each cause hits its own branch at HEAD, but nothing locks that in.
3. **C26** - The two named tests exercise `parse_clover` and `drop_failing`. This diff did not change them, so they would pass under a broken single-source `main()`. The real single-source path at HEAD is exercised by C57: `check.py` ran with one source on both sides, 42 kills each.
4. **C29** - The subtest labelled "one route, two query strings" feeds identical `["GET /a"]` entries, so at the `speed.py` level it is only same-string equality. The query-string stripping lives in `scan.php:249` and is proven only by the C32 container fixture.
5. **C24** - Only the first `mutating N source files` line is asserted. The second one, printed before the replacement-side Infection run, is not.
6. **C5 / C10** - The claims say "fails or errors". The stub emits only `<failure>`. `speed.py:158` treats `<error>` the same way (`case.find("error") is None`), but no proof exercises it.
7. **C57** - `speed_gate_check.py:103` accepts `accepted` or `rejected`, so the proof does not depend on the timing result. It passed on the first run (accepted, 3.02 s -> 2.03 s), so no rerun was needed.
8. **C3** - The proof shows that the next candidate is `c03`. It does not loop to show that `c01`/`c02` are never offered later. The loop in `test_rejection_does_not_end_the_run:522` covers "none left once all have outcomes".

### Level and sampling

- Level: the claims about the real container (C27, C28, C32, C37's second half, C57) ran against `px-app`. All the others are claims about `speed.py`'s own behaviour, proven at its CLI boundary as a subprocess in a real git repo. No claim names an HTTP status or route boundary, so no proof sits below its claim's level.
- Sampling: the table-driven claims (C6 with 7 paths, C15 with 4 causes, C30 with 2 cases, C45 with 3 scopes, C13 with 3 changes) are exercised over every listed member. The sampling gaps are noted at C5, C10 and C47.

## Coverage

Not recomputed (`light`). The `Coverage` join in `checks.md` was read but not rebuilt from authority, as the profile allows.

## Test policy

`checks.md` has no `Test policy` section.

## Faults injected

None (`light`). Observations 1-5 name the places where a wrong implementation could pass.

## Swept existing

No `Swept` row resolves to `existing`. Each row cites a check or is an approved `n/a`. I spot-read the two `n/a` rows anyway. `storage/coverage` is gitignored in px-torre-core (`.gitignore:69`, `git check-ignore` hit for `storage/coverage/debloat/speed/x/run.json`). php-test does not prune its runs: the only `rmtree` in `ledger.py:172` cleans up a failed run.

## Gate

- `python3 -m unittest discover -s plugins/debloat/skills/php-speed/scripts -v -k <53 names>`: 53 ran, 53 ok, 0 failed (24.1 s)
- `python3 -m unittest discover -s plugins/px/px-cover/skills/px-cover/scripts -v -k <3 names>`: 3 ran, 3 ok
- C11/C17 siblings `-k test_no_lost_kill_when_replacements_kill_more -k test_a_mutant_in_another_file -k test_a_move_commits_both_files`: 3 ok
- `npm run test:debloat`: php-test 66 OK, php-speed 56 OK
- px-torre-core: C27 `check.py` exit 0 with jq `2`; `scan_check.py` exit 0 (C32, C37); C28 `speed.py start` exit 0 and cleanup exit 0; C57 `speed_gate_check.py` exit 0
- End state of px-torre-core: on `main`, `git status --porcelain` empty, no `debloat/speed-*` branch, `storage/coverage/debloat/speed/company-freight-waiting-gr-modal-test` removed, and `brazilian-phone-helper-test` removed by C57 itself. `storage/coverage/px-cover/two-sources` is left in place (gitignored)
