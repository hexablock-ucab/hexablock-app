/**
 * The layout of the class diagram.
 *
 * Pure, like uml.mjs; ELK is passed in. The diagram is one band per Clean
 * Architecture layer, the domain at the top, so every arrow of the Dependency Rule points up:
 *
 *   1. Each band is laid out on its own by ELK Layered (direction UP, orthogonal routing), with
 *      one container per scope (the generic part, then one per variant). A line to another band
 *      leaves through a port on the band's border; ELK orders those ports to keep the band's own
 *      crossings low.
 *   2. Bands are laid out from the top down. The ports on the top border of a band take the order
 *      of the ports they meet in the band above, so the lines between two bands never need to
 *      cross each other ("river routing"). A line that skips a band passes through it.
 *   3. In the gutter between two bands every line gets a horizontal track; a constraint graph
 *      orders the tracks so that lines with overlapping spans do not cross.
 *
 * What is drawn as a line (UML 2.5, 9.5.4: an association end may be shown as a line or as an
 * attribute): generalizations, realizations and «bind» always; associations, aggregations and
 * compositions inside one block (same layer and scope). Across blocks a held reference is the
 * typed attribute of the box, which keeps the long lines to the relations that explain the design
 * (a variant realizing an extension point, an adapter realizing a port, a factory creating its
 * products). An end drawn as a line is not repeated as an attribute (Larman 7.4).
 */
import { measureClass, relationLabels, textWidth, TITLE_SIZE } from './uml.mjs';

/** Bands from the top: the arrows of the Dependency Rule point up, to the domain. */
export const LAYER_ORDER = ['domain', 'application', 'adapters', 'frameworks'];

export const BAND_TITLE = {
  domain: 'Domain (entities)',
  application: 'Application (use cases)',
  adapters: 'Interface adapters',
  frameworks: 'Frameworks and drivers',
};

export const scopeTitle = (scope) => (scope === 'generic' ? 'Generic part' : String(scope).split('-').map((w) => w[0].toUpperCase() + w.slice(1)).join(' '));

const STRUCTURAL = new Set(['association', 'aggregation', 'composition']);
const GUTTER = { margin: 28, track: 9, min: 70 };
const BAND = { padTop: TITLE_SIZE.band + 36, pad: 26 };
/** Size of the node that stands for a port on the band's border. */
const PORT = 2;

/** ELK options of each band. */
export const ELK_OPTIONS = {
  'elk.algorithm': 'layered',
  'elk.direction': 'UP',
  'elk.hierarchyHandling': 'INCLUDE_CHILDREN',
  'elk.edgeRouting': 'ORTHOGONAL',
  'elk.randomSeed': '7',
  'elk.layered.considerModelOrder.strategy': 'NODES_AND_EDGES',
  'elk.layered.crossingMinimization.strategy': 'LAYER_SWEEP',
  'elk.layered.nodePlacement.strategy': 'NETWORK_SIMPLEX',
  'elk.layered.thoroughness': '30',
  'elk.spacing.nodeNode': '28',
  'elk.layered.spacing.nodeNodeBetweenLayers': '40',
  'elk.spacing.edgeNode': '16',
  'elk.layered.spacing.edgeNodeBetweenLayers': '16',
  'elk.spacing.edgeEdge': '8',
  'elk.layered.spacing.edgeEdgeBetweenLayers': '8',
  'elk.spacing.edgeLabel': '3',
  'elk.spacing.portPort': '10',
  'elk.json.edgeCoords': 'ROOT',
  'elk.json.shapeCoords': 'ROOT',
};

/** ELK does not pass the options of a graph on to its nested graphs; these only suit the scopes. */
export const SCOPE_OPTIONS = Object.fromEntries(Object.entries(ELK_OPTIONS).filter(([k]) => /spacing|nodePlacement/.test(k)));

const blockOf = (c) => `${c.layer}|${c.scope}`;

/** True when the box of `c` lists the association end as an attribute (same name as the role). */
export const shownAsAttribute = (c, r) => !!r.role && (c.attributes || []).some((a) => a.name === r.role);

/**
 * The relations drawn as lines between the given classes, each with a stable id
 * (`<source>#<index in its relations>`).
 */
export function drawnRelations(classes) {
  const byName = new Map(classes.map((c) => [c.name, c]));
  const out = [];
  for (const c of classes) {
    (c.relations || []).forEach((r, i) => {
      const t = byName.get(r.target);
      if (!t || t === c) return;
      if (STRUCTURAL.has(r.type) && blockOf(c) !== blockOf(t) && shownAsAttribute(c, r)) return;
      out.push({ id: `${c.name}#${i}`, source: c.name, target: r.target, rel: r });
    });
  }
  return out;
}

/** The measured box of every class, without the attributes whose reference is drawn as a line. */
export function measureClasses(classes, relations) {
  const roles = new Map(classes.map((c) => [c.name, new Set()]));
  for (const e of relations) if (STRUCTURAL.has(e.rel.type) && e.rel.role) roles.get(e.source).add(e.rel.role);
  return new Map(classes.map((c) => [c.name, measureClass(c, roles.get(c.name))]));
}

const PLACEMENT = { head: 'HEAD', tail: 'TAIL', center: 'CENTER' };

/**
 * Lines that share a stretch, so one trunk replaces many parallel lines. Two rules keep every
 * trunk unambiguous, because all its branches have the same class at one end:
 *   - lines of the same kind, role, multiplicity and label into the same class share their end
 *     there (UML's shared target style), with the role written once;
 *   - inside a band, the lines with the same label (`creates`) out of the same class share their
 *     start instead, with the label written once next to it.
 * A line is in one group only, so a shared start never meets a shared end.
 */
export function groupOf(e, sameBand) {
  const r = e.rel;
  if (sameBand && r.label) return { key: `from:${e.source}:${r.type}:${r.label}`, at: 'source' };
  return { key: `into:${e.target}:${r.type}:${r.role || ''}:${r.multiplicity || ''}:${r.label || ''}`, at: 'target' };
}

/**
 * Lays out the classes and returns the scene every renderer draws: bands, scope containers,
 * classes (with their measures) and relations (with their points and labels).
 * `elk` is an ELK instance (elkjs); `options` as in drawnRelations.
 *
 * A block whose lines leave no free place for its title is laid out again with a free column
 * for it on the left.
 */
export async function layoutDiagram(classes, elk, options = {}) {
  const scene = await layoutOnce(classes, elk, options, new Set());
  const crowded = new Set(linesThroughTitles(scene).map((h) => h.container));
  return crowded.size ? layoutOnce(classes, elk, options, crowded) : scene;
}

async function layoutOnce(classes, elk, options, crowded) {
  const scopeMargin = (layer, scope) => (crowded.has(`scope:${layer}:${scope}`)
    ? 40 + Math.ceil(textWidth(scopeTitle(scope), TITLE_SIZE.scope, true))
    : 18);
  const byName = new Map(classes.map((c) => [c.name, c]));
  const layers = LAYER_ORDER.filter((l) => classes.some((c) => c.layer === l));
  const rowOf = (name) => layers.indexOf(byName.get(name).layer);
  const relations = drawnRelations(classes, options);
  const measures = measureClasses(classes, relations);

  // Each line between bands is split into: the part inside the source band (class -> port),
  // one gutter part per gutter it crosses, a pass-through part in each band it skips, and the
  // part inside the target band (port -> class). Lines of one group share every part they can.
  const pieces = new Map(relations.map((e) => [e.id, []]));
  const bandEdges = layers.map(() => []);
  const bandPorts = layers.map(() => new Map());
  const classPorts = new Map(classes.map((c) => [c.name, new Map()]));
  const crossing = new Map();
  const labelled = new Set();
  const port = (row, id, side) => {
    if (!bandPorts[row].has(id)) bandPorts[row].set(id, { id, side, nets: [] });
    return bandPorts[row].get(id);
  };
  const classPort = (name, key) => {
    const id = `${name}|${key}`;
    classPorts.get(name).set(id, { id, width: 0, height: 0 });
    return id;
  };
  const addOnce = (row, edge) => {
    if (!bandEdges[row].some((x) => x.id === edge.id)) bandEdges[row].push(edge);
    return edge.id;
  };
  // The labels of a line: a shared label is laid out once per group (and per class at its other end).
  const labelsFor = (e, group) => relationLabels(e.rel).filter((l) => {
    const shared = group.at === 'source' ? true : l.where === 'head';
    if (!shared) return true;
    if (labelled.has(group.key)) return false;
    labelled.add(group.key);
    return true;
  }).map((l) => ({
    text: l.text, width: l.width, height: l.height,
    layoutOptions: { 'elk.edgeLabels.placement': group.at === 'source' && l.where === 'center' ? PLACEMENT.tail : PLACEMENT[l.where] },
  }));
  const gutter = (group, from, to, rowFrom, rowTo) => {
    const id = `${from.id}->${to.id}`;
    if (!crossing.has(id)) {
      const net = { id, from, to, rowFrom, rowTo };
      crossing.set(id, net);
      from.nets.push(net);
      to.nets.push(net);
    }
    return { kind: 'gutter', from: from.id, to: to.id };
  };
  for (const e of relations) {
    const a = rowOf(e.source);
    const b = rowOf(e.target);
    const group = groupOf(e, a === b);
    if (a === b) {
      const source = group.at === 'source' ? classPort(e.source, group.key) : e.source;
      const target = group.at === 'target' ? classPort(e.target, group.key) : e.target;
      bandEdges[a].push({ id: e.id, sources: [source], targets: [target], labels: labelsFor(e, group) });
      pieces.get(e.id).push({ kind: 'band', row: a, edge: e.id });
      continue;
    }
    // Lines point up (inward); an outward line (a model error the checker reports) is drawn too.
    const up = b < a;
    const exitSide = up ? 'NORTH' : 'SOUTH';
    const entrySide = up ? 'SOUTH' : 'NORTH';
    const step = up ? -1 : 1;
    const out = port(a, `out:${a}:${group.key}`, exitSide);
    bandEdges[a].push({ id: `${e.id}@out`, sources: [e.source], targets: [out.id], labels: labelsFor(e, group) });
    pieces.get(e.id).push({ kind: 'band', row: a, edge: `${e.id}@out` });
    let prev = out;
    for (let row = a + step; row !== b; row += step) {
      const inP = port(row, `pass-in:${row}:${group.key}`, entrySide);
      const outP = port(row, `out:${row}:${group.key}`, exitSide);
      pieces.get(e.id).push(gutter(group, prev, inP, row - step, row));
      pieces.get(e.id).push({ kind: 'band', row, edge: addOnce(row, { id: `${group.key}@pass${row}`, sources: [inP.id], targets: [outP.id], labels: [] }) });
      prev = outP;
    }
    const inP = port(b, `in:${group.key}`, entrySide);
    pieces.get(e.id).push(gutter(group, prev, inP, b - step, b));
    pieces.get(e.id).push({ kind: 'band', row: b, edge: addOnce(b, { id: `${group.key}@in`, sources: [inP.id], targets: [classPort(e.target, group.key)], labels: [] }) });
  }

  // Two sweeps: from the top (each band's top ports follow the band above) and from the bottom
  // (each band's bottom ports follow the band below). The one with fewer crossings is kept.
  const context = { classes, byName, measures, layers, relations, pieces, bandEdges, bandPorts, classPorts, crossing: [...crossing.values()], elk, scopeMargin };
  let best = null;
  for (const sweep of ['down', 'up']) {
    const scene = await sweepBands(context, sweep);
    scene.crossings = countCrossings(scene);
    if (!best || scene.crossings < best.crossings) best = scene;
  }
  return best;
}

async function sweepBands({ classes, byName, measures, layers, relations, pieces, bandEdges, bandPorts, classPorts, crossing, elk, scopeMargin }, sweep) {
  const bands = new Array(layers.length);
  const portX = new Map();
  const portY = new Map();
  const fixedSide = sweep === 'down' ? 'NORTH' : 'SOUTH';
  const rows = layers.map((_, i) => i);
  if (sweep === 'up') rows.reverse();
  for (const [k, row] of rows.entries()) {
    const layer = layers[row];
    const cs = classes.filter((c) => c.layer === layer);
    const scopes = [...new Set(cs.map((c) => c.scope))];
    const ports = [...bandPorts[row].values()];
    // Where the other end of a port's lines sits, in the band laid out before this one.
    const other = (p) => {
      const xs = p.nets.map((n) => portX.get(n.from === p ? n.to.id : n.from.id)).filter((x) => x !== undefined);
      return xs.length ? xs.reduce((s, x) => s + x, 0) / xs.length : null;
    };
    const north = ports.filter((p) => p.side === 'NORTH');
    const south = ports.filter((p) => p.side === 'SOUTH');
    const facing = fixedSide === 'NORTH' ? north : south;
    const fixed = k > 0 && facing.length > 0 && facing.every((p) => other(p) !== null);
    if (fixed) facing.sort((p, q) => other(p) - other(q) || (p.id < q.id ? -1 : 1));
    // A port is a small node held in the top (or bottom) layer of the band: ELK Layered does not
    // connect the root's own ports to nested nodes. Semi-interactive crossing minimization keeps
    // the order of the ports that face the band laid out before, given as positions.
    const portNode = (p, i, top) => {
      const options = { 'elk.layered.layering.layerConstraint': top ? 'LAST_SEPARATE' : 'FIRST_SEPARATE' };
      if (fixed && (top ? 'NORTH' : 'SOUTH') === fixedSide) options['elk.position'] = `(${i * 100},0)`;
      return { id: p.id, width: PORT, height: PORT, layoutOptions: options };
    };
    const graph = {
      id: `band:${layer}`,
      layoutOptions: {
        ...ELK_OPTIONS,
        ...(fixed ? { 'elk.layered.crossingMinimization.semiInteractive': 'true' } : {}),
        'elk.padding': `[top=${BAND.padTop},left=${BAND.pad},bottom=${BAND.pad},right=${BAND.pad}]`,
      },
      children: [
        ...scopes.map((scope) => ({
          id: `scope:${layer}:${scope}`,
          layoutOptions: { ...SCOPE_OPTIONS, 'elk.padding': `[top=${TITLE_SIZE.scope + 30},left=${scopeMargin(layer, scope)},bottom=18,right=18]` },
          children: cs.filter((c) => c.scope === scope).map((c) => {
            const m = measures.get(c.name);
            return { id: c.name, width: m.node.width, height: m.node.height, ports: [...classPorts.get(c.name).values()] };
          }),
        })),
        ...north.map((p, i) => portNode(p, i, true)),
        ...south.map((p, i) => portNode(p, i, false)),
      ],
      edges: bandEdges[row],
    };
    const laid = await elk.layout(graph);
    const placed = new Map((laid.children || []).filter((n) => bandPorts[row].has(n.id)).map((n) => [n.id, n]));
    // Shift the band so its facing ports sit, on the median, in line with the ports they meet.
    let dx = 0;
    if (k > 0) {
      const ds = facing.filter((p) => placed.has(p.id) && other(p) !== null)
        .map((p) => other(p) - (placed.get(p.id).x + PORT / 2)).sort((x, y) => x - y);
      if (ds.length) dx = ds[Math.floor(ds.length / 2)];
    }
    bands[row] = { row, layer, laid, dx };
    for (const [id, n] of placed) {
      portX.set(id, n.x + PORT / 2 + dx);
      portY.set(id, { row, y: bandPorts[row].get(id).side === 'NORTH' ? n.y : n.y + PORT });
    }
  }

  // Stack the bands with room for the gutter tracks between them.
  const tracks = [];
  let y = 0;
  // A band moves sideways towards the ports it meets, but never out of the width of the widest one.
  const widest = bands.reduce((a, b) => (b.laid.width > a.laid.width ? b : a));
  const origin = widest.dx;
  for (const b of bands) {
    const dx = Math.min(Math.max(b.dx - origin, 0), widest.laid.width - b.laid.width);
    for (const id of bandPorts[b.row].keys()) portX.set(id, portX.get(id) - b.dx + dx);
    b.dx = dx;
  }
  for (let row = 0; row < bands.length; row++) {
    bands[row].dy = y;
    y += bands[row].laid.height;
    if (row < bands.length - 1) {
      const nets = crossing.filter((c) => Math.min(c.rowFrom, c.rowTo) === row);
      const assigned = assignTracks(nets.map((n) => ({ n, x1: portX.get(n.from.id), x2: portX.get(n.to.id), up: n.rowTo < n.rowFrom })));
      const count = assigned.length ? Math.max(...assigned.map((t) => t.track)) + 1 : 0;
      const height = Math.max(GUTTER.min, 2 * GUTTER.margin + Math.max(0, count - 1) * GUTTER.track);
      tracks.push({ row, top: y, height, assigned });
      y += height;
    }
  }
  const width = Math.max(...bands.map((b) => b.dx + b.laid.width));
  return assemble({ classes, byName, measures, relations, pieces, bands, tracks, portX, portY, width, height: y });
}

/**
 * Gives every net in a gutter a track (0 = the top one). Two nets whose horizontal spans
 * overlap get an order that avoids a crossing: of two nets moving right, the one that starts
 * further left runs higher; of two moving left, the one that starts further right runs higher.
 * Nets into the same port behave as one tree. Cycles (from ports that could not be ordered)
 * are broken by position, which may cost a crossing.
 */
export function assignTracks(nets) {
  // Lower x1 is the bottom end (lower band) when the net goes up; normalize to bottom -> top.
  const items = nets.map((it, i) => {
    const bottom = it.up ? it.x1 : it.x2;
    const top = it.up ? it.x2 : it.x1;
    return { ...it, i, bottom, top, lo: Math.min(bottom, top), hi: Math.max(bottom, top), right: top > bottom };
  });
  const straight = (a) => Math.abs(a.top - a.bottom) < 0.5;
  const before = new Map(items.map((a) => [a.i, new Set()]));
  for (const a of items) {
    for (const b of items) {
      if (a.i >= b.i || straight(a) || straight(b)) continue;
      if (a.hi <= b.lo || b.hi <= a.lo) continue;
      let first = null;
      if (a.right && b.right) first = a.bottom < b.bottom ? a : b;
      else if (!a.right && !b.right) first = a.bottom > b.bottom ? a : b;
      else first = a.right ? (a.top <= b.top ? a : b) : (b.top <= a.top ? b : a);
      const second = first === a ? b : a;
      if (Math.abs(a.top - b.top) < 0.5) continue; // same target port: a tree, any order works
      before.get(second.i).add(first.i);
    }
  }
  const track = new Map();
  const visiting = new Set();
  const depth = (i) => {
    if (track.has(i)) return track.get(i);
    if (visiting.has(i)) return 0;
    visiting.add(i);
    let d = 0;
    for (const j of before.get(i)) d = Math.max(d, depth(j) + 1);
    visiting.delete(i);
    track.set(i, d);
    return d;
  };
  return items.map((a) => ({ n: a.n, x1: a.x1, x2: a.x2, track: straight(a) ? 0 : depth(a.i) }));
}

function assemble({ classes, byName, measures, relations, pieces, bands, tracks, portX, portY, width, height }) {
  const shift = (p, b) => ({ x: p.x + b.dx, y: p.y + b.dy });
  const containers = [];
  const nodes = [];
  const bandEdge = new Map();
  for (const b of bands) {
    const L = b.laid;
    // Bands span the whole width, so each layer reads as one stripe whatever its contents' offset.
    containers.push({ id: `band:${b.layer}`, kind: 'band', layer: b.layer, x: 0, y: b.dy, width, height: L.height, title: BAND_TITLE[b.layer] });
    for (const s of (L.children || []).filter((n) => n.id.startsWith('scope:'))) {
      const scope = s.id.split(':')[2];
      containers.push({ id: s.id, kind: 'scope', layer: b.layer, scope, x: s.x + b.dx, y: s.y + b.dy, width: s.width, height: s.height, title: scopeTitle(scope) });
      for (const n of s.children || []) nodes.push({ id: n.id, x: n.x + b.dx, y: n.y + b.dy, width: n.width, height: n.height, cls: byName.get(n.id), m: measures.get(n.id) });
    }
    const walk = (g) => {
      for (const e of g.edges || []) {
        const sec = (e.sections || [])[0];
        if (!sec) continue;
        bandEdge.set(e.id, {
          points: [sec.startPoint, ...(sec.bendPoints || []), sec.endPoint].map((p) => shift(p, b)),
          labels: (e.labels || []).map((l) => ({ text: l.text, x: l.x + b.dx, y: l.y + b.dy, width: l.width, height: l.height })),
        });
      }
      for (const ch of g.children || []) walk(ch);
    };
    walk(L);
  }
  const trackOf = new Map();
  for (const t of tracks) for (const a of t.assigned) trackOf.set(a.n.id, { t, a });
  const edges = [];
  for (const e of relations) {
    const points = [];
    const labels = [];
    for (const p of pieces.get(e.id)) {
      if (p.kind === 'band') {
        const be = bandEdge.get(p.edge);
        if (!be) continue;
        points.push(...be.points);
        labels.push(...be.labels);
      } else {
        const { t, a } = trackOf.get(`${p.from}->${p.to}`);
        const yTop = t.top;
        const yTrack = yTop + GUTTER.margin + a.track * GUTTER.track;
        const x1 = portX.get(p.from);
        const x2 = portX.get(p.to);
        const py = (id) => portY.get(id).y + bands[portY.get(id).row].dy;
        const y1 = py(p.from);
        const y2 = py(p.to);
        if (Math.abs(x1 - x2) < 0.5) points.push({ x: x1, y: y1 }, { x: x1, y: y2 });
        else points.push({ x: x1, y: y1 }, { x: x1, y: yTrack }, { x: x2, y: yTrack }, { x: x2, y: y2 });
      }
    }
    const pts = simplify(points);
    const nodeOf = new Map(nodes.map((n) => [n.id, n]));
    snapEnd(pts, nodeOf.get(e.source), false, nodes);
    snapEnd(pts, nodeOf.get(e.target), true, nodes);
    orthogonalize(pts);
    edges.push({ id: e.id, source: e.source, target: e.target, rel: e.rel, points: pts, labels });
  }
  placeTitles(containers, edges);
  const scene = { width, height, containers, nodes, edges, stretches: drawnStretches(edges) };
  placeLabels(scene);
  return scene;
}

/** How far from a class a line turns when it cannot slide its whole last run onto the class. */
const JOG = 8;

/**
 * Moves the end of a line from the border of the node ELK placed (which also holds the template
 * box and the pattern note) onto the class box itself, keeping the line orthogonal.
 */
export function snapEnd(points, node, atEnd, nodes = []) {
  if (!node || points.length < 2) return;
  const box = { x: node.x + node.m.box.x, y: node.y + node.m.box.y, w: node.m.box.width, h: node.m.box.height };
  const i = atEnd ? points.length - 1 : 0;
  const j = atEnd ? points.length - 2 : 1;
  const p = points[i];
  const q = points[j];
  const vertical = Math.abs(p.x - q.x) < Math.abs(p.y - q.y);
  if (vertical) {
    const top = Math.abs(p.y - node.y) < Math.abs(p.y - (node.y + node.height));
    const y = top ? box.y : box.y + box.h;
    let x = p.x;
    // Above a generic class the lines share the part of its top side that the template box leaves free.
    if (top && node.m.template) {
      const free = node.width - node.m.template.width - 8;
      x = node.x + 8 + ((p.x - node.x) * (free - 8)) / node.width;
    }
    x = Math.min(Math.max(x, box.x + 8), box.x + box.w - 8);
    // Slide the last vertical run sideways; the run before it (horizontal) follows. When the
    // slid run would cross another class, it stays where ELK routed it and jogs beside this one.
    const blocked = nodes.some((n) => n !== node && rectanglesOf(n).some((r) => x > r.x && x < r.x + r.w
      && Math.max(y, q.y) > r.y && Math.min(y, q.y) < r.y + r.h));
    if (points.length > 2 && !blocked) q.x = x;
    if (blocked) {
      const jog = top ? node.y - JOG : node.y + node.height + JOG;
      points.splice(atEnd ? i : 1, 0, ...(atEnd ? [{ x: p.x, y: jog }, { x, y: jog }] : [{ x, y: jog }, { x: p.x, y: jog }]));
    }
    p.x = x;
    p.y = y;
  } else {
    const y = Math.min(Math.max(p.y, box.y + 6), box.y + box.h - 6);
    const x = Math.abs(p.x - node.x) < Math.abs(p.x - (node.x + node.width)) ? box.x : box.x + box.w;
    if (y !== p.y) q.y = y;
    p.x = x;
    p.y = y;
  }
}

/** Inserts an elbow wherever two consecutive points are not on one horizontal or vertical line. */
export function orthogonalize(points) {
  for (let i = 1; i < points.length; i++) {
    const a = points[i - 1];
    const b = points[i];
    if (Math.abs(a.x - b.x) > 0.01 && Math.abs(a.y - b.y) > 0.01) {
      const mid = (a.y + b.y) / 2;
      points.splice(i, 0, { x: a.x, y: mid }, { x: b.x, y: mid });
      i += 2;
    }
  }
}

/** Joins the parts of a line: drops repeated points and points in the middle of a straight run. */
export function simplify(points) {
  const out = [];
  for (const p of points) {
    const last = out[out.length - 1];
    if (last && Math.abs(last.x - p.x) < 0.01 && Math.abs(last.y - p.y) < 0.01) continue;
    out.push({ x: p.x, y: p.y });
    while (out.length >= 3) {
      const [a, b, c] = out.slice(-3);
      const collinear = (Math.abs(a.x - b.x) < 0.01 && Math.abs(b.x - c.x) < 0.01) || (Math.abs(a.y - b.y) < 0.01 && Math.abs(b.y - c.y) < 0.01);
      if (!collinear) break;
      out.splice(out.length - 2, 1);
    }
  }
  return out;
}

/**
 * Moves every label that another line, label or class covers to the nearest free place beside a
 * vertical stretch of its own line.
 */
export function placeLabels(scene) {
  const segments = [];
  for (const [id, s] of scene.stretches) s.points.slice(1).forEach((p, i) => segments.push({ id, a: s.points[i], b: p }));
  const placed = [];
  const boxes = scene.nodes.flatMap(rectanglesOf);
  const free = (l) => {
    const hit = (x, y, w, h) => x < l.x + l.width && x + w > l.x && y < l.y + l.height && y + h > l.y;
    return !segments.some(({ a, b }) => hit(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(a.x - b.x) + 0.01, Math.abs(a.y - b.y) + 0.01))
      && !placed.some((o) => hit(o.x, o.y, o.width, o.height)) && !boxes.some((o) => hit(o.x, o.y, o.w, o.h));
  };
  for (const e of scene.edges) {
    for (const l of e.labels) {
      const cx = l.x + l.width / 2;
      const cy = l.y + l.height / 2;
      const gap = (v) => (cy >= v.lo && cy <= v.hi ? Math.max(Math.abs(v.x - cx) - l.width / 2, 0) : Infinity);
      const stretches = e.points.slice(1).map((p, i) => [e.points[i], p]).filter(([a, b]) => Math.abs(a.x - b.x) < 0.05)
        .map(([a, b]) => ({ x: a.x, lo: Math.min(a.y, b.y), hi: Math.max(a.y, b.y) }));
      // A line whose end moved to the border of its class may have left its label behind.
      if (!free(l) || Math.min(...stretches.map(gap)) > 6) {
        const options = [];
        for (const v of stretches) {
          for (let y = v.lo; y + l.height <= v.hi + 1; y += 4) for (const x of [v.x + 3, v.x - 3 - l.width]) options.push({ ...l, x, y });
        }
        const away = (o) => Math.abs(o.x + l.width / 2 - cx) + Math.abs(o.y + l.height / 2 - cy);
        options.sort((a, b) => away(a) - away(b));
        const best = options.find(free);
        if (best) Object.assign(l, best);
      }
      placed.push(l);
    }
  }
}

/** The labels of a scene that a line, another label or a class covers; the text stays readable only without any. */
export function coveredLabels(scene) {
  const out = [];
  const all = scene.edges.flatMap((e) => e.labels.map((l) => ({ edge: e.id, l })));
  for (const { edge, l } of all) {
    const hit = (x, y, w, h) => x < l.x + l.width - 1 && x + w > l.x + 1 && y < l.y + l.height - 1 && y + h > l.y + 1;
    for (const [id, s] of scene.stretches) {
      if (s.points.slice(1).some((p, i) => hit(Math.min(p.x, s.points[i].x), Math.min(p.y, s.points[i].y), Math.abs(p.x - s.points[i].x), Math.abs(p.y - s.points[i].y)))) out.push({ edge, text: l.text, by: id });
    }
    for (const o of all) if (o.l !== l && hit(o.l.x, o.l.y, o.l.width, o.l.height)) out.push({ edge, text: l.text, by: `label ${o.edge}` });
  }
  return out;
}

/** The points two lines have in common at their start, up to where they part. */
function commonStart(a, b) {
  const same = (p, q) => Math.abs(p.x - q.x) < 0.05 && Math.abs(p.y - q.y) < 0.05;
  if (!same(a[0], b[0])) return { length: 0 };
  let length = 0;
  for (let i = 1; i < Math.min(a.length, b.length); i++) {
    const da = { x: a[i].x - a[i - 1].x, y: a[i].y - a[i - 1].y };
    const db = { x: b[i].x - a[i - 1].x, y: b[i].y - a[i - 1].y };
    const la = Math.abs(da.x) + Math.abs(da.y);
    const lb = Math.abs(db.x) + Math.abs(db.y);
    const parallel = Math.abs(da.x * db.y - da.y * db.x) < 0.05 * Math.max(la, lb, 1) && da.x * db.x + da.y * db.y > 0;
    if (!parallel) return { length, next: i, at: a[i - 1] };
    if (!same(a[i], b[i])) return { length: length + Math.min(la, lb), next: la <= lb ? i + 1 : i, at: la <= lb ? a[i] : { x: b[i].x, y: b[i].y } };
    length += la;
  }
  return { length, next: Math.min(a.length, b.length), at: a[Math.min(a.length, b.length) - 1] };
}

/**
 * What each line of a scene draws: a stretch it shares with a line already drawn (same class at
 * that end and same kind of relation) is not drawn twice, so a dashed trunk stays dashed and a
 * trunk is as thin as one line. Returns a map from the id of a relation to { points, start, end };
 * start and end say whether the line still reaches its class and draws its marker.
 */
export function drawnStretches(edges) {
  const out = new Map();
  const before = [];
  for (const e of edges) {
    let points = e.points;
    let start = true;
    let end = true;
    const longest = (same, path) => before.filter(same).map((o) => commonStart(points, path(o))).reduce((a, b) => (b.length > a.length ? b : a), { length: 0 });
    const tail = longest((o) => o.source === e.source && o.rel.type === e.rel.type, (o) => o.points);
    if (tail.length > 1) {
      points = [tail.at, ...points.slice(tail.next)];
      start = false;
    }
    points = [...points].reverse();
    const head = longest((o) => o.target === e.target && o.rel.type === e.rel.type, (o) => [...o.points].reverse());
    if (head.length > 1) {
      points = [head.at, ...points.slice(head.next)];
      end = false;
    }
    points.reverse();
    if (points.length > 1) out.set(e.id, { points, start, end });
    before.push(e);
  }
  return out;
}

/** Crossings between the lines of a scene; a stretch that several lines share counts once. */
export function countCrossings(scene) {
  const vertical = new Map();
  const horizontal = new Map();
  for (const e of scene.edges) {
    e.points.slice(1).forEach((p, i) => {
      const q = e.points[i];
      const isV = Math.abs(p.x - q.x) < 0.01;
      const s = isV ? { at: p.x, lo: Math.min(p.y, q.y), hi: Math.max(p.y, q.y) } : { at: p.y, lo: Math.min(p.x, q.x), hi: Math.max(p.x, q.x) };
      (isV ? vertical : horizontal).set(`${r1(s.at)}|${r1(s.lo)}|${r1(s.hi)}`, s);
    });
  }
  let n = 0;
  for (const v of vertical.values()) {
    for (const h of horizontal.values()) {
      if (v.at > h.lo + 0.5 && v.at < h.hi - 0.5 && h.at > v.lo + 0.5 && h.at < v.hi - 0.5) n += 1;
    }
  }
  return n;
}
const r1 = (n) => Math.round(n * 10) / 10;

/** The rectangles a class draws: its box and, when it has one, its template box. */
function rectanglesOf(n) {
  const { box, template } = n.m;
  const out = [{ x: n.x + box.x, y: n.y + box.y, w: box.width, h: box.height }];
  if (template) out.push({ x: n.x + n.m.node.width - template.width, y: n.y, w: template.width, h: template.height });
  return out;
}

/**
 * Every line that crosses the inside of a class or a template box, which no diagram of this
 * repository may have: [{ edge, node }]. Touching a border (where a line ends) is not crossing.
 */
export function linesThroughBoxes(scene) {
  const out = [];
  const EPS = 1;
  for (const n of scene.nodes) {
    for (const b of rectanglesOf(n)) {
      for (const e of scene.edges) {
        const hit = e.points.slice(1).some((p, i) => {
          const q = e.points[i];
          return Math.max(p.x, q.x) > b.x + EPS && Math.min(p.x, q.x) < b.x + b.w - EPS
            && Math.max(p.y, q.y) > b.y + EPS && Math.min(p.y, q.y) < b.y + b.h - EPS;
        });
        if (hit) out.push({ edge: e.id, node: n.id });
      }
    }
  }
  return out;
}

/** Every label of a relation that covers part of a class or a template box: [{ edge, node, text }]. */
export function labelsOverBoxes(scene) {
  const out = [];
  for (const n of scene.nodes) {
    for (const b of rectanglesOf(n)) {
      for (const e of scene.edges) {
        for (const l of e.labels) {
          if (l.x < b.x + b.w - 1 && l.x + l.width > b.x + 1 && l.y < b.y + b.h - 1 && l.y + l.height > b.y + 1) out.push({ edge: e.id, node: n.id, text: l.text });
        }
      }
    }
  }
  return out;
}

/** The room a title takes in the strip above the classes of its layer or block. */
function titleRoom(c, x) {
  const size = TITLE_SIZE[c.kind];
  const mark = c.kind === 'band' ? size * 1.5 : 0;
  return { x0: x - 8, x1: x + textWidth(c.title, size, true) + mark + 8, y0: c.y + size * 0.15, y1: c.y + size * 1.25 };
}

const crosses = (e, r) => e.points.slice(1).some((p, i) => {
  const q = e.points[i];
  return Math.max(p.x, q.x) > r.x0 && Math.min(p.x, q.x) < r.x1 && Math.max(p.y, q.y) > r.y0 && Math.min(p.y, q.y) < r.y1;
});

/** Puts each title in the first place of its strip, from the left, where no line passes. */
function placeTitles(containers, edges) {
  for (const c of containers) {
    const start = c.x + (c.kind === 'band' ? 26 : 16);
    const { x0, x1 } = titleRoom(c, start);
    const last = c.x + c.width - (x1 - x0);
    c.titleX = start;
    for (let x = start; x <= last; x += 6) {
      const room = titleRoom(c, x);
      if (!edges.some((e) => crosses(e, room))) {
        c.titleX = x;
        break;
      }
    }
  }
}

/** Every line that runs over the title of a layer or of a block. */
export function linesThroughTitles(scene) {
  return scene.containers.flatMap((c) => scene.edges.filter((e) => crosses(e, titleRoom(c, c.titleX))).map((e) => ({ edge: e.id, title: c.title, container: c.id })));
}
