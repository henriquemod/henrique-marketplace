# Output contract

The manifest stores prose, LikeC4 view references, and a complete page plan. The builder validates and exports the project with LikeC4, computes the page geometry, writes `document.json`, and composes the PDF with Typst from `scripts/typst/report.typ`. Markdown is written from the same items. Previewing wireframes and inspecting the PDF are separate checks.

## Run

Use Python 3.10 or newer. The script declares `typst`, `Pillow`, and `PyMuPDF` through inline `uv` dependencies; the `typst` wheel bundles the compiler, so no system package is needed. The LikeC4 CLI is pinned to `npx --yes likec4@1.53.0`, the exercised export contract, and needs its matching Playwright Chromium; follow the export error if it asks for an installation.

```bash
uv run /path/to/visual-mental-map/scripts/build_output.py /path/to/analysis.json \
  --output /path/to/output/visual-mental-map/topic
```

Without `uv`, install `typst>=0.15,<0.16`, `Pillow>=11,<13`, and `pymupdf>=1.26,<2` in a virtual environment and run the script with that Python. `--likec4-command '/absolute/path/to/likec4'` selects an existing CLI; it is an argument list parsed without a shell. Fonts ship in the skill's `assets/fonts/` (Source Serif 4 and Inter, both OFL) and are embedded in every PDF; `--font-dir` points at another directory with the same file names.

Use a fresh output directory. The builder constructs the bundle in a temporary sibling directory and publishes it only after both documents succeed. On failure, the original manifest and project remain intact. Regenerate revisions to a new directory.

For a text preflight without LikeC4 or PNG export:

```bash
uv run /path/to/visual-mental-map/scripts/build_output.py /path/to/analysis.json \
  --measure-only --model /path/to/previous/assets/model.json --output /tmp/topic-measure
```

`--model` is optional. Measurement looks for `model.json` beside the manifest, then in its `assets/` directory. It uses cached view bounds for placeholders; missing views use a provisional 400 × 250pt rectangle and have no label estimate. Cached bounds may be stale after graph edits. With missing views, legend height is also provisional. Prose wrapping uses the same Typst template, fonts, widths, and captions as a full build. Overflow and undersized labels become report warnings so every cell can be measured. This mode writes `document.json`, `page-layout.json`, `quality.json`, the template, and wireframes under `assets/`; it produces no PDF, Markdown, or images and does not validate the current LikeC4 source.

Both modes print a table before the result JSON: one row per cell with page, content references, cell height, text height, image dimensions, used fraction, smallest label estimate, and warnings. `--json` suppresses the table for tooling. Both modes also write structured `assets/diagnostics.json`; full builds remain pending review until the review command succeeds. Use real measurements instead of character-count estimates. A cached LikeC4 1.53.0 build took about 20 seconds in the reported 13-page case, fast enough to iterate directly; this is not a fixed runtime guarantee or a 90-second minimum.

## Manifest

The input is UTF-8 JSON, `schema_version: 2`. All prose fields are plain text; the builder escapes Markdown punctuation and Typst reads strings verbatim. Use `bullets` for lists and `sources` for citations; do not put Markdown, HTML, or code fences inside prose strings.

Required root fields:

- `schema_version`: integer `2`.
- `title`, `audience`, `objective`: non-empty strings. Audience and objective remain working context and are archived, but never printed automatically.
- `project`: path to the isolated LikeC4 project, relative to the manifest or absolute.
- `summary`: non-empty array of opening paragraphs. In the Pyramid style this is the answer.
- `sections`: ordered, non-empty array. At least one section has a diagram.
- `pages`: ordered, non-empty array of page plans.

Optional root fields:

- `style`: `progressive` (default), `pyramid`, `narrative`, or `imrad`. See [writing-styles.md](writing-styles.md) for what each changes.
- `language`: BCP-47 tag, default `en`. Sets Typst hyphenation and picks the label table. Tables exist for `en`, `pt-BR`, and `es`.
- `labels`: overrides for `figure`, `sources`, `answer`, `limits`, `legend`, `contents`, `audience`, `date`. Use it for other languages or house terms. `sources_title` still works as an alias for `labels.sources`.
- `legend`: use `"local"` for new reports. Each figure receives a key for the appearances it introduces; the key stays inside its figure block and counts toward its height. Legacy `true` adds a document-wide `legend` content part that must be placed in a cell. `false` omits keys. Every named element, deployment node, and relationship kind shown with a legend needs `notation`. Notation is reader-facing text; internal kind names remain in diagnostics only.
- `groups`: named arrays of content references that form coherent explanations, described below. Required by the skill for new reports; older manifests still build with warnings for ungrouped sections.
- `cover`: `true` adds a cover page with title, optional `subtitle`, and optional `date`.
- `subtitle`: non-empty text intended for the cover. To print the working objective, explicitly copy it here.
- `toc`: `true` adds a contents page listing the section headings. The PDF outline exists regardless.
- `date`: free text shown on the cover.
- `sources`, `planning`: as below.

Each section has a unique `id` and a `title`. IDs begin with a letter and contain letters, digits, underscores, or hyphens. `paragraphs` is a non-empty array for text-only sections; sections with a diagram may omit it or use `[]` when the caption carries the explanation. Array entries must still be non-empty strings. Optional fields are `bullets`, `diagram`, `takeaway`, `bridge`, and `source_refs`. Source references name IDs in the root `sources` array and render as numbered markers. Add a takeaway or bridge only for a new consequence or a connection the reader needs.

Each diagram has non-empty strings `view`, `alt`, and `caption`. `view` is an exact LikeC4 view ID and appears only once in the document. `alt` describes the image for Markdown readers. `caption` states what the graph teaches; the builder prefixes it with the figure number. Optional `scope` must be non-empty when supplied. Use it for assumptions, exclusions, or deferred details not already stated beside the figure; in the IMRaD style it is labeled as limits. Omission produces no scope line or empty limits label in either output. Material qualifications must remain in the caption or adjacent prose even when `scope` is omitted.

Set `repeat_legend: true` inside a diagram to repeat all symbols used by that figure. By default only newly introduced appearances receive a local key. Reusing a symbol on a later page without repeating its key produces a review warning. Changed appearances of a kind are preserved in the key and reported for consistency review.

Set `density_reason` for block views with five or six visible blocks. Optional `grid` specifies two rows of two computed node IDs for a compact graph; see [page-wireframes.md](page-wireframes.md#choose-the-graph-shape-for-its-cell). Sequence views accept neither.

A source has unique `id`, `title`, and `reference` strings. Optional `url` must use HTTP or HTTPS; put local paths in `reference`. Sources are numbered in array order.

`planning` archives the outline, the style choice and its reason, the two page plans compared, assumed knowledge, deletion decisions, and deferred details. It is not rendered. Keep diagnostic notes here when only the author needs them; link separate supporting material when readers need the evidence. Keep decision-changing caveats and source citations in the main document.

## Page plan

Read the [layout catalogue](page-wireframes.md#the-layout-catalogue) before choosing cells. Every page has:

- `orientation`: `portrait` by default, or `landscape`.
- `columns` and `rows`: arrays of 1 to 12 positive finite weights.
- `cells`: an ordered array that defines the reading order in both documents.

Every cell has zero-based `row` and `column`, optional `rowspan` and `colspan` defaulting to 1, and a non-empty `content` array. Spans merge adjacent tracks and their gutters. A cell cannot overlap another or extend beyond the grid.

Content references:

| Reference | Included content |
| --- | --- |
| `intro` | Document title and summary |
| `<section-id>.text` | Section heading, any paragraphs or bullets, and citation markers; still required without paragraphs |
| `<section-id>.diagram` | One numbered figure with its caption and optional scope |
| `<section-id>.after` | Takeaway and bridge, when present |
| `legend` | Legend of kinds used, when `legend` is true |
| `sources` | Sources heading and numbered list, when present |

Place every existing part exactly once. Missing, repeated, and unknown references fail. The first part is `intro`, the last is `sources` when present, and `.text` parts preserve section order. `.after` follows its explanation. A graph may precede its interpretation. A legacy document-wide `legend` can be placed anywhere. New reports should use local keys so readers need not reach the closing page to decode the figures.

Each cell can have at most one graph. Prose can share a graph cell; the builder measures every block, gap, caption, and local key before scaling the image. It places blocks using those measurements instead of allowing implicit paragraph spacing to collapse. Figure captions and keys remain attached to their graph.

```json
"pages": [{
  "columns": [1, 1.1],
  "rows": [1, 1.05],
  "cells": [
    {"row": 0, "column": 0, "content": ["intro"]},
    {"row": 0, "column": 1, "rowspan": 2, "content": ["boundary.diagram"]},
    {"row": 1, "column": 0, "content": ["boundary.text", "boundary.after"]}
  ]
}]
```

Three runnable manifests share the [example project](../assets/example/project/model.c4): [analysis.json](../assets/example/analysis.json) (Progressive, a compact grid and a paired comparison), [mosaic.json](../assets/example/mosaic.json) (a landscape mosaic of one-block states), and [pyramid.json](../assets/example/pyramid.json) (Pyramid with cover, a sequence view, relationship kinds, a deployment view, and a legend). They demonstrate layout and vocabulary choices, not mandatory story templates.

[experienced.json](../assets/example/experienced.json) uses the same project for shop engineers placing a new dispatch effect. It omits generic checkout definitions and the boundary overview. The summary adds the implementation consequence and delivery risk; the figure caption carries the release condition and scenario limit, without separate paragraphs, scope, or recap. Review what each adds for that audience, not its length.

## Explanation groups

```json
"groups": [
  {
    "name": "Why payment releases packing",
    "content": ["payment.text", "payment.diagram", "payment.after"]
  }
]
```

Use existing content references. Names must be nonempty and unique; member references must be nonempty, unique within the group, and known. The agent declares membership using its understanding of the explanation. A group may span sections, and different groups may share a contextual part. A group does not duplicate rendered content or choose page breaks.

The renderer measures a stacked fresh-page candidate in document reading order at the widest member cell width, capped by the narrowest member page body. Figures use the minimum size allowed by their label estimate, within that width and native size. The candidate includes the actual caption and local key. Read `group-layout.json` for width, height, available height, page assignments, and label fit. Cached or provisional bounds do not prove final graph fit.

A group that spans pages produces a warning saying whether this candidate fits. A failed candidate does not rule out a better grid. Rebalance space, try a different allocation, or split at a meaningful boundary. The renderer never rewrites text or reduces type size.

## LikeC4 project

Use a self-contained directory with a root `likec4.config.json` and `.c4` or `.likec4` files. No symlinks or nested project configurations. The builder copies the project while excluding `.git`, `node_modules`, `dist`, `.venv`, and `__pycache__`. Keep the complete source model if needed, but select small views explicitly and define a small `index`.

The builder validates all source files and checks the computed views against the builder rules in the skill's "Keep every view readable" section: block, arrow, lifeline, message, color, and shape limits, nesting depth, stale snapshots, unknown views, dense views without a reason, and legend notation. It checks `totalFiles` against the source count and requires zero `totalErrors`. `filteredFiles` depends on the CLI's file selection and is not an error count.

Block views get native `.likec4.snap` files that offset arrow labels from their connectors. Sequence views are exported with the CLI's `--seq` flag and keep LikeC4's own layout. Label backgrounds stay clear of connectors, but nearby nodes and other arrows still need visual inspection.

## Outputs and review

```text
topic/
  report.md
  report.pdf
  assets/
    analysis.json
    document.json
    quality.json
    page-layout.json
    group-layout.json
    diagnostics.json
    review.json
    review-status.json
    build-log.json
    model.json
    typst/report.typ
    wireframes/page-1.svg
    images/<view-id>.png
    project/likec4.config.json
    project/*.c4
    project/.likec4/<view-id>.likec4.snap
```

The PDF contains the optional cover and contents pages followed by exactly the planned pages. It embeds images and fonts, carries a PDF outline of the section headings, a running header with the document title and current section, and page numbers. Markdown uses the declared reading order with relative image links, figure numbers, numbered sources, and a text legend; it does not reproduce cell geometry. Move the whole folder to preserve the images.

`document.json` is what Typst drew: every item in every cell with its geometry in points, figure numbers, label heights, legend entries, and labels. `assets/typst/report.typ` is the template that drew it, copied for reproducibility. `quality.json` records computed counts, colors, shapes, warnings, final graph dimensions, page assignment, the smallest label-box estimate, and the document-level legend and warnings. `page-layout.json` records cell rectangles, text height, image size, used-height fractions, smallest label estimates, and page lints. Each cell also lists its blocks with content reference, kind, width, height, vertical offset, and preceding gap. Cells under 45% use trigger a warning except those containing only `.after` parts. `wireframes/` shows planned cell boundaries and reading order.

Text overflow fails. A graph label-box estimate below 14 points fails; enlarge or merge cells, reflow the graph, or split the explanation. The estimate uses the PNG dimensions, the exporter's 2× pixel ratio, and the drawn size; it is a proxy for readable type, not proof of actual font size. Inspect captions, labels, connectors, and page balance at normal reading size. A passing metric alone is not visual QA.

`quality.json` does not certify relevance or appropriate reading depth. Before page planning and again on the rendered document, remove paragraphs and diagrams whose deletion loses no needed information for this audience. Preserve source attribution and material caveats. Do not turn word, paragraph, or page counts into semantic pass/fail thresholds.

### Review warnings before delivery

`diagnostics.json` combines graph, cell, and explanation warnings with affected content, measurements, and suggested repairs. Editorial warnings do not stop construction. Defaults are cells below 45% used, gaps above 36 points between vertically aligned cells, text blocks taller than 40% of usable page height, and headings taller than three measured lines. A split explanation also warns with its candidate fit. These are prompts for contextual judgment, not automatic editing instructions.

Structural failures still stop a full build. Measurement mode preserves overflowing content and reports structural errors so the agent can repair every affected block in one pass. It cannot be approved for delivery.

A full build writes `review.json` with the artifact digest, an empty `visual_inspection` field, and one decision per warning. Inspect the rendered PDF, fix problems through the input manifest, and rebuild to a fresh output folder. For each warning intentionally retained, fill its `reason` with the document-specific justification. Keep the generated `warning` object unchanged. Fill `visual_inspection` with what was inspected and the result.

```bash
python3 /path/to/visual-mental-map/scripts/document_quality.py /path/to/topic \
  --review /path/to/topic/assets/review.json
```

The command rejects missing or duplicated decisions, empty reasons, stale artifacts, structural errors, and missing visual inspection. A successful review writes `review-status.json` with `status: "ready"` and the accepted reasons. Rerun it immediately before delivery. Changes to the PDF, Markdown, drawn document, layout, or quality report invalidate the previous acceptance. A failed review resets the stored status to pending. The digest establishes which artifact was reviewed; it does not prove that a human or agent actually inspected its pages.

Render all pages outside the bundle:

```bash
pdftoppm -r 110 -png /path/to/topic/report.pdf /tmp/visual-map-page
```

PyMuPDF, already included with the builder, can also render pages when Poppler is unavailable:

```bash
uv run --with pymupdf python - /path/to/topic/report.pdf /tmp/visual-map-page <<'PYTHON'
import sys
import pymupdf
with pymupdf.open(sys.argv[1]) as pdf:
    for number, page in enumerate(pdf, 1):
        page.get_pixmap(matrix=pymupdf.Matrix(1.5, 1.5)).save(f"{sys.argv[2]}-{number}.png")
PYTHON
```

Rebuild from `assets/analysis.json` into a fresh folder to check portability. Its project path points to the adjacent archived project. `build-log.json` contains CLI diagnostics for provenance.

Run the regression checks with Typst, Pillow, and PyMuPDF for PDF text assertions:

```bash
uv run --with 'typst>=0.15,<0.16' --with 'Pillow>=11,<13' --with pymupdf python -m unittest discover \
  -s /path/to/visual-mental-map/scripts/tests -v
```

From the marketplace root, `npm run test:visual-mental-map` runs the same suite, and `npm test` includes it.

They cover the manifest contract, graph and sequence limits, color and shape caps, nesting depth, single use of each view, legend rules, page geometry, rhythm and measure lints, the layout catalogue, arrow-label clearance, figure and source numbering, Markdown escaping and mirroring, the shipped example manifests, and the Typst template's overflow and label failures. They do not replace a real LikeC4 export or reading the PDF.

## Older manifests

Schema version 1, the pre-wireframe format with per-section `layout`, `image_fraction`, and `page_orientation`, is no longer built. Version 2.0.0 of this skill removed it together with the ReportLab renderer; the builder names the last version that built it. To migrate, keep the section content, remove those three fields, and allocate every content part in `pages`. Existing version 2 manifests retain their content contract and may need cell adjustments for explicit spacing; `style`, `language`, `legend`, `cover`, `toc`, and `labels` are optional additions.
