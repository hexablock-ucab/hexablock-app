// Tests of the class-model generator. Run: node --test "tool/**/*.test.mjs"
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { generate, generateRepo, differences, typeArgs } from './generate.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const MODEL = path.join(ROOT, 'docs/diagrams/class-model.json');
const loadModel = () => JSON.parse(fs.readFileSync(MODEL, 'utf8'));

test('should_match_every_committed_file_when_generated_from_class_model_json', () => {
  const { files, errors, warnings } = generateRepo(ROOT);

  const diff = differences(ROOT, files);

  assert.deepEqual(errors, []);
  assert.deepEqual(warnings, []);
  assert.deepEqual(diff, [], `run node tool/class-model/generate.mjs and commit: ${diff.join(', ')}`);
});

test('should_report_the_view_as_different_when_the_json_changes_and_the_puml_does_not', () => {
  const model = loadModel();
  const board = model.classes.find((c) => c.name === 'BoardBuilder');
  board.operations[0].name = 'renamedForTheTest';
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'class-model-'));
  fs.mkdirSync(path.join(tmp, 'docs/diagrams'), { recursive: true });
  const committed = generateRepo(ROOT).files;
  for (const [rel, text] of committed) {
    fs.mkdirSync(path.dirname(path.join(tmp, rel)), { recursive: true });
    fs.writeFileSync(path.join(tmp, rel), text);
  }

  const { files } = generate(model, {});
  const diff = differences(tmp, files);

  assert.ok(diff.includes('docs/diagrams/class-diagram-engine-board.puml'), `differences: ${diff.join(', ')}`);
  fs.rmSync(tmp, { recursive: true, force: true });
});

test('should_report_an_error_when_a_relation_targets_an_unknown_class', () => {
  const model = loadModel();
  model.classes[0].relations.push({ type: 'association', target: 'NoSuchClass', targetType: 'NoSuchClass' });

  const { errors } = generate(model, {});

  assert.ok(errors.some((e) => e.includes('unknown relation target NoSuchClass')), errors.join('\n'));
});

test('should_draw_every_constructor_without_create_or_return_type_when_generated_from_the_model', () => {
  const model = loadModel();

  const { files } = generate(model, {});

  const board = files.get('docs/diagrams/class-diagram-engine-board.puml');
  assert.match(board, /~Board\(topology : ITopology, coordinates : List<Coordinate>, contents : Map<Coordinate, TCell>\) \{exception InvalidValueError\}\n/);
  const cycle = files.get('docs/diagrams/class-diagram-engine-cycle.puml');
  assert.match(cycle, /\+GameEngine\(rules : IGameRules<TCell, TMove, TState>, initial : TState\)\n/);
  const lines = files.get('docs/diagrams/class-diagram-hexa-lines.puml');
  assert.match(lines, /\{static\} \+start\(board : Board<TileColor>, source : IPieceSource<LinesPiece>, catalog : List<LinesPiece>\) : LinesState\n/);
  for (const [file, text] of files) assert.doesNotMatch(text, /«create»|\{readOnly\}|\[0\.\.1\]/, file);
});

test('should_write_the_frameworks_mark_in_a_font_that_has_it_when_a_view_draws_the_legend', () => {
  const { files } = generateRepo(ROOT);

  const views = [...files].filter(([file, text]) => file.endsWith('.puml') && text.includes('frameworks and drivers'));

  assert.ok(views.length > 0);
  for (const [file, text] of views) assert.match(text, /<font:Dialog>◆<\/font>/, file);
});

test('should_show_void_when_an_operation_returns_nothing', () => {
  const model = loadModel();

  const { files } = generate(model, {});

  const cycle = files.get('docs/diagrams/class-diagram-engine-cycle.puml');
  assert.match(cycle, /\+pause\(\) : void\n/);
});

test('should_add_a_note_with_the_uml_bound_when_a_type_parameter_has_one', () => {
  const model = loadModel();

  const { files } = generate(model, {});

  const view = files.get('docs/diagrams/class-diagram-engine-cycle.puml');
  assert.match(view, /note left of SlideMergeRule : TCell > IMergeable~<TCell>\n/);
});

test('should_split_nested_type_arguments_when_reading_a_bound_type', () => {
  const args = typeArgs('IGameRules<ColorId, Map<Coordinate, int>, LinesState>');

  assert.deepEqual(args, ['ColorId', 'Map<Coordinate, int>', 'LinesState']);
});
