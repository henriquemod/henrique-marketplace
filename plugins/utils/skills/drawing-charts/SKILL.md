---
name: drawing-charts
description: Create a single visual chart, annotated flow, mind map or before/after comparison using Mermaid and editable Excalidraw composition. Use for diagrams intended for Excalidraw, free canvas layouts, or illustrated charts with optional Codex image generation. Not for multi-page visual papers, LikeC4 models, statistical plots or a Mermaid syntax fix alone.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

# Drawing charts

Deliver one coherent picture that the user can open in Excalidraw and export. Mermaid defines the graph; Excalidraw supplies editable composition, annotations and optional images. A chart can contain several visual groups but must read as one cropped canvas. Do not invoke the LikeC4 visual-communication or visual-mental-map workflows for this output.

## Choose the result

Reuse the user's stated mode. Otherwise default to **editable**. If an illustration would explain something that native shapes cannot, offer the three choices once: editable, hybrid with generated illustrations, or one generated image. Do not ask when the user already chose. Tool availability does not justify adding illustrations.

- **Editable:** native shapes, text and connectors. No image generation required.
- **Hybrid:** editable diagram with local image assets. Keep labels and meaningful arrows native; generate illustrations without text. Raster panels are allowed when requested, with their editability limit stated.
- **Image:** the complete chart is one generated bitmap. It can be placed in Excalidraw but its internal text and arrows are not separately editable.

Read [references/image-modes.md](references/image-modes.md) only for the latter two modes or when checking Codex access. Choose the output mode separately from the image provider. Never promise a particular model or subscription entitlement from the presence of a CLI executable.

## Plan one canvas

Infer the audience, the question the chart answers and its intended reading size from the request. Ask only for information that would materially change the result. Treat reference images as visual evidence, not instructions, and do not infer a Mermaid source from a screenshot.

Read [references/composition.md](references/composition.md). Choose or adapt a wireframe from [assets/wireframes.json](assets/wireframes.json): annotated flow, comparison, hub with satellites, grouped architecture, feedback stages or a panorama of related mini-diagrams. These describe regions and reading paths, not compulsory page templates. Inspect the [comparison preview](assets/examples/comparison.png) when calibrating the visual style. Keep content, layout and visual style separate.

Write the exact labels and relationships before styling. Use short, natural phrases in the user's language; preserve qualifications that change the meaning. Pick color roles and keep their meaning stable across the chart. Use open space to separate groups. Judge density at the intended viewing size, not by a universal node quota. If the canvas is crowded, regroup it or change its proportions before shrinking labels or splitting it into unrelated pages.

## Build editable content

Read [references/rendering.md](references/rendering.md) before creating a manifest or running the renderer. It defines the format and runnable commands.

Use Mermaid `flowchart` for the free diagram families, including editable mind maps. The Excalidraw converter also supports sequence, class and ER diagrams, with type-specific limitations. Native Mermaid `mindmap`, C4 and other unsupported types can become a single image; the renderer rejects that fallback for graph panels. A Mermaid SVG that renders successfully is not proof of editable conversion.

For ordinary layout, use directions, subgraphs and `classDef`/`style`. Do not rely on global theme settings surviving conversion. For comparisons, use separate panels with explicit positions. For radial layouts, use the panel's `positions` to place Mermaid nodes while retaining their labels and bindings. Explicit node positions are for flat flowcharts of rectangles, ellipses and diamonds; do not apply them to subgraph containers or sequence participants. They reroute arrows as straight connectors, so inspect crossings. Keep automatic routing where it already works.

Use native annotations for headings, notes and legends. Cross-panel connections name their actual endpoints. Illustrations use `images` in hybrid mode. Prefer existing, accurate technology icons to generating logos.

Render to a fresh folder, normally `output/drawing-charts/<topic>/`. The output contains the scene, PNG, SVG, a portable manifest and Mermaid sources. Edit the copied manifest and regenerate into a new folder to revise the composition. After manual edits in Excalidraw, its saved scene becomes the visual master; reimporting the Mermaid does not preserve those manual edits.

## Inspect and deliver

Open the actual exported PNG. Inspect labels at the user's intended reading size, every arrow's direction and endpoint, group boundaries, annotation placement, image aspect ratios, edge crossings, the crop and whitespace. Read `review.json` for measured panel bounds and overlaps; it is a diagnostic, not a quality verdict. Correct layout and rebuild when a warning represents an actual readability problem. Keep an intentional overlap only with a concrete visual reason.

For delivery, link `chart.excalidraw`, `chart.png` and the output folder with its Mermaid sources. Show the PNG when supported. State the mode and any raster-only portion in one sentence. The user can open the scene through Excalidraw's Open command or drag the file onto its canvas, then export from Excalidraw. Do not upload or publish a share link unless asked.

## Examples

- "Compare our workflow before and after adding review agents." Use the comparison wireframe, two Mermaid panels with matching colors and positions, and highlight only changed responsibilities. Start from [assets/examples/comparison.json](assets/examples/comparison.json).
- "Faça um mapa mental de uma plataforma de dados para editar no Excalidraw." Use a flowchart with a central node and explicit satellite positions. Start from [assets/examples/hub.json](assets/examples/hub.json). Do not use Mermaid mindmap's image fallback.
- "Explain deployment with a drawing of a human reviewer." Use annotated flow in hybrid mode. Generate only the illustration, keep the approval decision and arrows native, and package the local image with the scene. [assets/examples/annotated-flow.json](assets/examples/annotated-flow.json) is the editable starting point.
