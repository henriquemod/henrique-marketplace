import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { mkdtemp, readFile, writeFile, access, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { createRenderer, buildChart } from '../render.mjs';

let renderer;
let directory;
const pixel = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=';
before(async () => {
  directory = await mkdtemp(path.join(tmpdir(), 'drawing-charts-test-'));
  await writeFile(path.join(directory, 'icon.png'), Buffer.from(pixel, 'base64'));
  renderer = await createRenderer();
});
after(async () => { await renderer?.close(); await rm(directory, { recursive: true, force: true }); });
const panel = (id, x = 0) => ({ id, x, y: 80, mermaid: 'flowchart LR\n A[Entrada] -->|envia| B[Saída]\n style A fill:#a5d8ff,stroke:#1971c2' });
const nodeFor = (scene, text, prefix = '') => {
  const label = scene.elements.find(e => e.type === 'text' && e.originalText === text && e.id.startsWith(prefix));
  return scene.elements.find(e => e.id === label?.containerId);
};

test('exports the Portuguese labels, direction and color as native editable objects', async () => {
  const result = await renderer.render({ panels: [panel('flow')] }, directory);
  const a = nodeFor(result.scene, 'Entrada');
  const b = nodeFor(result.scene, 'Saída');
  const arrow = result.scene.elements.find(e => e.type === 'arrow');
  assert.equal(a.backgroundColor, '#a5d8ff');
  assert.equal(arrow.startBinding.elementId, a.id);
  assert.equal(arrow.endBinding.elementId, b.id);
  assert.equal(arrow.endArrowhead, 'arrow');
  assert.equal(result.scene.elements.some(e => e.type === 'image'), false);
  assert.match(result.svg, /Saída/);
  assert.equal(result.report.editability, 'native');
});

test('keeps repeated Mermaid identifiers and arrow bindings inside their own placed panels', async () => {
  const { scene } = await renderer.render({ panels: [panel('before'), panel('after', 650)] }, directory);
  const first = nodeFor(scene, 'Entrada', 'before/');
  const second = nodeFor(scene, 'Entrada', 'after/');
  assert.equal(second.x - first.x, 650);
  const beforeArrow = scene.elements.find(e => e.type === 'arrow' && e.id.startsWith('before/'));
  const afterArrow = scene.elements.find(e => e.type === 'arrow' && e.id.startsWith('after/'));
  assert.equal(beforeArrow.startBinding.elementId, first.id);
  assert.equal(afterArrow.startBinding.elementId, second.id);
  assert.equal(new Set(scene.elements.map(e => e.id)).size, scene.elements.length);
});

test('refuses a Mermaid image fallback in editable mode', async () => {
  await assert.rejects(renderer.render({ panels: [{ id: 'map', mermaid: 'mindmap\n root((Tema))\n  Ideia' }] }, directory), /editable.*image|image.*editable/i);
});

test('embeds local image bytes while keeping hybrid diagram text editable', async () => {
  const { scene, report } = await renderer.render({ mode: 'hybrid', panels: [panel('flow')], images: [{ path: 'icon.png', x: 10, y: 10, width: 48, height: 48 }] }, directory);
  const picture = scene.elements.find(e => e.type === 'image');
  assert.equal(scene.files[picture.fileId].dataURL, 'data:image/png;base64,' + pixel);
  assert.equal(picture.width, 48);
  assert.equal(picture.height, 48);
  assert.equal(nodeFor(scene, 'Saída').type, 'rectangle');
  assert.equal(report.editability, 'mixed');
});

test('packages a whole diagram image without inventing editable internal objects', async () => {
  const { scene, report } = await renderer.render({ mode: 'image', images: [{ path: 'icon.png', x: 0, y: 0, width: 400, height: 300 }] }, directory);
  assert.equal(scene.elements.length, 1);
  assert.equal(scene.elements[0].type, 'image');
  assert.equal(report.editability, 'image');
});

test('binds cross-panel connectors and preserves editable annotations', async () => {
  const { scene } = await renderer.render({ panels: [panel('before'), panel('after', 650)], annotations: [{ type: 'rectangle', id: 'note', x: 0, y: 300, width: 220, height: 80, label: { text: 'Validação humana' } }], connections: [{ from: 'before/B', to: 'after/A', label: 'evolui' }] }, directory);
  assert.equal(nodeFor(scene, 'Validação humana').id, 'note');
  const arrow = scene.elements.find(e => e.type === 'arrow' && e.startBinding?.elementId === 'before/B');
  assert.equal(arrow.endBinding.elementId, 'after/A');
  assert.equal(scene.elements.find(e => e.containerId === arrow.id)?.originalText, 'evolui');
});

test('refuses an existing destination without modifying its files', async () => {
  const source = path.join(directory, 'existing-input.json');
  const sentinel = path.join(directory, 'keep.txt');
  await writeFile(source, JSON.stringify({ panels: [panel('flow')] }));
  await writeFile(sentinel, 'keep my work');
  await assert.rejects(buildChart(source, directory, renderer), /exists/);
  assert.equal(await readFile(sentinel, 'utf8'), 'keep my work');
});

test('leaves no completed output when Mermaid cannot be parsed', async () => {
  const source = path.join(directory, 'invalid.json');
  const destination = path.join(directory, 'invalid-output');
  await writeFile(source, JSON.stringify({ panels: [{ id: 'broken', mermaid: 'not a diagram' }] }));
  await assert.rejects(buildChart(source, destination, renderer));
  await assert.rejects(access(destination), { code: 'ENOENT' });
});

test('copies the Mermaid source and exports a PNG from the saved chart', async () => {
  const source = path.join(directory, 'chart.json');
  const destination = path.join(directory, 'complete-output');
  await writeFile(source, JSON.stringify({ panels: [panel('flow')] }));
  await buildChart(source, destination, renderer);
  assert.equal(await readFile(path.join(destination, 'sources/flow.mmd'), 'utf8'), panel('flow').mermaid);
  const scene = JSON.parse(await readFile(path.join(destination, 'chart.excalidraw'), 'utf8'));
  assert.equal(nodeFor(scene, 'Saída').type, 'rectangle');
  const png = await readFile(path.join(destination, 'chart.png'));
  assert.equal(png.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
  assert.ok(png.readUInt32BE(16) > 300, 'the exported PNG must contain the whole two-node diagram');
});

test('repositions a Mermaid hub without detaching its text or incident arrows', async () => {
  const { scene } = await renderer.render({ panels: [{ id: 'hub', mermaid: 'flowchart LR\n A[Centro] --> B[Satélite]', positions: { A: { x: 200, y: 200 }, B: { x: 0, y: 0 } } }] }, directory);
  const center = nodeFor(scene, 'Centro');
  const satellite = nodeFor(scene, 'Satélite');
  const label = scene.elements.find(e => e.containerId === center.id);
  const arrow = scene.elements.find(e => e.type === 'arrow');
  assert.equal(center.x - satellite.x, 200);
  assert.equal(center.y - satellite.y, 200);
  assert.ok(label.x >= center.x && label.x < center.x + center.width);
  assert.equal(arrow.startBinding.elementId, center.id);
  assert.equal(arrow.endBinding.elementId, satellite.id);
  assert.ok(arrow.points.at(-1)[0] < 0 && arrow.points.at(-1)[1] < 0, 'the connection must now run towards the upper-left satellite');
});

test('exports a two-times PNG canvas large enough for the full SVG crop', async () => {
  const { svg, png } = await renderer.render({ panels: [panel('left'), panel('right', 650)] }, directory);
  const svgWidth = Number(svg.match(/\bwidth="([\d.]+)"/)[1]);
  const svgHeight = Number(svg.match(/\bheight="([\d.]+)"/)[1]);
  const bytes = Buffer.from(png.split(',')[1], 'base64');
  assert.equal(bytes.readUInt32BE(16), Math.floor(svgWidth * 2));
  assert.equal(bytes.readUInt32BE(20), Math.floor(svgHeight * 2));
});

test('turns Mermaid line breaks into editable text lines rather than literal markup', async () => {
  const { scene } = await renderer.render({ panels: [{ id: 'flow', mermaid: 'flowchart LR\n A["Primeira<br/>Segunda"] --> B[Fim]' }] }, directory);
  const text = scene.elements.find(e => e.type === 'text' && e.containerId === 'flow/A');
  assert.equal(text.originalText, 'Primeira\nSegunda');
});
