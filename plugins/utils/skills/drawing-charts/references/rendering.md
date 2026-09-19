# Render Mermaid into Excalidraw

The local renderer uses the official `@excalidraw/mermaid-to-excalidraw` converter and Excalidraw's own normalization and export functions. It runs a headless Chrome for font measurement and rendering, with a temporary loopback server. No chart is uploaded. Dependencies are pinned in `scripts/package-lock.json`.

## Setup

Node 22.12 or later is required. Resolve `SKILL_DIR` to this skill's absolute directory, then run:

```sh
npm ci --prefix "$SKILL_DIR/scripts"
node "$SKILL_DIR/scripts/node_modules/puppeteer/lib/puppeteer/node/cli.js" browsers install chrome
node "$SKILL_DIR/scripts/render.mjs" /absolute/path/chart.json /absolute/path/new-output
```

Use `PUPPETEER_EXECUTABLE_PATH` to select an existing compatible Chrome when downloading the pinned browser is unavailable. A missing browser or system library is a setup failure; do not report a diagram as validated. Do not disable the browser sandbox to hide a launch error. If local installation is unavailable, deliver `.mmd` for Excalidraw's Mermaid import and state that conversion and visual QA were not performed.

The renderer loads fonts from the installed Excalidraw package and blocks external browser requests. Mermaid syntax that depends on external icons or URLs is unsuitable here. Use local images in hybrid mode instead.

## Manifest

Paths resolve relative to the input JSON, independent of the current directory. `mode` defaults to `editable`. `title` is optional. Coordinates are scene units; exported PNG uses twice that resolution. Content determines the final crop with a 32-unit margin.

```json
{
  "title": "Antes e depois",
  "mode": "editable",
  "panels": [
    {"id": "before", "source": "before.mmd", "title": "Antes", "x": 0, "y": 90, "background": "#f8f9fa"},
    {"id": "after", "source": "after.mmd", "title": "Depois", "x": 650, "y": 90, "background": "#ebfbee"}
  ],
  "annotations": [
    {"type": "text", "text": "A revisão continua humana", "x": 0, "y": 620, "fontSize": 20}
  ],
  "connections": [
    {"from": "before/gateway", "to": "after/gateway", "label": "adiciona revisão", "color": "#2b8a3e"}
  ]
}
```

Each panel has a unique `id` beginning with a letter, followed by letters, digits, `_` or `-`. Give it either a `source` path or an inline `mermaid` string. The panel's `x,y` place its upper-left boundary; title and padding are added inside that boundary. There is no implicit fit-to-width shrink. `review.json` records the final panel sizes. The `border` field can change a panel's boundary color.

Source node IDs survive as `panelId/nodeId`; the renderer prefixes all internal bindings to prevent collisions between panels. `review.json.elementIds` lists the available targets. A cross-panel `connection` supports `from`, `to`, optional `label`, `color` and `dashed`. It is a straight bound arrow; move panels when it crosses a node. These connections live in the manifest, so retain it alongside all Mermaid files.

Use `<br/>` for deliberate line breaks in Mermaid labels; the renderer converts them to native text lines. Keep each line short enough for its shape.

For a flat flowchart, use explicit node positions to make a hub or custom arrangement:

```json
{"id":"topics", "source":"topics.mmd", "x":0, "y":90,
 "positions":{"center":{"x":400,"y":240},"storage":{"x":0,"y":0},"compute":{"x":780,"y":0}}}
```

Positions are absolute within the panel's unnormalized graph. Its final bounds are translated to the panel origin. Set positions for all nodes when arranging a full radial chart. Rectangles, ellipses and diamonds are supported; use automatic layout for complex compound shapes, nested groups and sequence diagrams. Labels move with their nodes and incident arrows are rerouted as straight lines while preserving their bindings and arrowheads.

`annotations` accept [Excalidraw element skeletons](https://docs.excalidraw.com/docs/@excalidraw/excalidraw/api/excalidraw-element-skeleton), such as text, rectangles and arrows. A note is a rectangle with `label: {"text": "Exact words"}`, explicit width and height, and an optional pale `backgroundColor`. Use `connections` to attach arrows to already-converted nodes. Avoid element IDs reserved by panel prefixes, `chart-title`, `asset-` and `connection-`.

## Local images

```json
{
  "mode":"hybrid",
  "panels":[{"id":"flow","source":"flow.mmd","x":0,"y":90}],
  "images":[{"path":"assets/reviewer.png","x":650,"y":120,"width":180,"height":180}]
}
```

PNG, JPEG and WebP are supported. Choose dimensions that preserve the asset's aspect ratio. The scene embeds the bytes; the output also copies assets and rewrites manifest paths. In `image` mode, supply exactly one image with no panels, annotations or connections. The title becomes manifest metadata, not a second visible element.

## Outputs and revisions

- `chart.excalidraw`: portable scene, with image files embedded.
- `chart.png` and `chart.svg`: exports from that scene, not an unrelated Mermaid rendering.
- `chart.json`, `sources/*.mmd`, `assets/*`: portable rebuild inputs.
- `review.json`: actual bounds, panel overlap warnings, element IDs and editability.

The renderer refuses an existing destination. Regenerate into a sibling folder, inspect it, then choose the revision to keep. The manifest is the reproducible composition until a user edits the scene manually. Excalidraw edits do not sync back into Mermaid or JSON. An SVG containing an embedded bitmap does not make that bitmap's contents vector or editable.

## Checks

```sh
npm test --prefix "$SKILL_DIR/scripts"
```

Tests exercise the real converter and exports. They check labels, directional bindings, colors, panel placement, image payloads, native annotations, source preservation, unsupported-type rejection and overwrite protection. Visual review is still required.

Official references: [converter](https://github.com/excalidraw/mermaid-to-excalidraw), [export API](https://docs.excalidraw.com/docs/@excalidraw/excalidraw/api/utils/export), [Excalidraw MCP](https://github.com/excalidraw/excalidraw-mcp). The MCP is optional, not a prerequisite for this workflow.
