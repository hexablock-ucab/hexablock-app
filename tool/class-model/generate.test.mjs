// Tests of the class-model generator and its diagrams. Run: node --test "tool/**/*.test.mjs"
// Most tests use a small fixture model, so they do not break when the real model changes; one
// test checks the real model against the committed files.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { generate, generateRepo, differences, pngDifferences, typeArgs, withPngText, pngText, indexedPng } from './generate.mjs';
import { headerHeight, headerItems, measureClass, relationLabels, renderClass, renderDiagram, renderRelation } from './uml.mjs';
import { layoutDiagram, drawnRelations, measureClasses, drawnStretches, linesThroughBoxes, linesThroughTitles, labelsOverBoxes, coveredLabels, assignTracks } from './layout.mjs';
import { arrowsThroughBoxes, boxesWithoutLine, extensionPoints, layersFigure, extensibilityFigure, overlappingBoxes, renderFigureSvg } from './figures.mjs';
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
const op = (name, extra = {}) => ({ name, parameters: [], returns: 'void', visibility: 'public', static: false, abstract: false, kind: 'command', ...extra });
const attr = (name, type, extra = {}) => ({ name, type, visibility: 'private', static: false, ...extra });

/** Four layers, one variant, a port, an adapter and a template class: every case the layout handles. */
function fixture() {
  return [
    cls('IRules', 'domain', { kind: 'interface', stereotypes: ['interface'], typeParameters: [{ name: 'TCell', bound: 'IMergeable<TCell>' }], operations: [op('apply', { parameters: [{ name: 'cell', type: 'TCell' }], returns: 'bool', abstract: true, kind: 'query' })] }),
    cls('IMergeable', 'domain', { kind: 'interface', stereotypes: ['interface'], typeParameters: [{ name: 'T', bound: null }] }),
    cls('Board', 'domain', {
      attributes: [attr('size', 'int')],
      operations: [
        op('Board', { parameters: [{ name: 'size', type: 'int' }], returns: null, kind: 'constructor', exceptions: ['InvalidValueError'] }),
        op('empty', { returns: 'Board', static: true, kind: 'factory' }),
        op('clear'),
        op('mapped', { typeParameters: ['R'], returns: 'List<R>', kind: 'query' }),
      ],
      patterns: [{ pattern: 'Builder', role: 'product' }],
    }),
    cls('InvalidValueError', 'domain', { stereotypes: ['Error'] }),
    cls('Tile', 'domain', { scope: 'hexa-test', folder: 'variants/test', relations: [rel('realization', 'IMergeable', { targetType: 'IMergeable<Tile>', bindings: [{ parameter: 'T', argument: 'Tile' }] })] }),
    cls('TestRules', 'domain', {
      scope: 'hexa-test', folder: 'variants/test',
      attributes: [attr('board', 'Board'), attr('tiles', 'List<Tile>')],
      relations: [rel('realization', 'IRules', { targetType: 'IRules<Tile>', bindings: [{ parameter: 'TCell', argument: 'Tile' }] }), rel('association', 'Board', { role: 'board', multiplicity: '1' }), rel('aggregation', 'Tile', { role: 'tiles', multiplicity: '*' })],
    }),
    cls('OtherRules', 'domain', { scope: 'hexa-test', folder: 'variants/test', relations: [rel('realization', 'IRules', { targetType: 'IRules<Tile>', bindings: [{ parameter: 'TCell', argument: 'Tile' }] })] }),
    cls('IStore', 'application', { kind: 'interface', stereotypes: ['interface'], port: 'output', folder: 'ports/output' }),
    cls('PlayUseCase', 'application', { stereotypes: ['Use Case'], attributes: [attr('store', 'IStore')], relations: [rel('association', 'IStore', { role: 'store', multiplicity: '1' }), rel('association', 'Board', { label: 'creates' })] }),
    cls('SqlStore', 'adapters', { relations: [rel('realization', 'IStore'), rel('association', 'Board', { label: 'creates' })] }),
    cls('Screen', 'frameworks', { relations: [rel('association', 'PlayUseCase', { label: 'uses' })] }),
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

test('should_draw_a_constructor_without_create_or_return_type_when_the_class_declares_it', () => {
  const board = fixture().find((c) => c.name === 'Board');

  const svg = renderClass(board, measureClass(board), 0, 0);

  assert.match(svg, />\+ Board\(size : int\) \{exception InvalidValueError\}</);
  assert.match(svg, /text-decoration="underline">\+ empty\(\) : Board</);
  assert.match(svg, />- size : int</);
  assert.doesNotMatch(svg, /«create»|readOnly/);
});

test('should_show_void_and_its_own_type_parameters_when_an_operation_has_them', () => {
  const board = fixture().find((c) => c.name === 'Board');

  const svg = renderClass(board, measureClass(board), 0, 0);

  assert.match(svg, />\+ clear\(\) : void</);
  assert.match(svg, />\+ mapped&lt;R&gt;\(\) : List&lt;R&gt;</);
});

test('should_write_only_the_names_in_the_template_box_and_the_bound_in_the_legend_when_a_type_parameter_has_one', async () => {
  const classes = fixture();

  const box = renderClass(classes[0], measureClass(classes[0]), 0, 0);
  const diagram = renderDiagram(await layoutDiagram(classes, new ELK()), { title: 'Fixture' });

  assert.match(box, /stroke-dasharray="4 2"\/><text [^>]*>TCell</);
  assert.doesNotMatch(box, /IMergeable/);
  assert.match(diagram, />IRules: TCell &gt; IMergeable&lt;TCell&gt;</);
});

test('should_put_a_badge_with_the_pattern_under_the_name_when_the_class_takes_part_in_one', () => {
  const board = fixture().find((c) => c.name === 'Board');

  const svg = renderClass(board, measureClass(board), 0, 0);

  assert.match(svg, />Board<\/text><rect class="badge"/);
  assert.match(svg, />Builder: product</);
});

test('should_draw_the_diamond_only_when_the_relation_is_an_aggregation_or_a_composition', () => {
  const line = [{ x: 0, y: 0 }, { x: 100, y: 0 }];

  const svg = ['aggregation', 'composition'].map((type) => renderRelation({ type, target: 'Tile' }, line, []));

  for (const s of svg) {
    assert.match(s, /marker-start="url\(#m-(filled-)?diamond-strong\)"/);
    assert.doesNotMatch(s, /marker-end/);
  }
});

test('should_write_the_bindings_with_an_equals_sign_when_a_class_binds_a_template', () => {
  const relation = rel('bind', 'IRules', { bindings: [{ parameter: 'TCell', argument: 'Tile' }, { parameter: 'TMove', argument: 'Drop' }] });

  const [label] = relationLabels(relation);

  assert.equal(label.text, '«bind» <TCell = Tile, TMove = Drop>');
});

test('should_not_repeat_the_attribute_when_its_reference_is_drawn_as_a_line', () => {
  const classes = fixture();

  const measures = measureClasses(classes, drawnRelations(classes));

  const lines = measures.get('TestRules').compartments[0].map((l) => l.text);
  assert.deepEqual(lines, ['- board : Board'], 'tiles is a line, board belongs to another block');
});

test('should_draw_a_cross_block_association_as_an_attribute_when_the_box_lists_it', () => {
  const ids = drawnRelations(fixture()).map((e) => `${e.source}->${e.target}:${e.rel.type}`);

  assert.ok(!ids.includes('TestRules->Board:association'), 'listed as the attribute board');
  assert.ok(ids.includes('TestRules->Tile:aggregation'), 'same block: drawn as a line');
  assert.ok(ids.includes('PlayUseCase->Board:association'), 'not listed as an attribute: drawn as a line');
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

test('should_report_a_line_through_a_box_when_a_class_sits_on_its_way', async () => {
  const scene = await layoutDiagram(fixture(), new ELK());
  const clean = [linesThroughBoxes(scene), labelsOverBoxes(scene), coveredLabels(scene)];
  const tile = scene.nodes.find((n) => n.id === 'Tile');
  const y = tile.y + tile.m.box.y + tile.m.box.height / 2;

  scene.edges.push({ id: 'Screen#9', source: 'Screen', target: 'Board', rel: rel('association', 'Board'), labels: [], points: [{ x: tile.x - 50, y }, { x: tile.x + 500, y }] });
  const hits = linesThroughBoxes(scene);

  assert.deepEqual(clean, [[], [], []]);
  assert.ok(hits.some((h) => h.edge === 'Screen#9' && h.node === 'Tile'), JSON.stringify(hits));
});

test('should_leave_room_for_the_title_when_the_lines_of_a_narrow_block_fill_its_strip', async () => {
  const ports = ['IOne', 'ITwo', 'IThree', 'IFour'].map((name) => cls(name, 'application', { kind: 'interface', stereotypes: ['interface'] }));
  const adapter = cls('Adapter', 'adapters', { scope: 'hexa-test', folder: 'variants/test', relations: ports.map((p) => rel('realization', p.name)) });

  const scene = await layoutDiagram([...ports, adapter], new ELK());

  const block = scene.containers.find((c) => c.id === 'scope:adapters:hexa-test');
  const box = scene.nodes.find((n) => n.id === 'Adapter');
  assert.ok(box.x - block.x > 100, 'the block keeps a free column on the left');
  assert.deepEqual(linesThroughTitles(scene).filter((h) => h.container === block.id), []);
});

test('should_report_a_line_over_a_title_when_it_crosses_the_strip_of_the_layer', async () => {
  const scene = await layoutDiagram(fixture(), new ELK());
  const band = scene.containers.find((c) => c.kind === 'band' && c.layer === 'frameworks');
  const x = band.titleX + 20;

  scene.edges.push({ id: 'Screen#9', source: 'Screen', target: 'Board', rel: rel('association', 'Board'), labels: [], points: [{ x, y: band.y - 5 }, { x, y: band.y + band.height }] });
  const hits = linesThroughTitles(scene);

  assert.ok(hits.some((h) => h.edge === 'Screen#9' && h.title === 'Frameworks and drivers'), JSON.stringify(hits));
});

test('should_draw_a_shared_stretch_once_when_two_lines_end_in_the_same_class', () => {
  const into = (id, source, points) => ({ id, source, target: 'IRules', rel: rel('realization', 'IRules'), points });
  const edges = [
    into('A#0', 'A', [{ x: 0, y: 100 }, { x: 0, y: 50 }, { x: 80, y: 50 }, { x: 80, y: 0 }]),
    into('B#0', 'B', [{ x: 40, y: 100 }, { x: 40, y: 50 }, { x: 80, y: 50 }, { x: 80, y: 0 }]),
  ];

  const own = drawnStretches(edges);

  assert.deepEqual(own.get('A#0'), { points: edges[0].points, start: true, end: true });
  assert.deepEqual(own.get('B#0'), { points: [{ x: 40, y: 100 }, { x: 40, y: 50 }], start: true, end: false });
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

  assert.deepEqual(points.sort(), ['IMergeable:Tile', 'IRules:TestRules,OtherRules']);
});

test('should_draw_rings_ports_and_tests_without_crossing_a_box_when_building_the_layers_diagram', () => {
  const figure = layersFigure(loadModel().classes);

  const svg = renderFigureSvg(figure);

  assert.deepEqual(figure.errors, []);
  assert.deepEqual([arrowsThroughBoxes(figure), overlappingBoxes(figure)], [[], []]);
  assert.equal((svg.match(/<circle /g) || []).length, 5);
  assert.match(svg, />► «interface»</);
  assert.match(svg, />Tests</);
});

test('should_name_the_presenter_of_every_variant_when_one_realizes_a_specialized_port', () => {
  const figure = layersFigure(loadModel().classes);

  const cards = figure.items.filter((item) => String(item.id).startsWith('adapters:'));

  assert.equal(cards.length, 4);
  for (const card of cards) assert.ok(card.lines.some((line) => line.text.endsWith('Presenter')), card.id);
});

test('should_report_a_box_when_no_line_of_the_figure_starts_or_ends_in_it', () => {
  const box = (id) => ({ type: 'box', id, x: 0, y: 0, w: 10, h: 10 });
  const figure = { items: [box('GameScreen'), box('GameViewModel'), box('Board'), { type: 'box' }, { type: 'arrow', from: 'GameScreen', to: 'GameViewModel', points: [] }, { type: 'arrow', points: [] }] };

  const alone = boxesWithoutLine(figure);

  assert.deepEqual(alone, ['Board'], 'a swatch of the legend has no id and needs no line');
});

test('should_report_an_error_when_a_class_of_the_layers_diagram_loses_its_only_line', () => {
  const classes = structuredClone(loadModel().classes);
  const session = classes.find((c) => c.name === 'CurrentPlayer');
  session.relations = session.relations.filter((r) => r.target !== 'ISessionStore');

  const { errors } = layersFigure(classes);

  assert.deepEqual(errors, ['layers diagram: the model has no relation from CurrentPlayer to ISessionStore', 'layers diagram: CurrentPlayer has no line']);
});

test('should_report_an_error_when_the_layers_diagram_names_a_class_the_model_does_not_have', () => {
  const classes = loadModel().classes.filter((c) => c.name !== 'GameEngine');

  const { errors } = layersFigure(classes);

  assert.ok(errors.includes('layers diagram: GameEngine is not a class of the domain layer'), errors.join('\n'));
});

test('should_number_every_extension_point_around_the_engine_when_building_the_extensibility_diagram', () => {
  const classes = loadModel().classes;

  const figure = extensibilityFigure(classes);
  const svg = renderFigureSvg(figure);

  assert.deepEqual(figure.errors, []);
  for (const v of ['Hexa Lines', 'Hexa Fit', 'Hexa Sort', 'Hexa Merge']) assert.ok(svg.includes(`>${v}<`), v);
  assert.match(svg, />A fifth variant/);
  for (const p of extensionPoints(classes)) assert.ok(svg.includes(p.cls.name), p.cls.name);
});

test('should_name_every_extension_point_of_the_diagram_when_reading_the_extensibility_guide', () => {
  const guide = fs.readFileSync(path.join(ROOT, 'docs/EXTENSIBILITY.md'), 'utf8');

  const missing = extensionPoints(loadModel().classes).map((p) => p.cls.name).filter((n) => !guide.includes(n));

  assert.deepEqual(missing, []);
});

test('should_write_one_cell_per_class_and_line_when_exporting_to_drawio', async () => {
  const scene = await layoutDiagram(fixture(), new ELK());

  const xml = drawioFile([classDiagramPage(scene, { title: 'Fixture' })]);

  for (const c of fixture()) assert.ok(xml.includes(`id="class:${c.name}"`), c.name);
  for (const id of scene.stretches.keys()) assert.ok(xml.includes(`id="rel:${id}"`), id);
  const opened = (xml.match(/<mxCell /g) || []).length;
  const closed = (xml.match(/<\/mxCell>/g) || []).length + (xml.match(/<mxCell [^>]*\/>/g) || []).length;
  assert.equal(opened, closed);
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

/** The colors of an indexed PNG without row filters: [[r, g, b], …], row by row. */
function pixelsOf(png) {
  const chunks = new Map();
  for (let at = 8; at < png.length;) {
    const len = png.readUInt32BE(at);
    chunks.set(png.toString('latin1', at + 4, at + 8), png.subarray(at + 8, at + 8 + len));
    at += 12 + len;
  }
  const width = chunks.get('IHDR').readUInt32BE(0);
  const raw = zlib.inflateSync(chunks.get('IDAT'));
  const palette = chunks.get('PLTE');
  return [...raw].filter((_, i) => i % (width + 1) !== 0).map((c) => [...palette.subarray(c * 3, c * 3 + 3)]);
}

test('should_keep_every_color_when_an_image_has_at_most_256', () => {
  const colors = [[255, 255, 255], [51, 51, 51], [176, 48, 106], [255, 255, 255]];

  const png = indexedPng(Uint8Array.from(colors.flatMap((c) => [...c, 255])), 2, 2);

  assert.deepEqual(pixelsOf(png), colors);
});

test('should_keep_the_most_used_colors_and_stay_close_to_the_rest_when_an_image_has_more_than_256', () => {
  const used = Array.from({ length: 256 }, (_, i) => [i, 120, 200]);
  const rare = Array.from({ length: 88 }, (_, i) => [i, 121, 200]);
  const colors = [...used, ...used, ...rare];

  const pixels = pixelsOf(indexedPng(Uint8Array.from(colors.flatMap((c) => [...c, 255])), 30, 20));

  assert.deepEqual(pixels, [...used, ...used, ...rare.map(([red]) => [red, 120, 200])]);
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

test('should_keep_every_bound_inside_the_header_when_the_list_grows', () => {
  const bounds = Array.from({ length: 6 }, (_, i) => `Type${i}: T > IBound<T>`);

  const items = headerItems({ bounds });

  const lowest = Math.max(...items.filter((it) => it.type === 'text').map((it) => it.y));
  assert.ok(lowest < headerHeight(0, bounds.length));
});
