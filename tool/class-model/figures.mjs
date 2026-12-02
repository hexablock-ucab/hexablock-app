/**
 * The Clean Architecture layers diagram (assignment §4.2) and the extensibility diagram (§4.3),
 * built from the class model.
 *
 * Both are "figures": a flat list of shapes (rectangles, circles, text, arrows) that one function
 * draws as SVG and another (drawio.mjs) writes as an editable draw.io file, so the image and its
 * source show the same thing.
 */
import { STYLE, FONT_FAMILY, RELATION_COLOR, esc, r2, textWidth, templateParameter } from './uml.mjs';

// ------------------------------------------------------------------ the figure model and its SVG

/** Text that fits in a chip: one line, measured with the same font table as the class boxes. */
export const chipWidth = (text, size = 12, bold = false) => Math.ceil(textWidth(text, size, bold)) + 20;

function arrowHead(item) {
  const pts = item.points;
  const a = pts[pts.length - 2];
  const b = pts[pts.length - 1];
  const ang = Math.atan2(b.y - a.y, b.x - a.x);
  const len = item.head === 'triangle' ? 16 : 12;
  const half = item.head === 'triangle' ? 8 : 6;
  const p1 = { x: b.x - len * Math.cos(ang) + half * Math.sin(ang), y: b.y - len * Math.sin(ang) - half * Math.cos(ang) };
  const p2 = { x: b.x - len * Math.cos(ang) - half * Math.sin(ang), y: b.y - len * Math.sin(ang) + half * Math.cos(ang) };
  if (item.head === 'triangle') return `<path d="M${r2(b.x)},${r2(b.y)} L${r2(p1.x)},${r2(p1.y)} L${r2(p2.x)},${r2(p2.y)} z" fill="#FFFFFF" stroke="${item.color}" stroke-width="${item.width || 1.4}"/>`;
  if (item.head === 'filled') return `<path d="M${r2(b.x)},${r2(b.y)} L${r2(p1.x)},${r2(p1.y)} L${r2(p2.x)},${r2(p2.y)} z" fill="${item.color}" stroke="${item.color}"/>`;
  return `<path d="M${r2(p1.x)},${r2(p1.y)} L${r2(b.x)},${r2(b.y)} L${r2(p2.x)},${r2(p2.y)}" fill="none" stroke="${item.color}" stroke-width="${item.width || 1.4}"/>`;
}

function textSvg(t) {
  const attrs = [`x="${r2(t.x)}"`, `y="${r2(t.y)}"`, `font-size="${t.size || 12}"`];
  if (t.bold) attrs.push('font-weight="bold"');
  if (t.italic) attrs.push('font-style="italic"');
  if (t.anchor && t.anchor !== 'start') attrs.push(`text-anchor="${t.anchor}"`);
  attrs.push(`fill="${t.fill || '#1A1A1A'}"`);
  return `<text ${attrs.join(' ')}>${esc(t.text)}</text>`;
}

/** The SVG of a figure. */
export function renderFigureSvg(fig) {
  const out = [
    `<svg xmlns="http://www.w3.org/2000/svg" width="${fig.width}" height="${fig.height}" viewBox="0 0 ${fig.width} ${fig.height}" font-family="${FONT_FAMILY.replace(/"/g, "'")}" font-size="12">`,
    `<rect width="${fig.width}" height="${fig.height}" fill="#FFFFFF"/>`,
  ];
  for (const it of fig.items) {
    const dash = it.dashed ? ' stroke-dasharray="8 5"' : '';
    if (it.type === 'ellipse') out.push(`<circle cx="${r2(it.cx)}" cy="${r2(it.cy)}" r="${r2(it.r)}" fill="${it.fill}" stroke="${it.stroke}" stroke-width="${it.strokeWidth || 2}"${dash}/>`);
    else if (it.type === 'rect' || it.type === 'chip') {
      out.push(`<rect x="${r2(it.x)}" y="${r2(it.y)}" width="${r2(it.w)}" height="${r2(it.h)}" rx="${it.rx ?? 6}" fill="${it.fill}" stroke="${it.stroke}" stroke-width="${it.strokeWidth || 1.2}"${dash}/>`);
      if (it.type === 'chip') out.push(textSvg({ x: it.x + it.w / 2, y: it.y + it.h / 2 + (it.size || 12) * 0.36, text: it.text, size: it.size || 12, bold: it.bold, anchor: 'middle', fill: it.color }));
    } else if (it.type === 'text') out.push(textSvg(it));
    else if (it.type === 'arrow') {
      const d = it.points.map((p, i) => `${i ? 'L' : 'M'}${r2(p.x)},${r2(p.y)}`).join(' ');
      out.push(`<path d="${d}" fill="none" stroke="${it.color}" stroke-width="${it.width || 1.4}"${it.dashed ? ' stroke-dasharray="7 5"' : ''}/>`);
      if (it.head) out.push(arrowHead(it));
      if (it.label) out.push(textSvg(it.label));
    }
  }
  out.push('</svg>');
  return out.join('\n');
}

// ------------------------------------------------------------------ helpers over the model

const byNameOf = (classes) => new Map(classes.map((c) => [c.name, c]));

/**
 * The extension points: classes of the generic part that a variant realizes, specializes or
 * binds («bind»), with the classes of each variant that do it. Computed, not listed by hand.
 */
export function extensionPoints(classes) {
  const byName = byNameOf(classes);
  const points = new Map();
  for (const c of classes) {
    if (c.scope === 'generic') continue;
    for (const r of c.relations || []) {
      const t = byName.get(r.target);
      if (!t || t.scope !== 'generic' || !['realization', 'generalization', 'bind'].includes(r.type)) continue;
      if (!points.has(t.name)) points.set(t.name, { cls: t, implementations: [] });
      points.get(t.name).implementations.push({ scope: c.scope, name: c.name, type: r.type, bindings: r.bindings || [] });
    }
  }
  return [...points.values()];
}

const LAYERS = ['domain', 'application', 'adapters', 'frameworks'];
const LAYER_TITLE = { domain: 'Domain (entities)', application: 'Application (use cases)', adapters: 'Interface adapters', frameworks: 'Frameworks and drivers' };
const scopeTitle = (scope) => (scope === 'generic' ? 'Generic engine' : String(scope).split('-').map((w) => w[0].toUpperCase() + w.slice(1)).join(' '));

// ------------------------------------------------------------------ §4.2 the Clean Architecture layers

/** The kinds of tests that surround the system (AGENTS.md §5); the outer ring of the layers diagram. */
export const TEST_KINDS = [
  'Engine tests with a fake cell type',
  'Rule tests per variant',
  'Use case tests with test doubles for every port',
  'Adapter and mapper tests',
  'Widget tests: screens and navigation',
];

const RING = {
  domain: { fill: STYLE.domain.fill, stroke: STYLE.domain.stroke, text: STYLE.domain.text },
  application: { fill: STYLE.application.fill, stroke: STYLE.application.stroke, text: STYLE.application.text },
  adapters: { fill: '#D9E8FA', stroke: '#2F6DB5', text: '#163D6B' },
  frameworks: { fill: '#B9D2F1', stroke: '#1F4F8F', text: '#102F57' },
  tests: { fill: '#E3F4E6', stroke: '#3C8D50', text: '#1F5A2E' },
  port: { fill: '#9ED6AE', stroke: '#1E6B3A', text: '#0E3B1E' },
};

/**
 * The four concentric layers, the domain in the center, with their folders (the main components),
 * the ports between the use cases and the adapters, the adapters that meet each port, the arrows
 * of the Dependency Rule and the tests as an outer ring.
 */
export function layersFigure(classes, { title = 'HexaBlock Suite — Clean Architecture layers' } = {}) {
  const byName = byNameOf(classes);
  const items = [];
  const R = { domain: 400, application: 700, adapters: 1010, frameworks: 1220, tests: 1470 };
  const legendW = 560;
  const cx = R.tests + 60;
  const cy = R.tests + 150;
  const width = cx + R.tests + 60 + legendW;
  const height = cy + R.tests + 60;
  items.push({ type: 'text', x: 40, y: 54, text: title, size: 30, bold: true });
  items.push({ type: 'text', x: 40, y: 84, text: 'Generated from docs/diagrams/class-model.json. Every dependency points to the center (the Dependency Rule).', size: 14, fill: '#555555' });
  for (const [ring, r] of [['tests', R.tests], ['frameworks', R.frameworks], ['adapters', R.adapters], ['application', R.application], ['domain', R.domain]]) {
    items.push({ type: 'ellipse', cx, cy, r, fill: RING[ring].fill, stroke: RING[ring].stroke, strokeWidth: 2.5, id: `ring-${ring}` });
  }
  // Ring titles at the top, in the thickness of each ring.
  const inner = { tests: R.frameworks, frameworks: R.adapters, adapters: R.application, application: R.domain, domain: 0 };
  const pkg = (layer) => (classes.find((c) => c.layer === layer) || {}).package || '';
  for (const ring of ['tests', 'frameworks', 'adapters', 'application']) {
    // Near the outer edge: the ports reach up to sin(55°) of the application radius.
    const mid = R[ring] - 40;
    const name = ring === 'tests' ? 'Tests' : `${LAYER_TITLE[ring]} · ${pkg(ring)}`;
    items.push({ type: 'text', x: cx - 26, y: cy - mid + 8, text: name, size: 22, bold: true, anchor: 'end', fill: RING[ring].text });
  }
  items.push({ type: 'text', x: cx, y: cy - R.domain + 70, text: `${LAYER_TITLE.domain}`, size: 22, bold: true, anchor: 'middle', fill: RING.domain.text });
  items.push({ type: 'text', x: cx, y: cy - R.domain + 96, text: pkg('domain'), size: 16, anchor: 'middle', fill: RING.domain.text });

  // Domain: its folders, in a grid inside the disc.
  const folderChips = (layer) => [...new Set(classes.filter((c) => c.layer === layer).map((c) => c.folder))]
    .map((f) => ({ text: `${f} · ${classes.filter((c) => c.layer === layer && c.folder === f).length}`, folder: f }));
  const domainChips = folderChips('domain');
  const cols = 3;
  const cw = Math.max(...domainChips.map((c) => chipWidth(c.text, 13)));
  const rows = Math.ceil(domainChips.length / cols);
  const gy = 34;
  const startY = cy - (rows * gy) / 2 + 40;
  domainChips.forEach((c, i) => {
    const col = i % cols;
    const row = Math.floor(i / cols);
    const x = cx + (col - (cols - 1) / 2) * (cw + 12) - cw / 2;
    items.push({ type: 'chip', x, y: startY + row * gy, w: cw, h: 26, text: c.text, size: 13, fill: '#FFFFFF', stroke: RING.domain.stroke, color: RING.domain.text });
  });

  // Folder chips of a ring: centered rows in the bottom part of the ring, outside the inner
  // circle, so they never meet the ports (on the sides) or the arrows (at the top).
  const rowsInRing = (chips, ring, size = 14) => {
    const rOut = R[ring];
    const rIn = inner[ring];
    const h = 28;
    let offset = rOut - 34;
    let i = 0;
    while (i < chips.length && offset - h / 2 > rIn + 10) {
      const half = Math.sqrt(rOut * rOut - (offset + h / 2) * (offset + h / 2)) - 24;
      const row = [];
      let w = 0;
      while (i < chips.length) {
        const cw = chipWidth(chips[i].text, size);
        if (row.length && w + 12 + cw > 2 * half) break;
        row.push({ ...chips[i], w: cw });
        w += (row.length > 1 ? 12 : 0) + cw;
        i += 1;
      }
      let x = cx - w / 2;
      for (const c of row) {
        items.push({ type: 'chip', x, y: cy + offset - h / 2, w: c.w, h, text: c.text, size, fill: '#FFFFFF', stroke: RING[ring].stroke, color: RING[ring].text });
        x += c.w + 12;
      }
      offset -= h + 10;
    }
  };
  rowsInRing(folderChips('application').filter((c) => !c.folder.startsWith('ports')), 'application');
  rowsInRing(folderChips('adapters'), 'adapters');
  rowsInRing(folderChips('frameworks'), 'frameworks');
  rowsInRing(TEST_KINDS.map((t) => ({ text: t })), 'tests');

  // Ports on the border between the use cases and the adapters: input on the left, output on
  // the right; each with the outer classes that meet it (they use an input port and realize an
  // output port), whose arrow points inward.
  const outer = (port) => classes.filter((c) => (c.layer === 'adapters' || c.layer === 'frameworks') && (c.relations || []).some((r) => r.target === port.name));
  const placePorts = (ports, side) => {
    const n = ports.length;
    const span = 110;
    ports.forEach((p, i) => {
      const deg = side === 'input' ? 180 - span / 2 + ((i + 0.5) * span) / n : span / 2 - ((i + 0.5) * span) / n;
      const ang = (deg * Math.PI) / 180;
      const label = `${side === 'input' ? '◄' : '►'} ${p.name}`;
      const w = chipWidth(label, 12, true);
      const px = cx + R.application * Math.cos(ang);
      const py = cy - R.application * Math.sin(ang);
      const chipX = side === 'input' ? px - w + 40 : px - 40;
      items.push({ type: 'chip', x: chipX, y: py - 11, w, h: 22, text: label, size: 12, bold: true, fill: RING.port.fill, stroke: RING.port.stroke, color: RING.port.text, rx: 11 });
      const users = outer(p);
      if (!users.length) return;
      const text = users.map((u) => u.name).join(', ');
      const uw = chipWidth(text, 11);
      const ux = side === 'input' ? chipX - uw - 46 : chipX + w + 46;
      const blue = users.some((u) => u.layer === 'frameworks') ? RING.frameworks : RING.adapters;
      items.push({ type: 'chip', x: ux, y: py - 10, w: uw, h: 20, text, size: 11, fill: '#FFFFFF', stroke: blue.stroke, color: blue.text, rx: 4 });
      const realizes = users.some((u) => (u.relations || []).some((r) => r.target === p.name && r.type === 'realization'));
      const from = side === 'input' ? ux + uw : ux;
      const to = side === 'input' ? chipX : chipX + w;
      items.push({ type: 'arrow', points: [{ x: from, y: py }, { x: to, y: py }], color: realizes ? RELATION_COLOR.strong : RELATION_COLOR.dependency, dashed: true, head: realizes ? 'triangle' : 'open', width: 1.3 });
    });
  };
  placePorts(classes.filter((c) => c.port === 'input'), 'input');
  placePorts(classes.filter((c) => c.port === 'output'), 'output');

  // The Dependency Rule: one arrow across each border, pointing to the center.
  const arrowAng = Math.PI / 2;
  const radial = (r) => ({ x: cx + r * Math.cos(arrowAng), y: cy - r * Math.sin(arrowAng) });
  for (const [from, to] of [[R.tests - 20, R.frameworks - 40], [R.frameworks - 20, R.adapters - 40], [R.adapters - 20, R.application - 40], [R.application - 20, R.domain - 40]]) {
    items.push({ type: 'arrow', points: [radial(from), radial(to)], color: '#B3261E', head: 'filled', width: 4 });
  }

  // Legend.
  const lx = cx + R.tests + 80;
  let ly = 150;
  items.push({ type: 'text', x: lx, y: ly, text: 'Legend', size: 20, bold: true });
  ly += 24;
  const swatch = (fill, stroke, text) => {
    items.push({ type: 'rect', x: lx, y: ly, w: 44, h: 24, fill, stroke, rx: 4 });
    items.push({ type: 'text', x: lx + 56, y: ly + 17, text, size: 14 });
    ly += 34;
  };
  swatch(RING.domain.fill, RING.domain.stroke, 'Domain (entities): hexablock_engine');
  swatch(RING.application.fill, RING.application.stroke, 'Application (use cases): hexablock_application');
  swatch(RING.adapters.fill, RING.adapters.stroke, 'Interface adapters: hexablock_adapters');
  swatch(RING.frameworks.fill, RING.frameworks.stroke, 'Frameworks and drivers: app (Flutter)');
  swatch(RING.tests.fill, RING.tests.stroke, 'Tests: they depend on every layer, none on them');
  swatch(RING.port.fill, RING.port.stroke, 'Port (interface): ◄ input, ► output');
  swatch('#FFFFFF', RING.adapters.stroke, 'Adapter or driver that meets the port');
  ly += 6;
  const legendArrow = (head, dashed, color, width, text) => {
    items.push({ type: 'arrow', points: [{ x: lx, y: ly + 10 }, { x: lx + 70, y: ly + 10 }], color, head, dashed, width });
    items.push({ type: 'text', x: lx + 84, y: ly + 15, text, size: 14 });
    ly += 32;
  };
  legendArrow('filled', false, '#B3261E', 4, 'Dependency Rule: source code points inward');
  legendArrow('triangle', true, RELATION_COLOR.strong, 1.3, 'Realization: the adapter implements the port');
  legendArrow('open', true, RELATION_COLOR.dependency, 1.3, 'Dependency: the adapter calls the port');
  ly += 8;
  for (const t of ['Each chip in a ring is a folder of the layer\'s', 'Dart package, with its number of classes.', 'The ports live in hexablock_application,', 'the layer that declares them (ADR-0003).']) {
    items.push({ type: 'text', x: lx, y: ly, text: t, size: 13, fill: '#444444' });
    ly += 20;
  }
  void byName;
  return { width: Math.ceil(width), height: Math.ceil(height), items };
}

// ------------------------------------------------------------------ §4.3 extensibility

/**
 * The generic engine in the center with the extension points (grouped by layer), the four
 * variants above it with the class that fills each point, and a fifth variant below with what
 * it would implement. Every arrow points to the engine: the engine never knows a variant.
 */
export function extensibilityFigure(classes, { title = 'HexaBlock Suite — extensibility: one engine, four variants' } = {}) {
  const points = extensionPoints(classes);
  const variants = [...new Set(classes.map((c) => c.scope))].filter((s) => s !== 'generic');
  const items = [];
  const margin = 50;
  const line = 22;
  const head = 54;
  const layerOf = (p) => p.cls.layer;
  const label = (p) => {
    const tp = (p.cls.typeParameters || []).map(templateParameter);
    return `${p.cls.kind === 'interface' ? '«interface» ' : p.cls.kind === 'abstract' ? '{abstract} ' : ''}${p.cls.name}${tp.length ? `<${(p.cls.typeParameters || []).map((t) => t.name).join(', ')}>` : ''}`;
  };
  const allFour = (p) => new Set(p.implementations.map((i) => i.scope)).size === variants.length;

  // Variant cards: per layer, "Class → extension point".
  const cardLines = variants.map((v) => {
    const rows = [];
    for (const layer of LAYERS) {
      const here = [];
      for (const p of points.filter((q) => layerOf(q) === layer)) {
        for (const im of p.implementations.filter((i) => i.scope === v)) {
          const args = im.type === 'bind' && im.bindings.length ? ` «bind» <${im.bindings.map((b) => b.argument).join(', ')}>` : '';
          here.push(`${im.name} → ${p.cls.name}${args}`);
        }
      }
      if (here.length) rows.push({ layer, lines: [...new Set(here)] });
    }
    return { v, rows };
  });
  const cardW = Math.max(420, ...cardLines.flatMap((c) => c.rows.flatMap((r) => r.lines.map((l) => chipWidth(l, 13) + 20))));
  const cardH = Math.max(...cardLines.map((c) => head + c.rows.reduce((s, r) => s + 26 + r.lines.length * line, 0) + 14));
  const gap = 40;
  const width = Math.max(variants.length * cardW + (variants.length - 1) * gap + 2 * margin, 1600);
  const top = 130;
  const startX = (width - (variants.length * cardW + (variants.length - 1) * gap)) / 2;
  items.push({ type: 'text', x: margin, y: 56, text: title, size: 30, bold: true });
  items.push({ type: 'text', x: margin, y: 86, text: 'Generated from docs/diagrams/class-model.json. An extension point is a generic class that a variant realizes, specializes or binds; arrows point to the engine.', size: 14, fill: '#555555' });

  const sectionColor = (layer) => (STYLE[layer] || STYLE.adapters);
  const drawRows = (x, y, w, rows, mark) => {
    let yy = y;
    for (const r of rows) {
      const s = sectionColor(r.layer);
      items.push({ type: 'rect', x: x + 10, y: yy, w: w - 20, h: 22, fill: s.fill, stroke: s.stroke, rx: 3 });
      items.push({ type: 'text', x: x + 18, y: yy + 16, text: `${s.mark} ${LAYER_TITLE[r.layer]}`, size: 13, bold: true, fill: s.text });
      yy += 26;
      for (const l of r.lines) {
        const text = typeof l === 'string' ? l : l.text;
        items.push({ type: 'text', x: x + 20, y: yy + 15, text: mark ? mark(l) + text : text, size: 13, bold: typeof l !== 'string' && l.bold });
        yy += line;
      }
    }
    return yy;
  };
  cardLines.forEach((c, i) => {
    const x = startX + i * (cardW + gap);
    items.push({ type: 'rect', x, y: top, w: cardW, h: cardH, fill: '#FFFFFF', stroke: '#B0306A', strokeWidth: 2, rx: 10 });
    items.push({ type: 'text', x: x + cardW / 2, y: top + 34, text: scopeTitle(c.v), size: 22, bold: true, anchor: 'middle', fill: '#7A1E49' });
    drawRows(x, top + head, cardW, c.rows);
  });

  // The engine: the extension points per layer, marked when every variant fills them.
  const engineRows = LAYERS.map((layer) => ({
    layer,
    lines: points.filter((p) => layerOf(p) === layer).map((p) => ({ text: `${label(p)}  (${new Set(p.implementations.map((im) => im.scope)).size}/${variants.length})`, bold: allFour(p) })),
  })).filter((r) => r.lines.length);
  const engineW = Math.max(760, ...engineRows.flatMap((r) => r.lines.map((l) => chipWidth(l.text, 13, true) + 40)));
  const engineH = head + 20 + engineRows.reduce((s, r) => s + 26 + r.lines.length * line, 0) + 14;
  const engineY = top + cardH + 150;
  const engineX = (width - engineW) / 2;
  items.push({ type: 'rect', x: engineX, y: engineY, w: engineW, h: engineH, fill: '#FFFBEA', stroke: STYLE.domain.stroke, strokeWidth: 3, rx: 12 });
  items.push({ type: 'text', x: engineX + engineW / 2, y: engineY + 34, text: 'Generic engine — the extension points', size: 22, bold: true, anchor: 'middle', fill: STYLE.domain.text });
  items.push({ type: 'text', x: engineX + engineW / 2, y: engineY + 56, text: 'bold: every variant fills it · (n/4): how many variants fill it', size: 13, anchor: 'middle', fill: '#555555' });
  drawRows(engineX, engineY + head + 20, engineW, engineRows);

  // Arrows from each variant to the engine, entering its top edge side by side.
  // Straight down when the card is above the engine; otherwise one elbow to the engine's nearest
  // edge. The arrows never cross: their horizontal runs stay outside the cards above the engine.
  cardLines.forEach((c, i) => {
    const x = startX + i * (cardW + gap) + cardW / 2;
    const ex = Math.min(Math.max(x, engineX + 60), engineX + engineW - 60);
    const midY = top + cardH + 75;
    const pts = Math.abs(ex - x) < 0.5 ? [{ x, y: top + cardH }, { x, y: engineY }] : [{ x, y: top + cardH }, { x, y: midY }, { x: ex, y: midY }, { x: ex, y: engineY }];
    items.push({
      type: 'arrow', points: pts, color: '#B0306A', dashed: true, head: 'triangle', width: 2,
      label: { x: ex + 10, y: engineY - 14, text: 'realizes · «bind»', size: 12, fill: '#7A1E49' },
    });
  });

  // The fifth variant: what it would implement (the points every variant fills) and wire.
  const fifthRows = engineRows.map((r) => ({ layer: r.layer, lines: r.lines.filter((l) => l.bold).map((l) => l.text.replace(/\s+\(\d+\/\d+\)$/, '')) })).filter((r) => r.lines.length);
  const fifthW = Math.max(640, ...fifthRows.flatMap((r) => r.lines.map((l) => chipWidth(`new class → ${l}`, 13) + 40)));
  const fifthH = head + 20 + fifthRows.reduce((s, r) => s + 26 + r.lines.length * line, 0) + 3 * 20 + 20;
  const fifthY = engineY + engineH + 120;
  const fifthX = (width - fifthW) / 2;
  items.push({ type: 'rect', x: fifthX, y: fifthY, w: fifthW, h: fifthH, fill: '#FFFFFF', stroke: '#555555', strokeWidth: 2, rx: 10, dashed: true });
  items.push({ type: 'text', x: fifthX + fifthW / 2, y: fifthY + 34, text: 'A fifth variant: new classes only', size: 22, bold: true, anchor: 'middle', fill: '#333333' });
  items.push({ type: 'text', x: fifthX + fifthW / 2, y: fifthY + 56, text: 'docs/EXTENSIBILITY.md lists the files to create and the files that must not change', size: 13, anchor: 'middle', fill: '#555555' });
  let fy = drawRows(fifthX, fifthY + head + 20, fifthW, fifthRows, () => 'new class → ');
  for (const t of ['Register its module, its cell painter and its sounds in CompositionRoot.', 'Optional points (not bold above) only if the variant needs them.', 'No class of the generic engine changes.']) {
    items.push({ type: 'text', x: fifthX + 20, y: fy + 18, text: t, size: 13, fill: '#333333' });
    fy += 20;
  }
  items.push({ type: 'arrow', points: [{ x: width / 2, y: fifthY }, { x: width / 2, y: engineY + engineH }], color: '#555555', dashed: true, head: 'triangle', width: 2, label: { x: width / 2 + 10, y: fifthY - 40, text: 'realizes · «bind»', size: 12, fill: '#555555' } });
  const height = Math.ceil(fifthY + fifthH + margin);
  return { width: Math.ceil(width), height, items };
}
