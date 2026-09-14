# Compose the page before fitting the graph

Use a quiet editorial grid. The reference sketches divide a page into small cells, then merge cells into text bands, graph panels, and tall columns. Their colored outlines explain allocation; they are not decorations for the finished paper.

## Page vocabulary

A4 pages have 48-point margins, 16-point gutters, and 6-point cell padding. Headers and page numbers sit outside the cells. Use the same typography throughout: 10.5-point body text with 15-point leading, 14-point section headings, and 9.5-point captions. The main title is 23 points. Do not change these sizes to force a fit.

Start with four equal columns and eight equal rows. Merge two rows into a band, two columns into a half-page block, or several rows into a tall block. Track weights can differ: `[1, 2]` gives the second column twice the usable width. A cell span includes the gutters between the tracks it spans. Every page can have its own track weights while keeping the same margins, gutters, and typography.

A cell groups content that the reader should read together. A text cell can contain several related paragraphs or section parts. A graph cell contains one graph, its caption, and scope, with optional related prose. Four small graph cells can form a mosaic. Cells can remain empty, but do not leave accidental holes or fill space with redundant prose.

## Reusable page recipes

Use these recipes as starting geometry, not a fixed number of figures or pages. The [wireframe sheet](../assets/wireframe-patterns.svg) shows their proportions. Adapt the rows to measured content before exporting the final document.

| Recipe | Allocation | Best fit | Watch for |
| --- | --- | --- | --- |
| Stacked | Full-width text, graph, text, graph bands | Two connected explanations with wide graphs | Repeated context or shallow graph strips |
| Paired | Text band, two graph cells, text band, text beside graph | Compare outcomes, then explain a consequence | Captions consuming different heights in the pair |
| Mosaic | Text band, half-width prose beside four small figures, text band, wide graph | Related states or small mechanisms with a shared explanation | Tiny labels; merge cells when a figure needs more room |
| Tall split | Text band, two prose/figure pairs, then tall prose beside a tall graph | A comparison followed by a hierarchy or a longer vertical path | Reading order between adjacent columns |

A mosaic's four miniatures need very simple content. One labeled state or boundary can be enough when that state is the lesson. A two-node graph often needs more area than a miniature. Merge its cells or use a larger page when the final label check fails. Never waive readability just to reproduce a sketch.

The `cells` array specifies reading order. Use top-to-bottom bands and left-to-right within a band by default. For a tall split, finishing a column before moving right can be clearer. Keep the spatial reading path obvious and preserve the section sequence. The Markdown follows this same declared order as a linear explanation.

## Preview and measure

1. Write the section questions and rough prose. Assign every content part to a page cell through `pages` in the [output contract](output-contract.md).
2. Generate the SVG wireframes before graph export:

   ```bash
   python3 /path/to/visual-mental-map/scripts/wireframes.py analysis.json --output /tmp/page-plan
   ```

3. Inspect the cell geometry and reading order. Estimate text space using the final type sizes, then export graph candidates.
4. Run the builder. It measures wrapped text, reserves caption and scope height, and fits the graph in the remaining rectangle without stretching it. Overflow fails; it does not create an unplanned page.
5. Render the PDF and compare every page with `assets/wireframes/`. Use `assets/page-layout.json` to find sparse cells and `assets/quality.json` for actual graph dimensions. Revise row weights, spans, or content placement, then rebuild to a fresh folder.

The builder rejects graph label boxes below an estimated 14 points. This approximates a 10-point font with padding; it is not a measured glyph size. The estimate uses the PNG dimensions, including padding, and the pinned exporter's 2× pixel ratio. Wrapped labels can still make it optimistic. Inspect at 100% and enlarge or reflow a graph when its actual text looks too small. A passing number never overrules the rendered page.

Plan the graph around the label sizes LikeC4 1.53 actually produces. An arrow label box is 18 points high at native scale regardless of block style, so it passes the 14-point check only when the image is drawn at 39% or more of its exported width; three `size xs` blocks side by side on an A4 portrait band already fall below that. A block with `size xs` hides its description and has an 18-point label box too. A block with `size sm` and `textSize md` shows the description and has a label box of about 47 points with a description, 24 without. Give every block a description, and drop arrow labels on wide graphs so the caption carries their meaning.

Prefer common visual scale for paired figures with the same vocabulary. Their captions should begin on a shared baseline when lengths permit. If different shapes force different scales, revise the shapes or explain the meaningful difference. Do not stretch images to match cell dimensions.

## Choose the graph shape for its cell

Compare candidates using the cell width and its height after all prose and captions. Estimate the fit scale as the smaller of available-width / graph-width and available-height / graph-height. Favor larger readable labels, fewer crossings, and a clear reading path. Preserve names, colors, and relationship meaning across candidates.

- Horizontal works well for short sequences in a wide band.
- Vertical works well for hierarchies or handoffs in a tall cell.
- A compact 2×2 arrangement works well for four flat blocks with a perimeter path, two paired mechanisms, or a short cycle. A clockwise sequence can avoid a long horizontal strip.

A 2×2 graph contains four nodes in one view. A 2×2 page mosaic contains four independent views. The latter needs four captions and does not imply relationships between the views.

Start with native `autoLayout` and [rank constraints](https://likec4.dev/dsl/views/predicates/#rank-constraints). Ranks align nodes but do not guarantee a square. If the result remains staggered, use the manifest's `diagram.grid` with two rows of actual computed node IDs:

```json
"grid": [
  ["shop.accept", "shop.payment"],
  ["shop.dispatch", "shop.pack"]
]
```

The builder repositions those four nodes and routes their existing edges in a native LikeC4 snapshot before LikeC4 exports the PNG. It keeps node sizes, titles, styles, edge identities, arrow direction, and labels. It creates no model relationships or substitute graphics. The example follows Accept order → Confirm payment → Pack order → Dispatch parcel clockwise; the caption explains the turn.

This option accepts only four flat nodes, edges between adjacent cells, and one connector per unordered pair. It rejects diagonals, self-loops, parallel or reciprocal connectors, and containers rather than hiding or combining them. For those views, use native layout or decompose the question. Never add an invisible relationship to force alignment or silently omit an inconvenient dependency.

The exact output need not be a mathematical square. Node labels and connector clearance determine the dimensions. Aim for a compact footprint that uses a square cell well. Check arrowheads, label backgrounds, node gaps, and the turn in the reading path after export. Use stable semantic colors and short labels; remove descriptions inside nodes before making the whole graph smaller.

## Final paper check

Read the PDF at normal size, including all source pages. Check aligned cell edges, consistent text scale, balanced whitespace, intact paragraphs, and captions beside the right graph. No cell outlines should appear in the finished paper. Then follow the narrative across cell boundaries: the next block must answer the next question, not merely occupy the next empty rectangle.
