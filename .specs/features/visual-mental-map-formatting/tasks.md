# Document formatting implementation

## Execution Plan

Implement consistent block composition, then measured diagnostics and review, then local legend placement, then the documented workflow and example. Each task is independently committed after its checks pass.

## Test Coverage Matrix

| Behavior | Check | Reason |
| --- | --- | --- |
| Block spacing, heading wrapping, running headers, overflow | Real Typst composition with PDF text coordinates | Defects cross the renderer boundary |
| Explanation fit, diagnostics, review state | Deterministic Python outcomes and real measured candidate | Preserve editorial choice without silently accepting defects |
| Local legend placement and symbol meaning | Generated PDF/Markdown and legend diagnostics | Readers must see the correct key beside a figure |
| Skill workflow | Skill validator, full regression suite, rendered example | Instructions and executable contract must agree |

## Gate Check Commands

Run `npm run test:visual-mental-map` after each task. Before completion also run the skill creator's `quick_validate.py`, `git diff --check`, and the spec-driven completion validator after independent verification.

## Task Breakdown

### Consistent block composition

Status: complete
Depends on: none
Where: scripts/build_output.py, scripts/typst/report.typ, scripts/tests/test_formatting.py within visual-mental-map.
Tests: PDF coordinates prove heading alignment, paragraph and heading gaps, current-topic headers, and width overflow; existing composition checks stay green.
Gate: `npm run test:visual-mental-map`
Commit: `fix(utils): compose report blocks with consistent spacing`

### Measured diagnostics and review

Status: complete
Depends on: Consistent block composition
Where: scripts/document_quality.py, scripts/build_output.py, scripts/typst/report.typ, scripts/tests/test_document_quality.py.
Tests: Declared groups, fit and non-fit candidates, measured warnings, preserved preview, accepted reasons, stale and incomplete review rejection.
Gate: `npm run test:visual-mental-map`
Commit: `feat(utils): measure explanation groups and review layout warnings`

### Local legend placement

Status: complete
Depends on: Measured diagnostics and review
Where: scripts/build_output.py, scripts/wireframes.py, scripts/document_quality.py, scripts/typst/report.typ, scripts/tests/test_local_legends.py.
Tests: First-use and repeated keys, distant keys, changed appearances, notation-only PDF and Markdown.
Gate: `npm run test:visual-mental-map`
Commit: `feat(utils): place diagram keys beside their first use`

### Skill workflow and rendered example

Status: complete
Depends on: Local legend placement
Where: SKILL.md, references/output-contract.md, references/page-wireframes.md, assets/example/experienced.json, plugin manifest, and feature verification records.
Tests: Existing example validation, full suite, skill validation, real example export and page inspection.
Gate: Full suite, skill validation, rendered PDF inspection, and independent verifier.
Commit: `docs(utils): require measured document review before delivery`

## Composition verification

`npm run test:visual-mental-map`: 70 tests pass. Five behavior faults in temporary skill copies were killed by the matching tests; the working tree was not mutated.

| Requirement | Assertion evidence | Expected outcome |
| --- | --- | --- |
| Natural title spacing | scripts/tests/test_formatting.py:27, assertLess | Word gap below 8pt |
| Measured block spacing | scripts/tests/test_formatting.py:35, assertEqual; :39, assertAlmostEqual | Gaps 0, 6, 6pt and matching PDF displacement |
| Current figure header | scripts/tests/test_formatting.py:57, assertEqual | Current topic |
| No heading hyphenation | scripts/tests/test_formatting.py:65, assertEqual | Original complete words |
| Width overflow | scripts/tests/test_formatting.py:69, assertRaisesRegex | Build rejects escaped text |

Every new composition test maps to its row above; none tests an unrelated behavior. Existing height overflow and missing-content checks remain green. Named task headings follow the user's instruction; the stock task validator reports no parseable coded task names, so dependencies and gate fields were inspected directly.

## Diagnostics verification

The 17 added tests map to measured editorial diagnostics and its listed input/review boundaries. All 17 matching behavior mutations were killed in temporary skill copies. No real-tree production files were mutated.

| Behavior and requirement | Assertion evidence | Keep |
| --- | --- | --- |
| unknown group content is rejected | scripts/tests/test_document_quality.py:49, `self.assertRaisesRegex(ValueError, 'unknown content.*missing.text')` | Yes |
| duplicate group members are rejected | scripts/tests/test_document_quality.py:54, `self.assertRaisesRegex(ValueError, 'unique content')` | Yes |
| blank group names are rejected | scripts/tests/test_document_quality.py:59, `self.assertRaisesRegex(ValueError, 'nonempty name')` | Yes |
| a split explanation reports a measured fresh page candidate | scripts/tests/test_document_quality.py:68, `self.assertEqual(warning['pages'], [1, 2])`; scripts/tests/test_document_quality.py:69, `self.assertEqual(warning['content'], ['payment.text', 'payment.diagram'])`; scripts/tests/test_document_quality.py:70, `self.assertTrue(warning['measurements']['fits_fresh_page'])`; scripts/tests/test_document_quality.py:71, `self.assertAlmostEqual(warning['measurements']['width_pt'], 487.276, places=2)`; scripts/tests/test_document_quality.py:72, `self.assertLess(warning['measurements']['height_pt'], warning['measurements']['available_height_pt'])` | Yes |
| an explanation larger than a page requests a meaningful split | scripts/tests/test_document_quality.py:81, `self.assertFalse(warning['measurements']['fits_fresh_page'])`; scripts/tests/test_document_quality.py:82, `self.assertIn('meaningful boundary', warning['suggestion'])` | Yes |
| measurement retains oversized content and reports structural errors | scripts/tests/test_document_quality.py:87, `self.assertTrue(any((d['severity'] == 'error' for d in report['diagnostics'])))`; scripts/tests/test_document_quality.py:89, `self.assertEqual(doc['pages'][0]['cells'][0]['items'][1]['paragraphs'], self.data['summary'])` | Yes |
| sparse cells and large gaps have measurements and repairs | scripts/tests/test_document_quality.py:95, `self.assertLess(sparse['measurements']['used_fraction'], 0.45)`; scripts/tests/test_document_quality.py:96, `self.assertGreater(gap['measurements']['gap_pt'], 36)`; scripts/tests/test_document_quality.py:97, `self.assertIn('row', gap['suggestion'])`; scripts/tests/test_document_quality.py:98, `self.assertEqual(report['review_status'], 'pending')` | Yes |
| large text blocks are editorial warnings | scripts/tests/test_document_quality.py:104, `self.assertEqual(warning['severity'], 'warning')`; scripts/tests/test_document_quality.py:105, `self.assertGreater(warning['measurements']['height_pt'], warning['measurements']['recommended_max_pt'])` | Yes |
| headings longer than three lines are editorial warnings | scripts/tests/test_document_quality.py:111, `self.assertEqual(warning['content'], ['intro'])`; scripts/tests/test_document_quality.py:112, `self.assertGreater(warning['measurements']['height_pt'], warning['measurements']['three_line_height_pt'])` | Yes |
| accepting every warning records reasons and a ready verdict | scripts/tests/test_document_quality.py:119, `self.assertEqual(result['status'], 'ready')`; scripts/tests/test_document_quality.py:120, `self.assertEqual(result['decisions'], review['decisions'])`; scripts/tests/test_document_quality.py:121, `self.assertEqual(json.loads((output / 'assets/review-status.json').read_text())['status'], 'ready')` | Yes |
| missing reasons cannot be accepted | scripts/tests/test_document_quality.py:128, `self.assertRaisesRegex(ValueError, 'reason')` | Yes |
| an omitted warning cannot be accepted | scripts/tests/test_document_quality.py:136, `self.assertRaisesRegex(ValueError, 'every warning exactly once')` | Yes |
| a duplicate decision cannot stand in for another warning | scripts/tests/test_document_quality.py:144, `self.assertRaisesRegex(ValueError, 'every warning exactly once')` | Yes |
| structural errors cannot be accepted with a reason | scripts/tests/test_document_quality.py:157, `self.assertRaisesRegex(ValueError, 'Structural errors cannot be accepted')` | Yes |
| visual inspection is required even when reasons are filled | scripts/tests/test_document_quality.py:165, `self.assertRaisesRegex(ValueError, 'visual inspection')` | Yes |
| a changed pdf invalidates previous acceptance | scripts/tests/test_document_quality.py:177, `self.assertEqual(json.loads((output / 'assets/review-status.json').read_text())['status'], 'pending')`; scripts/tests/test_document_quality.py:175, `self.assertRaisesRegex(ValueError, 'changed|stale')` | Yes |
| measurement only cannot be certified as deliverable | scripts/tests/test_document_quality.py:182, `self.assertRaisesRegex(ValueError, 'full build')` | Yes |

All tests assert the named spec outcome. Unit validation checks stay below the renderer; fit and PDF review tests cross the real Typst and filesystem boundaries.

## Local legend verification

All five added local-key tests pass. Temporary faults for internal names, repeated first-use keys, ignored repetition, hidden appearance changes, and incorrect relationship colors were killed by their matching tests.

| Behavior and requirement | Assertion evidence | Keep |
| --- | --- | --- |
| first use key is inside the figure block and uses notation | scripts/tests/test_local_legends.py:55, `self.assertEqual(figure['key']['elements'][0]['shape'], 'document')`; scripts/tests/test_local_legends.py:61, `self.assertGreater(key.y0, caption.y1)`; scripts/tests/test_local_legends.py:62, `self.assertLess(key.y1, 794)`; scripts/tests/test_local_legends.py:63, `self.assertNotIn('internalWorkflowKind', text)`; scripts/tests/test_local_legends.py:65, `self.assertIn('Workflow controlled by the main branch', markdown)`; scripts/tests/test_local_legends.py:66, `self.assertNotIn('internalWorkflowKind', markdown)`; scripts/tests/test_local_legends.py:70, `self.assertGreater(measured[1]['text_height_pt'], without[1]['text_height_pt'])`; scripts/tests/test_local_legends.py:58, `self.assertIn('Workflow controlled by the main branch', text)` | Yes |
| reused symbols on a later page warn without repeating the key | scripts/tests/test_local_legends.py:76, `self.assertNotIn('key', figure)`; scripts/tests/test_local_legends.py:78, `self.assertEqual(warning['page'], 2)`; scripts/tests/test_local_legends.py:79, `self.assertEqual(warning['content'], ['later.diagram'])` | Yes |
| explicit repetition uses only the current figures symbols | scripts/tests/test_local_legends.py:87, `self.assertIn('key', figure)`; scripts/tests/test_local_legends.py:88, `self.assertEqual([e['notation'] for e in figure['key']['elements']], ['Workflow controlled by the main branch'])`; scripts/tests/test_local_legends.py:89, `self.assertNotIn('Legend requires looking back', [d['message'] for d in report['diagnostics']])` | Yes |
| a changed appearance gets its own key and a warning | scripts/tests/test_local_legends.py:96, `self.assertIn('key', figure)`; scripts/tests/test_local_legends.py:97, `self.assertEqual(figure['key']['elements'][0]['fill'], '#A35829')`; scripts/tests/test_local_legends.py:98, `self.assertIn('Symbol appearance changes', [d['message'] for d in report['diagnostics']])` | Yes |
| relationship keys use the color drawn in the current figure | scripts/tests/test_local_legends.py:107, `self.assertEqual([r['color'] for r in figure['key']['relationships']], ['#b45309'])` | Yes |

Each assertion maps to local diagram keys in the spec. Real PDF and Markdown output prove placement and reader-facing notation; dictionary checks prove the chosen appearance.

## Workflow verification

The skill validator passes. The full regression suite passes 92 tests, up from 65 before the feature, with none skipped or deleted. The experienced-reader manifest exported through real LikeC4 into `output/visual-mental-map/formatting-example`; its one-page PDF was rendered and inspected. Its diagnostics contain no warnings and the review command records ready after the visual inspection. The example demonstrates one coherent group, natural heading spacing, a measured local key, and the source in the same column.

The updated output contract documents the executable defaults and limits. The plugin version is 0.13.0; the skill version is 2.4.0. Independent feature verification follows the implementation commits.

## Rendered typography and legend color coverage

Status: complete
Depends on: Skill workflow and rendered example
Where: scripts/tests/test_formatting.py and scripts/tests/test_local_legends.py.
Tests: PDF word coordinates reject stretched body, list, and reference spacing; PDF vector fills match the blue and amber diagram symbols.
Gate: `npm run test:visual-mental-map` passes 94 tests.
Commit: `test(utils): verify rendered text spacing and legend colors`

The independent verifier found that restoring justified body text and forcing local keys to one color survived the original suite. Both faults now fail the added PDF assertions in isolated copies. The implementation already renders both correctly; the correction strengthens the tests.

| Requirement | Assertion evidence | Expected outcome |
| --- | --- | --- |
| Natural body/list/reference spacing | scripts/tests/test_formatting.py, test_body_lists_and_references_keep_natural_word_spacing | Maximum word gap below 4pt; preserved font sizes |
| Drawn local symbol appearance | scripts/tests/test_local_legends.py, test_local_keys_draw_each_figures_actual_color | First key draws blue and later key draws amber |

Both tests trace directly to the consistent rendered blocks and local diagram keys requirements. No unrelated assertions were added.

## Completion

Independent re-verification passed 94 tests and killed all three selected faults. Both initial coverage gaps are resolved. The completion validator passes. Rebuilding the archived example produced byte-identical PDF, Markdown, page measurements, and group measurements. The example review remains ready for its current artifacts.
