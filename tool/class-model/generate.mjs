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
 *            the check needs no rasterizer) and every error: a «bind» with the wrong number of
 *            arguments, a class missing from the diagram, a line or a label over a box, a
 *            computed warning (an interface nothing implements, a class without a trace, …) and
 *            every break of the rules of modelViolations (a public attribute, a dependency, an
 *            empty class, …).
 * Writing the PNG files needs the development dependency @resvg/resvg-js (npm install).
 */
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { renderDiagram } from './uml.mjs';
import { layoutDiagram, linesThroughBoxes, linesThroughTitles, labelsOverBoxes } from './layout.mjs';
import { layersFigure, extensibilityFigure, renderFigureSvg } from './figures.mjs';
import { drawioFile, classDiagramPage, figurePage } from './drawio.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(import.meta.url);

/** The three diagrams: base path, title, and the zoom of their PNG (1 = one SVG unit per pixel). */
export const DIAGRAMS = {
  class: { base: 'docs/diagrams/class-diagram', title: 'HexaBlock Suite — class diagram (UML 2.5)', png: 1 },
  layers: { base: 'docs/diagrams/clean-architecture', title: 'HexaBlock Suite — Clean Architecture layers', png: 1.5 },
  extensibility: { base: 'docs/diagrams/extensibility', title: 'HexaBlock Suite — extensibility: one engine, four variants', png: 1.5 },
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
 * The stereotypes that explain why a class holds data and no behavior (decision 17): boundary
 * data (Martin, *Clean Architecture*, ch. 22), the engine's events, Memento's snapshots and errors.
 */
export const DATA_STEREOTYPES = ['DTO', 'Request Model', 'Response Model', 'Event', 'Memento', 'Error'];

/** The boundary types that carry data across a layer boundary (Martin, ch. 22) and the view models that hand it to a screen. */
export const BOUNDARY_STEREOTYPES = ['DTO', 'Request Model', 'Response Model', 'ViewModel'];

/** The Dart core types a model may name without declaring them. */
export const CORE_TYPES = ['int', 'double', 'num', 'bool', 'String', 'DateTime', 'Duration', 'List', 'Set', 'Map', 'Iterable', 'Future', 'Stream', 'Object', 'Uri', 'void', 'Function'];

const LAYER_ORDER = { domain: 0, application: 1, adapters: 2, frameworks: 3 };
/** One package per layer (ADR-0003). */
const LAYER_OF_PACKAGE = { hexablock_engine: 'domain', hexablock_application: 'application', hexablock_adapters: 'adapters', app: 'frameworks' };
const RELATION_TYPES = ['generalization', 'realization', 'association', 'aggregation', 'composition', 'bind'];
const LINE_TYPES = ['association', 'aggregation', 'composition'];
const isConstructor = (o) => o.kind === 'constructor' || o.kind === 'factory';
/** The identifiers a type names: `Map<Coordinate, List<int>>` → Map, Coordinate, List, int. */
const typeNames = (t) => String(t || '').match(/[A-Za-z_][A-Za-z0-9_]*/g) || [];
/** A type variable: T alone, or T followed by a capital (TCell, TState). */
const isTypeVariable = (n) => /^T([A-Z][A-Za-z0-9]*)?$/.test(n);
const recordBase = (name) => name.split('<')[0];
const recordParams = (name) => (name.includes('<') ? typeArgs(name) : []);

/**
 * Every break of the notation and design rules that a program can see. Returns
 * [{ rule, cls, text }]; an empty list means the model follows them. The rules come from
 * decision 20 of the diagram corrections of 2026-12-01 and from Eduard's decisions of
 * 2026-12-02 on the model audit (D-1 to D-8), each named in a comment below. Design errors a
 * program cannot see (a pattern claimed without its structure, a use case that does too much,
 * a name) are left to the reviews.
 */
export function modelViolations(json) {
  const out = [];
  const add = (rule, cls, text) => out.push({ rule, cls, text });
  const classes = json.classes;
  const records = json.records || [];
  const byName = new Map(classes.map((c) => [c.name, c]));
  const recordByBase = new Map(records.map((r) => [recordBase(r.name), r]));
  const externals = new Set((json.externalTypes || []).map((e) => e.name));
  const known = (n) => byName.has(n) || recordByBase.has(n) || externals.has(n) || CORE_TYPES.includes(n);
  const incoming = new Map();
  for (const c of classes) for (const r of c.relations) incoming.set(r.target, (incoming.get(r.target) || 0) + 1);
  const subclassed = new Set();
  for (const c of classes) for (const r of c.relations) if (r.type === 'generalization') subclassed.add(r.target);
  const isError = (c) => c && c.stereotypes.includes('Error');

  // Every type a class writes: attributes, parameters, return types, relation targets.
  const opTypes = (o) => [...o.parameters.map((p) => p.type), o.kind === 'constructor' ? '' : o.returns || ''];
  const typesOf = (c) => [
    ...c.attributes.map((a) => a.type),
    ...c.operations.flatMap(opTypes),
    ...c.relations.map((r) => r.targetType || ''),
  ];
  // The class names a type mentions, through named records too (a record is a type, not a class).
  const classesIn = (t, seen = new Set()) => typeNames(t).flatMap((n) => {
    if (byName.has(n)) return [n];
    const rec = recordByBase.get(n);
    if (!rec || seen.has(n)) return [];
    seen.add(n);
    return classesIn(rec.fields, seen);
  });
  // Who names a class as a type: other classes and the named records. D-1 (c): a type seen
  // only in a signature gets no line, so being named there is not being isolated.
  const namedBy = new Map();
  const nameIn = (who, t) => typeNames(t).forEach((n) => { if (!namedBy.has(n)) namedBy.set(n, new Set()); namedBy.get(n).add(who); });
  for (const c of classes) for (const t of typesOf(c)) nameIn(c.name, t);
  for (const r of records) nameIn(r.name, r.fields);
  const namedByOthers = (c) => [...(namedBy.get(c.name) || [])].some((w) => w !== c.name);
  const raised = new Set();
  for (const c of classes) for (const o of c.operations) (o.exceptions || []).forEach((e) => raised.add(e));

  const ops = (c) => c.operations.filter((o) => !isConstructor(o));
  const parentsOf = (c) => c.relations.filter((r) => r.type === 'generalization' || r.type === 'realization').map((r) => byName.get(r.target)).filter(Boolean);
  const inherited = (c, seen = new Set()) => {
    if (seen.has(c.name)) return [];
    seen.add(c.name);
    return [...ops(c), ...parentsOf(c).flatMap((p) => inherited(p, seen))];
  };
  const signature = (o) => `${o.parameters.map((p) => p.type).join(', ')} → ${o.returns}`;

  for (const c of [...classes, ...records]) {
    const layer = LAYER_OF_PACKAGE[c.package];
    if (layer && layer !== c.layer) add('layer-of-package', c.name, `is in the package ${c.package}, which is the layer ${layer}, not ${c.layer}`);
  }
  for (const c of classes) {
    // Decisions 1, 2: every attribute private, no {readOnly}, no derived attribute.
    for (const a of c.attributes) {
      if (a.visibility !== 'private') add('public-attribute', c.name, `attribute ${a.name} is ${a.visibility}, not private`);
      if ('readOnly' in a) add('read-only', c.name, `attribute ${a.name} carries readOnly`);
      if (a.derived || a.name.startsWith('/')) add('derived-attribute', c.name, `attribute ${a.name} is derived; make it a query`);
    }
    // Decision 14: no ? and no [0..1].
    for (const t of typesOf(c)) if (t.includes('?')) add('optional-type', c.name, `type ${t} carries ?`);
    for (const r of c.relations) if ((r.multiplicity || '').includes('0..1')) add('optional-type', c.name, `relation to ${r.target} has multiplicity 0..1`);
    // AM-11: a group of values in a signature is a named record (the records list), never written inline.
    for (const t of typesOf(c)) if (t.includes('({')) add('inline-record', c.name, `type ${t} writes a record inline; name it in records`);
    // Decision 18: interfaces only have operations, so they draw no association either (an association end is an attribute, Larman 7.4).
    if (c.kind === 'interface' && c.attributes.length) add('interface-attribute', c.name, `interface with attributes: ${c.attributes.map((a) => a.name).join(', ')}`);
    if (c.kind === 'interface') for (const r of c.relations) if (LINE_TYPES.includes(r.type)) add('interface-association', c.name, `${r.type} to ${r.target}: an interface shows its types in its operations`);
    // AM-18: an interface is named I + a capital, like the assignment's (IGameRules, IPieceSource).
    if (c.kind === 'interface' && !/^I[A-Z]/.test(c.name)) add('interface-name', c.name, 'an interface name starts with I and a capital letter');
    // Decision 13: no dependency; and every relation is a known kind to a known class.
    for (const r of c.relations) {
      if (r.type === 'dependency') add('dependency', c.name, `dependency to ${r.target}; draw it as an association`);
      else if (!RELATION_TYPES.includes(r.type)) add('relation-type', c.name, `unknown relation type ${r.type}`);
      const t = byName.get(r.target);
      if (!t) add('unknown-target', c.name, `relation to ${r.target}, which is not a class of the model`);
      else {
        if (LAYER_ORDER[c.layer] < LAYER_ORDER[t.layer]) add('outward-relation', c.name, `${c.layer} → ${t.layer}: ${r.type} to ${t.name}`);
        // D-1: an exception is declared on the operation that raises it, never drawn as a line.
        if (isError(t)) add('relation-to-error', c.name, `${r.type} to ${t.name}; declare {exception ${t.name}} on the operation instead`);
        // Larman 7.4: an enum is a data type, shown as the type of an attribute, not as a line.
        if (t.kind === 'enum' && LINE_TYPES.includes(r.type)) add('relation-to-enum', c.name, `${r.type} to the enum ${t.name}; show it as an attribute type`);
      }
    }
    // D-1: {exception X} names an error class of the model.
    for (const o of c.operations) for (const e of o.exceptions || []) if (!isError(byName.get(e))) add('exception-target', c.name, `${o.name} raises ${e}, which is not an «Error» class`);
    // Decision 7 and D-6: no empty class. The only exemption is a class bound with «bind» and
    // nothing else, which shows the constructor of the bound type (a Dart typedef).
    const onlyBinds = c.relations.length === 1 && c.relations[0].type === 'bind' && c.operations.some((o) => o.kind === 'constructor');
    if (c.kind === 'enum' ? !c.literals.length : !c.attributes.length && !ops(c).length && !onlyBinds) add('empty-class', c.name, 'class without attributes or operations (a constructor alone does not count)');
    // Decision 17: data without behavior carries the stereotype that explains it.
    const attrNames = new Set(c.attributes.map((a) => a.name));
    const reader = (o) => o.kind !== 'command' && !o.parameters.length && attrNames.has(o.name);
    if (c.kind !== 'interface' && c.kind !== 'enum' && c.attributes.length && ops(c).every(reader) && !c.stereotypes.some((s) => DATA_STEREOTYPES.includes(s))) {
      add('data-only', c.name, `only data: give it its behavior, make it a record, or mark it ${DATA_STEREOTYPES.join(', ')}`);
    }
    // AM-47: only the originator reads a snapshot, through package (~) queries.
    if (c.stereotypes.includes('Memento')) for (const o of ops(c)) if (o.visibility !== 'package') add('memento-query', c.name, `${o.name} is ${o.visibility}; a memento answers only its originator (~)`);
    // Decision 17: a Command executes and undoes.
    const isCommand = /Command$/.test(c.name) || c.stereotypes.includes('Command') || c.patterns.some((p) => p.pattern === 'Command');
    if (isCommand && c.kind !== 'interface') {
      const names = new Set(inherited(c).map((o) => o.name));
      if (!names.has('execute') || !names.has('undo')) add('command-without-execute-or-undo', c.name, 'a Command needs execute and undo');
    }
    // Decision 15: no «create»; decision 6: every operation has a return type, and a constructor none (AM-07).
    if (c.stereotypes.some((s) => /create/i.test(s)) || c.relations.some((r) => /create/i.test(r.label || '') && r.type === 'dependency') || c.operations.some((o) => /«create»/.test(o.name))) {
      add('create', c.name, '«create» is not used; a constructor is an operation named like the class');
    }
    for (const o of ops(c)) if (!o.returns || !String(o.returns).trim()) add('no-return-type', c.name, `operation ${o.name} has no return type`);
    for (const o of c.operations) if (o.kind === 'constructor' && o.returns) add('constructor-return-type', c.name, `constructor ${o.name} has the return type ${o.returns}`);
    // Decision 16: no mechanical getX/setX.
    for (const o of c.operations) if (/^(get|set)[A-Z]/.test(o.name)) add('mechanical-accessor', c.name, `operation ${o.name}: name the query after what the reader needs`);
    // Decision 19 and C-32: no «Entity», no «Value Object».
    for (const s of c.stereotypes) if (s === 'Entity' || s === 'Value Object') add('stereotype', c.name, `stereotype «${s}» is not used`);
    // C-32: a class that names an invariant checks it when the object is created, and raises.
    if (c.invariant && !c.operations.some((o) => (o.exceptions || []).length)) add('invariant-without-exception', c.name, 'the class states an invariant but no operation declares the exception it raises');
    // A type parameter no member uses; an abstract class nothing extends; a class without relations.
    const used = typesOf(c).join(' ') + ' ' + c.typeParameters.map((p) => p.bound || '').join(' ');
    for (const p of c.typeParameters) if (!new RegExp(`\\b${p.name}\\b`).test(used)) add('unused-type-parameter', c.name, `type parameter ${p.name} is not used`);
    if ((c.kind === 'abstract' || c.kind === 'sealed') && !subclassed.has(c.name)) add('abstract-without-subclass', c.name, 'abstract class that no class extends');
    // An error is reached through {exception}; any other class through the signatures that name it (D-1, Larman 7.4).
    const reachedOtherwise = (isError(c) && raised.has(c.name)) || namedByOthers(c);
    if (!c.relations.length && !incoming.get(c.name) && !reachedOtherwise) add('no-relations', c.name, 'class without relations');
    // AM-13 and the type names: every type is a class, a record, a Dart core type, a listed external type or a declared type variable.
    const classVars = new Set(c.typeParameters.map((p) => p.name));
    const checkType = (t, vars, where) => {
      // A lowercase name that is not a core type is a record field name, not a type.
      for (const n of typeNames(t).filter((x) => /^[A-Z]/.test(x) || CORE_TYPES.includes(x))) {
        if (isTypeVariable(n) && !known(n)) {
          if (!vars.has(n)) add('undeclared-type-variable', c.name, `${where} uses ${n}, which neither the class nor the operation declares`);
        } else if (!known(n)) add('unknown-type', c.name, `${where} names ${n}, which is not a class, record, core or external type`);
      }
    };
    for (const a of c.attributes) checkType(a.type, classVars, `attribute ${a.name}`);
    for (const o of c.operations) {
      const vars = new Set([...classVars, ...(o.typeParameters || [])]);
      for (const t of opTypes(o)) checkType(t, vars, `operation ${o.name}`);
    }
    for (const r of c.relations) checkType(r.targetType || '', classVars, `relation to ${r.target}`);
    // AM-56: the data that crosses a boundary outward holds no domain class, except an enum (a data type).
    if (c.stereotypes.some((s) => BOUNDARY_STEREOTYPES.includes(s))) {
      const crossing = [...c.attributes.map((a) => a.type), ...ops(c).flatMap(opTypes)];
      const domain = new Set(crossing.flatMap((t) => classesIn(t)).filter((n) => byName.get(n).layer === 'domain' && byName.get(n).kind !== 'enum'));
      for (const n of domain) add('boundary-domain-type', c.name, `boundary data holds the domain class ${n}; give it primitives, enums or other boundary data`);
    }
    // AM-15: an interface that a class of an outer layer implements is a port.
    if (c.kind === 'interface' && !c.port) {
      const outer = classes.filter((k) => k.relations.some((r) => r.type === 'realization' && r.target === c.name) && LAYER_ORDER[k.layer] > LAYER_ORDER[c.layer]);
      if (outer.length) add('unmarked-port', c.name, `${outer.map((k) => k.name).join(', ')} implement it from an outer layer; mark it as a port`);
    }
    // AM-12: a concrete class shows every abstract operation it implements.
    if (c.kind === 'class' && !onlyBinds) {
      const provided = new Set();
      const required = new Map();
      const walk = (k, seen) => {
        if (seen.has(k.name)) return;
        seen.add(k.name);
        const concrete = k.kind === 'class';
        for (const o of ops(k)) {
          const abstract = k.kind === 'interface' || o.abstract;
          if (abstract && !required.has(o.name)) required.set(o.name, k.name);
          if (!abstract && (k === c || concrete || k.kind === 'abstract' || k.kind === 'sealed')) provided.add(o.name);
        }
        parentsOf(k).forEach((p) => walk(p, seen));
      };
      walk(c, new Set());
      for (const [name, from] of required) if (!provided.has(name)) add('unimplemented-operation', c.name, `does not show ${name}, which ${from} declares`);
    }
    // D-5: one class per use case. The input port I<Name>UseCase has one operation, execute; the
    // class <Name>UseCase («Use Case») implements that port and offers execute with the same signature.
    if (c.kind === 'interface' && c.port === 'input') {
      if (!/^I[A-Z]\w*UseCase$/.test(c.name)) add('use-case-port', c.name, 'an input port is named I<Name>UseCase');
      if (ops(c).length !== 1 || ops(c)[0].name !== 'execute') add('use-case-port', c.name, 'an input port has exactly one operation, execute');
      const impl = classes.filter((k) => k.kind === 'class' && k.relations.some((r) => r.type === 'realization' && r.target === c.name));
      if (impl.length !== 1) add('use-case-port', c.name, `implemented by ${impl.length} classes, not exactly one use case`);
    }
    if (c.kind === 'class' && (/UseCase$/.test(c.name) || c.stereotypes.includes('Use Case'))) {
      const port = byName.get(`I${c.name}`);
      const realizes = c.relations.filter((r) => r.type === 'realization');
      const pub = ops(c).filter((o) => o.visibility === 'public');
      if (!c.stereotypes.includes('Use Case') || !/UseCase$/.test(c.name)) add('use-case-class', c.name, 'a use case class is named <Name>UseCase and carries «Use Case»');
      if (!port || port.port !== 'input' || realizes.length !== 1 || realizes[0].target !== port.name) add('use-case-class', c.name, `implements exactly its input port I${c.name}`);
      if (pub.length !== 1 || pub[0].name !== 'execute') add('use-case-class', c.name, `offers only execute, not ${pub.map((o) => o.name).join(', ')}`);
      else if (port && ops(port)[0] && signature(pub[0]) !== signature(ops(port)[0])) add('use-case-class', c.name, `execute ${signature(pub[0])} differs from its port's ${signature(ops(port)[0])}`);
    }
  }
  for (const r of records) {
    if (r.fields.includes('?')) add('optional-type', r.name, `record field type ${r.fields} carries ?`);
    const vars = new Set(recordParams(r.name));
    for (const n of typeNames(r.fields).filter((x) => /^[A-Z]/.test(x) || CORE_TYPES.includes(x))) {
      if (vars.has(n)) continue;
      if (!known(n)) add(isTypeVariable(n) ? 'undeclared-type-variable' : 'unknown-type', r.name, `record field names ${n}`);
    }
  }
  return out;
}

/**
 * Generates every derived text file from a parsed class model.
 * Returns { files: Map<path relative to the repository, text>, svgs: Map<base path, svg>,
 * errors, warnings, scene }. Without `elk` the diagrams are not generated (the Markdown still is).
 */
export async function generate(json, { domainModel, template, elkSource, modules, elk } = {}) {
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
  const violations = modelViolations(json);
  // A broken model cannot be drawn; report what is wrong instead of generating half of it.
  const undrawable = violations.filter((v) => ['dependency', 'relation-type'].includes(v.rule));
  if (errors.length || undrawable.length) {
    return { files: new Map(), svgs: new Map(), errors: [...errors, ...violations.map((v) => `[${v.rule}] ${v.cls}: ${v.text}`)], warnings: [] };
  }

  // ---------------------------------------------------------------- warnings (same rules as the explorer)
  const SPANISH = /(tablero|celda|pieza|ficha|jugada|movimiento|partida|juego|nivel|puntaje|puntuacion|estrella|color(es)?$|pila|bandeja|linea|ficha|reloj|semilla|estado|evento|regla|fabrica|constructor$|usuario|progreso|tiempo|deshacer|rehacer|pausa|ganad|perdid|[áéíóúñ])/i;
  function warningsOf(cs) {
    const out = [];
    const realized = new Set();
    for (const c of cs) for (const r of c.relations) if (r.type === 'realization' || (r.type === 'generalization' && c.kind === 'interface')) realized.add(r.target);
    const scopesWithBind = new Set(cs.filter((c) => c.relations.some((r) => r.type === 'bind')).map((c) => c.scope));
    for (const c of cs) {
      if (!c.traces.length) out.push({ rule: 'no-trace', cls: c.name, text: 'class without a requirement or rule' });
      if (c.kind === 'interface' && !realized.has(c.name)) out.push({ rule: 'interface-unrealized', cls: c.name, text: 'interface without implementation' });
      const words = [c.name, ...c.attributes.map((a) => a.name), ...c.operations.map((o) => o.name)];
      const es = words.filter((w) => SPANISH.test(w) && !/^(color|ColorId|ColorStack|ColorToken|constructor)$/i.test(w) && !/Color/.test(w));
      if (es.length) out.push({ rule: 'spanish-name', cls: c.name, text: `Spanish-looking name: ${es.join(', ')}` });
    }
    for (const s of new Set(cs.map((c) => c.scope))) if (s !== 'generic' && !scopesWithBind.has(s)) out.push({ rule: 'variant-without-bind', cls: s, text: `variant ${s} has no «bind»` });
    return out;
  }

  // ---------------------------------------------------------------- member text (Markdown)
  const ROLE = (r) => (r || '').replace(/([a-z])([A-Z])/g, '$1 $2').toLowerCase();
  /** An operation's own type parameters (AM-13) and the exceptions it declares (D-1, Larman 7.6). */
  const opTypeParams = (o) => (o.typeParameters && o.typeParameters.length ? `<${o.typeParameters.join(', ')}>` : '');
  const opExceptions = (o) => (o.exceptions && o.exceptions.length ? ` {exception ${o.exceptions.join(', ')}}` : '');
  function attrLine(a) {
    return `  ${a.static ? '{static} ' : ''}${{ public: '+', private: '-', protected: '#', package: '~' }[a.visibility]}${a.name} : ${a.type}`;
  }
  function opLine(o, c) {
    const abs = o.abstract && c.kind !== 'interface' ? '{abstract} ' : '';
    const ps = o.parameters.map((p) => `${p.name} : ${p.type}`).join(', ');
    // A constructor has no return type; every other operation shows it, void included (decision 6).
    const ret = o.kind === 'constructor' ? '' : ` : ${o.returns}`;
    return `  ${o.static ? '{static} ' : ''}${abs}${{ public: '+', private: '-', protected: '#', package: '~' }[o.visibility]}${o.name}${opTypeParams(o)}(${ps})${ret}${opExceptions(o)}`;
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
      return `${r.type} \`${r.target}\`${r.multiplicity ? ' [' + r.multiplicity + ']' : ''}${r.role ? ' ' + r.role : ''}${r.label ? ' (' + r.label + ')' : ''}`;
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
  function externalTable() {
    const L = ['| Type | From | Used by |', '|---|---|---|'];
    (json.externalTypes || []).forEach((e) => L.push(`| \`${e.name}\` | ${mdType(e.from)} | ${mdType(e.usedBy || '')} |`));
    return L.join('\n');
  }
  function recordsTable() {
    const L = ['| Record | Fields | Layer · folder | Checked by | What it is | Traces |', '|---|---|---|---|---|---|'];
    (json.records || []).forEach((r) => L.push(`| \`${r.name}\` | \`${mdType(r.fields)}\` | ${r.layer} · \`${r.folder}\` | ${mdType(r.checkedBy)} | ${mdType(r.summary)} | ${r.traces.join(', ')} |`));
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
  for (const v of violations) errors.push(`[${v.rule}] ${v.cls}: ${v.text}`);
  if (domainModel !== undefined) {
    let md = domainModel;
    md = splice(md, 'CLASS-REFERENCE', reference());
    md = splice(md, 'RECORDS', recordsTable());
    md = splice(md, 'EXTERNAL-TYPES', externalTable());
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
    for (const h of linesThroughBoxes(scene)) errors.push(`class diagram: the line ${h.edge} crosses the box of ${h.node}`);
    for (const h of linesThroughTitles(scene)) errors.push(`class diagram: the line ${h.edge} crosses the title ${h.title}`);
    for (const h of labelsOverBoxes(scene)) errors.push(`class diagram: the label "${h.text}" of ${h.edge} covers the box of ${h.node}`);
    // §4.2 and §4.3.
    const figures = [
      ['layers', layersFigure(classes, { title: DIAGRAMS.layers.title }), 'Clean Architecture layers'],
      ['extensibility', extensibilityFigure(classes, { title: DIAGRAMS.extensibility.title }), 'Extensibility'],
    ];
    for (const [key, fig, name] of figures) {
      errors.push(...fig.errors);
      const svg = renderFigureSvg(fig);
      svgs.set(DIAGRAMS[key].base, svg);
      files.set(`${DIAGRAMS[key].base}.svg`, `${svg}\n`);
      files.set(`${DIAGRAMS[key].base}.drawio`, drawioFile([figurePage(fig, { id: key, name })]));
    }
    if (template !== undefined) files.set('docs/diagrams/class-explorer.html', explorerPage(json, scene, { template, elkSource, modules }));
  }
  return { files, svgs, errors, warnings, scene };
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
