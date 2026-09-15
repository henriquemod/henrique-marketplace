# Compose the page before fitting the graph

Use a quiet editorial grid. Divide the page into cells, merge cells into text bands, graph panels, and tall columns, then assign every content part to a cell. The grid guides alignment; its outlines never appear in the paper.

## Page vocabulary

A4 pages have 48-point margins, 16-point gutters, and 6-point cell padding. The running header and page number sit in the margins, outside the cells. Typography uses Source Serif 4 at 10.5 points with 0.42em added leading for prose, Inter for the 23-point title, 14-point section headings, 9.5-point captions, and 9-point legend text. Headings are left aligned without hyphenation; prose, lists, and references use natural word spacing. The renderer places explicit gaps: 6 points between normal blocks and after section headings, 12 after the document title, 14 before a new section, 4 between bullets, 3 before citations, and 8 before takeaways. The first block has no leading gap. Do not change these sizes to force a fit; change the cells.

Track weights shape the grid: `[1, 2]` gives the second column twice the usable width; `[1.2, 3, 0.8]` makes a short band, a tall panel, and a footer band. A span includes the gutters between the tracks it spans. Every page can have its own tracks and orientation.

A cell groups content the reader should read together. A text cell can hold several parts. A graph cell holds one graph and its numbered caption, with separate scope or prose only when they add information. The `legend` and `sources` parts are text cells.

## Six composition principles

1. **Measure.** Set long prose at 45 to 75 characters per line, about 66 ideal (Bringhurst); Butterick allows up to 90, WCAG stops at 80. At 10.5 points that is a column of roughly 240 to 400 points. A full-width A4 band is about 95 characters: fine for a two-sentence bridge, tiring for a page of argument. Use two columns, a sidebar, or a centered column for long text. The builder warns when a text cell wider than 400 points carries 60 words or more.
2. **Rhythm.** Two consecutive pages with the same grid read as a template. Alternate dense and open pages; alternate figure-left and figure-right; follow a full-page figure with a text-heavy page (Jan White, *Editing by Design*). The builder warns on an identical grid signature on consecutive pages.
3. **One dominant element per page.** The eye needs somewhere to land first: the hero figure, the answer box, or the section heading. Two equal figures are a comparison, which is one element. Three equal figures are a list; make one larger or split the page.
4. **The figure sits where the eye lands after its question.** Reading gravity runs top-left to bottom-right. A graph before its interpretation is allowed and often better: the reader sees the shape, then reads why (Tufte on integrating evidence with text). A caption belongs to its figure, in the same cell, never in another column.
5. **Whitespace is planned.** An empty cell at the end of a closing column is a rest. An empty half page after a small figure is a mistake in row weights. The builder flags cells under 45% used, except cells containing only `.after` parts, whose takeaway and bridge leave margin space by design. A measured gap over 36 points before the next aligned cell also warns. Review both neighboring blocks before accepting that gap.
6. **Layout follows the section's role.** Opening pages orient; teaching pages pair one figure with its prose; comparison pages set figures side by side under one question; closing pages narrow the column and slow the reader. The catalogue tags each layout with a role.

Sources: Robert Bringhurst, *The Elements of Typographic Style*, section 2.1.2; Matthew Butterick, *Practical Typography*, "Line length"; WCAG 2.1 success criterion 1.4.8; Josef Müller-Brockmann, *Grid Systems in Graphic Design*; Timothy Samara, *Making and Breaking the Grid*; Edward Tufte, *Beautiful Evidence* and the Tufte-LaTeX side-note convention; Jan V. White, *Editing by Design*.

## The layout catalogue

[assets/layouts.json](../assets/layouts.json) holds thirteen named page plans. Each entry has a `purpose`, a `role` (`open`, `teach`, `compare`, `close`), and a complete `page` object with placeholder section IDs `a` to `e`. Copy the `page` object into `pages`, rename the placeholders to your section IDs, drop parts you do not have, and adjust row weights to your measured text. [assets/wireframe-patterns.svg](../assets/wireframe-patterns.svg) is drawn from the same file, so the sheet and the JSON never disagree.

| Layout | Role | Reader effect | Watch for |
| --- | --- | --- | --- |
| `opener` | open | Title and lede, one wide orientation figure, first lesson beneath | Only a two- or three-block figure fits the full-width band |
| `spine-opener` | open | Introduction above the first explanation on the left, full-height pipeline on the right | Only a three- or four-block vertical chain fits |
| `figure-first` | teach | The graph before the reasoning | Caption must stand alone |
| `sidebar` | teach | Narrow prose column, figure beside it, two lessons per page | Half-column figures need small graphs |
| `margin-notes` | teach | Wide reading column, takeaway in the outer margin, figure below | Keep margin notes short |
| `zigzag` | teach | Text and figure alternate sides, three short lessons | Same-size figures or it looks accidental |
| `step-ladder` | teach | Three process steps, each a small figure beside its prose | Vertical two-block graphs only |
| `comparison` | compare | Two figures under one question, shared explanation beneath | Same scale in both figures |
| `mosaic` | compare | Four one-block states beside one explanation, landscape | Only one-block figures pass the label check |
| `full-figure` | teach | One wide graph gets the landscape page, short band above | Sequence views with three lifelines belong here |
| `tall-figure` | teach | Vertical hierarchy beside its full explanation | The text column is narrow; keep sections short |
| `two-column-essay` | close | Text-only page in two columns | Sections do not flow between columns |
| `closing` | close | Centered narrow column: synthesis, legend, sources | Leave the side columns empty on purpose |

A full-page portrait figure is the `full-figure` idea in portrait: `columns [1]`, `rows [1]`, one cell. Deployment views with zones need it.

## Draft two plans, pick one

Before exporting graphs, write two different page plans for the same outline: for example a sidebar-heavy plan and a figure-first plan. Preview both:

```bash
python3 /path/to/visual-mental-map/scripts/wireframes.py analysis.json --output /tmp/plan-a
python3 /path/to/visual-mental-map/scripts/wireframes.py analysis-b.json --output /tmp/plan-b
```

Read the SVGs as a reader would: where does the eye land, does each page have one dominant element, does the rhythm change. Pick one and write the reason into `planning.page_choices`. The preview also prints the measure and rhythm lints.

## Preview and measure

1. Write the section questions and rough prose. Assign every content part to a page cell through `pages` in the [output contract](output-contract.md).
2. Generate the SVG wireframes and read the lints.
3. Run `build_output.py --measure-only` for actual wrapped text heights. Supply `--model` from a previous build for graph placeholder dimensions; without it, graph fit is provisional. Then export graph candidates.
4. Run the builder. It measures wrapped text in Typst, reserves caption height and any separate scope height, and fits the graph in the remaining rectangle without stretching it. Overflow fails; a label box under 14 points fails. Neither creates an unplanned page. `page-layout.json` contains every block’s reference, kind, width, height, offset, and gap. `group-layout.json` contains measured fresh-page candidates for declared explanations.
5. Render the PDF and compare every page with `assets/wireframes/`. Use `assets/page-layout.json` to find sparse cells and `assets/quality.json` for actual graph dimensions. Revise row weights, spans, or content placement, then rebuild to a fresh folder.

## Choose the graph shape for its cell

Compare candidates using the cell width and its height after all prose and captions. The fit scale is the smaller of available width over PNG width and available height over PNG height, capped at native size. Favor larger labels, fewer crossings, and a clear reading path. Preserve names, colors, and relationship meaning across candidates.

- Horizontal works for short sequences in a wide band: two blocks and one labeled arrow in a half column, three in a full-width band, four only in landscape.
- Vertical works for hierarchies or hand-offs in a tall cell: three `size sm` blocks stack into a half column.
- A compact 2×2 arrangement works for four flat blocks with a perimeter path. It needs the full portrait width.

The visual grammar of `utils:visual-communication` has the label arithmetic and the measured native heights. Arrow labels are 18 units high regardless of block size, so they set the ceiling on wide graphs; drop them and let the caption carry the verb when a wide graph must fit a narrow cell.

To keep an 18-unit arrow label at 14 points, its drawn width must be at least 39% of the PNG width, which gives these PNG width ceilings per cell:

| Cell | Drawn width | PNG width ceiling for arrow labels |
| --- | --- | --- |
| Portrait, full width | 487 pt | 1250 px |
| Portrait, half column | 229 pt | 590 px |
| Landscape, full width | 733 pt | 1880 px |

Two `size sm` blocks side by side with a labeled arrow already exceed the half-column ceiling; stack them vertically or drop the arrow label. Read the actual numbers in `assets/quality.json` after a build instead of guessing.

Start with native `autoLayout` and [rank constraints](https://likec4.dev/dsl/views/predicates/#rank-constraints). If a four-block view stays staggered, use the manifest's `diagram.grid` with two rows of computed node IDs:

```json
"grid": [
  ["shop.accept", "shop.payment"],
  ["shop.dispatch", "shop.pack"]
]
```

The builder repositions those four nodes and routes their existing edges in a native LikeC4 snapshot before the PNG export. It keeps node sizes, titles, styles, edge identities, direction, and labels; it creates no relationships. It accepts only four flat nodes, edges between adjacent cells, and one connector per unordered pair; it rejects diagonals, self-loops, parallel connectors, containers, and sequence views. Never add an invisible relationship to force alignment or omit an inconvenient dependency.

## Final paper check

Read the PDF at normal size, including the cover, the legend, and the sources. Check aligned cell edges, consistent type, one dominant element per page, captions beside the right figure, running headers naming the right section, and no cell outlines in the paper. Then follow the narrative across cell boundaries: the next block must answer the next question, not merely occupy the next empty rectangle.

## Explanation groups and editorial warnings

Declare which content parts belong together in `groups`; see the output contract. Groups do not replace page cells and do not force pagination. They express a relationship the agent understands so the renderer can measure it.

A group candidate stacks its content in document reading order at the widest member cell width, capped by the narrowest member page body. Typography and gaps are the same as the actual page. Figures use the smallest size that meets the label threshold, capped by the available width and native size. The measurement includes captions and local keys. This is one concrete candidate, not a search over every possible grid. A failed candidate does not prove that all layouts fail. Replan or split based on the explanation.

Diagnostics report split groups with their page numbers and measured dimensions. Large text blocks above 40% of usable page height and headings above three measured lines warn without rewriting or rejecting their content. These thresholds ask for judgment; they do not authorize removing qualifications, shrinking text, or filling whitespace with unrelated material.

Record an accepted exception’s specific reason in the generated review file. A final page with planned whitespace is different from an empty band separating a figure from its explanation. The review command checks that every warning has a reason and that the review belongs to the current artifacts; visual inspection still belongs to the agent.
