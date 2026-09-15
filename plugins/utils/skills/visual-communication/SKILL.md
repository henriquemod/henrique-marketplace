---
name: visual-communication
description: Principles for drawing a LikeC4 diagram a human can read at a glance, and the short flow to deliver one PNG on its own. Use when the user asks to "draw this", "desenha isso", "make a diagram of", "faz um diagrama", "show me this visually", "me mostra visualmente", or when you are explaining an architecture, a flow, or how parts relate and one small picture would carry the point better than prose. LikeC4 only, optimized for human reading. Not for Mermaid, Excalidraw, or hand-drawn SVG, not for a DSL syntax question alone (likec4-dsl), and not for a multi-page visual paper (visual-mental-map).
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

# Visual communication

A diagram earns its place when the relationship between parts is the answer: who talks to whom, what contains what, in which order, where it runs. It does not earn its place as decoration for a paragraph that already answers the question. When prose is enough, write prose. When you do draw, draw one small graph that a reader understands without zooming, and let the sentence beside it carry the reasoning.

Use LikeC4 for every diagram. Load `Skill(utils:likec4-dsl)` for syntax, project config, `validate`, and `export`; this skill says what to draw, that one says how to write it. Do not substitute Mermaid, Graphviz, image generation, or hand-drawn boxes.

## One meaning per device

Read [references/visual-grammar.md](references/visual-grammar.md) before writing a specification. Shape says what kind of thing: people, interfaces, data at rest, queues, artifacts. Color says ownership, phase, or state, one of those per document. Line style and arrowhead say the nature of a relationship, declared as relationship kinds. A view `group` draws a boundary the reader must see. `multiple` says "many of these". Icons name a technology and never replace a title.

Declare every element, deployment node, and relationship kind in the specification with a short `notation`. That sentence is what a legend, a caption, or your reply says the symbol means.

Pick the view type the question needs: an element view for parts and boundaries, a block dynamic view with numbered steps for a scenario, `variant sequence` for one ordered exchange of up to four lifelines and eight messages, a deployment view for where things run.

## Keep the view readable

Read [references/decomposition.md](references/decomposition.md) when a subject does not fit in one small graph. These are editorial limits, not a claim about memory, and nothing enforces them for you here: count on the computed view.

- 2 to 4 visible blocks; 5 or 6 only with a specific reason; never more.
- No more arrows than blocks, and at most 6. One relationship meaning per view, two at most.
- At most 3 colors and 3 shapes per view, each with one declared meaning.
- One level of nesting. A group counts as a block; each step of a `parallel` block counts as an arrow.
- Titles of 1 to 5 words, descriptions of 1 to 8, arrow labels of 1 to 4. Protocols, conditions, and caveats go in the sentence beside the graph.
- Labels readable at 100%, at least 10 points at the size the reader sees them. Never fix a label by shrinking type.

Choose a reading direction per view: `LeftRight` for short sequences, handoffs, and peer comparisons; `TopBottom` for hierarchies, layers, and branching. Use explicit element and relationship selection and define a small `index` view so LikeC4 does not auto-create an all-elements overview. Inspect the computed view; includes can expose containers and relationships that the source list does not make obvious.

If a view fails a limit, divide it by responsibility, stage, decision, or abstraction level, and keep one familiar anchor in each part. Do not remove a dependency merely to pass a count.

## Deliver one diagram

For a diagram on its own, outside a report:

1. Write one sentence that says what the reader should see in the picture. It limits the view.
2. Create an isolated LikeC4 project under `output/diagrams/<name>/` with its own config, specification, model, and views. Use the scratchpad only when the user says the drawing is throwaway.
3. Validate and export the view to PNG with the `likec4-dsl` skill. Sequence views need the CLI's `--seq` flag.
4. Open the PNG and look at it at normal size: clipped text, tiny labels, label backgrounds touching connectors, crossing arrows with ambiguous heads, a reading path that is not obvious. Fix the decomposition or the direction, not the font. After three layout revisions of the same view, change the cut.
5. Reply with the PNG path and one sentence that says what the figure shows and what it leaves out. Name what each shape, color, or line style means when the view uses more than one.

When this skill is loaded from `utils:visual-mental-map`, that skill's manifest, output folder, builder checks, and page plan take precedence over this section; only the principles above apply.

## Examples

- "Draw how the checkout talks to payments and the ledger." One element view, three blocks, two relationship kinds (`calls`, `writes`), color for ownership, one sentence naming the async boundary.
- "Show me what happens when a webhook retries." A dynamic view in `variant sequence`, three lifelines with `size sm`, the retry as one return arrow, the timeout in the caption.
- "Desenha onde cada serviço roda." A deployment view with two zones and one host each, on its own; a third zone becomes a second view.
- "Explain our event pipeline." Twelve services do not fit one view. An overview with three responsibility groups, then one view per group that keeps the group's name as its anchor.
