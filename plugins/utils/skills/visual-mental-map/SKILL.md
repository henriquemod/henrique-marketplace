---
name: visual-mental-map
description: Turn a dense explanation into a readable visual document with small LikeC4 graphs and connected prose. Use for "help me digest this", "create a visual mental map", "explain this architecture in chunks", or "break this complex idea into small diagrams". Deliver a PDF composed on page wireframes, Markdown, and assets. Do not use for a single DSL syntax fix, a graph-only export, or a short answer that needs no visual explanation.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.1.0
---

# Visual mental map

Teach one idea at a time. Build a document whose text and diagrams form a continuous explanation. A correct graph that the reader cannot read fails the task.

Use only `utils:likec4-dsl` for diagrams. Read the sibling [LikeC4 skill](../likec4-dsl/SKILL.md) before writing any DSL and follow its validation and export contracts. Do not substitute Mermaid, Graphviz source, image generation, or hand-drawn boxes. LikeC4's own internal layout engine is fine.

Read [utils:unslop](../unslop/SKILL.md) and load `knowledgebase:simplified-technical-english`, especially its descriptive-writing chapter. Resolve the knowledgebase skill from the active skill catalog, or from `plugins/knowledgebase/skills/technical-writing/simplified-technical-english/SKILL.md` in this marketplace. Do not hardcode an installed cache version. If a required skill is absent, name the missing dependency and stop before producing a substitute.

## Establish what the reader needs

Extract the question, audience, prior knowledge, language, source material, and desired outcome from the request. Ask only for missing information that changes the explanation. Otherwise assume a technical colleague who is new to this particular subject, write in the user's language, and proceed.

Read the supplied material. Inspect the relevant code for a repository question. Separate observed facts, proposed designs, assumptions, and unresolved questions. Cite sources beside the claims they support. Describe an analogy as an analogy; do not turn resemblance into a factual relationship.

Write one sentence that states what the reader will understand or decide. Use it to limit scope. A request to explain a design does not authorize changes to the design or repository.

## Plan the explanation before the graphs

Read [references/decomposition.md](references/decomposition.md) before planning the views. Create a working outline with one row per section: the reader's question, its answer, familiar anchor, new concepts, view ID if useful, graph shape, page and cell allocation, and details deferred to another named section. This outline is working material, not a mandatory table in the document.

Start with the answer and a small orientation view when the subject needs one. Continue in prerequisite order. Move from the whole to one part, or follow a concrete scenario through time. End with a synthesis that answers the original question using concepts already taught.

Preserve continuity. Reuse names, element IDs, colors, and the meaning of arrows. Reintroduce one familiar element or explicit parent context when moving to a new view. Explain where the reader is before introducing details. If an overview block hides meaningful detail, point to the section that expands it.

Do not show a giant graph first, last, or in an appendix. Do not split arbitrarily into batches of six. Each section must teach a coherent idea. A simple subject can use one graph; do not pad it into a series.

## Keep every view readable

These are editorial limits chosen for this skill, not a scientific claim about human memory.

- Prefer 2–4 visible blocks. One block is useful only when its boundary or state teaches something; otherwise use text.
- Allow 5–6 blocks only when the relationships remain simple, labels stay short, and all blocks are necessary for one question. Record the specific reason in the diagram's `density_reason`.
- More than 6 visible blocks requires a split. Count visible containers, nested children, external actors, and repeated instances. Putting eight children inside one container still exceeds the limit.
- Prefer at most one arrow per block. More than 6 visible arrows requires a split even when the block count passes. Count repeated messages and parallel relationships separately.
- Aim for 1–5 words per block title and 1–4 per arrow label. Put descriptions, protocols, conditions, and caveats in adjacent prose unless the section specifically teaches them.
- Leave a visible gap between an arrow and its label background. The exporter offsets labels through native LikeC4 layout snapshots. Inspect the result at final page size, especially bends, arrowheads, and nearby blocks. More space between blocks alone does not separate a label from its connector.
- Use one level of conceptual detail per view. One parent boundary for orientation is acceptable, but count it. Two nested container levels require another view.
- Show one relationship meaning or one short scenario at a time. Separate structure, sequence, ownership, and deployment when their combination obscures the question.

Use explicit element and relationship selection. Define a small `index` view so LikeC4 does not auto-create an all-elements overview. Inspect the computed view; includes can expose containers and relationships that the source list does not make obvious. Use block-style dynamic views for scenarios, without `variant sequence`, so this skill keeps the requested block vocabulary.

Choose direction for each graph from its meaning and shape. Start with `LeftRight` for short sequences, handoffs, and peer comparisons; start with `TopBottom` for hierarchies, layers, and branching explanations. These are starting points, not fixed categories. Compare rendered alternatives when long labels, branching, or crossings make the first choice awkward. Preserve a familiar direction across related views unless a change improves understanding. Do not force every view into the same orientation. Choose the page orientation in the wireframe; a wider page does not waive the complexity limits. For four related blocks, also consider a compact 2×2 arrangement. It must preserve every relationship and an obvious reading path. See the square-graph rules in the wireframe reference.

If a view fails, divide it by responsibility, stage, decision, or abstraction level. Preserve dependencies through a familiar boundary and a sentence that names the next section. Repeat the check on each resulting view. Do not remove a dependency merely to pass a count.

## Interleave prose and diagrams

For each visual section, provide a short explanation, a graph with caption and scope, and its consequence or connection to the next section. Choose which leads from the page's reading order. Write text-only sections for definitions, caveats, or conclusions when a graph adds no information.

Read [references/page-wireframes.md](references/page-wireframes.md) before composing pages. Treat the printable page as a grid of cells. Allocate prose, graphs, captions, and transitions to cells before final graph layout. Merge cells for a wide explanation or a tall graph. Use the stacked, paired, mosaic, and tall-split recipes as starting points, then adjust track weights to the actual content. The grid guides alignment; its outlines do not appear in the paper.

Use schema version 2 with an explicit `pages` plan for new documents. Keep one question or connected set of questions on each page. The cell order defines the reading order in both PDF and Markdown. Preview the wireframes with `scripts/wireframes.py`, then compare each graph's horizontal, vertical, and compact alternatives at its allocated size. A 2×2 set of small figures and a single graph with four nodes are different choices. Do not combine unrelated lessons to fill a grid.

Keep each caption and scope inside its graph cell. Reserve their measured height before fitting the image. If content does not fit, enlarge or merge its cells, revise the graph shape, shorten redundant prose, or move a coherent lesson to another planned page. Preserve useful content. Do not let automatic pagination break the wireframe or shrink text to make it fit.

Apply Simplified Technical English's gradual explanation, stable names, active voice, and one topic per paragraph. For English, keep descriptions within 25 words per sentence and paragraphs within six sentences; keep procedural sentences within 20 words. Apply unslop afterward without replacing stable technical names with synonyms. For other languages, preserve these clarity principles without forcing English grammar. Do not claim full ASD-STE100 compliance without checking the controlled dictionary.

The prose explains why a relationship matters, a condition it depends on, or its consequence. It must not merely recite every arrow. Avoid unexplained acronyms and giant opening glossaries. Introduce terms where they become useful.

## Build the deliverable

Read [references/output-contract.md](references/output-contract.md) before creating the manifest or running the exporter. Use [assets/example/analysis.json](assets/example/analysis.json) and its adjacent `project/` as a runnable example of the input contract. Use [assets/example/mosaic.json](assets/example/mosaic.json) for a tall prose cell beside four small figures. These examples demonstrate layout choices, not mandatory story templates.

Prepare `analysis.json` and an isolated LikeC4 project. Preserve source references and the outline in the manifest's `sources` and optional `planning` fields. Preview and refine the views with the LikeC4 skill.

Run [scripts/build_output.py](scripts/build_output.py) as the final construction step. It validates the project, exports computed views and PNGs through LikeC4, checks actual block and arrow counts, and generates `report.md` and `report.pdf` in the declared cell reading order. It rejects overlapping cells, missing content, text overflow, and graph label boxes below its readability threshold. It copies the input manifest and LikeC4 source under `assets/` for reproducibility. The Python code assembles the document; it never draws a substitute graph.

Use a fresh output folder, normally `output/visual-mental-map/<topic>/`. The script refuses an existing destination. If revising, generate to another folder until review passes; preserve the previous output.

Render the PDF pages with `pdftoppm` and inspect every page and graph at normal reading size. Read `assets/quality.json` and `assets/page-layout.json` and resolve warnings. Compare the finished pages with `assets/wireframes/`. Check clipped text, tiny labels, label backgrounds touching connectors, ambiguous arrow crossings, detached captions, excessive blank space, broken links, and continuity between sections. Aim for diagram labels at least 10 points at final page size. Counts alone do not prove readability.

If a graph is unreadable, revise its decomposition or layout and run the script again. Do not shrink labels or rely on reader zoom. After three unsuccessful layout revisions for the same view, change the decomposition. If source information or a tool failure prevents completion, report the precise blocker and preserve the inputs; do not claim the PDF or QA passed.

Finish only when the page count matches the plan, all cells pass visual review, both files exist, images resolve locally in the Markdown, the PDF displays them correctly, and the story answers the original question. Link the Markdown, PDF, and output folder. Keep the chat response short; the explanation belongs in the document.

## Examples

- "Help me digest this architecture with 25 services." Identify a few responsibilities, create a small overview, expand each responsibility, then explain the important cross-boundary flow. Preserve all relevant services in the source model without placing them in one view.
- "Explain why a checkout needs retries and idempotency." Orient the reader with the normal path. Use separate block views for the lost response and the retry decision. Reuse the same participants; explain how duplicate effects are prevented. Deliver the connected Markdown and PDF.
- "Make a visual mental map of feedback loops in team workload." Define domain-appropriate LikeC4 element kinds such as workload and capacity. Explain one loop and its assumptions, then the interacting loop and its consequence. Distinguish causal claims from illustrative hypotheses.

A request for "the exact LikeC4 PNG export command", "fix this Mermaid syntax", or "define idempotency in one sentence" belongs to another workflow.
