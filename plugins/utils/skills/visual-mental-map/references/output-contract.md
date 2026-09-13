# Output contract

The manifest stores prose, LikeC4 view references, and a complete page plan. The builder validates and exports the project, then constructs Markdown and PDF. Previewing wireframes and inspecting the PDF are separate checks.

## Run

Use Python 3.10 or newer. The script declares ReportLab and Pillow through inline `uv` dependencies. The default CLI is pinned to `npx --yes likec4@1.53.0`, the exercised export contract. Use the matching Playwright Chromium installation. Follow the export error if it needs installation; a browser for another Playwright version may not work.

```bash
uv run /path/to/visual-mental-map/scripts/build_output.py /path/to/analysis.json \
  --output /path/to/output/visual-mental-map/topic
```

Without `uv`, install `reportlab>=4.4,<5` and `Pillow>=11,<13` in a virtual environment, then run the script with that Python. `--likec4-command '/absolute/path/to/likec4'` selects an existing CLI. It accepts an argument list parsed without a shell, not pipes, redirects, or environment assignments. `--font-dir` selects fonts named `DejaVuSans.ttf` and `DejaVuSans-Bold.ttf`; use it if the normal DejaVu Sans installation lacks a glyph.

Use a fresh output directory. The builder constructs the bundle in a temporary sibling directory and publishes it only after both documents succeed. On failure, the original manifest and project remain intact. Regenerate revisions to a new directory.

## Manifest

The input is UTF-8 JSON. All prose fields contain plain text. The builder escapes PDF markup and Markdown punctuation. Use `bullets` for lists and `sources` for citations; do not put Markdown, HTML, or code fences inside prose strings.

Required root fields:

- `schema_version`: integer `2` for page wireframes.
- `title`, `audience`, `objective`: non-empty strings. Audience and objective remain working context; they do not become a cover sheet.
- `project`: path to the isolated LikeC4 project, relative to the manifest or absolute.
- `summary`: non-empty array of opening paragraphs.
- `sections`: ordered, non-empty array. At least one section has a diagram.
- `pages`: ordered, non-empty array of page plans.

Optional fields are `sources`, `sources_title`, and `planning`. `sources_title` defaults to `Sources`; set it in the document's language. `planning` archives the outline, assumptions, deferred details, and reasons for layout choices without displaying them in the paper.

Each section has a unique `id`, a `title`, and a non-empty `paragraphs` array. IDs begin with a letter and contain letters, digits, underscores, or hyphens. Optional fields are `bullets`, `diagram`, `takeaway`, `bridge`, and `source_refs`. Bullets and source references are arrays of strings. Source references name IDs in the root `sources` array. A bridge connects to the next question.

Each diagram has non-empty strings `view`, `alt`, `caption`, and `scope`. `view` is an exact LikeC4 view ID and appears only once in the document. `alt` describes the image for Markdown readers. `caption` states what the graph teaches. `scope` names assumptions, exclusions, or deferred details.

Set `density_reason` for views with five or six visible blocks. It explains why those blocks belong to one question, without bypassing the limits. Optional `grid` specifies two rows of two computed node IDs for a compact graph; read the restrictions in [page-wireframes.md](page-wireframes.md#choose-the-graph-shape-for-its-cell).

A source has unique `id`, `title`, and `reference` strings. The reference names a document section, repository location, brief, or other evidence. Optional `url` must use HTTP or HTTPS. Put local paths in `reference`. Cite illustrative assumptions as assumptions rather than inventing external evidence.

## Page plan

Read the [page recipes](page-wireframes.md) before choosing cells. Every page has:

- `orientation`: `portrait` by default, or `landscape`. There is no automatic orientation change in a planned page.
- `columns` and `rows`: arrays of 1 to 12 positive finite weights. `[1, 1, 1, 1]` makes equal tracks; `[1, 2]` allocates twice as much usable space to the second track.
- `cells`: an ordered array that defines the reading order in both documents.

Every cell has zero-based `row` and `column`, optional `rowspan` and `colspan` defaulting to 1, and a non-empty `content` array. Spans merge adjacent tracks and their internal gutters. A cell cannot overlap another or extend beyond the grid. Fixed A4 margins, gutters, padding, and type sizes are defined in the wireframe reference.

Content references are:

| Reference | Included content |
| --- | --- |
| `intro` | Document title and summary |
| `<section-id>.text` | Section title, paragraphs, bullets, and source references |
| `<section-id>.diagram` | One graph with its caption and scope |
| `<section-id>.after` | Takeaway and bridge, when present |
| `sources` | Sources heading and complete source list, when present |

Place every existing part exactly once. Missing, repeated, and unknown references fail. The first part is `intro`, the last is `sources` when present, and `.text` parts preserve section order. `.after` follows its explanation. You can place a graph before its interpretation when that reading order teaches the question better. Keep the layout's visual order consistent with the declared order.

Each cell can have at most one graph. A 2×2 mosaic uses four graph cells. Prose can share a graph cell, but the builder reserves that prose and the captions before scaling the image. To place a text explanation beside four figures, span the text across two rows and allocate four neighboring cells to the figures.

This one-page plan combines an opening band, adjacent text and graph, and a closing band:

```json
"pages": [{
  "columns": [1, 1],
  "rows": [1, 3, 1],
  "cells": [
    {"row": 0, "column": 0, "colspan": 2, "content": ["intro"]},
    {"row": 1, "column": 0, "content": ["payment.text"]},
    {"row": 1, "column": 1, "content": ["payment.diagram"]},
    {"row": 2, "column": 0, "colspan": 2, "content": ["payment.after", "sources"]}
  ]
}]
```

It is geometry, not a promise that arbitrary text or a wide graph will fit. Use the runnable [example manifest](../assets/example/analysis.json) and [project](../assets/example/project/model.c4) to exercise the complete contract. The [mosaic example](../assets/example/mosaic.json) uses the same project and combines a tall text cell with four state figures on a landscape page.

## LikeC4 project

Use a self-contained directory with a root `likec4.config.json` and `.c4` or `.likec4` files. No symlinks or nested project configurations. The builder copies the project while excluding `.git`, `node_modules`, `dist`, `.venv`, and `__pycache__`. Keep the complete source model if needed, but select small views explicitly and define a small `index`.

The builder validates all source files and checks the computed views. More than six visible blocks or arrows, deeper nested containers, sequence lifelines, unknown views, stale snapshots, or dense views without a reason fail. In LikeC4 1.53.0, a clean validation reports zero `filteredFiles`; the builder checks `totalFiles` against the source count and requires zero `totalErrors`.

Native `.likec4.snap` files store compact placements and arrow-label clearance. LikeC4 performs the PNG rendering. Rebuilds do not accumulate offsets. Label backgrounds remain clear of their connector, but nearby nodes and other arrows still need visual inspection. The [CLI documentation](https://likec4.dev/tooling/cli/) describes the upstream commands; exact DSL syntax belongs to the sibling LikeC4 skill.

## Outputs and review

```text
topic/
  report.md
  report.pdf
  assets/
    analysis.json
    quality.json
    page-layout.json
    build-log.json
    model.json
    wireframes/page-1.svg
    images/<view-id>.png
    project/likec4.config.json
    project/model.c4
    project/.likec4/<view-id>.likec4.snap
```

The PDF contains exactly the planned pages, without a separate cover or automatic continuation pages. It embeds images and fonts. Markdown uses the declared reading order with relative image links and alt text; it does not reproduce exact PDF cell geometry. Move the whole folder to preserve those images.

`quality.json` records computed counts, label warnings, final graph dimensions, page assignment, and the smallest label-box estimate. `page-layout.json` records cell rectangles in points measured from the top-left, text height, image size, and used-height fractions. Cells below 45% height usage receive a review warning; intentional whitespace is allowed. `wireframes/` shows planned cell boundaries and reading order, which do not appear in the PDF.

Text overflow fails. A graph label-box estimate below 14 points also fails; enlarge or merge cells, reflow the graph, or split the explanation. The estimate accounts for PNG padding and the pinned exporter's 2× pixel ratio. It is a proxy for readable type, not proof of actual font size. Inspect captions, labels, connectors, and page balance at normal reading size. A passing count or metric alone is not visual QA.

Render all pages outside the bundle:

```bash
pdftoppm -r 110 -png /path/to/topic/report.pdf /tmp/visual-map-page
```

Rebuild from `assets/analysis.json` into a fresh folder to check portability. Its project path points to the adjacent archived project. `build-log.json` contains CLI diagnostics and original temporary paths for provenance.

Run regression checks in an environment with ReportLab:

```bash
uv run --with 'reportlab>=4.4,<5' python -m unittest discover \
  -s /path/to/visual-mental-map/scripts/tests -v
```

These checks cover graph limits, page geometry, omitted content, overlap, text overflow, and compact graph relationships. They do not replace real LikeC4 export or PDF inspection.

## Existing manifests

Schema version 1 remains readable for archived reports. It uses the older section layouts `stacked`, `text-left`, and `text-right`, with `image_fraction` from 0.45 to 0.70 and `page_orientation` set to `auto`, `portrait`, or `landscape`. Visual sections after the first start new pages; auto orientation chooses landscape when graph scale improves by more than 15%. Text-only sections flow naturally. Two-column Markdown uses HTML tables.

For new work, use version 2. To migrate, preserve section content, remove section `layout`, `image_fraction`, and `page_orientation`, then allocate every content part in `pages`. Version 2 rejects those section geometry fields so they cannot silently conflict with the page plan. Version 1 rejects `pages` rather than ignoring it.
