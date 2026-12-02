#!/usr/bin/env node
/**
 * Generates, from docs/diagrams/class-model.json (the source of truth of the class model):
 *   - the class diagram (assignment §4.1): class-diagram.svg, .png and .drawio;
 *   - the Clean Architecture layers diagram (§4.2): clean-architecture.svg, .png and .drawio;
 *   - the extensibility diagram (§4.3): extensibility.svg, .png and .drawio;
 *   - the interactive explorer class-explorer.html (one file, opens offline);
 *   - the sections of docs/domain-model.md between BEGIN GENERATED and END GENERATED markers.
 * Layout: ELK Layered (vendor/elk.bundled.js) through layout.mjs; drawing: uml.mjs and figures.mjs;
 * editable sources: drawio.mjs. The explorer inlines the same modules, so it draws the same boxes.
 *
 * Usage: node tool/class-model/generate.mjs [--check] [--root <repo>]
 *   --check  writes nothing. It exits 1 and lists every generated file that differs from the
 *            repository (a PNG is compared through the hash of the SVG it was rendered from, so
 *            the check needs no rasterizer), and every error in the model: an unknown relation
 *            target, a «bind» with the wrong number of arguments, a class missing from the
 *            diagram, or a computed warning (an outward dependency, an interface nothing
 *            implements, …).
 * Writing the PNG files needs the development dependency @resvg/resvg-js (npm install).
 */
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { renderDiagram } from './uml.mjs';
import { layoutDiagram } from './layout.mjs';
import { layersFigure, extensibilityFigure, renderFigureSvg } from './figures.mjs';
import { drawioFile, classDiagramPage, figurePage } from './drawio.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(import.meta.url);

/** The three diagrams: base path, title, and the zoom of their PNG (1 = one SVG unit per pixel). */
export const DIAGRAMS = {
  class: { base: 'docs/diagrams/class-diagram', title: 'HexaBlock Suite — class diagram (UML 2.5)', png: 1 },
  layers: { base: 'docs/diagrams/clean-architecture', title: 'HexaBlock Suite — Clean Architecture layers', png: 1 },
  extensibility: { base: 'docs/diagrams/extensibility', title: 'HexaBlock Suite — extensibility: one engine, four variants', png: 1.25 },
};

/** The type arguments of a type such as `IGameRules<A, B<C>, D>`: ['A', 'B<C>', 'D']. */
export function typeArgs(type) {
  const i = type.indexOf('<');
  if (i < 0) return [];
  const inner = type.slice(i + 1, type.lastIndexOf('>'));
  const out = [];
  let depth = 0;
  let cur = '';
  for (const ch of inner) {
    if (ch === '<') depth += 1;
    if (ch === '>') depth -= 1;
    if (ch === ',' && depth === 0) {
      out.push(cur.trim());
      cur = '';
    } else cur += ch;
  }
  if (cur.trim()) out.push(cur.trim());
  return out;
}

/**
 * Generates every derived file from a parsed class model.
 * Returns { files: Map<path relative to the repository, text>, errors: string[], warnings: object[] }.
 */

/**
 * Generates every derived text file from a parsed class model.
 * Returns { files: Map<path relative to the repository, text>, svgs: Map<base path, svg>,
 * errors, warnings, scene }. Without `elk` the diagrams are not generated (the Markdown still is).
 */
export async function generate(source, { domainModel, template, elkSource, modules, elk } = {}) {
  const json = withConstructors(source);
  const classes = json.classes;
  const byName = new Map();
  const errors = [];
  for (const c of classes) {
    if (byName.has(c.name)) errors.push(`duplicate class ${c.name}`);
    byName.set(c.name, c);
  }
  for (const c of classes) {
    for (const r of c.relations) {
      const t = byName.get(r.target);
      if (!t) {
        errors.push(`${c.name}: unknown relation target ${r.target}`);
        continue;
      }
      const args = r.targetType ? typeArgs(r.targetType) : [];
      if (['realization', 'generalization', 'bind'].includes(r.type) && args.length && args.length !== t.typeParameters.length) {
        errors.push(`${c.name}: ${r.targetType} binds ${args.length} of ${t.typeParameters.length} parameters`);
      }
    }
  }
  // A broken model cannot be drawn; report what is wrong instead of generating half of it.
  if (errors.length) return { files: new Map(), errors, warnings: [] };

  // ---------------------------------------------------------------- warnings (same rules as the explorer)
  const LAYER_ORDER = { domain: 0, application: 1, adapters: 2, frameworks: 3 };
  const SPANISH = /(tablero|celda|pieza|ficha|jugada|movimiento|partida|juego|nivel|puntaje|puntuacion|estrella|color(es)?$|pila|bandeja|linea|ficha|reloj|semilla|estado|evento|regla|fabrica|constructor$|usuario|progreso|tiempo|deshacer|rehacer|pausa|ganad|perdid|[áéíóúñ])/i;
  function warningsOf(cs) {
    const out = [];
    const realized = new Set();
    for (const c of cs) for (const r of c.relations) if (r.type === 'realization' || (r.type === 'generalization' && c.kind === 'interface')) realized.add(r.target);
    const scopesWithBind = new Set(cs.filter((c) => c.relations.some((r) => r.type === 'bind')).map((c) => c.scope));
    for (const c of cs) {
      if (!c.traces.length) out.push({ rule: 'no-trace', cls: c.name, text: 'class without a requirement or rule' });
      if (c.stereotypes.includes('Value Object')) {
        const bad = c.attributes.filter((a) => a.visibility === 'public' && !a.readOnly).map((a) => a.name)
          .concat(c.operations.filter((o) => /^set[A-Z]/.test(o.name) || (o.returns === 'void' && !o.static)).map((o) => o.name + '()'));
        if (bad.length) out.push({ rule: 'vo-setter', cls: c.name, text: `value object with setter-like members: ${bad.join(', ')}` });
      }
      for (const r of c.relations) {
        const t = byName.get(r.target);
        if (t && LAYER_ORDER[c.layer] < LAYER_ORDER[t.layer]) out.push({ rule: 'outward-dependency', cls: c.name, text: `${c.layer} → ${t.layer}: ${r.type} to ${t.name}` });
      }
      if (c.kind === 'interface' && !realized.has(c.name)) out.push({ rule: 'interface-unrealized', cls: c.name, text: 'interface without implementation' });
      const words = [c.name, ...c.attributes.map((a) => a.name), ...c.operations.map((o) => o.name)];
      const es = words.filter((w) => SPANISH.test(w) && !/^(color|ColorId|ColorStack|ColorToken|constructor)$/i.test(w) && !/Color/.test(w));
      if (es.length) out.push({ rule: 'spanish-name', cls: c.name, text: `Spanish-looking name: ${es.join(', ')}` });
    }
    for (const s of new Set(cs.map((c) => c.scope))) if (s !== 'generic' && !scopesWithBind.has(s)) out.push({ rule: 'variant-without-bind', cls: s, text: `variant ${s} has no «bind»` });
    return out;
  }
  // ---------------------------------------------------------------- member text (Markdown)
  const umlType = (t) => t.replace(/^(.*)\?$/, '$1 [0..1]');
  const ROLE = (r) => (r || '').replace(/([a-z])([A-Z])/g, '$1 $2').toLowerCase();
  function attrLine(a) {
    return `  ${a.static ? '{static} ' : ''}${{ public: '+', private: '-', protected: '#', package: '~' }[a.visibility]}${a.derived ? '/' : ''}${a.name} : ${umlType(a.type)}${a.readOnly ? ' {readOnly}' : ''}`;
  }
  function opLine(o, c) {
    const abs = o.abstract && c.kind !== 'interface' ? '{abstract} ' : '';
    const ps = o.parameters.map((p) => `${p.name} : ${umlType(p.type)}`).join(', ');
    const ret = o.kind === 'constructor' || o.returns === 'void' ? '' : ` : ${umlType(o.returns)}`;
    const create = CREATES.has(o.kind) ? '«create» ' : '';
    return `  ${o.static ? '{static} ' : ''}${abs}${{ public: '+', private: '-', protected: '#', package: '~' }[o.visibility]}${create}${o.name}(${ps})${ret}`;
  }

  // ---------------------------------------------------------------- Markdown sections
  const mdType = (t) => t.replace(/\|/g, '\\|');
  function mdClass(c) {
    const stereo = c.stereotypes.filter((s) => s !== 'interface');
    const kind = c.kind === 'class' ? (stereo[0] ? stereo[0].toLowerCase() : 'class') : c.kind + (stereo.length ? ', ' + stereo.join(', ').toLowerCase() : '');
    const tp = c.typeParameters.length ? `<${c.typeParameters.map((p) => p.bound ? `${p.name} extends ${p.bound}` : p.name).join(', ')}>` : '';
    const L = [`#### \`${c.name}${tp}\` — ${kind}${c.port ? ` (${c.port} port)` : ''}`, ''];
    L.push(`${c.layer} · \`${c.package}\` · \`${c.folder}\`${c.patterns.length ? ' · ' + c.patterns.map((p) => `${p.pattern} (${ROLE(p.role)})`).join(', ') : ''} · Traces: ${c.traces.join(', ')}`, '');
    if (c.summary) L.push(c.summary, '');
    if (c.invariant) L.push(`- **Invariant:** ${c.invariant}`);
    if (c.literals.length) L.push(`- **Literals:** ${c.literals.map((l) => '`' + l + '`').join(', ')}`);
    if (c.attributes.length) L.push(`- **Attributes:** ${c.attributes.map((a) => '`' + attrLine(a).trim().replace(/ : /, ': ') + '`').join(', ')}`);
    if (c.operations.length) L.push(`- **Operations:** ${c.operations.map((o) => '`' + opLine(o, c).trim().replace(/\{static\} /, 'static ').replace(/\{abstract\} /, 'abstract ') + '`').join(', ')}`);
    const rels = c.relations.map((r) => {
      if (r.type === 'bind' || (r.bindings && r.bindings.some((b) => b.parameter !== b.argument))) return `${r.type} \`${r.targetType}\``;
      if (r.type === 'dependency') return `«${r.label}» \`${r.target}\``;
      return `${r.type} \`${r.target}\`${r.multiplicity ? ' [' + r.multiplicity + ']' : ''}${r.role ? ' ' + r.role : ''}`;
    });
    if (rels.length) L.push(`- **Relations:** ${rels.join('; ')}`);
    L.push('');
    return L.join('\n');
  }
  const SECTION_TITLES = {
    'hexablock_engine:generic': 'Generic engine (`hexablock_engine`, `core/`)',
    'hexablock_engine:hexa-lines': 'Hexa Lines (domain)', 'hexablock_engine:hexa-fit': 'Hexa Fit (domain)',
    'hexablock_engine:hexa-sort': 'Hexa Sort (domain)', 'hexablock_engine:hexa-merge': 'Hexa Merge (domain)',
    'hexablock_application:generic': 'Use cases (`hexablock_application`)',
    'hexablock_adapters:generic': 'Interface adapters, generic (`hexablock_adapters`)',
    'hexablock_adapters:hexa-lines': 'Hexa Lines (adapters)', 'hexablock_adapters:hexa-fit': 'Hexa Fit (adapters)',
    'hexablock_adapters:hexa-sort': 'Hexa Sort (adapters)', 'hexablock_adapters:hexa-merge': 'Hexa Merge (adapters)',
    'app:generic': 'Frameworks and drivers (`app`)', 'app:hexa-lines': 'Hexa Lines (app)', 'app:hexa-fit': 'Hexa Fit (app)',
    'app:hexa-sort': 'Hexa Sort (app)', 'app:hexa-merge': 'Hexa Merge (app)',
  };
  function reference() {
    const out = [];
    const keys = [...new Set(classes.map((c) => `${c.package}:${c.scope}`))];
    for (const k of keys) {
      out.push(`### ${SECTION_TITLES[k] || k}`, '');
      for (const folder of [...new Set(classes.filter((c) => `${c.package}:${c.scope}` === k).map((c) => c.folder))]) {
        out.push(`**Folder \`${folder}\`**`, '');
        classes.filter((c) => `${c.package}:${c.scope}` === k && c.folder === folder).forEach((c) => out.push(mdClass(c)));
      }
    }
    return out.join('\n');
  }
  function voTable() {
    const L = ['| Value object | Layer · scope | Invariant (checked when created) | Traces |', '|---|---|---|---|'];
    classes.filter((c) => c.stereotypes.includes('Value Object')).forEach((c) => L.push(`| \`${c.name}\` | ${c.layer} · ${c.scope} | ${mdType(c.invariant || '—')} | ${c.traces.join(', ')} |`));
    return L.join('\n');
  }
  function boundsTable() {
    const L = ['| Class | Type parameter | Bound | Why the bound is needed |', '|---|---|---|---|'];
    classes.forEach((c) => c.typeParameters.filter((p) => p.bound).forEach((p) => L.push(`| \`${c.name}\` | \`${p.name}\` | \`${mdType(p.bound)}\` | ${p.boundReason || '—'} |`)));
    return L.join('\n');
  }
  function paramsTable() {
    const L = ['| Class | Type parameters |', '|---|---|'];
    classes.filter((c) => c.typeParameters.length).forEach((c) => L.push(`| \`${c.name}\` | ${c.typeParameters.map((p) => '`' + p.name + (p.bound ? ' extends ' + mdType(p.bound) : '') + '`').join(', ')} |`));
    return L.join('\n');
  }
  function patternTable() {
    const by = new Map();
    classes.forEach((c) => c.patterns.forEach((p) => { if (!by.has(p.pattern)) by.set(p.pattern, []); by.get(p.pattern).push(`\`${c.name}\` (${ROLE(p.role)})`); }));
    const L = ['| Pattern | Participants (role) |', '|---|---|'];
    for (const [p, xs] of by) L.push(`| ${p} | ${xs.join(', ')} |`);
    return L.join('\n');
  }
  function bindTable() {
    const L = ['| Variant | Bound engine | TCell | TMove | TState |', '|---|---|---|---|---|'];
    classes.forEach((c) => c.relations.filter((r) => r.type === 'bind').forEach((r) => {
      const b = Object.fromEntries(r.bindings.map((x) => [x.parameter, x.argument]));
      L.push(`| ${c.scope} | \`${c.name}\` = \`${r.targetType}\` | \`${b.TCell}\` | \`${b.TMove}\` | \`${b.TState}\` |`);
    }));
    return L.join('\n');
  }
  function splice(text, key, body) {
    const re = new RegExp(`(<!-- BEGIN GENERATED ${key} -->)[\\s\\S]*?(<!-- END GENERATED ${key} -->)`);
    if (!re.test(text)) return text;
    return text.replace(re, `$1\n<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->\n\n${body}\n\n$2`);
  }
  const files = new Map();
  const svgs = new Map();
  const warnings = warningsOf(classes);
  if (domainModel !== undefined) {
    let md = domainModel;
    md = splice(md, 'CLASS-REFERENCE', reference());
    md = splice(md, 'VALUE-OBJECTS', voTable());
    md = splice(md, 'BOUNDS', boundsTable());
    md = splice(md, 'TYPE-PARAMETERS', paramsTable());
    md = splice(md, 'PATTERNS', patternTable());
    md = splice(md, 'BINDS', bindTable());
    files.set('docs/domain-model.md', md);
  }
  let scene = null;
  if (elk) {
    // §4.1: one class diagram with every class.
    scene = await layoutDiagram(classes, elk);
    const subtitle = `Generated from docs/diagrams/class-model.json: ${classes.length} classes, ${scene.edges.length} relations drawn as lines. Do not edit by hand.`;
    const classSvg = renderDiagram(scene, { title: DIAGRAMS.class.title, subtitle });
    svgs.set(DIAGRAMS.class.base, classSvg);
    files.set(`${DIAGRAMS.class.base}.svg`, `${classSvg}\n`);
    files.set(`${DIAGRAMS.class.base}.drawio`, drawioFile([classDiagramPage(scene, { title: DIAGRAMS.class.title })]));
    const drawn = new Set(scene.nodes.map((n) => n.id));
    classes.filter((c) => !drawn.has(c.name)).forEach((c) => errors.push(`${c.name} is missing from the class diagram`));
    // §4.2 and §4.3.
    const figures = [
      ['layers', layersFigure(classes, { title: DIAGRAMS.layers.title }), 'Clean Architecture layers'],
      ['extensibility', extensibilityFigure(classes, { title: DIAGRAMS.extensibility.title }), 'Extensibility'],
    ];
    for (const [key, fig, name] of figures) {
      const svg = renderFigureSvg(fig);
      svgs.set(DIAGRAMS[key].base, svg);
      files.set(`${DIAGRAMS[key].base}.svg`, `${svg}\n`);
      files.set(`${DIAGRAMS[key].base}.drawio`, drawioFile([figurePage(fig, { id: key, name })]));
    }
    if (template !== undefined) files.set('docs/diagrams/class-explorer.html', explorerPage(json, scene, { template, elkSource, modules }));
  }
  return { files, svgs, errors, warnings, scene };
}

/** Operation kinds drawn with UML 2.5.1's «create»: the unnamed and the named constructors. */
const CREATES = new Set(['constructor', 'factory']);

/**
 * The model with the unnamed constructor of every value object, derived from its attributes:
 * one parameter per attribute that is neither static nor derived, in the order of the model.
 * A class may set `constructorVisibility` (for example "package" for a library-private one).
 */
export function withConstructors(json) {
  const classes = json.classes.map((c) => {
    if (!c.stereotypes.includes('Value Object') || c.operations.some((o) => o.kind === 'constructor')) return c;
    const ctor = {
      name: c.name,
      parameters: c.attributes.filter((a) => !a.static && !a.derived).map((a) => ({ name: a.name, type: a.type })),
      returns: c.name,
      visibility: c.constructorVisibility || 'public',
      static: false,
      abstract: false,
      kind: 'constructor',
    };
    return { ...c, operations: [ctor, ...c.operations] };
  });
  return { ...json, classes };
}

/** The scene without the class objects: the positions and routes the explorer draws at once. */
export function compactScene(scene) {
  const r = (n) => Math.round(n * 100) / 100;
  return {
    width: scene.width,
    height: scene.height,
    containers: scene.containers,
    nodes: scene.nodes.map((n) => [n.id, r(n.x), r(n.y)]),
    edges: scene.edges.map((e) => [e.id, e.points.map((p) => [r(p.x), r(p.y)]), e.labels.map((l) => [l.text, r(l.x), r(l.y), l.width, l.height])]),
  };
}

/**
 * The explorer: the template with ELK, the shared modules (uml.mjs, layout.mjs), the model and the
 * precomputed layout inlined, one file that opens offline with a double click.
 */
export function explorerPage(json, scene, { template, elkSource, modules }) {
  // Inside a script element, "</script" would end it early.
  const safe = (s) => s.replace(/<\/(script)/gi, '<\\/$1');
  const data = JSON.stringify({ model: json, scene: compactScene(scene) }).replace(/<\//g, '<\\/');
  const code = modules
    .map((m) => m.replace(/^import [^;]*;$/gm, '').replace(/^export (?=(const|function|async function|let|class) )/gm, ''))
    .join('\n');
  const banner = '<!-- Generated from docs/diagrams/class-model.json by tool/class-model/generate.mjs; do not edit by hand. Includes elkjs 0.12.2 (Eclipse Layout Kernel, EPL-2.0). -->';
  return template
    .replace('<!doctype html>', () => `<!doctype html>\n${banner}`)
    .replace('/*ELK*/', () => safe(elkSource))
    .replace('/*MODULES*/', () => safe(code))
    .replace('/*DATA*/', () => data);
}

// ---------------------------------------------------------------- PNG files

/** The keyword of the PNG text chunk that records the hash of the SVG the image comes from. */
const PNG_KEY = 'hexablock:source-svg-sha256';
const sha256 = (text) => crypto.createHash('sha256').update(text).digest('hex');

const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
function crc32(buf) {
  let c = 0xffffffff;
  for (const b of buf) c = CRC_TABLE[(c ^ b) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

/** A PNG with a tEXt chunk (keyword, text) inserted after its IHDR chunk. */
export function withPngText(png, keyword, text) {
  const data = Buffer.concat([Buffer.from(keyword, 'latin1'), Buffer.from([0]), Buffer.from(text, 'latin1')]);
  const type = Buffer.from('tEXt', 'latin1');
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([type, data])));
  const ihdrEnd = 8 + 4 + 4 + 13 + 4;
  return Buffer.concat([png.subarray(0, ihdrEnd), len, type, data, crc, png.subarray(ihdrEnd)]);
}

/** The text of a PNG's tEXt chunk with the given keyword, or null. */
export function pngText(png, keyword) {
  let at = 8;
  while (at + 8 <= png.length) {
    const len = png.readUInt32BE(at);
    const type = png.toString('latin1', at + 4, at + 8);
    if (type === 'tEXt') {
      const data = png.subarray(at + 8, at + 8 + len);
      const zero = data.indexOf(0);
      if (data.toString('latin1', 0, zero) === keyword) return data.toString('latin1', zero + 1);
    }
    if (type === 'IEND') break;
    at += 12 + len;
  }
  return null;
}

/** Renders an SVG to PNG with resvg at a zoom, recording the SVG's hash in the image. */
export function renderPng(svg, zoom) {
  let Resvg;
  try {
    ({ Resvg } = require('@resvg/resvg-js'));
  } catch {
    throw new Error('Rendering the PNG files needs @resvg/resvg-js: run npm install at the repository root.');
  }
  const png = new Resvg(svg, { fitTo: { mode: 'zoom', value: zoom }, font: { loadSystemFonts: true, defaultFontFamily: 'Arial' } }).render().asPng();
  return withPngText(png, PNG_KEY, sha256(svg));
}

/** The PNG files that are missing or were rendered from another SVG. */
export function pngDifferences(root, svgs) {
  const out = [];
  for (const [base, svg] of svgs) {
    const p = path.join(root, `${base}.png`);
    if (!fs.existsSync(p)) out.push(`${base}.png (missing)`);
    else if (pngText(fs.readFileSync(p), PNG_KEY) !== sha256(svg)) out.push(`${base}.png (rendered from another SVG)`);
  }
  return out;
}

/** Reads the inputs from a repository and generates its derived files. */
export async function generateRepo(root, { model } = {}) {
  const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');
  const json = model || JSON.parse(read('docs/diagrams/class-model.json'));
  const mdPath = path.join(root, 'docs/domain-model.md');
  const ELK = require('./vendor/elk.bundled.js');
  return generate(json, {
    domainModel: fs.existsSync(mdPath) ? fs.readFileSync(mdPath, 'utf8') : undefined,
    template: fs.readFileSync(path.join(HERE, 'explorer-template.html'), 'utf8'),
    elkSource: fs.readFileSync(path.join(HERE, 'vendor/elk.bundled.js'), 'utf8'),
    modules: ['uml.mjs', 'layout.mjs'].map((f) => fs.readFileSync(path.join(HERE, f), 'utf8')),
    elk: new ELK(),
  });
}

/** The generated files whose content differs from the files in the repository. */
export function differences(root, files) {
  const out = [];
  for (const [rel, text] of files) {
    const p = path.join(root, rel);
    if (!fs.existsSync(p)) out.push(`${rel} (missing)`);
    else if (fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n') !== text) out.push(rel);
  }
  return out;
}

async function main() {
  const args = process.argv.slice(2);
  const root = path.resolve(args.includes('--root') ? args[args.indexOf('--root') + 1] : '.');
  const { files, svgs, errors, warnings } = await generateRepo(root);
  const problems = [...errors, ...warnings.map((w) => `[${w.rule}] ${w.cls}: ${w.text}`)];
  if (args.includes('--check')) {
    const diff = [...differences(root, files), ...pngDifferences(root, svgs)];
    if (problems.length) console.error(`Class model errors:\n  ${problems.join('\n  ')}`);
    if (diff.length) console.error(`Generated files out of date; run node tool/class-model/generate.mjs and commit:\n  ${diff.join('\n  ')}`);
    if (problems.length || diff.length) process.exit(1);
    console.log(`Class model OK: ${files.size + svgs.size} generated files match docs/diagrams/class-model.json.`);
    return;
  }
  if (problems.length) {
    console.error(`Class model errors:\n  ${problems.join('\n  ')}`);
    process.exit(1);
  }
  for (const [rel, text] of files) fs.writeFileSync(path.join(root, rel), text);
  let pngs = 0;
  for (const [base, svg] of svgs) {
    // A PNG is rendered again only when its SVG changed: rasterizers differ between machines.
    if (pngDifferences(root, new Map([[base, svg]])).length === 0) continue;
    const key = Object.keys(DIAGRAMS).find((k) => DIAGRAMS[k].base === base);
    fs.writeFileSync(path.join(root, `${base}.png`), renderPng(svg, DIAGRAMS[key].png));
    pngs += 1;
  }
  console.log(`Wrote ${files.size} files and rendered ${pngs} PNG files.`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}
