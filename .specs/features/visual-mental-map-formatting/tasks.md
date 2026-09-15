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

Status: pending
Depends on: Consistent block composition
Where: scripts/document_quality.py, scripts/build_output.py, scripts/typst/report.typ, scripts/tests/test_document_quality.py.
Tests: Declared groups, fit and non-fit candidates, measured warnings, preserved preview, accepted reasons, stale and incomplete review rejection.
Gate: `npm run test:visual-mental-map`
Commit: `feat(utils): measure explanation groups and review layout warnings`

### Local legend placement

Status: pending
Depends on: Measured diagnostics and review
Where: scripts/build_output.py, scripts/wireframes.py, scripts/document_quality.py, scripts/typst/report.typ, scripts/tests/test_local_legends.py.
Tests: First-use and repeated keys, distant keys, changed appearances, notation-only PDF and Markdown.
Gate: `npm run test:visual-mental-map`
Commit: `feat(utils): place diagram keys beside their first use`

### Skill workflow and rendered example

Status: pending
Depends on: Local legend placement
Where: SKILL.md, references/output-contract.md, references/page-wireframes.md, assets/example/experienced.json, plugin manifest, and feature verification records.
Tests: Existing example validation, full suite, skill validation, real example export and page inspection.
Gate: Full suite, skill validation, rendered PDF inspection, and independent verifier.
Commit: `docs(utils): require measured document review before delivery`

## Composition verification

`npm run test:visual-mental-map`: 70 tests pass. Five behavior faults in temporary skill copies were killed by the matching tests; the working tree was not mutated.

| Requirement | Assertion evidence | Expected outcome |
| --- | --- | --- |
| Natural title spacing | scripts/tests/test_formatting.py:28, assertLess | Word gap below 8pt |
| Measured block spacing | scripts/tests/test_formatting.py:35, assertEqual; :39, assertAlmostEqual | Gaps 0, 6, 6pt and matching PDF displacement |
| Current figure header | scripts/tests/test_formatting.py:58, assertEqual | Current topic |
| No heading hyphenation | scripts/tests/test_formatting.py:66, assertEqual | Original complete words |
| Width overflow | scripts/tests/test_formatting.py:70, assertRaisesRegex | Build rejects escaped text |

Every new composition test maps to its row above; none tests an unrelated behavior. Existing height overflow and missing-content checks remain green. Named task headings follow the user's instruction; the stock task validator reports no parseable coded task names, so dependencies and gate fields were inspected directly.
