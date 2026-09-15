# Visual mental map document formatting

## Problem Statement

The supplied five-page report fits its cells but separates related explanations, stretches heading text, mislabels running headers, and puts the legend after every figure. The agent needs deterministic rendering and measured diagnostics while retaining editorial judgment.

## Goals

Produce consistently formatted blocks, measure coherent explanations, and require review of every warning before delivery. Preserve the existing Python, Typst, and LikeC4 pipeline.

## Out of Scope

Automatic prose rewriting, semantic inference of explanation groups, a new layout engine, changes to graph selection, installation into host caches, and remote publication are excluded. The supplied PDF is reference evidence, not editable source material.

## Assumptions & Open Questions

| Decision | Chosen default | Rationale |
| --- | --- | --- |
| Existing reports | Keep schema version 2 and support existing manifests | The new fields extend the current contract |
| Typography | Keep shipped fonts, font sizes, A4 geometry, and margins | The defects concern formatting and placement |
| Content editing | The renderer never rewrites prose | The agent holds the editorial context |
| Group fit | Measure a stacked candidate on a fresh page at the widest member cell width, capped by the page body | This gives a concrete candidate, not a claim to search all possible layouts |
| Warning thresholds | Sparse cell below 45%, gap above 36pt, text block above 40% of usable page height, heading above three lines | These are review prompts, not editorial bans |
| Legends | New manifests use local legends; legacy document legends remain supported | Existing reports remain rebuildable |
| Review record | Match warning decisions to the rendered document and diagnostic contents | A changed report must not inherit stale acceptance |

Open questions: none. The user confirmed the design and requested implementation. Input validation, stale review state, failure output, and local file lifecycle apply. Authentication, payments, and external service state changes do not apply.

## User Stories

### Consistent rendered blocks

Acceptance Criteria:
1. The renderer SHALL use left-aligned, unhyphenated headings and explicit spacing between adjacent blocks.
2. The renderer SHALL retain the existing font sizes and apply unforced word spacing to lists and references.
3. WHEN blocks are rendered THEN the builder SHALL report each block's content reference, kind, measured width, height, and vertical offset using the same composition used for the PDF.
4. WHEN a page starts with a figure THEN its running header SHALL name that figure's section instead of the preceding page's section.
5. IF text exceeds its allocated width or height, cells overlap, or required content is missing THEN the full build SHALL fail without publishing a partial bundle.

### Measured editorial diagnostics

Acceptance Criteria:
1. WHEN an agent declares an explanation group THEN the builder SHALL validate its name and nonempty unique content references and measure a fresh-page candidate without rewriting its content.
2. WHEN a group spans pages THEN the builder SHALL warn with its name, member references, pages, measured candidate width and height, available height, and whether that candidate fits.
3. WHEN a cell is sparse, vertically separated by more than 36pt from the next aligned cell, contains a text block taller than 40% of the usable page, or has a heading taller than three rendered lines THEN the builder SHALL emit a warning with location, measurements, and a suggested repair.
4. WHEN a group cannot fit on a fresh page THEN the builder SHALL recommend a meaningful split without rejecting the content or reducing text size.
5. WHEN a build has editorial warnings THEN it SHALL still produce a reviewable artifact and mark delivery review as pending.
6. WHEN every warning is accepted with a nonempty reason and visual inspection is recorded against the current artifact THEN the review command SHALL record a ready verdict beside the build diagnostics.
7. IF review decisions are missing, duplicated, stale, or try to accept a structural error THEN the review command SHALL fail and SHALL NOT report ready.
8. WHILE graph bounds are provisional or the build is measurement-only the review command SHALL refuse to certify delivery.

### Local diagram keys

Acceptance Criteria:
1. WHEN local legends are enabled THEN the builder SHALL place each newly introduced symbol's notation beside its first figure, inside the figure block and included in its measured height.
2. WHEN a diagram requests a repeated legend THEN the builder SHALL repeat the symbols that diagram uses without unrelated entries.
3. WHEN a figure reuses a symbol whose last key is on an earlier page without repeating it THEN the builder SHALL warn that the reader must look back.
4. The PDF and Markdown legends SHALL display reader-facing notation instead of internal kind names.
5. WHEN a kind changes its drawn appearance THEN the builder SHALL preserve that appearance in the local key and warn about the inconsistency.

### Skill delivery workflow

Acceptance Criteria:
1. The skill SHALL require group declarations, deterministic measurement, warning review with reasons, and visual inspection for new reports.
2. The skill SHALL document defaults, measured candidate limitations, local legend repetition, and the review command with a runnable example.
3. The regression suite SHALL cover the supplied report's typography, stale header, split explanation, spacing, and legend failures through observable measurements or rendered output.

## Requirement Traceability

All named acceptance criteria are verified in validation.md, with assertion evidence and independent fault injection. Requirement codes are omitted at the user's request.

## Success Criteria

All existing regressions and new outcome tests pass. A fresh verifier checks acceptance criteria and injects behavior faults in isolation. A rendered example passes visual inspection and records every accepted warning.
