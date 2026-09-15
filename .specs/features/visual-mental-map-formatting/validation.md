# Document formatting validation

## Validation: PASS

Date: 2026-09-15. Independent verifier, separate from the implementation author.
Spec: `.specs/features/visual-mental-map-formatting/spec.md`.
Initial diff checked: `f11153d..ac3107c`. Final re-verification: `f11153d..b8394df`.

The implementation passes 94 tests and the rendered example is readable. Initial verification found two rendering faults that survived the original 92 tests. Commit `b8394df` adds assertions at the PDF boundary. Independent re-verification killed both faults and the existing stale-artifact fault. No ranked gaps remain.

## Task completion

| Named task | Implementation status | Verification status |
| --- | --- | --- |
| Consistent block composition | Complete | Checked after PDF spacing/size regression was added |
| Measured diagnostics and review | Complete | Checked |
| Local legend placement | Complete | Checked after drawn-fill regression was added |
| Skill workflow and rendered example | Complete | Documentation, validator, example, rebuild, and independent verification checked |

## Spec-anchored acceptance criteria

Paths below starting with `scripts/` are under `plugins/utils/skills/visual-mental-map/`. Each row corresponds to one named-story acceptance criterion, in the spec's order.

| Criterion | Expected outcome from the spec | Evidence and assertion | Verdict |
| --- | --- | --- | --- |
| Consistent blocks: headings and spacing | Left-aligned, unhyphenated headings; explicit adjacent gaps | `scripts/tests/test_formatting.py:27`, `assertLess(por[0] - gate[2], 8)`; `:65`, exact complete-word list; `:35`, exact `[0, 6, 6]` gaps; `:39`, PDF displacement equals measured height plus 6pt | Covered |
| Consistent blocks: type sizes, lists, references | Retain existing type sizes and avoid forced word spacing in lists/references | The template preserves 23pt title and 14pt section sizes. Added `scripts/tests/test_formatting.py:83`, `assertLess(max(gaps), 4)`, checks actual body/list/reference spacing; `:84` asserts the exact rendered size set `{10.5, 9.5, 9}` for body, source, and reference marker. The justification fault now fails this PDF assertion | Covered after fix |
| Consistent blocks: measurements | Every block reports its reference, kind, width, height, and vertical offset from the PDF composition | `scripts/tests/test_formatting.py:35` and `:39` compare measured gaps and PDF positions. The independent probe below additionally asserted exact reference/kind, width equal to cell width minus 12pt padding, positive height, and cumulative offsets for all blocks | Covered, including independent probe |
| Consistent blocks: figure-first running header | Figure's current section replaces the preceding section | `scripts/tests/test_formatting.py:57`, `assertEqual(pdf[1].get_text(clip=...).strip(), "Current topic")` | Covered |
| Consistent blocks: structural failures | Width/height overflow, overlapping cells, and missing content reject a full build without publishing a partial bundle | `scripts/tests/test_formatting.py:69`, width exception; `scripts/tests/test_compose.py:44`, height exception; `scripts/tests/test_wireframes.py:38`, overlap exception; `:44`, missing diagram exception. Publication is inside a temporary directory at `scripts/build_output.py:654`, with destination rename only after composition and diagnostics at `:725` | Covered by error assertions and publication-path inspection; publication failure itself was not fault-injected |
| Diagnostics: declared explanation groups | Validate names and nonempty unique known references; measure without changing prose | `scripts/tests/test_document_quality.py:49`, unknown reference rejected; `:54`, duplicate member rejected; `:59`, blank name rejected; `:89`, exact original summary preserved. Input branches for empty arrays, duplicate names, and invalid types inspected in `scripts/document_quality.py:10` | Covered |
| Diagnostics: split explanations | Warning identifies group, members, pages, candidate width/height, available height, and fit | `scripts/tests/test_document_quality.py:68`, pages exactly `[1, 2]`; `:69`, exact references; `:70`, fit true; `:71`, 487.276pt width; `:72`, measured height below available height | Covered |
| Diagnostics: sparse cells, gaps, large text, long headings | Warnings carry location, measured threshold violation, and suggested repair | `scripts/tests/test_document_quality.py:95`, fraction below .45; `:96`, gap above 36pt; `:97`, repair names row allocation; `:104`, warning severity; `:105`, height exceeds recommended maximum; `:111`, exact `intro` location; `:112`, heading height exceeds three lines | Covered |
| Diagnostics: group does not fit | Recommend meaningful split; retain content and type sizes | `scripts/tests/test_document_quality.py:81`, fit false; `:82`, suggestion contains `meaningful boundary`; `:89`, content preserved | Covered for the split-group case specified by the diagnostic workflow |
| Diagnostics: warning-bearing builds | Reviewable output remains pending | `scripts/tests/test_document_quality.py:98`, status exactly `pending`; full-bundle fixture composes a real PDF before exercising review at `:115` | Covered |
| Diagnostics: complete review | Every warning has a nonempty reason, inspection is recorded, verdict becomes ready | `scripts/tests/test_document_quality.py:119`, status exactly `ready`; `:120`, decisions preserved exactly; `:121`, persisted status ready | Covered |
| Diagnostics: invalid review | Missing, duplicate, stale, and structural-error decisions cannot report ready | `scripts/tests/test_document_quality.py:128`, missing reason rejected; `:136`, omitted warning rejected; `:144`, duplicate rejected; `:157`, structural error rejected; `:165`, empty inspection rejected; `:175`, changed PDF rejected; `:177`, persisted status pending | Covered; stale-PDF mutation killed |
| Diagnostics: provisional bounds or measurement-only output | Delivery certification refused | `scripts/tests/test_document_quality.py:182`, requires `full build`. Provisional graph bounds are only introduced by measurement mode in `scripts/build_output.py:553`; full builds export actual views and images | Covered |
| Local keys: first use | Newly introduced symbol notation belongs to the figure and increases its measured height | `scripts/tests/test_local_legends.py:58`, notation appears in PDF; `:61`, key follows caption; `:62`, key stays inside page body; `:70`, measured caption/key height exceeds the version without a key | Covered |
| Local keys: explicit repetition | Repeat only this figure's symbols | `scripts/tests/test_local_legends.py:88`, exact one-entry notation list; `:89`, no look-back warning | Covered |
| Local keys: distant earlier key | Later reuse without repetition warns | `scripts/tests/test_local_legends.py:76`, no redundant key; `:78`, warning page exactly 2; `:79`, exact `later.diagram` reference | Covered |
| Local keys: reader-facing notation | PDF and Markdown use notation, omit internal kind names | `scripts/tests/test_local_legends.py:58`, PDF notation; `:63`, no internal kind; `:65`, Markdown notation; `:66`, no internal kind in Markdown | Covered |
| Local keys: changed appearance | Preserve the drawn appearance and warn | `scripts/tests/test_local_legends.py:97` checks fill metadata; `:98` checks the warning. Added `:116` and `:117` assert the actual blue and amber PDF vector fills `(0.231, 0.51, 0.965)` and `(0.639, 0.345, 0.161)`. The forced-fill fault now fails on the drawn color | Covered after fix |
| Workflow: required editorial steps | New reports declare groups, measure, explain warning acceptance, and inspect all pages | `SKILL.md:80`, group declaration and measurement; `:82`, shared renderer; `:106`, every-page inspection, warning reasons, and review command. Direct documentation inspection confirmed all four obligations | Covered by instruction inspection |
| Workflow: documented contract | Defaults, candidate limitations, local repetition, runnable review example | `references/output-contract.md:108`, groups and candidate limitations; `:166`, defaults and review; `:175`, executable command. The example manifest uses local legend/group declarations and the existing example records ready | Covered by documentation and example inspection |
| Workflow: supplied failure regressions | Observable typography, header, split-explanation, spacing, and legend checks | `scripts/tests/test_formatting.py:27`, title spacing; `:57`, header; `scripts/tests/test_document_quality.py:68`, split explanation; `scripts/tests/test_formatting.py:39`, rendered block spacing; `scripts/tests/test_local_legends.py:61`, key placement | Covered for the listed report failures; both specific gaps above are resolved |

All twenty-one criteria have matching evidence after re-verification. The two original regression gaps are resolved. No spec-precision gap was needed: natural spacing and preserving an explicitly changed color define observable outcomes.

### Independent block metadata probe

The following assertions were run against a real composed document from the existing `DocumentQuality.full_bundle()` fixture. `doc` came from the generated `assets/document.json`; `measured` came from `compose_pdf(doc, output, FONTS)`. Every assertion passed.

```python
for page in doc["pages"]:
    for cell in page["cells"]:
        row = next(m for m in measured if m["page"] == page["number"] and m["order"] == cell["order"])
        cursor = 0
        for item, block in zip(cell["items"], row["blocks"], strict=True):
            assert block["ref"] == item["ref"]
            assert block["kind"] == item["kind"]
            assert abs(block["width_pt"] - (cell["w"] - 12)) < .01
            assert block["height_pt"] > 0
            cursor += block["gap_pt"]
            assert abs(block["y_pt"] - cursor) < .01
            cursor += block["height_pt"]
```

## Initial discrimination sensor

Each mutation ran separately in a complete temporary copy of the skill. The full 92-test command ran against that copy. All temporary copies were deleted. No real implementation or test file was mutated.

| Behavior fault | Exact location and change | Outcome |
| --- | --- | --- |
| Restore forced list/reference justification | `scripts/typst/report.typ:21`, change global `justify: false` to `justify: true`; leave the explicit heading/caption rules intact | SURVIVED, 92 passed |
| Ignore changed artifact bytes | `scripts/document_quality.py:54`, replace `digest.update(path.read_bytes() if path.exists() else b"missing")` with `digest.update(b"ignored")` | KILLED, `test_a_changed_pdf_invalidates_previous_acceptance` fails at `test_document_quality.py:175` because the required ValueError is not raised |
| Lose changed local-key color | `scripts/typst/report.typ:134`, replace `legend(f.key)` with `legend((..f.key, elements: f.key.elements.map(e => (..e, fill: "#dbeafe"))))` | SURVIVED, 92 passed |

Lightweight depth, three faults: one killed and two survived. A preliminary equivalent fill fault in the shared swatch renderer also survived; the final attempt above targets the newly introduced local-key invocation specifically.

Real worktree porcelain before and after each sensor batch was exactly:

```text
?? report.pdf
```

The supplied untracked PDF was preserved. The parent was notified when the baseline checks finished so subsequent fixes would not overlap the sensor. This report and script-managed lesson records are the verifier's only repository writes.

## Rendered outcome and portability

I rendered and inspected the single page of `output/visual-mental-map/formatting-example/report.pdf` at 1.3 scale with PyMuPDF. The title is naturally spaced, summary and section remain adjacent, the two-node diagram is readable, its caption/key stay together, and the source is in the same column. No clipped text or missing diagram was observed. This is verifier visual inspection, not a claim of interactive user UAT.

The example has no editorial warnings and already records a ready review. The parent independently rebuilt the archived `assets/analysis.json` into `/tmp/report-formatting-portable` and reported byte-identical PDF, Markdown, page-layout, and group-layout files. That supporting check was performed by the parent; it was not rerun by this verifier.

## Final build gate and test integrity

- `npm run test:visual-mental-map`: 94 passed, 0 failed, 0 skipped, 1.844 seconds of unittest execution. The initial 92-test gate also passed.
- Baseline supplied by the author: 65 tests. Final diff inspection confirms 29 added test methods, including the two verification fixes, and no deleted test methods or weakened prior assertions.
- `python3 /home/henrique/.codex/skills/.system/skill-creator/scripts/quick_validate.py plugins/utils/skills/visual-mental-map`: `Skill is valid!`.
- `git diff --check f11153d..b8394df`: exit 0.
- The completion validator rejected the initial FAIL report as required. Against the final PASS report, `validate_state.py visual-mental-map-formatting` exits 0 with zero errors.

## Test review and scope

Guidelines applied: engineer `test-principles/SKILL.md`, its `references/rules.md` and `references/review-mode.md`, and spec-driven `references/validate.md`.

All 27 new tests map to named requirements or their input/review boundaries. The five formatting tests cover title spacing, explicit gaps, running header, heading hyphenation, and width rejection. The seventeen diagnostic tests cover three group-validation boundaries, two candidate-fit outcomes, retained oversized content, three measured warning classes, successful review, and seven invalid-review boundaries. The five local-key tests cover first use, distant reuse, repetition, changed appearance, and relationship colors. Existing assertions were retained.

The following two initial findings were resolved by the new rendered-output tests in `b8394df`:

- `scripts/tests/test_formatting.py:19`: missing: title spacing does not guard list/reference spacing or retained font sizes. Add PDF-coordinate and text-size assertions on wrapped list/reference text.
- `scripts/tests/test_local_legends.py:97`: wrong-level: the changed-color assertion stops at metadata although the requirement concerns the PDF. Assert the actual local-key fill in the rendered PDF. Apply the same boundary choice to the relationship-color assertion at `:107`.

The implementation reuses the existing renderer and dependencies, leaves editorial text unchanged, and limits production changes to the report pipeline. No speculative service or unrelated feature was added. The original verdict concerned regression strength; neither finding demonstrated a defect in the unmodified example. The two added tests cover those rendering risks and fail for the injected faults.

## Resolved fix tasks

### Preserve typography in observable checks

Status: resolved in `b8394df`.
Where: `scripts/tests/test_formatting.py`.
Root cause: the title test exercises the heading-specific left alignment; switching global paragraph justification back on does not alter that assertion.
What: render representative wrapped list/reference lines, assert natural word gaps and the retained sizes at the PDF boundary.
Done when: the unmodified renderer passes and restoring global `justify: true` fails for stretched list/reference spacing, with no unrelated failure.

### Check the drawn local-key appearance

Status: resolved in `b8394df`.
Where: `scripts/tests/test_local_legends.py`.
Root cause: correct `document.json` fill metadata can be ignored by Typst without changing any current assertion.
What: inspect PDF drawing colors for a key whose kind changes to amber. Relationship color metadata remains checked separately by the existing test.
Done when: the original renderer passes and forcing all local element fills to `#dbeafe` fails for the wrong drawn key color.

## Traceability and next action

The four implementation tasks and both verification fixes are complete. No source or test files were edited by this verifier. Two grounded candidate lessons were recorded through the skill script in `.specs/lessons.json` and `.specs/LESSONS.md` after the initial FAIL report. No further lessons were added for the clean re-verification.


## Final independent re-verification

The verifier read both added tests in `ac3107c..b8394df`, ran the full 94-test gate, then independently repeated all three exact faults in fresh temporary skill copies. Each fault produced one named assertion failure; there were no import, syntax, timeout, or unrelated failures.

| Fault | Observed failed assertion | Outcome |
| --- | --- | --- |
| Restore global justification | `scripts/tests/test_formatting.py:83`: measured word gap `6.44964599609375` is not below 4pt | Killed |
| Ignore artifact bytes | `scripts/tests/test_document_quality.py:175`: required changed/stale ValueError was not raised | Killed |
| Force all local-key fills to `#dbeafe` | `scripts/tests/test_local_legends.py:116`: expected blue fill missing; actual vector fill was `(0.859, 0.918, 0.996)` | Killed |

Final sensor: three injected, three killed, zero survived. The new color test also asserts amber on the second page at `scripts/tests/test_local_legends.py:117`; its expected values correspond to the supplied node colors, not a snapshot of arbitrary output.

All temporary copies were deleted. Porcelain before and after, excluding only this report and the two script-owned lesson files, was exactly `?? report.pdf`. The supplied PDF remained untouched. The parent performed no concurrent production edits during the final sensor.

Final outcome: all checks complete, no unresolved ranked gaps, ready for the parent to record completion.
