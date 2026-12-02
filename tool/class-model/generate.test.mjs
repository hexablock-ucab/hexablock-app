// Tests of the class-model generator and its diagrams. Run: node --test "tool/**/*.test.mjs"
// Most tests use a small fixture model, so they do not break when the real model changes; one
// test checks the real model against the committed files.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { generate, generateRepo, differences, pngDifferences, typeArgs, withPngText, pngText, explorerPage } from './generate.mjs';
import { measureClass, renderClass, renderDiagram } from './uml.mjs';
import { layoutDiagram, drawnRelations, assignTracks } from './layout.mjs';
import { extensionPoints, layersFigure, extensibilityFigure, renderFigureSvg } from './figures.mjs';
import { drawioFile, classDiagramPage } from './drawio.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '../..');
const require = createRequire(import.meta.url);
const ELK = require('./vendor/elk.bundled.js');
const loadModel = () => JSON.parse(fs.readFileSync(path.join(ROOT, 'docs/diagrams/class-model.json'), 'utf8'));

/** A class of the fixture model with the fields the schema requires. */
function cls(name, layer, extra = {}) {
  return {
    name, kind: 'class', stereotypes: [], layer, port: null, package: `pkg_${layer}`, folder: 'core', scope: 'generic',
    typeParameters: [], attributes: [], operations: [], literals: [], relations: [], patterns: [], traces: ['C-11'], ...extra,
  };
}
const rel = (type, target, extra = {}) => ({ type, target, targetType: target, label: null, multiplicity: null, role: null, bindings: [], ...extra });

/** Four layers, one variant, a port, an adapter and a template class: every case the layout handles. */
function fixture() {
  return [
    cls('IRules', 'domain', { kind: 'interface', stereotypes: ['interface'], typeParameters: [{ name: 'TCell', bound: 'IMergeable<TCell>' }], operations: [{ name: 'apply', parameters: [{ name: 'cell', type: 'TCell' }], returns: 'bool', visibility: 'public', static: false, abstract: true, kind: 'query' }] }),
    cls('IMergeable', 'domain', { kind: 'interface', stereotypes: ['interface'], typeParameters: [{ name: 'T', bound: null }] }),
    cls('Board', 'domain', {
      attributes: [{ name: 'size', type: 'int', visibility: 'public', readOnly: true, static: false, derived: false }],
      operations: [
        { name: 'Board', parameters: [{ name: 'size', type: 'int' }], returns: 'Board', visibility: 'public', static: false, abstract: false, kind: 'constructor' },
        { name: 'empty', parameters: [], returns: 'Board', visibility: 'public', static: true, abstract: false, kind: 'factory' },
      ],
      patterns: [{ pattern: 'Builder', role: 'product' }],
    }),
    cls('Tile', 'domain', { scope: 'hexa-test', folder: 'variants/test', relations: [rel('realization', 'IMergeable', { targetType: 'IMergeable<Tile>', bindings: [{ parameter: 'T', argument: 'Tile' }] })] }),
    cls('TestRules', 'domain', {
      scope: 'hexa-test', folder: 'variants/test',
      attributes: [{ name: 'board', type: 'Board', visibility: 'private', readOnly: true, static: false, derived: false }],
      relations: [rel('realization', 'IRules', { targetType: 'IRules<Tile>', bindings: [{ parameter: 'TCell', argument: 'Tile' }] }), rel('association', 'Board', { role: 'board', multiplicity: '1' }), rel('association', 'Tile', { role: 'tiles', multiplicity: '0..*' })],
    }),
    cls('IStore', 'application', { kind: 'interface', stereotypes: ['interface'], port: 'output', folder: 'ports/output' }),
    cls('PlayService', 'application', { stereotypes: ['Use Case'], relations: [rel('dependency', 'IStore', { label: 'use' }), rel('association', 'Board', { role: 'unlisted', multiplicity: '1' })] }),
    cls('SqlStore', 'adapters', { stereotypes: ['Adapter'], relations: [rel('realization', 'IStore'), rel('dependency', 'Board', { label: 'use' })] }),
    cls('Screen', 'frameworks', { relations: [rel('dependency', 'PlayService', { label: 'use' })] }),
  ];
}

test('should_match_every_committed_file_when_generated_from_class_model_json', async () => {
  const { files, svgs, errors, warnings } = await generateRepo(ROOT);

  const diff = [...differences(ROOT, files), ...pngDifferences(ROOT, svgs)];

  assert.deepEqual(errors, []);
  assert.deepEqual(warnings, []);
  assert.deepEqual(diff, [], `run node tool/class-model/generate.mjs and commit: ${diff.join(', ')}`);
});

test('should_report_the_class_diagram_as_different_when_the_json_changes', async () => {
  const model = loadModel();
  const withOperation = model.classes.find((c) => c.operations.length);
  withOperation.operations[0].name = 'renamedForTheTest';

  const { files, svgs } = await generateRepo(ROOT, { model });
  const diff = [...differences(ROOT, files), ...pngDifferences(ROOT, svgs)];

  assert.ok(diff.includes('docs/diagrams/class-diagram.svg'), `differences: ${diff.join(', ')}`);
  assert.ok(diff.includes('docs/diagrams/class-diagram.drawio'), `differences: ${diff.join(', ')}`);
  assert.ok(diff.some((d) => d.startsWith('docs/diagrams/class-diagram.png')), `differences: ${diff.join(', ')}`);
});

test('should_report_an_error_when_a_relation_targets_an_unknown_class', async () => {
  const model = loadModel();
  model.classes[0].relations.push({ type: 'association', target: 'NoSuchClass', targetType: 'NoSuchClass' });

  const { errors } = await generate(model, {});

  assert.ok(errors.some((e) => e.includes('unknown relation target NoSuchClass')), errors.join('\n'));
});

test('should_draw_every_constructor_with_create_when_the_class_declares_it', () => {
  const board = fixture().find((c) => c.name === 'Board');

  const svg = renderClass(board, measureClass(board), 0, 0);

  assert.match(svg, />\+ «create» Board\(size : int\)</);
  assert.match(svg, /text-decoration="underline">\+ «create» empty\(\) : Board</);
  assert.match(svg, />\+ size : int \{readOnly\}</);
});

test('should_write_the_uml_bound_in_the_template_box_when_a_type_parameter_has_one', () => {
  const rules = fixture().find((c) => c.name === 'IRules');

  const svg = renderClass(rules, measureClass(rules), 0, 0);

  assert.match(svg, /stroke-dasharray="4 2"/);
  assert.match(svg, />TCell &gt; IMergeable&lt;TCell&gt;</);
  assert.match(svg, />«interface»</);
});

test('should_attach_a_note_with_the_pattern_when_the_class_takes_part_in_one', () => {
  const board = fixture().find((c) => c.name === 'Board');

  const svg = renderClass(board, measureClass(board), 0, 0);

  assert.match(svg, /class="note"/);
  assert.match(svg, />Builder: product</);
});

test('should_draw_a_cross_block_association_as_an_attribute_when_the_box_lists_it', () => {
  const ids = drawnRelations(fixture()).map((e) => `${e.source}->${e.target}:${e.rel.type}`);

  assert.ok(!ids.includes('TestRules->Board:association'), 'listed as the attribute board');
  assert.ok(ids.includes('TestRules->Tile:association'), 'same block: drawn as a line');
  assert.ok(ids.includes('PlayService->Board:association'), 'not listed as an attribute: drawn as a line');
  assert.ok(ids.includes('TestRules->IRules:realization'));
});

test('should_point_every_line_between_bands_up_and_end_on_its_boxes_when_laid_out', async () => {
  const classes = fixture();

  const scene = await layoutDiagram(classes, new ELK());

  const node = new Map(scene.nodes.map((n) => [n.id, n]));
  const band = (id) => ['domain', 'application', 'adapters', 'frameworks'].indexOf(node.get(id).cls.layer);
  assert.equal(scene.nodes.length, classes.length);
  for (const e of scene.edges) {
    const first = e.points[0];
    const last = e.points[e.points.length - 1];
    if (band(e.source) > band(e.target)) assert.ok(last.y < first.y, `${e.id} points up`);
    for (const [id, p] of [[e.source, first], [e.target, last]]) {
      const n = node.get(id);
      const b = { x: n.x + n.m.box.x, y: n.y + n.m.box.y, w: n.m.box.width, h: n.m.box.height };
      const onTopOrBottom = Math.abs(p.y - b.y) < 0.5 || Math.abs(p.y - b.y - b.h) < 0.5;
      const onBorder = onTopOrBottom ? p.x >= b.x - 0.5 && p.x <= b.x + b.w + 0.5 : Math.abs(p.x - b.x) < 0.5 || Math.abs(p.x - b.x - b.w) < 0.5;
      assert.ok(onBorder, `${e.id} ends on the box of ${id}`);
    }
    for (let i = 1; i < e.points.length; i++) {
      const a = e.points[i - 1];
      const b = e.points[i];
      assert.ok(Math.abs(a.x - b.x) < 0.01 || Math.abs(a.y - b.y) < 0.01, `${e.id} is orthogonal`);
    }
  }
});

test('should_give_lines_crossing_free_tracks_when_both_ends_keep_the_same_order', () => {
  const nets = [
    { n: 'a', x1: 0, x2: 100, up: true },
    { n: 'b', x1: 50, x2: 150, up: true },
    { n: 'c', x1: 400, x2: 300, up: true },
    { n: 'd', x1: 450, x2: 350, up: true },
  ];

  const tracks = new Map(assignTracks(nets).map((t) => [t.n, t.track]));

  assert.ok(tracks.get('a') < tracks.get('b'), 'moving right: the one starting further left runs higher');
  assert.ok(tracks.get('d') < tracks.get('c'), 'moving left: the one starting further right runs higher');
});

test('should_list_the_extension_points_when_a_variant_realizes_a_generic_class', () => {
  const points = extensionPoints(fixture()).map((p) => `${p.cls.name}:${p.implementations.map((i) => i.name).join(',')}`);

  assert.deepEqual(points.sort(), ['IMergeable:Tile', 'IRules:TestRules']);
});

test('should_draw_the_rings_ports_and_tests_when_building_the_layers_diagram', () => {
  const svg = renderFigureSvg(layersFigure(fixture()));

  assert.equal((svg.match(/<circle /g) || []).length, 5);
  assert.match(svg, />► IStore</);
  assert.match(svg, />SqlStore</);
  assert.match(svg, />Tests</);
});

test('should_put_the_variant_and_a_fifth_variant_around_the_engine_when_building_the_extensibility_diagram', () => {
  const svg = renderFigureSvg(extensibilityFigure(fixture()));

  assert.match(svg, />Hexa Test</);
  assert.match(svg, />TestRules → IRules</);
  assert.match(svg, />A fifth variant: new classes only</);
});

test('should_write_one_cell_per_class_and_line_when_exporting_to_drawio', async () => {
  const scene = await layoutDiagram(fixture(), new ELK());

  const xml = drawioFile([classDiagramPage(scene, { title: 'Fixture' })]);

  for (const c of fixture()) assert.ok(xml.includes(`id="class:${c.name}"`), c.name);
  for (const e of scene.edges) assert.ok(xml.includes(`id="rel:${e.id}"`), e.id);
  const opened = (xml.match(/<mxCell /g) || []).length;
  const closed = (xml.match(/<\/mxCell>/g) || []).length + (xml.match(/<mxCell [^>]*\/>/g) || []).length;
  assert.equal(opened, closed);
});

test('should_inline_elk_the_modules_and_the_layout_when_building_the_explorer', async () => {
  const classes = fixture();
  const scene = await layoutDiagram(classes, new ELK());
  const template = fs.readFileSync(path.join(HERE, 'explorer-template.html'), 'utf8');
  const modules = ['uml.mjs', 'layout.mjs'].map((f) => fs.readFileSync(path.join(HERE, f), 'utf8'));

  const page = explorerPage({ classes }, scene, { template, elkSource: '/* elk */', modules });

  assert.ok(!/\/\*(ELK|MODULES|DATA)\*\//.test(page), 'every placeholder is filled');
  assert.ok(!/^(import|export) /m.test(page), 'the modules run as a classic script');
  assert.match(page, /function renderDiagram\(/);
  assert.match(page, /async function layoutDiagram\(/);
  assert.ok(page.includes('"TestRules"'));
});

test('should_read_back_the_svg_hash_when_it_is_written_into_a_png', () => {
  const chunk = (type, data) => {
    const len = Buffer.alloc(4);
    len.writeUInt32BE(data.length);
    return Buffer.concat([len, Buffer.from(type, 'latin1'), data, Buffer.alloc(4)]);
  };
  const png = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk('IHDR', Buffer.alloc(13)), chunk('IEND', Buffer.alloc(0))]);

  const tagged = withPngText(png, 'hexablock:test', 'abc123');

  assert.equal(pngText(tagged, 'hexablock:test'), 'abc123');
  assert.equal(pngText(png, 'hexablock:test'), null);
});

test('should_split_nested_type_arguments_when_reading_a_bound_type', () => {
  const args = typeArgs('IGameRules<ColorId, Map<Coordinate, int>, LinesState>');

  assert.deepEqual(args, ['ColorId', 'Map<Coordinate, int>', 'LinesState']);
});

test('should_include_the_title_and_legend_when_rendering_the_whole_diagram', async () => {
  const scene = await layoutDiagram(fixture(), new ELK());

  const svg = renderDiagram(scene, { title: 'Fixture diagram' });

  assert.match(svg, />Fixture diagram</);
  assert.match(svg, />Layer \(color and mark\)</);
  assert.match(svg, /class="band" data-layer="frameworks"/);
});
