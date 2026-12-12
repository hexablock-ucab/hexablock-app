/**
 * The Clean Architecture layers diagram (assignment §4.2) and the extensibility diagram (§4.3),
 * built from the class model.
 *
 * Both are "figures": a flat list of shapes (circles, boxes, text, arrows) that one function
 * draws as SVG and another (drawio.mjs) writes as an editable draw.io file, so the image and its
 * source show the same thing. The layers diagram shows the main classes only, so which ones appear
 * and where is chosen here by hand; that each one exists, its layer, its stereotype, its port mark
 * and every arrow come from the model, and a name the model does not have is an error.
 */
import { STYLE, PORT_MARK, FONT_FAMILY, RELATION_COLOR, esc, r2, textWidth } from './uml.mjs';

// ------------------------------------------------------------------ the figure model and its SVG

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

/** The lines of a box, centered as a block: [{ text, size, bold, italic, fill, y }] with y the baseline. */
export function boxLines(it) {
  const lines = it.lines || [];
  const height = lines.reduce((h, l) => h + l.size * 1.18, 0);
  let y = it.y + (it.h - height) / 2;
  return lines.map((l) => {
    y += l.size * 1.18;
    return { ...l, y: y - l.size * 0.28 };
  });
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
    else if (it.type === 'box') {
      out.push(`<rect x="${r2(it.x)}" y="${r2(it.y)}" width="${r2(it.w)}" height="${r2(it.h)}" rx="${it.rx ?? 6}" fill="${it.fill}" stroke="${it.stroke}" stroke-width="${it.strokeWidth || 1.2}"${dash}/>`);
      for (const l of boxLines(it)) out.push(textSvg({ ...l, x: it.x + it.w / 2, anchor: 'middle' }));
    } else if (it.type === 'text') out.push(textSvg(it));
    else if (it.type === 'arrow') {
      const d = it.points.map((p, i) => `${i ? 'L' : 'M'}${r2(p.x)},${r2(p.y)}`).join(' ');
      out.push(`<path d="${d}" fill="none" stroke="${it.color}" stroke-width="${it.width || 1.4}"${it.dashed ? ' stroke-dasharray="7 5"' : ''}/>`);
      if (it.head) out.push(arrowHead(it));
    }
  }
  out.push('</svg>');
  return out.join('\n');
}

/** Every arrow of a figure that crosses a box it does not join: [{ arrow, box }]. */
export function arrowsThroughBoxes(fig) {
  const boxes = fig.items.filter((it) => it.type === 'box' && it.id);
  const out = [];
  for (const a of fig.items.filter((it) => it.type === 'arrow' && it.from)) {
    for (const b of boxes) {
      if (b.id === a.from || b.id === a.to) continue;
      if (a.points.slice(1).some((p, i) => crossesBox(a.points[i], p, b))) out.push({ arrow: `${a.from} -> ${a.to}`, box: b.id });
    }
  }
  return out;
}

/** Every pair of boxes of a figure that cover each other. */
export function overlappingBoxes(fig) {
  const boxes = fig.items.filter((it) => it.type === 'box' && it.id);
  return boxes.flatMap((a, i) => boxes.slice(i + 1)
    .filter((b) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h)
    .map((b) => [a.id, b.id]));
}

/** Liang–Barsky line clipping: does the segment p–q enter the inside of the box? */
function crossesBox(p, q, b) {
  let t0 = 0;
  let t1 = 1;
  const dx = q.x - p.x;
  const dy = q.y - p.y;
  for (const [d, n] of [[-dx, p.x - b.x - 1], [dx, b.x + b.w - 1 - p.x], [-dy, p.y - b.y - 1], [dy, b.y + b.h - 1 - p.y]]) {
    if (d === 0) {
      if (n < 0) return false;
    } else if (d < 0) t0 = Math.max(t0, n / d);
    else t1 = Math.min(t1, n / d);
  }
  return t0 < t1;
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

const scopeName = (scope) => String(scope).split('-').map((w) => w[0].toUpperCase() + w.slice(1)).join(' ');

/** Splits a class name before a capital letter into lines no wider than `max`; UseCase and ViewModel stay whole. */
export function nameLines(name, size, max) {
  const parts = name.match(/UseCase|ViewModel|I[A-Z][a-z0-9]+|[A-Z][a-z0-9]*|[^A-Z]+/g) || [name];
  const lines = [];
  for (const part of parts) {
    const last = lines[lines.length - 1];
    if (last !== undefined && textWidth(last + part, size, true) <= max) lines[lines.length - 1] = last + part;
    else lines.push(part);
  }
  return lines;
}

// ------------------------------------------------------------------ §4.2 the Clean Architecture layers

const TESTS = { fill: '#E3F4E6', stroke: '#3C8D50', text: '#1F5A2E' };
const PORT_FILL = { application: '#D3BDF0', adapters: '#B4D2F4', domain: '#FFE07A' };

/** Radii of the rings and, inside each, of the circle its boxes sit on. The ports of layer 2 sit on its border. */
const RING = { domain: 395, application: 645, adapters: 950, frameworks: 1145, tests: 1212 };
const ON = { application: 482, ports: 645, adapters: 850, frameworks: 1050 };

/**
 * The rows of the diagram: the height of a port and, from the outside in, the class of the
 * frameworks ring, the class of the adapters ring and the ports. The side of the player (screens,
 * view models, input ports) is on the left; the infrastructure (drivers, adapters, output ports)
 * on the right. Each row draws the arrows that join its classes, so no line crosses another.
 */
const LEFT = [
  { y: -470, framework: 'HomeScreen', adapter: 'HomeViewModel', ports: ['IListGamesUseCase'] },
  { y: -366, framework: 'LevelSelectScreen', adapter: 'LevelSelectViewModel', ports: ['IListLevelsUseCase'] },
  { y: -106, framework: 'GameScreen', adapter: 'GameViewModel', ports: ['IStartGameUseCase', 'IApplyMoveUseCase', 'IUndoMoveUseCase', 'IPauseGameUseCase'] },
  { y: 153, framework: 'LeaderboardScreen', adapter: 'LeaderboardViewModel', ports: ['IGetLeaderboardUseCase'] },
  { y: 269, framework: 'SettingsScreen', adapter: 'SettingsViewModel', ports: ['IChangePreferencesUseCase'] },
  { y: 372, framework: 'AccountScreen', adapter: 'AccountViewModel', ports: ['ISignInUseCase'] },
  { y: 475, adapter: 'SyncController', ports: ['ISyncWithServerUseCase'] },
];
const RIGHT = [
  { y: -574, framework: 'FlutterAssetReader', adapter: 'IAssetReader', ports: [] },
  { y: -470, framework: 'AudioManager', ports: ['IAudioOutput'] },
  { y: -366, framework: 'ConnectivityPlusMonitor', ports: ['IConnectivity'] },
  { y: -262, adapter: 'HttpProgressGateway', ports: ['IProgressGateway'] },
  { y: -158, adapter: 'HttpLeaderboardGateway', ports: ['ILeaderboardGateway'] },
  { y: -54, adapter: 'HttpAccountGateway', ports: ['IAccountGateway'] },
  { y: 50, adapter: 'DriftProgressRepository', ports: ['IProgressRepository'] },
  { y: 154, adapter: 'DriftSavedGameRepository', ports: ['ISavedGameRepository'] },
  { y: 258, adapter: 'DriftLevelRepository', ports: ['ILevelRepository'] },
  { y: 362, adapter: 'KeyValuePreferencesRepository', ports: ['IPreferencesRepository'] },
  { y: 466, adapter: 'SecureSessionStore', ports: ['ISessionStore'] },
  { y: 570, framework: 'FlutterSecureStore', adapter: 'ISecureStorage', ports: [] },
  { y: 666, framework: 'SharedPreferencesStore', adapter: 'IKeyValueStore', ports: [] },
];
/** Height between two ports of one row. */
const PORT_STEP = 104;
/** The use cases and the services of layer 2, around the domain, against the clock from the top. */
const AROUND = [
  'ListGamesUseCase', 'ListLevelsUseCase', 'StartGameUseCase', 'ApplyMoveUseCase', 'UndoMoveUseCase', 'PauseGameUseCase', 'GetLeaderboardUseCase',
  'ChangePreferencesUseCase', 'SignInUseCase', 'SyncWithServerUseCase', 'CurrentPlayer', 'VariantRegistry', 'GameSession', 'SessionManager',
];
/** The generic engine, in rows: [class, x] … and the height of the row. */
const ENGINE = [
  [['ITopology', -95], ['Board', 95], -272],
  [['IScoringPolicy', -190], ['IPieceSource', 0], ['IProgressModel', 190], -180],
  [['IGameRules', -190], ['GameEngine', 0], ['IGameFactory', 190], -84],
  [['GamePhase', -190], ['IRandomSource', 0], ['IClock', 190], 170],
  [['LineClearRule', -95], ['SlideMergeRule', 95], 262],
];
/** Where the cards with the classes of each variant sit: in the domain and in the adapters ring. */
const VARIANT_Y = { domain: 44, adapters: 728 };
/** The ports every variant implements, on the border at the bottom, next to the adapters of each variant. */
const VARIANT_PORTS = ['IVariantModule', 'IVariantPresenter', 'IStateCodec'];

/**
 * The four concentric layers with the domain in the center, their main classes, the ports between
 * the use cases and the adapters, the arrows of the Dependency Rule and the tests as outer ring.
 */
export function layersFigure(classes, { title = 'HexaBlock Suite — Clean Architecture layers' } = {}) {
  const byName = byNameOf(classes);
  const items = [];
  const errors = [];
  const margin = 24;
  const cx = RING.tests + margin;
  const cy = RING.tests + margin;
  const width = 2 * cx;
  for (const ring of ['tests', 'frameworks', 'adapters', 'application', 'domain']) {
    const st = STYLE[ring] || TESTS;
    items.push({ type: 'ellipse', cx, cy, r: RING[ring], fill: st.band || st.fill, stroke: st.stroke, strokeWidth: 3 });
  }

  const NAME = 22;
  const boxes = new Map();
  const add = (box) => {
    boxes.set(box.id, box);
    items.push(box);
  };
  const heightOf = (lines) => Math.ceil(lines.reduce((t, l) => t + l.size * 1.18, 0));
  const classBox = (name, x, y, layer, { w = 152, size = NAME } = {}) => {
    const c = byName.get(name);
    if (!c || c.layer !== layer) {
      errors.push(`layers diagram: ${name} is not a class of the ${layer} layer`);
      return;
    }
    const st = STYLE[c.layer];
    const keyword = c.kind === 'interface' ? 'interface' : (c.stereotypes || []).filter((t) => t !== 'interface')[0];
    const mark = PORT_MARK[c.port] ? `${PORT_MARK[c.port]} ` : '';
    const caption = keyword ? [{ text: `${mark}«${keyword}»`, size: 15, fill: st.text }] : [];
    const lines = [...caption, ...nameLines(name, size, w - 14).map((text) => ({ text, size, bold: true, italic: c.kind === 'abstract' }))];
    const h = heightOf(lines) + 12;
    add({ type: 'box', id: name, x: cx + x - w / 2, y: cy + y - h / 2, w, h, rx: c.port ? 20 : 5, fill: c.port ? PORT_FILL[c.layer] : st.fill, stroke: st.stroke, strokeWidth: c.port ? 3 : 1.6, lines });
  };
  // An arrow of a row: from the side of a box to the facing side of the next one inward.
  const join = (from, to, spread = 0) => {
    const a = boxes.get(from);
    const b = boxes.get(to);
    const relation = ((byName.get(from) || {}).relations || []).find((r) => r.target === to);
    if (!a || !b) return;
    if (!relation) {
      errors.push(`layers diagram: the model has no relation from ${from} to ${to}`);
      return;
    }
    const inward = a.x < b.x;
    const realizes = relation.type === 'realization';
    items.push({
      type: 'arrow', from, to, color: RELATION_COLOR.strong, dashed: realizes, head: realizes ? 'triangle' : 'open', width: 2,
      points: [{ x: inward ? a.x + a.w : a.x, y: a.y + a.h / 2 + spread }, { x: inward ? b.x : b.x + b.w, y: b.y + b.h / 2 }],
    });
  };
  const onCircle = (r, y) => Math.sqrt(r * r - y * y);
  for (const [rows, sign] of [[LEFT, -1], [RIGHT, 1]]) {
    for (const { y, framework, adapter, ports } of rows) {
      if (framework) classBox(framework, sign * onCircle(ON.frameworks, y), y, 'frameworks');
      if (adapter) classBox(adapter, sign * onCircle(ON.adapters, y), y, 'adapters');
      if (framework && adapter) join(framework, adapter);
      ports.forEach((p, i) => {
        const at = i - (ports.length - 1) / 2;
        classBox(p, sign * onCircle(ON.ports, y + at * PORT_STEP), y + at * PORT_STEP, 'application');
        join(adapter || framework, p, at * 20);
      });
    }
  }
  classBox('CompositionRoot', 0, ON.frameworks, 'frameworks', { w: 220 });
  classBox('HexBoardRenderer', -onCircle(ON.frameworks, 570), 570, 'frameworks');
  AROUND.forEach((name, i) => {
    const a = ((114 + (i * 312) / (AROUND.length - 1)) * Math.PI) / 180;
    classBox(name, ON.application * Math.cos(a), -ON.application * Math.sin(a), 'application');
  });
  for (const row of ENGINE) {
    const y = row[row.length - 1];
    for (const [name, x] of row.slice(0, -1)) classBox(name, x, y, 'domain', name === 'GameEngine' ? { w: 190, size: 27 } : { w: 176 });
  }

  // The variants: their factory, rules and state in the center; their adapters at the bottom.
  const variants = [...new Set(classes.map((c) => c.scope))].filter((v) => v !== 'generic');
  const card = (id, heading, names, x, y, w, layer, size) => {
    const st = STYLE[layer];
    const lines = [{ text: heading, size: size + 3, bold: true, fill: st.text }, ...names.map((text) => ({ text, size }))];
    const h = heightOf(lines) + 16;
    add({ type: 'box', id, x: cx + x - w / 2, y: cy + y, w, h, rx: 5, fill: st.fill, stroke: st.stroke, strokeWidth: 1.6, lines });
  };
  const realizers = (scope, ports) => ports.flatMap((p) => classes.filter((c) => c.scope === scope && (c.relations || []).some((r) => r.type === 'realization' && r.target === p)).map((c) => c.name));
  variants.forEach((v, i) => {
    const at = i - (variants.length - 1) / 2;
    const state = classes.filter((c) => c.scope === v && c.layer === 'domain' && c.name.endsWith('State')).map((c) => c.name);
    card(`domain:${v}`, scopeName(v), [...realizers(v, ['IGameFactory', 'IGameRules']), ...state], at * 176, VARIANT_Y.domain - 40, 168, 'domain', 18);
    card(`adapters:${v}`, scopeName(v), realizers(v, VARIANT_PORTS), at * 208, VARIANT_Y.adapters, 198, 'adapters', 19);
  });
  for (const p of VARIANT_PORTS) if (!(byName.get(p) || {}).port) errors.push(`layers diagram: ${p} is not a port`);
  const wide = {
    type: 'box', id: 'variant ports', x: cx - 330, y: cy + ON.ports - 30, w: 660, h: 60, rx: 20, fill: PORT_FILL.application, stroke: STYLE.application.stroke, strokeWidth: 3,
    lines: [{ text: `${PORT_MARK.output} «interface»`, size: 15, fill: STYLE.application.text }, { text: VARIANT_PORTS.join('   ·   '), size: NAME, bold: true }],
  };
  add(wide);

  for (const v of variants) {
    const a = boxes.get(`adapters:${v}`);
    const x = Math.min(Math.max(a.x + a.w / 2, wide.x + 40), wide.x + wide.w - 40);
    items.push({ type: 'arrow', from: a.id, to: wide.id, points: [{ x, y: a.y }, { x, y: wide.y + wide.h }], color: RELATION_COLOR.strong, dashed: true, head: 'triangle', width: 2 });
  }

  // Ring titles and the Dependency Rule, one above the other at the top of each ring.
  const text = (x, y, t, size, more = {}) => items.push({ type: 'text', x, y, text: t, size, ...more });
  const middle = { anchor: 'middle' };
  const packageOf = (layer) => (classes.find((c) => c.layer === layer) || {}).package || '';
  text(cx, cy - RING.tests + 34, 'Tests', 25, { bold: true, fill: TESTS.text, ...middle });
  text(cx, cy - RING.tests + 58, 'engine · rules of each variant · use cases with doubles', 18, { fill: TESTS.text, ...middle });
  text(cx, cy + RING.tests - 26, 'adapters on an in-memory database · navigation', 18, { fill: TESTS.text, ...middle });
  for (const ring of ['frameworks', 'adapters', 'application', 'domain']) {
    const y = cy - RING[ring] + (ring === 'domain' ? 44 : 50);
    text(cx, y, STYLE[ring].name, 25, { bold: true, fill: STYLE[ring].text, ...middle });
    text(cx, y + 24, packageOf(ring), 18, { fill: STYLE[ring].text, ...middle });
  }
  for (const [from, to] of [[RING.frameworks - 90, RING.adapters - 16], [RING.adapters - 95, RING.application - 16], [RING.application - 95, RING.domain - 12]]) {
    items.push({ type: 'arrow', points: [{ x: cx, y: cy - from }, { x: cx, y: cy - to }], color: '#B3261E', head: 'filled', width: 7 });
  }

  // The title in the corner the circles leave free, and the legend below.
  title.split(' — ').forEach((t, i) => text(margin, 52 + i * 38, t, 34 - 6 * i, { bold: i === 0 }));
  const legendY = 2 * cy + 14;
  const column = [0, 440, 900, 1300, 1760].map((x) => margin + x);
  const swatch = (x, y, st, label, port = false) => {
    items.push({ type: 'box', x, y, w: 48, h: 28, rx: port ? 14 : 4, fill: port ? PORT_FILL.application : st.fill, stroke: st.stroke, strokeWidth: port ? 3 : 1.6 });
    text(x + 60, y + 21, label, 21);
  };
  ['domain', 'application', 'adapters', 'frameworks'].forEach((l, i) => swatch(column[i], legendY, STYLE[l], STYLE[l].name));
  swatch(column[4], legendY, TESTS, 'Tests');
  swatch(column[0], legendY + 46, STYLE.application, 'Port: ◄ input, ► output', true);
  const legendArrow = (x, head, dashed, color, w, label) => {
    items.push({ type: 'arrow', points: [{ x, y: legendY + 60 }, { x: x + 62, y: legendY + 60 }], color, head, dashed, width: w });
    text(x + 76, legendY + 67, label, 21);
  };
  legendArrow(column[1], 'triangle', true, RELATION_COLOR.strong, 2, 'implements the port');
  legendArrow(column[2], 'open', false, RELATION_COLOR.strong, 2, 'uses (association)');
  legendArrow(column[3], 'filled', false, '#B3261E', 7, 'Dependency Rule: source code points to the center');
  text(margin, legendY + 112, 'The main classes of each layer, from docs/diagrams/class-model.json. Each port shows its main client or adapter; CompositionRoot creates every object.', 19, { fill: '#555555' });
  const fig = { width: Math.ceil(width), height: Math.ceil(legendY + 132), items, errors };
  for (const h of arrowsThroughBoxes(fig)) errors.push(`layers diagram: the arrow ${h.arrow} crosses ${h.box}`);
  for (const h of overlappingBoxes(fig)) errors.push(`layers diagram: ${h[0]} covers ${h[1]}`);
  return fig;
}

// ------------------------------------------------------------------ §4.3 extensibility

/** What a variant answers at each extension point, in the words of docs/EXTENSIBILITY.md. */
const POINT_PURPOSE = {
  GameEngine: 'the engine of the variant («bind»)',
  IGameFactory: 'builds the objects of the variant',
  IGameRules: 'validates, applies, resolves and evaluates a move',
  IScoringPolicy: 'gives the points of a move',
  IPieceRecipe: 'draws a random piece',
  IProgressModel: 'decides the stars or the best score',
  GameEvent: 'says what happened in a move',
  ISnapshotable: 'lets the history undo a move (Memento)',
  IMergeable: 'merges two cells',
  IVariantModule: 'registers the variant in the app',
  IVariantPresenter: 'turns gestures into moves and the state into a view',
  IStateCodec: 'saves and restores a game in progress',
};

const ENGINE_COLOR = { fill: '#FFFBEA', stroke: '#A67C00', text: '#5C4500' };
const VARIANT_COLOR = { fill: '#FFFFFF', stroke: '#B0306A', text: '#7A1E49' };

/**
 * The generic engine in the center with its numbered extension points, two variants on each side
 * with the class that fills each point, and below the fifth variant with the points it would
 * implement. Every arrow points to the engine: the engine never knows a variant.
 */
export function extensibilityFigure(classes, { title = 'HexaBlock Suite — extensibility: one engine, four variants' } = {}) {
  const errors = [];
  const items = [];
  const variants = [...new Set(classes.map((c) => c.scope))].filter((s) => s !== 'generic');
  const count = (p) => new Set(p.implementations.map((i) => i.scope)).size;
  const layerRank = { domain: 0, application: 1, adapters: 2, frameworks: 3 };
  const points = extensionPoints(classes).sort((a, b) => layerRank[a.cls.layer] - layerRank[b.cls.layer] || count(b) - count(a));
  for (const p of points) if (!POINT_PURPOSE[p.cls.name]) errors.push(`extensibility diagram: say what ${p.cls.name} is for in POINT_PURPOSE`);
  const always = points.filter((p) => count(p) === variants.length);
  const optional = points.filter((p) => count(p) < variants.length);
  const ordered = [...always, ...optional];
  const number = new Map(ordered.map((p, i) => [p.cls.name, i + 1]));

  const margin = 24;
  const SIZE = 21;
  const ROW = 31;
  const width = 2240;
  const sideW = 620;
  const engineW = 780;
  const top = 150;
  const text = (x, y, t, size = SIZE, more = {}) => items.push({ type: 'text', x, y, text: t, size, ...more });
  const badge = (x, y, p) => {
    const st = STYLE[p.cls.layer];
    items.push({ type: 'box', x, y: y - 20, w: 36, h: 26, rx: 13, fill: st.fill, stroke: st.stroke, strokeWidth: 1.6, lines: [{ text: String(number.get(p.cls.name)), size: 18, bold: true, fill: st.text }] });
  };
  const [name, subject] = title.split(' — ');
  text(margin, 52, name, 34, { bold: true });
  if (subject) text(margin, 88, subject, 28);
  text(margin, 122, 'An extension point is a generic class that a variant implements, specializes or binds. Every arrow points to the engine, which never names a variant.', 20, { fill: '#555555' });

  // The engine: the points every variant fills, then the optional ones.
  const engineX = (width - engineW) / 2;
  const signature = (c) => `${c.name}${(c.typeParameters || []).length ? `<${c.typeParameters.map((t) => t.name).join(', ')}>` : ''}`;
  const POINT = 60;
  const engineH = 70 + 2 * 48 + ordered.length * POINT + 16;
  items.push({ type: 'box', id: 'engine', x: engineX, y: top, w: engineW, h: engineH, rx: 14, fill: ENGINE_COLOR.fill, stroke: ENGINE_COLOR.stroke, strokeWidth: 4 });
  text(width / 2, top + 48, 'Generic engine', 34, { bold: true, anchor: 'middle', fill: ENGINE_COLOR.text });
  let y = top + 70;
  for (const [heading, list] of [['Extension points every variant fills', always], ['Extension points only some variants need', optional]]) {
    if (!list.length) continue;
    text(engineX + 24, y + 28, heading, 22, { bold: true, fill: ENGINE_COLOR.text });
    y += 48;
    for (const p of list) {
      const keyword = p.cls.kind === 'interface' ? '«interface» ' : '';
      badge(engineX + 24, y + 22, p);
      if (keyword) text(engineX + 76, y + 22, keyword, 17, { fill: '#555555' });
      text(engineX + 76 + (keyword ? Math.ceil(textWidth(keyword, 17)) + 4 : 0), y + 22, signature(p.cls), 23, { bold: true, italic: p.cls.kind === 'abstract' });
      text(engineX + 76, y + 45, POINT_PURPOSE[p.cls.name] || '', 18, { fill: '#444444' });
      y += POINT;
    }
  }

  // Two variants on each side, with the classes that fill each numbered point.
  const bindingsOf = (v) => (points.flatMap((p) => p.implementations).find((i) => i.scope === v && i.type === 'bind') || { bindings: [] }).bindings;
  const wrap = (names, max) => names.reduce((lines, n) => {
    const last = lines[lines.length - 1];
    if (last !== undefined && textWidth(`${last}, ${n}`, SIZE) <= max) lines[lines.length - 1] = `${last}, ${n}`;
    else lines.push(n);
    return lines;
  }, []);
  const cards = variants.map((v) => ({
    v,
    rows: ordered.map((p) => ({ p, lines: wrap([...new Set(p.implementations.filter((i) => i.scope === v).map((i) => i.name))], sideW - 100) })).filter((r) => r.lines.length),
  }));
  const gap = 34;
  let bottom = top + engineH;
  [0, 1].forEach((side) => {
    const x = side === 0 ? margin : width - margin - sideW;
    let cardY = top;
    for (const c of cards.filter((_, i) => i % 2 === side)) {
      const h = 84 + c.rows.reduce((t, r) => t + r.lines.length * ROW, 0) + 14;
      const id = `variant ${c.v}`;
      items.push({ type: 'box', id, x, y: cardY, w: sideW, h, rx: 12, fill: VARIANT_COLOR.fill, stroke: VARIANT_COLOR.stroke, strokeWidth: 3 });
      text(x + 24, cardY + 38, scopeName(c.v), 28, { bold: true, fill: VARIANT_COLOR.text });
      text(x + 24, cardY + 68, `<${bindingsOf(c.v).map((b) => `${b.parameter} = ${b.argument}`).join(', ')}>`, 19, { fill: RELATION_COLOR.bind });
      let rowY = cardY + 84;
      for (const r of c.rows) {
        badge(x + 24, rowY + 23, r.p);
        r.lines.forEach((l, i) => text(x + 74, rowY + 23 + i * ROW, l));
        rowY += r.lines.length * ROW;
      }
      const ends = side === 0 ? [x + sideW, engineX] : [x, engineX + engineW];
      items.push({ type: 'arrow', from: id, to: 'engine', points: ends.map((ax) => ({ x: ax, y: cardY + 40 })), color: VARIANT_COLOR.stroke, dashed: true, head: 'triangle', width: 3 });
      bottom = Math.max(bottom, cardY + h);
      cardY += h + gap;
    }
  });

  // The fifth variant: what it writes, and what stays as it is.
  const fifthY = bottom + 70;
  const half = Math.ceil(always.length / 2);
  const fifthH = 96 + half * ROW + 24;
  items.push({ type: 'box', id: 'fifth variant', x: margin, y: fifthY, w: width - 2 * margin, h: fifthH, rx: 12, fill: '#FFFFFF', stroke: '#444444', strokeWidth: 3, dashed: true });
  text(margin + 24, fifthY + 42, 'A fifth variant (for example Hexa Fill): new classes, and its registration in CompositionRoot', 28, { bold: true });
  text(margin + 24, fifthY + 74, 'It fills the points every variant fills, and one of the others only if its rules need it:', 20, { fill: '#555555' });
  always.forEach((p, i) => {
    const x = margin + 24 + Math.floor(i / half) * 560;
    const rowY = fifthY + 112 + (i % half) * ROW;
    badge(x, rowY, p);
    text(x + 50, rowY, p.cls.kind === 'interface' ? `a new class implements ${p.cls.name}${p.cls.name === 'IStateCodec' ? ' (if it saves games)' : ''}` : `a new typedef binds ${p.cls.name}`);
  });
  ['No class of the engine, the use cases, the screens or the', 'other variants changes. docs/EXTENSIBILITY.md lists the', 'files to create and the ones that stay as they are.'].forEach((t, i) => text(margin + 24 + 2 * 560 + 50, fifthY + 112 + i * ROW, t, SIZE, { bold: true }));
  items.push({ type: 'arrow', from: 'fifth variant', to: 'engine', points: [{ x: width / 2, y: fifthY }, { x: width / 2, y: top + engineH }], color: '#444444', dashed: true, head: 'triangle', width: 3 });

  // Legend: the color of a number is the layer of its extension point.
  const legendY = fifthY + fifthH + 22;
  let lx = margin;
  for (const layer of [...new Set(points.map((p) => p.cls.layer))]) {
    items.push({ type: 'box', x: lx, y: legendY, w: 36, h: 26, rx: 13, fill: STYLE[layer].fill, stroke: STYLE[layer].stroke, strokeWidth: 1.6 });
    text(lx + 48, legendY + 20, `Extension point in ${STYLE[layer].name}`, 20);
    lx += 500;
  }
  items.push({ type: 'arrow', points: [{ x: lx, y: legendY + 13 }, { x: lx + 62, y: legendY + 13 }], color: VARIANT_COLOR.stroke, dashed: true, head: 'triangle', width: 3 });
  text(lx + 76, legendY + 20, 'The variant implements, specializes or binds the points it numbers', 20);
  const fig = { width, height: Math.ceil(legendY + 50), items, errors };
  for (const h of arrowsThroughBoxes(fig)) errors.push(`extensibility diagram: the arrow ${h.arrow} crosses ${h.box}`);
  for (const h of overlappingBoxes(fig)) errors.push(`extensibility diagram: ${h[0]} covers ${h[1]}`);
  return fig;
}
