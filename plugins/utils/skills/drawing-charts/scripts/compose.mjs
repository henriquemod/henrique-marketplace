import { parseMermaidToExcalidraw } from '@excalidraw/mermaid-to-excalidraw';
import { convertToExcalidrawElements, exportToCanvas, exportToSvg, getCommonBounds } from '@excalidraw/excalidraw';

function namespace(elements, prefix) {
  const id = value => value ? prefix + '/' + value : value;
  return elements.map(e => ({
    ...e, id: id(e.id), groupIds: e.groupIds.map(id),
    containerId: id(e.containerId), frameId: id(e.frameId),
    boundElements: e.boundElements?.map(b => ({ ...b, id: id(b.id) })) ?? null,
    ...(e.startBinding && { startBinding: { ...e.startBinding, elementId: id(e.startBinding.elementId) } }),
    ...(e.endBinding && { endBinding: { ...e.endBinding, elementId: id(e.endBinding.elementId) } }),
  }));
}

function native(skeletons) {
  return convertToExcalidrawElements(skeletons.map(e => ({
    strokeColor: '#343a40', backgroundColor: 'transparent', fillStyle: 'solid',
    strokeWidth: 1.5, roughness: 1, fontFamily: 1, fontSize: 20,
    ...e,
    ...(e.label && { label: { fontFamily: 1, fontSize: 20, ...e.label } }),
  })), { regenerateIds: false });
}

function endpoints(from, to) {
  const horizontal = Math.abs(to.x - from.x) >= Math.abs(to.y - from.y);
  const forward = horizontal ? to.x >= from.x : to.y >= from.y;
  const start = horizontal ? [from.x + (forward ? from.width : 0), from.y + from.height / 2] : [from.x + from.width / 2, from.y + (forward ? from.height : 0)];
  const end = horizontal ? [to.x + (forward ? 0 : to.width), to.y + to.height / 2] : [to.x + to.width / 2, to.y + (forward ? 0 : to.height)];
  return [start, end];
}

function positionNodes(elements, panel) {
  if (!panel.positions) return;
  for (const [id, position] of Object.entries(panel.positions)) {
    const node = elements.find(e => e.id === panel.id + '/' + id);
    if (!node || !['rectangle', 'ellipse', 'diamond'].includes(node.type)) throw new Error('Position must name a Mermaid node: ' + id);
    if (![position.x, position.y].every(Number.isFinite)) throw new Error('Node positions must be finite numbers');
    const dx = position.x - node.x;
    const dy = position.y - node.y;
    for (const child of elements.filter(e => e.id === node.id || e.containerId === node.id)) {
      child.x += dx; child.y += dy;
    }
  }
  for (const arrow of elements.filter(e => e.type === 'arrow')) {
    const from = elements.find(e => e.id === arrow.startBinding?.elementId);
    const to = elements.find(e => e.id === arrow.endBinding?.elementId);
    if (!from || !to) throw new Error('Explicit positions require arrows bound at both ends');
    const [start, end] = endpoints(from, to);
    arrow.x = start[0]; arrow.y = start[1];
    arrow.points = [[0, 0], [end[0] - start[0], end[1] - start[1]]];
    arrow.width = Math.abs(end[0] - start[0]); arrow.height = Math.abs(end[1] - start[1]);
    for (const label of elements.filter(e => e.containerId === arrow.id)) {
      label.x = (start[0] + end[0] - label.width) / 2;
      label.y = (start[1] + end[1] - label.height) / 2;
    }
  }
}

export async function compose(chart) {
  const elements = [];
  const files = {};
  const panels = [];
  const font = new FontFace('Virgil', 'url(/fonts/Virgil/Virgil-Regular.woff2)');
  document.fonts.add(await font.load());
  for (const panel of chart.panels ?? []) {
    const parsed = await parseMermaidToExcalidraw(panel.mermaid, { themeVariables: { fontSize: '20px' } });
    if (parsed.elements.some(e => e.type === 'image')) {
      throw new Error('Panel ' + panel.id + ' became an image; editable Mermaid is required. Use flowchart, sequence, class or ER, or supply a whole image in image mode.');
    }
    const lineBreaks = text => typeof text === 'string' ? text.replace(/<br\s*\/?>/gi, '\n') : text;
    const skeletons = parsed.elements.map(e => ({ ...e,
      ...(e.text !== undefined && { text: lineBreaks(e.text) }),
      ...(e.label && { label: { ...e.label, text: lineBreaks(e.label.text) } }),
    }));
    const converted = namespace(native(skeletons), panel.id);
    positionNodes(converted, panel);
    if (!converted.length) throw new Error('Panel ' + panel.id + ' is empty');
    const [left, top, right, bottom] = getCommonBounds(converted);
    const x = panel.x ?? 0;
    const y = panel.y ?? 80;
    const header = panel.title ? 44 : 0;
    const padding = panel.title || panel.background ? 24 : 0;
    const width = right - left + padding * 2;
    const height = bottom - top + padding * 2 + header;
    if (panel.title || panel.background) {
      elements.push(...native([{ id: panel.id + '/panel', type: 'rectangle', x, y, width, height,
        strokeColor: panel.border ?? '#ced4da', backgroundColor: panel.background ?? '#f8f9fa',
        roundness: { type: 3 }, roughness: 0, strokeStyle: 'dashed' }]));
    }
    if (panel.title) elements.push(...native([{ type: 'text', text: panel.title, x: x + padding, y: y + 16, fontSize: 24 }]));
    elements.push(...converted.map(e => ({ ...e, x: e.x - left + x + padding, y: e.y - top + y + padding + header })));
    Object.assign(files, parsed.files ?? {});
    panels.push({ id: panel.id, x, y, width, height });
  }
  if (chart.mode !== 'image' && chart.title) {
    elements.push(...native([{ id: 'chart-title', type: 'text', text: chart.title, x: 0, y: 0, fontSize: 32 }]));
  }
  elements.push(...native(chart.annotations ?? []));
  for (const [index, connection] of (chart.connections ?? []).entries()) {
    const from = elements.find(e => e.id === connection.from);
    const to = elements.find(e => e.id === connection.to);
    if (!from || !to) throw new Error('Unknown connection endpoint: ' + connection.from + ' -> ' + connection.to);
    const [start, end] = endpoints(from, to);
    const [arrow, ...labels] = native([{ id: 'connection-' + index, type: 'arrow', x: start[0], y: start[1],
      points: [[0, 0], [end[0] - start[0], end[1] - start[1]]], endArrowhead: 'arrow',
      strokeColor: connection.color ?? '#495057', strokeStyle: connection.dashed ? 'dashed' : 'solid',
      ...(connection.label && { label: { text: connection.label } }) }]);
    arrow.startBinding = { elementId: from.id, focus: 0, gap: 1 };
    arrow.endBinding = { elementId: to.id, focus: 0, gap: 1 };
    from.boundElements = [...(from.boundElements ?? []), { id: arrow.id, type: 'arrow' }];
    to.boundElements = [...(to.boundElements ?? []), { id: arrow.id, type: 'arrow' }];
    elements.push(arrow, ...labels);
  }
  for (const image of chart.images ?? []) {
    files[image.fileId] = { id: image.fileId, mimeType: image.mimeType, dataURL: image.dataURL, created: 0 };
    elements.push(...native([{ id: image.id, type: 'image', x: image.x, y: image.y, width: image.width, height: image.height,
      fileId: image.fileId, status: 'saved', scale: [1, 1] }]));
  }
  if (!elements.length) throw new Error('The chart contains no elements');
  const ids = new Set(elements.map(e => e.id));
  if (ids.size !== elements.length) throw new Error('Duplicate element identifiers');
  for (const e of elements) {
    for (const ref of [e.containerId, e.startBinding?.elementId, e.endBinding?.elementId, ...(e.boundElements ?? []).map(b => b.id)]) {
      if (ref && !ids.has(ref)) throw new Error('Broken element binding: ' + ref);
    }
  }
  const appState = { viewBackgroundColor: chart.background ?? '#ffffff', exportBackground: true, exportWithDarkMode: false };
  const scene = { type: 'excalidraw', version: 2, source: 'drawing-charts', elements, appState, files };
  const options = { elements, appState, files, exportPadding: 32 };
  const svg = (await exportToSvg(options)).outerHTML;
  const canvas = await exportToCanvas({ ...options, getDimensions: (width, height) => ({ width: width * 2, height: height * 2, scale: 2 }) });
  const bounds = getCommonBounds(elements);
  const warnings = [];
  for (const [i, p] of panels.entries()) {
    for (const q of panels.slice(i + 1)) {
      if (p.x < q.x + q.width && p.x + p.width > q.x && p.y < q.y + q.height && p.y + p.height > q.y) warnings.push('Panels overlap: ' + p.id + ' and ' + q.id);
    }
  }
  return { scene, svg, png: canvas.toDataURL('image/png'), report: {
    mode: chart.mode, editability: chart.mode === 'image' ? 'image' : (chart.images?.length ? 'mixed' : 'native'),
    bounds, panels, warnings, elementIds: elements.filter(e => e.type !== 'text').map(e => e.id),
    review: 'Inspect chart.png at intended reading size. Geometry checks do not prove visual or semantic correctness.',
  } };
}
