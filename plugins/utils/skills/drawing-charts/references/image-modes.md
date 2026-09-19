# Optional image generation

Output mode and image provider are separate choices. The editable path works without Codex, image generation, an API key or an MCP server. A hybrid chart keeps its text and graph editable; a generated whole chart is one raster element inside Excalidraw.

## Discover actual capability

Inspect the current agent's tools first. If a native image-generation tool is available, use it with that environment's image skill. Do not launch a second Codex merely because it is installed. Do not infer a model name from the product name or claim that a subscription guarantees a particular image model.

From another agent, `node scripts/capabilities.mjs` checks the local Codex executable, its reported version, login status and image-generation feature flag. These are evidence for offering a Codex path, not proof that generation will work. Native tool availability cannot be discovered by that shell script.

If Codex is installed and no mode was selected, a useful question is: "Quer tudo editável, ilustrações geradas com textos editáveis, ou uma imagem única?" Reuse an existing answer. If no image capability is available, use editable output and mention the unavailable optional path only when it affects the requested result.

For an explicitly chosen external Codex CLI path, inspect `codex exec --help` for the installed version. Run it in an isolated output directory with a narrowly scoped prompt file and reference images. A typical supported invocation is:

```sh
codex exec -C /absolute/path/chart-work -i /absolute/path/wireframe.png - < /absolute/path/image-prompt.txt
```

The prompt should invoke `$imagegen`, request only the named assets, specify where to copy the results, and forbid unrelated repository edits or delegation back to the calling agent. Check the process result and inspect actual output files. Login or feature flags alone are not successful generation. If it cannot generate images, state the failure and offer the editable path. Do not read authentication files or extract subscription tokens to call undocumented endpoints.

The public [image-generation documentation](https://learn.chatgpt.com/docs/image-generation) describes the integrated tool and usage limits. API access and billing are separate. GPT Image 2.5 model pages document [Flare](https://developers.openai.com/api/docs/models/gpt-image-2.5-flare) and [Sunburst](https://developers.openai.com/api/docs/models/gpt-image-2.5-sunburst), but do not establish which model an integrated tool uses. If an exact model is requested, verify current official documentation and actual tool controls. Never silently switch to a paid API; use an explicit user choice and the environment's official image skill/API workflow.

## Hybrid assets

Reserve image regions in the wireframe before generation. Prefer a few illustrations that explain the subject. Keep exact labels, numerical values, meaningful arrows and decisions native. Use existing vendor icons for named technologies.

For each asset, specify the subject, aspect ratio, matching palette, line weight, background and role. Request no text and no connectors. Use one shared visual reference to reduce drift across separately generated assets. Ask for real transparency only when the available tool supports it; inspect the result. A white background is often enough for a white chart.

Example prompt:

```text
Create a small editorial illustration of a human reviewing a server.
Thin charcoal pen lines, pale blue and green fills, white background.
Square composition, generous margins, no text, letters, arrows or logos.
This asset will sit beside native editable labels in an Excalidraw chart.
```

Copy the selected asset into the chart's working folder, preserve its aspect ratio, and add it through the manifest's `images` list. Keep the exact prompt and known generation method in a small adjacent `generation.md`. Do not claim an underlying model unless the tool reports it. The renderer embeds each asset's bytes in the scene; importing it requires no remote asset URLs.

## Whole-image chart

First write the exact labels and relationships as a compact blueprint, with Mermaid for the graph when applicable. Choose a wireframe and render a draft as a reference image if the generator accepts image input. Then request the complete chart with that content, palette and arrangement. A wireframe guides generation; it cannot guarantee exact geometry or text.

Keep text short, quote it verbatim and state arrow directions explicitly. Inspect every word, accent, relationship, boundary and legend in the generated result. Correct inaccuracies before delivery. Keep the prompt, wireframe and Mermaid blueprint beside the generated image so revisions have a stable starting point. Package the selected bitmap through `mode: "image"` and describe its raster-only editability.

Whole-image prompt structure:

```text
Purpose: [the question this one chart answers]
Composition: [wireframe, aspect ratio and reading order]
Exact text: [all labels, grouped by region]
Connections: [source, destination, direction and meaning]
Visual style: [palette, font appearance and line weight]
Reference roles: [content reference versus style reference]
Constraints: [no extra labels, preserve names and relationships]
```

When regenerating, state what changes and what stays fixed. For hybrid mode, regenerate only the affected asset. For whole-image mode, do not claim pixel-perfect preservation of unrelated regions.
