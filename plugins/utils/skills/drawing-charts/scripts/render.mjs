#!/usr/bin/env node
import { readFile, writeFile, mkdir, mkdtemp, rm, access, copyFile, readdir, cp } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { createServer } from 'node:http';
import { createHash } from 'node:crypto';
import { build } from 'esbuild';
import puppeteer from 'puppeteer';

const directory = path.dirname(fileURLToPath(import.meta.url));
const fonts = path.join(directory, 'node_modules/@excalidraw/excalidraw/dist/prod/fonts');
const safeId = /^[a-zA-Z][a-zA-Z0-9_-]*$/;

async function prepare(input, base) {
  const chart = structuredClone(input);
  chart.mode ??= 'editable';
  if (!['editable', 'hybrid', 'image'].includes(chart.mode)) throw new Error('Mode must be editable, hybrid or image');
  chart.panels ??= [];
  chart.images ??= [];
  if (chart.mode === 'editable' && chart.images.length) throw new Error('Images require hybrid or image mode');
  if (chart.mode === 'image' && (chart.images.length !== 1 || chart.panels.length || chart.annotations?.length || chart.connections?.length)) throw new Error('Image mode requires exactly one image and no native elements');
  if (new Set(chart.panels.map(p => p.id)).size !== chart.panels.length) throw new Error('Panel IDs must be unique');
  for (const p of chart.panels) {
    if (!safeId.test(p.id)) throw new Error('Panel ID must start with a letter and contain only letters, digits, _ or -');
    if (p.source && p.mermaid) throw new Error('Use source or mermaid, not both');
    if (p.source) p.mermaid = await readFile(path.resolve(base, p.source), 'utf8');
    if (typeof p.mermaid !== 'string' || !p.mermaid.trim()) throw new Error('Panel ' + p.id + ' needs Mermaid');
    for (const value of [p.x ?? 0, p.y ?? 80]) if (!Number.isFinite(value)) throw new Error('Panel coordinates must be finite numbers');
  }
  for (const [index, picture] of chart.images.entries()) {
    const extension = path.extname(picture.path ?? '').toLowerCase();
    const mimeType = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp' }[extension];
    if (!mimeType) throw new Error('Images must be local PNG, JPEG or WebP files');
    if (![picture.x, picture.y, picture.width, picture.height].every(Number.isFinite) || picture.width <= 0 || picture.height <= 0) throw new Error('Image requires finite coordinates and positive width and height');
    const bytes = await readFile(path.resolve(base, picture.path));
    Object.assign(picture, { id: 'asset-' + index, fileId: createHash('sha256').update(bytes).digest('hex'), mimeType, dataURL: 'data:' + mimeType + ';base64,' + bytes.toString('base64') });
  }
  return chart;
}

export async function createRenderer() {
  const bundle = await build({ entryPoints: [path.join(directory, 'compose.mjs')], bundle: true, write: false,
    format: 'iife', globalName: 'DrawingCharts', platform: 'browser', conditions: ['production'],
    define: { 'process.env.NODE_ENV': '"production"' }, logLevel: 'silent' });
  const server = createServer(async (request, response) => {
    try {
      const pathname = new URL(request.url, 'http://localhost').pathname;
      if (pathname === '/') {
        response.setHeader('Content-Type', 'text/html');
        response.end('<!doctype html><meta charset="utf-8"><script>window.EXCALIDRAW_ASSET_PATH="/";</script><script src="/bundle.js"></script>');
      } else if (pathname === '/bundle.js') {
        response.setHeader('Content-Type', 'text/javascript'); response.end(bundle.outputFiles[0].contents);
      } else if (pathname.startsWith('/fonts/')) {
        const file = path.resolve(fonts, '.' + pathname.slice('/fonts'.length));
        if (!file.startsWith(fonts + path.sep)) throw new Error('Invalid font path');
        response.setHeader('Content-Type', 'font/woff2'); response.end(await readFile(file));
      } else { response.writeHead(404); response.end(); }
    } catch { response.writeHead(404); response.end(); }
  });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  let browser;
  try {
    browser = await puppeteer.launch({ headless: true });
    const page = await browser.newPage();
    const origin = 'http://127.0.0.1:' + server.address().port;
    await page.setRequestInterception(true);
    page.on('request', request => {
      const url = request.url();
      if (url.startsWith(origin + '/') || url.startsWith('data:') || url.startsWith('blob:')) request.continue();
      else request.abort();
    });
    await page.goto(origin, { waitUntil: 'load' });
    return {
      async render(input, base = process.cwd()) {
        const chart = await prepare(input, base);
        return page.evaluate(chart => DrawingCharts.compose(chart), chart);
      },
      async close() { await browser.close(); await new Promise(resolve => server.close(resolve)); },
    };
  } catch (error) {
    await browser?.close(); server.close();
    throw error;
  }
}

export async function buildChart(inputPath, destination, existingRenderer) {
  const output = path.resolve(destination);
  try { await access(output); throw new Error('Output already exists: ' + output); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
  const base = path.dirname(path.resolve(inputPath));
  const input = JSON.parse(await readFile(inputPath, 'utf8'));
  const renderer = existingRenderer ?? await createRenderer();
  try {
    const result = await renderer.render(input, base);
    await mkdir(path.dirname(output), { recursive: true });
    const staging = await mkdtemp(path.join(path.dirname(output), '.drawing-charts-'));
    try {
      await mkdir(path.join(staging, 'sources'));
      const portable = structuredClone(input);
      for (const panel of portable.panels ?? []) {
        const text = panel.source ? await readFile(path.resolve(base, panel.source), 'utf8') : panel.mermaid;
        panel.source = 'sources/' + panel.id + '.mmd'; delete panel.mermaid;
        await writeFile(path.join(staging, panel.source), text);
      }
      if (portable.images?.length) await mkdir(path.join(staging, 'assets'));
      for (const [index, picture] of (portable.images ?? []).entries()) {
        const original = path.resolve(base, picture.path);
        picture.path = 'assets/' + index + path.extname(original).toLowerCase();
        await copyFile(original, path.join(staging, picture.path));
      }
      await writeFile(path.join(staging, 'chart.json'), JSON.stringify(portable, null, 2) + '\n');
      await writeFile(path.join(staging, 'chart.excalidraw'), JSON.stringify(result.scene, null, 2) + '\n');
      await writeFile(path.join(staging, 'chart.svg'), result.svg);
      await writeFile(path.join(staging, 'chart.png'), Buffer.from(result.png.split(',')[1], 'base64'));
      await writeFile(path.join(staging, 'review.json'), JSON.stringify(result.report, null, 2) + '\n');
      // mkdir is exclusive so a concurrent render cannot replace an existing drawing.
      await mkdir(output);
      try {
        for (const entry of await readdir(staging)) {
          await cp(path.join(staging, entry), path.join(output, entry), { recursive: true, errorOnExist: true, force: false });
        }
      } catch (error) {
        await rm(output, { recursive: true, force: true });
        throw error;
      }
      return result.report;
    } finally { await rm(staging, { recursive: true, force: true }); }
  } finally { if (!existingRenderer) await renderer.close(); }
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  const [input, output] = process.argv.slice(2);
  if (!input || !output || input === '--help') {
    console.log('Usage: node render.mjs chart.json NEW_OUTPUT_DIRECTORY');
    process.exitCode = input === '--help' ? 0 : 1;
  } else {
    try { console.log(JSON.stringify(await buildChart(input, output), null, 2)); }
    catch (error) { console.error(error.message); process.exitCode = 1; }
  }
}
