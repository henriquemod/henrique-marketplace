---
name: visual-mental-map
description: Turn a dense explanation into a readable visual paper with small LikeC4 graphs and connected prose, in one of four writing styles (answer-first, narrative, progressive, evidence-first). Use for "help me digest this", "create a visual mental map", "explain this architecture in chunks", "write this up as a paper with diagrams", or "break this complex idea into small diagrams". Deliver a PDF composed on page wireframes, Markdown, and assets. Do not use for a single DSL syntax fix, a graph-only export, or a short answer that needs no visual explanation.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 2.1.0
---

# Visual mental map

Teach one idea at a time. Build a document whose text and diagrams form a continuous explanation. A correct graph that the reader cannot read fails the task.

Use only `utils:likec4-dsl` for diagrams. Read the sibling [LikeC4 skill](../likec4-dsl/SKILL.md) before writing any DSL and follow its validation and export contracts. Do not substitute Mermaid, Graphviz source, image generation, or hand-drawn boxes. LikeC4's own layout engine is fine.

Read [utils:unslop](../unslop/SKILL.md) and load `knowledgebase:simplified-technical-english`, especially its descriptive-writing chapter. Resolve the knowledgebase skill from the active skill catalog, or from `plugins/knowledgebase/skills/technical-writing/simplified-technical-english/SKILL.md` in this marketplace. Do not hardcode an installed cache version. If a required skill is absent, name the missing dependency and stop before producing a substitute.

## Establish what the reader needs

Extract the question, audience, prior knowledge, language, source material, and desired outcome from the request. Ask only for missing information that changes the explanation. Otherwise assume a technical colleague who is new to this particular subject, write in the user's language, and proceed.

Read the supplied material. Inspect the relevant code for a repository question. Separate observed facts, proposed designs, assumptions, and unresolved questions. Cite sources beside the claims they support. Describe an analogy as an analogy; do not turn resemblance into a factual relationship.

Write one sentence that states what the reader will understand or decide. Use it to limit scope. A request to explain a design does not authorize changes to the design or repository.

## Choose the writing style

Read [references/writing-styles.md](references/writing-styles.md). Four styles ship: Pyramid answers first and argues after, for decisions and reviews; Narrative follows one concrete scenario through time, for flows and incidents; Progressive teaches concepts in prerequisite order, for learning a system; IMRaD-lite separates question, method, results, and discussion, for investigations with evidence.

Use the style the user names, including command arguments such as `/utils:visual-mental-map --style progressive ...`. Accepted values are `progressive`, `pyramid`, `narrative`, and `imrad`. Otherwise reuse an explicit `style` from an existing manifest for the same output folder or topic. Do not reuse a decision from an unrelated document.

With no prior decision, infer the style from the request's verbs using the reference table. In an interactive session, ask one style question: the inferred style first, marked recommended, and the other three as options with one line each on the reader effect. In an autonomous session, use the inferred style and proceed. Record the choice and whether it was explicit, reused, or inferred in `planning`, and set `style` in the manifest. The style sets section roles, the opening paragraph, prose rules, and suitable layouts and views. Run its self-check before building.

## Plan the explanation before the graphs

Read [references/decomposition.md](references/decomposition.md) before planning the views. Create a working outline with one row per section: its role in the chosen style, the reader's question, its answer, familiar anchor, new concepts, view ID if useful, view type and graph shape, page and cell allocation, and details deferred to another named section. This outline is working material, not a mandatory table in the document.

Follow the style's section order. Continue in prerequisite order inside it. Move from the whole to one part, or follow a concrete scenario through time. End with the style's closing role: consequences, lesson, synthesis, or discussion.

Preserve continuity. Reuse names, element IDs, colors, shapes, and the meaning of arrows. Reintroduce one familiar element or explicit parent context when moving to a new view. Explain where the reader is before introducing details. If an overview block hides meaningful detail, point to the section that expands it.

Do not show a giant graph first, last, or in an appendix. Do not split arbitrarily into batches of six. Each section must teach a coherent idea. A simple subject can use one graph; do not pad it into a series.

## Give every visual device one meaning

Read [references/visual-grammar.md](references/visual-grammar.md) before writing the specification. Shape says what kind of thing: people, interfaces, data at rest, queues, artifacts. Color says ownership, phase, or state, one of those per document. Line style and arrowhead say the nature of a relationship, declared as relationship kinds. A view `group` draws a boundary the reader must see. `multiple` says "many of these". Icons name a technology and never replace a title.

Declare every element, deployment node, and relationship kind in the specification with a short `notation`. Set `legend: true` in the manifest when the document uses more than one shape or any relationship kind, and place the `legend` part, usually on the closing page. The builder draws the legend from the kinds actually shown and fails when one lacks a notation.

Use the view type the question needs: an element view for parts and boundaries, a block dynamic view with numbered steps for a scenario, `variant sequence` for one ordered exchange of up to four lifelines and eight messages, a deployment view for where things run. Sequence participants need `size sm` inside the view and three lifelines already need a landscape page; deployment views with zones need a full portrait page. The grammar reference has the label arithmetic.

## Keep every view readable

These are editorial limits chosen for this skill, not a scientific claim about human memory.

- Prefer 2–4 visible blocks. One block is useful only when its boundary or state teaches something; otherwise use text.
- Allow 5–6 blocks only when the relationships remain simple, labels stay short, and all blocks are necessary for one question. Record the specific reason in the diagram's `density_reason`.
- More than 6 visible blocks requires a split. Count visible containers, groups, nested children, external actors, and repeated instances. Putting eight children inside one container still exceeds the limit.
- Prefer at most one arrow per block. More than 6 visible arrows requires a split even when the block count passes. Count repeated messages, parallel steps, and parallel relationships separately.
- A sequence view stops at 4 lifelines and 8 messages. Beyond that, split the scenario.
- At most three colors and three shapes per view, each with a declared meaning.
- Aim for 1–5 words per block title, 1–8 words per block description, and 1–4 per arrow label. Put protocols, conditions, and caveats in adjacent prose unless the section specifically teaches them.
- Leave a visible gap between an arrow and its label background. The exporter offsets labels through native LikeC4 layout snapshots. Inspect the result at final page size, especially bends, arrowheads, and nearby blocks.
- Use one level of conceptual detail per view. One parent boundary for orientation is acceptable, but count it. Two nested container levels require another view.
- Show one relationship meaning or one short scenario at a time. Separate structure, sequence, ownership, and deployment when their combination obscures the question.

Use explicit element and relationship selection. Define a small `index` view so LikeC4 does not auto-create an all-elements overview. Inspect the computed view; includes can expose containers and relationships that the source list does not make obvious.

Choose direction for each graph from its meaning and shape. Start with `LeftRight` for short sequences, handoffs, and peer comparisons; start with `TopBottom` for hierarchies, layers, and branching explanations. Compare rendered alternatives when long labels, branching, or crossings make the first choice awkward. Preserve a familiar direction across related views unless a change improves understanding. For four related blocks, also consider a compact 2×2 arrangement; see the wireframe reference.

If a view fails, divide it by responsibility, stage, decision, or abstraction level. Preserve dependencies through a familiar boundary and a sentence that names the next section. Repeat the check on each resulting view. Do not remove a dependency merely to pass a count.

## Compose pages a reader enjoys

Read [references/page-wireframes.md](references/page-wireframes.md) before composing pages. Treat the printable page as a grid of cells. Allocate prose, graphs, captions, transitions, legend, and sources to cells before final graph layout. Apply the six composition principles: a text measure of 45 to 75 characters, a different grid on consecutive pages, one dominant element per page, the figure where the eye lands after its question, planned whitespace, and a layout that matches the section's role.

Start from the layouts in `assets/layouts.json`, whose sheet is `assets/wireframe-patterns.svg`: openers, sidebars, margin notes, zigzags, step ladders, comparisons, mosaics, full-page figures, tall figures, two-column essays, and a closing column. `spine-opener` puts the introduction and first explanation beside a tall three- or four-block vertical chain. Copy a page object, rename its placeholder section IDs, and adjust track weights to the measured content. They are starting geometry, not templates to reproduce; a document that uses the same layout on every page has not been composed.

Draft two different page plans for the outline, preview both with `scripts/wireframes.py`, read the rhythm and measure lints it prints, pick one, and record why in `planning.page_choices`. Then compare each graph's horizontal, vertical, and compact alternatives at its allocated size. Do not combine unrelated lessons to fill a grid.

Keep each caption and scope inside its graph cell. If content does not fit, enlarge or merge its cells, revise the graph shape, shorten redundant prose, or move a coherent lesson to another planned page. Preserve useful content. Do not let pagination break the wireframe or shrink text to make it fit.

## Write the prose

For each visual section, provide a short explanation, a graph with caption and scope, and its consequence or connection to the next section. Choose which leads from the page's reading order. Write text-only sections for definitions, caveats, or conclusions when a graph adds no information.

Apply Simplified Technical English's gradual explanation, stable names, active voice, and one topic per paragraph. For English, keep descriptions within 25 words per sentence and paragraphs within six sentences; keep procedural sentences within 20 words. Apply unslop afterward without replacing stable technical names with synonyms. For other languages, preserve these clarity principles without forcing English grammar. Set `language` in the manifest so hyphenation and the fixed labels follow the document's language. Do not claim full ASD-STE100 compliance without checking the controlled dictionary.

The prose explains why a relationship matters, a condition it depends on, or its consequence. It must not merely recite every arrow. Avoid unexplained acronyms and giant opening glossaries. Introduce terms where they become useful. Captions state what the figure teaches and carry its number; the scope line names the limit.

## Build the deliverable

Read [references/output-contract.md](references/output-contract.md) before creating the manifest or running the exporter. Three runnable manifests exercise the contract with the same project: [assets/example/analysis.json](assets/example/analysis.json) (Progressive, compact grid, paired comparison), [assets/example/mosaic.json](assets/example/mosaic.json) (landscape mosaic of states), and [assets/example/pyramid.json](assets/example/pyramid.json) (Pyramid with cover, sequence view, relationship kinds, deployment view, legend). They demonstrate choices, not mandatory story templates.

Prepare `analysis.json` and an isolated LikeC4 project. Preserve source references and the outline in the manifest's `sources` and `planning` fields. `audience` and `objective` stay in the working context; use optional `subtitle` for text intended for the cover. Preview and refine the views with the LikeC4 skill.

Use `build_output.py --measure-only` to measure wrapped prose before exporting diagrams. Add `--model /path/to/previous/assets/model.json` to size placeholders from a previous build. Read the per-cell summary and adjust the plan from measured heights, not character counts. A cached full build is also fast enough for direct iteration; measurement alone does not prove graph readability.

Run [scripts/build_output.py](scripts/build_output.py) as the final construction step. It validates the project, exports computed views and PNGs through LikeC4, checks block, arrow, lifeline, color, shape, nesting, and legend rules, computes the page geometry, and composes `report.pdf` with Typst from `scripts/typst/report.typ` and `report.md` from the same items. It rejects overlapping cells, missing content, text overflow, and graph label boxes below its readability threshold. It copies the manifest, the LikeC4 source, the drawn `document.json`, and the template under `assets/` for reproducibility. The Python code and the template assemble the document; they never draw a substitute graph.

Use a fresh output folder, normally `output/visual-mental-map/<topic>/`. The script refuses an existing destination. If revising, generate to another folder until review passes; preserve the previous output.

Render the PDF pages with `pdftoppm` and inspect every page and graph at normal reading size. Read `assets/quality.json` and `assets/page-layout.json` and resolve warnings. Compare the finished pages with `assets/wireframes/`. Check clipped text, tiny labels, label backgrounds touching connectors, ambiguous arrow crossings, detached captions, excessive blank space, repeated grids, running headers, the legend against the figures, broken links, and continuity between sections. Aim for diagram labels at least 10 points at final page size. Counts alone do not prove readability.

If a graph is unreadable, revise its decomposition or layout and run the script again. Do not shrink labels or rely on reader zoom. After three unsuccessful layout revisions for the same view, change the decomposition. If source information or a tool failure prevents completion, report the precise blocker and preserve the inputs; do not claim the PDF or QA passed.

Finish only when the page count matches the plan, all cells pass visual review, both files exist, images resolve locally in the Markdown, the PDF displays them correctly, and the story answers the original question in the chosen style. Link the Markdown, PDF, and output folder. Keep the chat response short; the explanation belongs in the document.

## Examples

- "Should we split the checkout service?" Pyramid. Page 1 states the recommendation in the answer box beside a tall boundary figure. Each argument gets a focused view; the options page compares two figures under one question; the closing column holds consequences, the legend, and sources.
- "Walk me through what happened in the payment outage." Narrative. Open with the one order that failed, follow it through numbered block steps, put the critical exchange in a three-lifeline sequence on a landscape page, and end with the lesson in the same names.
- "Help me digest this architecture with 25 services." Progressive. Identify a few responsibilities, create a small overview with a group boundary, expand each responsibility in a sidebar layout, then explain the important cross-boundary flow. Preserve all relevant services in the source model without placing them in one view.
- "Why does the nightly job miss its deadline?" IMRaD-lite. State the question and the headline finding, show where the timings were taken, give one numbered figure per finding with its limit, and discuss what the evidence rules out.

A request for "the exact LikeC4 PNG export command", "fix this Mermaid syntax", or "define idempotency in one sentence" belongs to another workflow.
