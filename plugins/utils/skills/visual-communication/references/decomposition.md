# Decompose by meaning

Block count is a guard against overload. It does not measure understanding. Three unfamiliar boxes with ten arrows can be harder than five familiar steps.

## Choose a useful cut

Use the reader's question to select a cut. For architecture, start with responsibilities and then show one interaction. For a process, follow a concrete input and separate stages. For an abstract idea, introduce the concepts and then one causal relationship, contrast, or loop. For a design decision, explain the constraint before the options and consequences.

Keep a full source model when needed, but make each view a selective explanation. An overview is an abstraction with honest names, not an exhaustive inventory at smaller font size.

An effective sequence for a complex subject is orientation, a few focused explanations, and synthesis. The number of sections comes from the subject. Do not force three sections or make every section contain a diagram.

## Check more than blocks

| Signal | Readable default | Change when it fails |
| --- | --- | --- |
| Visible blocks | 2–4; 5–6 with a specific reason | Split a coherent responsibility or stage. |
| Arrows | Prefer no more than blocks; maximum 6 | Separate scenarios or relationship meanings. |
| New concepts | Prefer no more than 3 in a section | Teach prerequisites first. |
| Block titles | Aim for 1–5 words | Name the concept; move its explanation into prose. |
| Block descriptions | Aim for 1–8 words | Keep a phrase; explain in prose. |
| Arrow labels | Aim for 1–4 words | Use a precise verb; explain conditions nearby. |
| Label clearance | A visible gap between the label background and connector | Offset the label and inspect nearby arrowheads and blocks. |
| Nesting | At most one visible parent boundary level; a `group` counts as a block | Expand the child in its own view. |
| Shapes and colors | At most three of each per view, each with one declared meaning | Split the question or drop the device. |
| Reading path | One obvious direction or short loop | Reorient or split the view. |
| Label size | Readable at 100%, at least 10 points | Shorten, reflow, or split; never fix with smaller type. |

Count blocks, arrows, lifelines, messages, nesting, colors, and shapes on the computed view, not on the source, because includes can pull in containers and relationships the source list does not make obvious. New concepts, semantics, line crossings, and reading order require judgment; no count certifies comprehension. The [visual grammar](visual-grammar.md) says what each shape, color, and line style means, how to count groups and parallel steps, and which view type answers which question.

A container or a view `group` is a visible block when it has a label or boundary that the reader must understand. Both it and its children count. A repeated actor counts each time it appears. Invisible model elements do not count. A disconnected block still counts and needs a reason to appear.

A scenario has two forms. The block variant of a dynamic view numbers its steps and follows the block limits. The sequence variant draws lifelines and follows its own limits: at most four lifelines and eight messages. Choose the sequence variant when the order of messages is the lesson; choose blocks when the participants and their roles are.

## Choose direction before size

Select a reading direction separately for each view. A short request path or a comparison of peers often reads well from left to right. A hierarchy, layered architecture, or branching decision often reads well from top to bottom. A long process may need vertical stages or several linked views. A feedback loop needs a clear return path, not a forced straight line.

Use these as hypotheses, then inspect the render. Long labels often need wider blocks; broad branching can make a vertical hierarchy too wide. Try the other direction when it reduces crossings, line wrapping, or empty space. Use LikeC4's `autoLayout LeftRight` or `autoLayout TopBottom`. Do not rotate a raster image to change the reading direction. Arrow labels are 18 units high whatever the block size, so a wide horizontal graph in a narrow space loses its arrow labels first; stack it or move the verb into the caption.

Prefer stable direction within a scenario, but let independent questions use different layouts. Judge direction by the path the reader follows, and the space it gets by what that path needs. They are separate choices. A horizontal graph can fit a portrait page; a wide graph may need a landscape page. Neither choice repairs an overloaded graph.

## Preserve meaning through the split

1. State the section's question and the answer it must convey.
2. Identify the few concepts needed to convey that answer.
3. Group the remaining concepts by a meaningful responsibility, stage, or sub-question.
4. Represent a group by a truthful parent concept in the overview. Name its expansion in prose.
5. Expand each group separately with one familiar anchor. Count the rendered containers too.
6. Carry cross-boundary dependencies into the relevant focused view or a separate interaction view. Name where the deferred relationship appears.
7. Review the sequence for lost assumptions, missing links, changed terminology, and repeated explanation.

Each split must reduce the overload in the failing view or separate genuinely different questions. If splitting produces many isolated fragments, revisit the organizing idea. Do not build an endless stack of "other components" boxes.

For example, 18 services can belong to ordering, fulfillment, and reporting. The overview explains those responsibilities. A focused ordering view explains a specific request. A separate interaction view explains how ordering informs fulfillment. The text names deferred services and their relevant section when their absence could mislead the reader.

## Honest abstraction

Do not invent a parent-child relationship just because LikeC4 supports nesting. Use nesting for actual containment or a clearly declared conceptual grouping. In abstract explanations, define element and relationship kinds that match the topic. A hypothesis needs a visible qualification in the adjacent text or arrow label, not a factual-looking causal arrow with no caveat.

Do not use a single unlabeled arrow to combine a request, ownership, and causal influence. Keep arrow meaning stable within a view and across the document. If two views need different meanings, explicitly explain the change.

## Keep the caption with the graph

A graph and its caption are one unit: the caption states what the figure teaches, and any limit or assumption that could mislead sits beside it, never in a distant note. Captions take real space, so compare graph alternatives using the width and height that remain after the caption. A compact graph often preserves larger labels than a horizontal strip in a narrow space. When no shape fits, give the graph more room or split the lesson; do not shrink the labels.

## Read the result as a learner

Read only the titles, opening sentences, and captions. They should tell the story. Then inspect each graph without its prose. Its scope and labels should be intelligible, even though the prose carries the reasoning.

Finally, follow the complete sequence. At each transition, identify what the reader already knows and the one new question being answered. If the reader has to remember a distant glossary or reconstruct a hidden link, add a short reminder or change the order.
