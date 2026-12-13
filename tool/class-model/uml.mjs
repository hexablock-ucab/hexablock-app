/**
 * UML 2.5 class boxes and relations as SVG, for the class diagram.
 *
 * Pure: no imports and no I/O. Sizes come from a table of font widths, so the layout is the same on
 * every machine and `generate.mjs --check` can compare the output byte by byte.
 */

// ------------------------------------------------------------------ text metrics

/** Advance widths of Arial (per 1000 em), read from the font files; italic shares the regular ones. */
const CHARS = ' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~«»▲■◄►●→◆…áéíóúñ·—–';
const REGULAR = [278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278, 556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 278, 278, 584, 584, 584, 556, 1015, 667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556, 833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 278, 278, 278, 469, 556, 333, 556, 556, 500, 556, 556, 278, 556, 556, 222, 222, 500, 222, 833, 556, 556, 556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584, 556, 556, 990, 604, 990, 990, 604, 1000, 775, 1000, 556, 556, 278, 556, 556, 556, 333, 1000, 556];
const BOLD = [278, 333, 474, 556, 556, 889, 722, 238, 333, 333, 389, 584, 278, 333, 278, 278, 556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 333, 333, 584, 584, 584, 611, 975, 722, 722, 722, 722, 667, 611, 778, 722, 278, 556, 722, 611, 833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 333, 278, 333, 584, 556, 333, 556, 611, 556, 611, 556, 333, 611, 611, 278, 278, 556, 278, 889, 611, 611, 611, 611, 389, 556, 333, 611, 556, 778, 556, 556, 500, 389, 280, 389, 584, 556, 556, 990, 604, 990, 990, 604, 1000, 775, 1000, 556, 556, 278, 611, 611, 611, 333, 1000, 556];
const WIDTH_INDEX = new Map([...CHARS].map((ch, i) => [ch, i]));

export const FONT_FAMILY = "Arial, 'Liberation Sans', Helvetica, sans-serif";

/** Width in pixels of a text in Arial at a font size; unknown characters count as a digit. */
export function textWidth(text, size, bold = false) {
  const table = bold ? BOLD : REGULAR;
  let units = 0;
  for (const ch of text) {
    const i = WIDTH_INDEX.get(ch);
    units += i === undefined ? 556 : table[i];
  }
  return (units * size) / 1000;
}

/** Rounds to two decimals, so the SVG text is short and stable. */
export const r2 = (n) => Math.round(n * 100) / 100;

export function esc(text) {
  return String(text).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

// ------------------------------------------------------------------ layer style (docs/diagrams/README.md, Legend)

/** A color and a mark per layer; a port keeps the color of its layer and has its own mark. */
export const STYLE = {
  domain: { mark: '▲', stroke: '#A67C00', fill: '#FFF1B8', band: '#FFFAE6', text: '#5C4500', name: 'Domain (entities)' },
  application: { mark: '■', stroke: '#6A44B0', fill: '#E9DDF8', band: '#F7F2FD', text: '#3E2370', name: 'Application (use cases)' },
  adapters: { mark: '●', stroke: '#2F6DB5', fill: '#D9E8FA', band: '#F1F6FD', text: '#163D6B', name: 'Interface adapters' },
  frameworks: { mark: '◆', stroke: '#5F6B7A', fill: '#E1E5EA', band: '#F4F5F7', text: '#333D49', name: 'Frameworks and drivers' },
};

export const PORT_MARK = { input: '◄', output: '►' };

export function styleOf(c) {
  const style = STYLE[c.layer] || STYLE.adapters;
  return PORT_MARK[c.port] ? { ...style, mark: PORT_MARK[c.port] } : style;
}

/** The badge that names a GoF pattern and the role of the class in it. */
export const PATTERN_STYLE = { stroke: '#B4552D', fill: '#FFF0E6', text: '#7A3314' };

// ------------------------------------------------------------------ class box

const SIZE = { name: 13, member: 11, small: 10.5, badge: 10 };
const LINE = { name: 17, member: 15, small: 14, badge: 17 };
const PAD = { x: 8, y: 5 };
/** Longest member line before it wraps; a wrapped line keeps every parameter, indented. */
const MAX_LINE = 330;
/** Indentation of the continuation lines of a wrapped operation. */
export const INDENT = 18;
const MIN_WIDTH = 120;
/** How far the template box sticks out of the right side of its class. */
export const TEMPLATE_OUT = 14;
const VIS = { public: '+', private: '-', protected: '#', package: '~' };

/** Height of a compartment of member lines (an empty one keeps a small gap, as UML draws it). */
export const compartmentHeight = (lines) => Math.max(lines.length * LINE.member + PAD.y * 2, 10);
/** Height of one member line and the space above the first one. */
export const MEMBER_LINE = LINE.member;
export const MEMBER_PAD = PAD;

export const roleText = (role) => String(role || '').replace(/([a-z])([A-Z])/g, '$1 $2').toLowerCase();

/** The bound of a template parameter in UML 2.5 notation: `TCell > IMergeable<TCell>`. */
export const templateBound = (p) => `${p.name} > ${p.bound}`;

/** Every bounded type parameter of the model, for the legend: the template boxes show names only. */
export const boundsOf = (classes) => classes.flatMap((c) => (c.typeParameters || []).filter((p) => p.bound).map((p) => `${c.name}: ${templateBound(p)}`));

const attributeText = (a) => `${VIS[a.visibility] || '-'} ${a.name} : ${a.type}`;

/**
 * An operation as UML writes it: `name<T>(p : Type) : Return {exception E}`. A constructor is
 * named like its class and has no return type; every other operation shows it, void included.
 */
function operationParts(o) {
  const own = (o.typeParameters || []).length ? `<${o.typeParameters.join(', ')}>` : '';
  const raises = (o.exceptions || []).length ? ` {exception ${o.exceptions.join(', ')}}` : '';
  const params = (o.parameters || []).map((p) => `${p.name} : ${p.type}`);
  return { head: `${VIS[o.visibility] || '+'} ${o.name}${own}(`, params, tail: `)${o.kind === 'constructor' ? '' : ` : ${o.returns}`}`, raises };
}

/** Splits an operation into lines no wider than MAX_LINE, between parameters or before its exception. */
function wrapOperation(o, size) {
  const { head, params, tail, raises } = operationParts(o);
  const pieces = params.length ? params.map((p, i) => p + (i < params.length - 1 ? ', ' : tail)) : [tail];
  if (raises) pieces.push(raises);
  const lines = [];
  let cur = head;
  for (const piece of pieces) {
    if (textWidth(cur + piece.trimEnd(), size) + (lines.length ? INDENT : 0) > MAX_LINE && cur !== head) {
      lines.push(cur.trimEnd());
      cur = piece.trimStart();
    } else cur += piece;
  }
  lines.push(cur.trimEnd());
  return lines;
}

function headerLines(c) {
  const keyword = { interface: 'interface', enum: 'enumeration' }[c.kind];
  const stereotypes = (c.stereotypes || []).filter((s) => s !== 'interface' && s !== keyword);
  const lines = [];
  if (keyword) lines.push(`«${keyword}»`);
  if (stereotypes.length) lines.push(`«${stereotypes.join(', ')}»`);
  return lines;
}

/**
 * The measured box of a class: compartments, sizes and the extra room its template box needs.
 * `node` is the rectangle the layout reserves; `box` is the class itself, relative to the node.
 * `drawnRoles` holds the association ends drawn as lines: an end shown as a line is not written
 * again as an attribute (Larman, *Applying UML and Patterns*, 7.4).
 */
export function measureClass(c, drawnRoles = new Set()) {
  const style = styleOf(c);
  const abstract = c.kind === 'abstract' || c.kind === 'sealed';
  const header = headerLines(c);
  const nameWidth = textWidth(c.name, SIZE.name, true) + 2 * 18;
  const compartments = [];
  if (c.kind === 'enum') {
    compartments.push((c.literals || []).map((l) => ({ text: l })));
  } else {
    compartments.push((c.attributes || []).filter((a) => !drawnRoles.has(a.name)).map((a) => ({ text: attributeText(a), static: !!a.static })));
    const ops = [];
    for (const o of c.operations || []) {
      const lines = wrapOperation(o, SIZE.member);
      lines.forEach((text, i) => ops.push({
        text,
        static: !!o.static,
        abstract: !!o.abstract && c.kind !== 'interface',
        continuation: i > 0,
      }));
    }
    compartments.push(ops);
  }
  const badges = (c.patterns || []).map((p) => {
    const text = `${p.pattern}: ${roleText(p.role)}`;
    return { text, width: Math.ceil(textWidth(text, SIZE.badge)) + 14, height: LINE.badge - 3 };
  });
  let width = Math.max(MIN_WIDTH, nameWidth, ...badges.map((b) => b.width + 2 * PAD.x), ...header.map((h) => textWidth(h, SIZE.small) + 2 * PAD.x));
  for (const comp of compartments) for (const l of comp) width = Math.max(width, textWidth(l.text, SIZE.member) + (l.continuation ? INDENT : 0) + 2 * PAD.x);
  width = Math.ceil(width);
  const headerHeight = PAD.y * 2 + header.length * LINE.small + LINE.name + badges.length * LINE.badge;
  let height = headerHeight;
  for (const comp of compartments) height += compartmentHeight(comp);
  height = Math.ceil(height);

  const tparams = (c.typeParameters || []).map((p) => p.name).join(', ');
  const template = tparams ? { text: tparams, width: Math.ceil(textWidth(tparams, SIZE.small)) + 12, height: LINE.small + 6 } : null;
  // The template box overlaps the top-right corner of the class (UML 2.5, 9.3.4).
  const top = template ? template.height - 8 : 0;
  return {
    style, abstract, header, badges, compartments, headerHeight, template,
    box: { x: 0, y: top, width, height },
    node: { width: width + (template ? TEMPLATE_OUT : 0), height: top + height },
  };
}

/** Top y of each pattern badge inside the header, relative to the class box. */
export const badgeTop = (m, i) => m.headerHeight - PAD.y - (m.badges.length - i) * LINE.badge + 2;

function textEl(x, y, text, { size = SIZE.member, bold = false, italic = false, underline = false, anchor = 'start', fill = '#1A1A1A' } = {}) {
  const attrs = [`x="${r2(x)}"`, `y="${r2(y)}"`];
  if (size !== SIZE.member) attrs.push(`font-size="${size}"`);
  if (bold) attrs.push('font-weight="bold"');
  if (italic) attrs.push('font-style="italic"');
  if (underline) attrs.push('text-decoration="underline"');
  if (anchor !== 'start') attrs.push(`text-anchor="${anchor}"`);
  if (fill !== '#1A1A1A') attrs.push(`fill="${fill}"`);
  return `<text ${attrs.join(' ')}>${esc(text)}</text>`;
}

/** The SVG of one class at (x, y), the top-left corner of its node. */
export function renderClass(c, m, x, y, { id = c.name } = {}) {
  const bx = x + m.box.x;
  const by = y + m.box.y;
  const w = m.box.width;
  const s = m.style;
  const out = [`<g class="cls" data-id="${esc(id)}">`];
  out.push(`<rect class="box" x="${r2(bx)}" y="${r2(by)}" width="${w}" height="${m.box.height}" fill="#FFFFFF" stroke="${s.stroke}" stroke-width="1.2"/>`);
  out.push(`<rect x="${r2(bx + 0.6)}" y="${r2(by + 0.6)}" width="${r2(w - 1.2)}" height="${r2(m.headerHeight - 0.6)}" fill="${s.fill}"/>`);
  out.push(textEl(bx + 5, by + 13, s.mark, { size: SIZE.small, fill: s.stroke }));
  let ty = by + PAD.y;
  for (const h of m.header) {
    ty += LINE.small;
    out.push(textEl(bx + w / 2, ty - 3, h, { size: SIZE.small, anchor: 'middle', fill: s.text }));
  }
  ty += LINE.name;
  out.push(textEl(bx + w / 2, ty - 4, c.name, { size: SIZE.name, bold: true, italic: m.abstract, anchor: 'middle' }));
  m.badges.forEach((b, i) => {
    const top = by + badgeTop(m, i);
    out.push(`<rect class="badge" x="${r2(bx + (w - b.width) / 2)}" y="${r2(top)}" width="${b.width}" height="${b.height}" rx="7" fill="${PATTERN_STYLE.fill}" stroke="${PATTERN_STYLE.stroke}"/>`);
    out.push(textEl(bx + w / 2, top + b.height - 3.5, b.text, { size: SIZE.badge, anchor: 'middle', fill: PATTERN_STYLE.text }));
  });
  let cy = by + m.headerHeight;
  for (const comp of m.compartments) {
    out.push(`<line x1="${r2(bx)}" y1="${r2(cy)}" x2="${r2(bx + w)}" y2="${r2(cy)}" stroke="${s.stroke}" stroke-width="1"/>`);
    let ly = cy + PAD.y;
    for (const l of comp) {
      ly += LINE.member;
      out.push(textEl(bx + PAD.x + (l.continuation ? INDENT : 0), ly - 4, l.text, { underline: l.static, italic: l.abstract }));
    }
    cy += compartmentHeight(comp);
  }
  if (m.template) {
    const tx = bx + w + TEMPLATE_OUT - m.template.width;
    out.push(`<rect x="${r2(tx)}" y="${r2(y)}" width="${m.template.width}" height="${m.template.height}" fill="#FFFFFF" stroke="#333333" stroke-dasharray="4 2"/>`);
    out.push(textEl(tx + 6, y + LINE.small, m.template.text, { size: SIZE.small }));
  }
  out.push('</g>');
  return out.join('');
}

// ------------------------------------------------------------------ relations

/** How each relation of the model is drawn (UML 2.5, 9.9 and 11.5): an aggregation and a composition carry the diamond on the side of the whole and nothing else. */
export const RELATION = {
  generalization: { dashed: false, end: 'triangle', start: null, name: 'Generalization' },
  realization: { dashed: true, end: 'triangle', start: null, name: 'Realization' },
  association: { dashed: false, end: 'open', start: null, name: 'Association (navigable)' },
  aggregation: { dashed: false, end: null, start: 'diamond', name: 'Aggregation' },
  composition: { dashed: false, end: null, start: 'filled-diamond', name: 'Composition' },
  bind: { dashed: true, end: 'open', start: null, name: 'Template binding «bind»' },
};

/** Line colors: «bind» stands out, the rest is dark. */
export const RELATION_COLOR = { strong: '#333333', bind: '#B0306A' };
const colorKey = (type) => (type === 'bind' ? 'bind' : 'strong');

/** The markers every diagram defines once: one set per line color (renderers differ on context-stroke). */
export function markerDefs(prefix = 'm') {
  const out = [];
  for (const [key, c] of Object.entries(RELATION_COLOR)) {
    out.push(
      `<marker id="${prefix}-triangle-${key}" viewBox="0 0 16 14" refX="15" refY="7" markerWidth="16" markerHeight="14" markerUnits="userSpaceOnUse" orient="auto"><path d="M1,1 L15,7 L1,13 z" fill="#FFFFFF" stroke="${c}" stroke-width="1.2"/></marker>`,
      `<marker id="${prefix}-open-${key}" viewBox="0 0 12 12" refX="11" refY="6" markerWidth="12" markerHeight="12" markerUnits="userSpaceOnUse" orient="auto"><path d="M1,1 L11,6 L1,11" fill="none" stroke="${c}" stroke-width="1.2"/></marker>`,
      `<marker id="${prefix}-diamond-${key}" viewBox="0 0 20 10" refX="1" refY="5" markerWidth="20" markerHeight="10" markerUnits="userSpaceOnUse" orient="auto"><path d="M1,5 L10,1 L19,5 L10,9 z" fill="#FFFFFF" stroke="${c}" stroke-width="1.2"/></marker>`,
      `<marker id="${prefix}-filled-diamond-${key}" viewBox="0 0 20 10" refX="1" refY="5" markerWidth="20" markerHeight="10" markerUnits="userSpaceOnUse" orient="auto"><path d="M1,5 L10,1 L19,5 L10,9 z" fill="${c}" stroke="${c}" stroke-width="1.2"/></marker>`,
    );
  }
  return out.join('');
}

/**
 * The labels of a relation: in the middle the bindings (`<T = Argument>`, with the keyword on a
 * «bind») or the name of the association; at the target end its role and multiplicity.
 */
export function relationLabels(r) {
  const out = [];
  const list = (r.bindings || []).map((b) => `${b.parameter} = ${b.argument}`).join(', ');
  const binds = (r.bindings || []).some((b) => b.parameter !== b.argument);
  if (r.type === 'bind') out.push({ where: 'center', text: `«bind» <${list}>` });
  else if (binds) out.push({ where: 'center', text: `<${list}>` });
  else if (r.label) out.push({ where: 'center', text: r.label });
  const end = [r.role, r.multiplicity].filter(Boolean).join(' ');
  if (['association', 'aggregation', 'composition'].includes(r.type) && end) out.push({ where: 'head', text: end });
  return out.map((l) => ({ ...l, width: Math.ceil(textWidth(l.text, SIZE.small)) + 4, height: LINE.small }));
}

/**
 * The SVG of one relation from its routed points. `start` and `end` are false when the line joins
 * another one before it reaches its class, so that one already draws the marker.
 */
export function renderRelation(r, points, labels, { id = '', source = '', target = '', prefix = 'm', start = true, end = true, key = colorKey(r.type) } = {}) {
  const k = RELATION[r.type];
  const d = points.map((p, i) => `${i ? 'L' : 'M'}${r2(p.x)},${r2(p.y)}`).join(' ');
  const color = RELATION_COLOR[key];
  const attrs = [`d="${d}"`, 'fill="none"', `stroke="${color}"`, `stroke-width="${r.type === 'bind' ? 1.6 : 1.1}"`];
  if (k.dashed) attrs.push('stroke-dasharray="6 4"');
  if (k.end && end) attrs.push(`marker-end="url(#${prefix}-${k.end}-${key})"`);
  if (k.start && start) attrs.push(`marker-start="url(#${prefix}-${k.start}-${key})"`);
  const out = [`<g class="rel rel-${r.type}" data-id="${esc(id)}" data-source="${esc(source)}" data-target="${esc(target)}">`, `<path ${attrs.join(' ')}/>`];
  for (const l of labels) {
    out.push(`<rect x="${r2(l.x)}" y="${r2(l.y)}" width="${l.width}" height="${l.height}" fill="#FFFFFF" fill-opacity="0.85"/>`);
    out.push(textEl(l.x + 2, l.y + l.height - 3.5, l.text, { size: SIZE.small, fill: r.type === 'bind' ? '#B0306A' : '#444444' }));
  }
  out.push('</g>');
  return out.join('');
}

// ------------------------------------------------------------------ the whole diagram

/** The margin around the diagram, and the header (title and legend) at scale 1. */
export const DIAGRAM_PAD = 30;
const HEADER = { width: 1900, height: 252 };
/** Baseline of the first bound of the type parameters and the distance to the next one. */
const BOUNDS_TOP = 208;
const BOUND_LINE = 17;
/** Text size of the titles of the layers and of the generic part and variants: readable with the whole diagram on screen. */
export const TITLE_SIZE = { band: 92, scope: 44 };

/** The header grows with the diagram, so the legend stays readable at the zoom that shows the whole. */
export const headerScale = (sceneWidth) => r2(Math.min(Math.max((sceneWidth * 0.75) / HEADER.width, 1), 5));
/** The height at scale 1: the fixed legend, or more when the list of bounds is longer. */
const headerBaseHeight = (boundCount) => Math.max(HEADER.height, boundCount ? BOUNDS_TOP + (boundCount - 1) * BOUND_LINE + 12 : 0);
export const headerHeight = (sceneWidth, boundCount = 0) => Math.ceil(headerBaseHeight(boundCount) * headerScale(sceneWidth));

/**
 * The title and the legend as a flat list of items (rect, text, line) at scale 1, which the SVG
 * and the draw.io file draw each in its own way, so both explain the notation with the same words.
 */
export function headerItems({ title = '', subtitle = '', bounds = [] } = {}) {
  const out = [
    { type: 'text', x: 0, y: 22, text: title, size: 24, bold: true },
    { type: 'text', x: 0, y: 44, text: subtitle, size: 12, fill: '#555555' },
  ];
  const top = 66;
  const text = (x, y, t, more = {}) => out.push({ type: 'text', x, y, text: t, size: 11.5, ...more });
  const heading = (x, t) => text(x, top + 12, t, { size: 13, bold: true });

  heading(0, 'Layer (color and mark)');
  [
    ...Object.values(STYLE).map((st) => [st, st.mark, st.name]),
    [{ stroke: '#555555', fill: '#FFFFFF' }, '◄ ►', 'Port: ◄ input, ► output, in the color of its layer'],
  ].forEach(([st, mark, name], i) => {
    const y = top + 24 + i * 22;
    out.push({ type: 'rect', x: 0, y, w: 34, h: 16, fill: st.fill, stroke: st.stroke });
    text(17, y + 12, mark, { size: SIZE.small, anchor: 'middle', fill: st.stroke });
    text(42, y + 12, name);
  });

  heading(340, 'Relation');
  Object.keys(RELATION).forEach((type, i) => {
    const y = top + 32 + i * 22;
    out.push({ type: 'line', x: 340, y, w: 66, relation: type });
    text(418, y + 4, RELATION[type].name);
  });

  heading(610, 'Notation (UML 2.5)');
  [
    '- private, + public, ~ package; underlined: static; italic: abstract',
    'Constructor: named like its class, without return type. A named constructor is static and returns the class.',
    '{exception E}: the operation raises E',
    'Dashed box: the type parameters. <T = Argument>: how a class binds them',
    'Reference drawn as a line: not repeated as an attribute (Larman 7.4)',
  ].forEach((t, i) => text(610, top + 34 + i * 20, t));
  out.push({ type: 'rect', x: 610, y: top + 34 + 5 * 20 - 11, w: 112, h: 14, rx: 7, fill: PATTERN_STYLE.fill, stroke: PATTERN_STYLE.stroke });
  text(666, top + 34 + 5 * 20 - 1, 'Strategy: context', { size: SIZE.badge, anchor: 'middle', fill: PATTERN_STYLE.text });
  text(730, top + 34 + 5 * 20, 'GoF pattern and role of the class in it');

  heading(1230, 'Reading the lines');
  [
    'Every arrow between bands points up, to the domain: the Dependency Rule.',
    'A reference to a class of another layer or variant is the typed attribute of',
    'its box (UML 2.5, 9.5.4), not a line; inside a block it is a line.',
    'Lines of one kind into the same class share their last stretch.',
  ].forEach((t, i) => text(1230, top + 34 + i * 20, t));
  if (bounds.length) {
    text(1230, top + 34 + 4 * 20 + 8, 'Bounds of the type parameters', { size: 13, bold: true });
    bounds.forEach((t, i) => text(1230, BOUNDS_TOP + i * BOUND_LINE, t));
  }
  return out;
}

function headerSvg(items, prefix) {
  return items.map((it) => {
    if (it.type === 'rect') return `<rect x="${it.x}" y="${it.y}" width="${it.w}" height="${it.h}" rx="${it.rx || 0}" fill="${it.fill}" stroke="${it.stroke}"/>`;
    if (it.type === 'text') return it.text ? textEl(it.x, it.y, it.text, it) : '';
    const k = RELATION[it.relation];
    const key = colorKey(it.relation);
    const attrs = [`d="M${it.x},${it.y} L${it.x + it.w},${it.y}"`, 'fill="none"', `stroke="${RELATION_COLOR[key]}"`, 'stroke-width="1.2"'];
    if (k.dashed) attrs.push('stroke-dasharray="6 4"');
    if (k.end) attrs.push(`marker-end="url(#${prefix}-${k.end}-${key})"`);
    if (k.start) attrs.push(`marker-start="url(#${prefix}-${k.start}-${key})"`);
    return `<path ${attrs.join(' ')}/>`;
  }).join('');
}

/**
 * The complete SVG of a scene from layout.mjs: header with title and legend, bands, scope
 * containers, classes and relations. Relations come after classes so a line is never hidden.
 */
export function renderDiagram(scene, { title = '', subtitle = '', prefix = 'm', legend = true } = {}) {
  const scale = headerScale(scene.width);
  const top = legend ? headerHeight(scene.width, boundsOf(scene.nodes.map((n) => n.cls)).length) : 0;
  const pad = DIAGRAM_PAD;
  const width = Math.ceil(Math.max(scene.width, legend ? HEADER.width : 0) + 2 * pad);
  const height = Math.ceil(scene.height + top + 2 * pad);
  const out = [
    `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" font-family="${FONT_FAMILY.replace(/"/g, "'")}" font-size="11">`,
    `<defs>${markerDefs(prefix)}</defs>`,
    `<rect width="${width}" height="${height}" fill="#FFFFFF"/>`,
  ];
  if (legend) {
    const items = headerItems({ title, subtitle, bounds: boundsOf(scene.nodes.map((n) => n.cls)) });
    out.push(`<g transform="translate(${pad},${pad}) scale(${scale})">${headerSvg(items, prefix)}</g>`);
  }
  out.push(`<g transform="translate(${pad},${pad + top})">`);
  for (const c of scene.containers) {
    const s = STYLE[c.layer] || STYLE.adapters;
    if (c.kind === 'band') {
      out.push(`<g class="band" data-layer="${esc(c.layer)}"><rect x="${r2(c.x)}" y="${r2(c.y)}" width="${r2(c.width)}" height="${r2(c.height)}" rx="14" fill="${s.band}" stroke="${s.stroke}" stroke-width="1.5"/>`);
      out.push(textEl(c.titleX, c.y + TITLE_SIZE.band, s.mark, { size: TITLE_SIZE.band, bold: true, fill: s.text }), textEl(c.titleX + TITLE_SIZE.band * 1.2, c.y + TITLE_SIZE.band, c.title, { size: TITLE_SIZE.band, bold: true, fill: s.text }), '</g>');
    } else {
      out.push(`<g class="scope" data-scope="${esc(c.scope)}"><rect x="${r2(c.x)}" y="${r2(c.y)}" width="${r2(c.width)}" height="${r2(c.height)}" rx="8" fill="#FFFFFF" fill-opacity="0.55" stroke="${s.stroke}" stroke-dasharray="7 4"/>`);
      out.push(textEl(c.titleX, c.y + TITLE_SIZE.scope, c.title, { size: TITLE_SIZE.scope, bold: true, fill: s.text }), '</g>');
    }
  }
  for (const n of scene.nodes) out.push(renderClass(n.cls, n.m, n.x, n.y));
  for (const e of scene.edges) {
    const own = scene.stretches ? scene.stretches.get(e.id) : e;
    if (own) out.push(renderRelation(e.rel, own.points, e.labels, { id: e.id, source: e.source, target: e.target, prefix, start: own.start, end: own.end }));
  }
  out.push('</g></svg>');
  return out.join('\n');
}
