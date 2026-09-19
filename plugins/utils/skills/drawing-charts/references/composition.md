# Compose a chart

Start with what the reader should notice: a change, a sequence, a relationship or a set of responsibilities. Choose one dominant structure and fit supporting detail around it. A wide canvas does not need to fill a standard slide; use the aspect ratio that makes the content readable.

## Wireframes

The coordinates in `assets/wireframes.json` are percentages of a suggested canvas. They are planning regions, not renderer input. Convert the chosen regions to scene coordinates, estimate a first placement, then use the measured `review.json` panel sizes to refine it. Keep native text at its natural size; never squeeze a generated panel into a smaller region by scaling its typography down.

| Family | Reading path | Composition |
| --- | --- | --- |
| Annotated flow | Left to right through a main chain | Notes above or below the relevant step; keep the arrow corridor clear. |
| Comparison | Left panel, transition, right panel | Match unchanged node positions, vocabulary and colors. Highlight additions without recoloring the whole diagram. |
| Hub and satellites | Center, then surrounding topics | Keep branch importance balanced. Place long labels in cards; give satellite groups their own breathing room. |
| Grouped architecture | Boundary, responsibilities, connections | Use containment only for real ownership or deployment boundaries. Avoid a box around every heading. |
| Feedback stages | Forward across stages, return below | Reserve a separate route for the feedback loop and label what causes the return. |
| Panorama | Main spine, then related mini-diagrams | Give each group a local heading and tie it to the main flow. Several small illustrations can explain a dense topic in one image. |

The examples are working starting points, not a fixed number of nodes or colors. A chart with twenty short labels in well-separated groups can be clearer than six paragraphs inside giant boxes.

## Visual vocabulary

Use a white or very light background, dark text, modest hand-drawn roughness and pale fills. Start with blue for the main process, green for additions or successful results, violet for supporting systems and yellow for decisions or cautions. Change those roles when the subject calls for it; explain unfamiliar meanings in a small local key.

Rectangles name responsibilities or steps, diamonds ask decisions, ellipses can name a central concept. Boundaries indicate membership, not decoration. A dashed connector must mean something different from a solid one, such as feedback or an optional path. Do not imply execution direction with an arrow in a purely associative mind map; use non-directional Mermaid connections there.

Keep titles visually distinct from body labels. Prefer a short note outside a node to a dense paragraph inside it. Keep connector labels near the relevant line with enough separation from neighboring boxes. Use an icon only when it helps recognition, and retain its text label.

## Revise the actual output

Inspect PNG and SVG exports, not just Mermaid source. When panels overlap, move them using measured bounds. When a radial chart crosses itself, change node placement or routing. When labels are too small at the intended display width, simplify wording, reduce secondary detail or make a taller arrangement. Keep the relationships that determine the explanation.

For comparisons, inspect the two halves together. For diagrams with imagery, check that illustration style and scale agree, and that embedded words are accurate. For a dense panorama, inspect both the whole chart and each local group. Record the remaining limit if the user requests more detail than can be read in one crop.
