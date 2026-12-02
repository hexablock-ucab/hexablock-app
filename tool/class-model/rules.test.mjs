// Tests of the model rules that `generate.mjs --check` enforces (decisions 1 to 20 of the
// diagram corrections of 2026-12-01). Each test breaks one rule in a small model of its own.
// Run: node --test "tool/**/*.test.mjs"
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { modelViolations } from './generate.mjs';

const param = (name, type) => ({ name, type });
const op = (name, returns, parameters = [], extra = {}) => ({
  name, parameters, returns, visibility: 'public', static: false, abstract: false, kind: 'query', ...extra,
});
const ctor = (name, parameters = []) => op(name, name, parameters, { kind: 'constructor' });
const attr = (name, type, extra = {}) => ({ name, type, visibility: 'private', static: false, ...extra });
const cls = (name, fields = {}) => ({
  name, kind: 'class', stereotypes: [], layer: 'domain', port: null, package: 'hexablock_engine',
  folder: 'core/board', scope: 'generic', typeParameters: [], attributes: [], operations: [], literals: [],
  relations: [], patterns: [], traces: ['C-19'], invariant: null, summary: 'A test class.', ...fields,
});

/** A small model that follows every rule. */
function validModel() {
  return {
    classes: [
      cls('Coordinate', {
        attributes: [attr('components', 'List<int>')],
        operations: [ctor('Coordinate', [param('components', 'List<int>')]), op('components', 'List<int>'), op('operator ==', 'bool', [param('other', 'Object')])],
      }),
      cls('Board', {
        typeParameters: [{ name: 'TCell', bound: null }],
        attributes: [attr('contents', 'Map<Coordinate, TCell>')],
        operations: [ctor('Board', [param('contents', 'Map<Coordinate, TCell>')]), op('cellAt', 'TCell', [param('at', 'Coordinate')])],
        relations: [{ type: 'aggregation', target: 'Coordinate', targetType: 'Coordinate', multiplicity: '*', role: 'cells' }],
      }),
      cls('IRules', {
        kind: 'interface', stereotypes: ['interface'],
        operations: [op('isAllowed', 'bool', [param('board', 'Board<int>')], { abstract: true })],
      }),
      cls('Rules', {
        operations: [ctor('Rules'), op('isAllowed', 'bool', [param('board', 'Board<int>')]), op('reset', 'void', [], { kind: 'command' })],
        relations: [{ type: 'realization', target: 'IRules', targetType: 'IRules' }],
      }),
      cls('CellPlaced', {
        stereotypes: ['Event'],
        attributes: [attr('at', 'Coordinate')],
        operations: [ctor('CellPlaced', [param('at', 'Coordinate')]), op('at', 'Coordinate')],
        relations: [{ type: 'association', target: 'Coordinate', targetType: 'Coordinate', multiplicity: '1', role: 'at' }],
      }),
    ],
  };
}

const find = (model, name) => model.classes.find((c) => c.name === name);
const rulesOf = (model) => modelViolations(model).map((v) => v.rule);

test('should_report_no_violation_when_the_model_follows_every_rule', () => {
  const model = validModel();

  const violations = modelViolations(model);

  assert.deepEqual(violations, []);
});

test('should_report_a_public_attribute_when_an_attribute_is_not_private', () => {
  const model = validModel();
  find(model, 'Board').attributes[0].visibility = 'public';

  const rules = rulesOf(model);

  assert.ok(rules.includes('public-attribute'), rules.join(', '));
});

test('should_report_read_only_when_an_attribute_carries_the_property', () => {
  const model = validModel();
  find(model, 'Board').attributes[0].readOnly = true;

  const rules = rulesOf(model);

  assert.ok(rules.includes('read-only'), rules.join(', '));
});

test('should_report_a_derived_attribute_when_an_attribute_is_marked_derived', () => {
  const model = validModel();
  find(model, 'Board').attributes.push(attr('size', 'int', { derived: true }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('derived-attribute'), rules.join(', '));
});

test('should_report_an_optional_type_when_a_type_carries_a_question_mark', () => {
  const model = validModel();
  find(model, 'Board').operations[1].returns = 'TCell?';

  const rules = rulesOf(model);

  assert.ok(rules.includes('optional-type'), rules.join(', '));
});

test('should_report_an_optional_type_when_a_relation_has_multiplicity_zero_to_one', () => {
  const model = validModel();
  find(model, 'CellPlaced').relations[0].multiplicity = '0..1';

  const rules = rulesOf(model);

  assert.ok(rules.includes('optional-type'), rules.join(', '));
});

test('should_report_an_interface_attribute_when_an_interface_declares_one', () => {
  const model = validModel();
  find(model, 'IRules').attributes.push(attr('id', 'String'));

  const rules = rulesOf(model);

  assert.ok(rules.includes('interface-attribute'), rules.join(', '));
});

test('should_report_a_dependency_when_a_relation_is_a_dependency', () => {
  const model = validModel();
  find(model, 'Rules').relations.push({ type: 'dependency', target: 'Board', targetType: 'Board<int>', label: 'use' });

  const rules = rulesOf(model);

  assert.ok(rules.includes('dependency'), rules.join(', '));
});

test('should_report_an_empty_class_when_a_class_has_only_a_constructor', () => {
  const model = validModel();
  model.classes.push(cls('Nothing', { operations: [ctor('Nothing')], relations: [{ type: 'association', target: 'Board', targetType: 'Board<int>', label: 'uses' }] }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('empty-class'), rules.join(', '));
});

test('should_accept_a_constructor_only_class_when_it_binds_a_template', () => {
  const model = validModel();
  model.classes.push(cls('IntBoard', {
    operations: [ctor('IntBoard', [param('contents', 'Map<Coordinate, int>')])],
    relations: [{ type: 'bind', target: 'Board', targetType: 'Board<int>', bindings: [{ parameter: 'TCell', argument: 'int' }] }],
  }));

  const rules = rulesOf(model);

  assert.ok(!rules.includes('empty-class'), rules.join(', '));
});

test('should_report_a_data_only_class_when_its_operations_only_read_its_attributes', () => {
  const model = validModel();
  find(model, 'CellPlaced').stereotypes = [];

  const rules = rulesOf(model);

  assert.ok(rules.includes('data-only'), rules.join(', '));
});

test('should_report_a_command_when_it_has_no_undo', () => {
  const model = validModel();
  model.classes.push(cls('PlaceCommand', {
    operations: [ctor('PlaceCommand'), op('execute', 'void', [], { kind: 'command' })],
    relations: [{ type: 'association', target: 'Board', targetType: 'Board<int>', label: 'changes' }],
  }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('command-without-execute-or-undo'), rules.join(', '));
});

test('should_report_create_when_a_relation_or_stereotype_uses_it', () => {
  const model = validModel();
  find(model, 'Rules').stereotypes.push('create');

  const rules = rulesOf(model);

  assert.ok(rules.includes('create'), rules.join(', '));
});

test('should_report_a_missing_return_type_when_an_operation_has_none', () => {
  const model = validModel();
  find(model, 'Rules').operations[2].returns = '';

  const rules = rulesOf(model);

  assert.ok(rules.includes('no-return-type'), rules.join(', '));
});

test('should_report_an_unused_type_parameter_when_no_member_names_it', () => {
  const model = validModel();
  find(model, 'Board').typeParameters.push({ name: 'TMove', bound: null });

  const rules = rulesOf(model);

  assert.ok(rules.includes('unused-type-parameter'), rules.join(', '));
});

test('should_report_an_abstract_class_when_no_class_extends_it', () => {
  const model = validModel();
  find(model, 'Rules').kind = 'abstract';

  const rules = rulesOf(model);

  assert.ok(rules.includes('abstract-without-subclass'), rules.join(', '));
});

test('should_report_an_isolated_class_when_it_has_no_relation_in_or_out', () => {
  const model = validModel();
  model.classes.push(cls('Alone', { operations: [ctor('Alone'), op('answer', 'int')] }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('no-relations'), rules.join(', '));
});

test('should_report_an_unknown_target_when_a_relation_names_a_missing_class', () => {
  const model = validModel();
  find(model, 'Rules').relations.push({ type: 'association', target: 'Missing', targetType: 'Missing', label: 'uses' });

  const rules = rulesOf(model);

  assert.ok(rules.includes('unknown-target'), rules.join(', '));
});

test('should_report_an_outward_relation_when_an_inner_class_points_to_an_outer_layer', () => {
  const model = validModel();
  model.classes.push(cls('Screen', { layer: 'frameworks', operations: [ctor('Screen'), op('draw', 'void', [], { kind: 'command' })] }));
  find(model, 'Rules').relations.push({ type: 'association', target: 'Screen', targetType: 'Screen', label: 'uses' });

  const rules = rulesOf(model);

  assert.ok(rules.includes('outward-relation'), rules.join(', '));
});

test('should_report_the_entity_stereotype_when_a_class_carries_it', () => {
  const model = validModel();
  find(model, 'Coordinate').stereotypes.push('Entity');

  const rules = rulesOf(model);

  assert.ok(rules.includes('stereotype'), rules.join(', '));
});

test('should_report_a_mechanical_accessor_when_an_operation_is_named_get_or_set', () => {
  const model = validModel();
  find(model, 'Board').operations.push(op('getContents', 'Map<Coordinate, int>'));

  const rules = rulesOf(model);

  assert.ok(rules.includes('mechanical-accessor'), rules.join(', '));
});

test('should_report_an_optional_type_when_a_record_field_carries_a_question_mark', () => {
  const model = validModel();
  model.records = [{ name: 'Draw', fields: '({int value, String? reason})', layer: 'domain', package: 'hexablock_engine', folder: 'core/random', scope: 'generic', checkedBy: '—', summary: 'A draw.', traces: ['NFR-05'] }];

  const rules = rulesOf(model);

  assert.ok(rules.includes('optional-type'), rules.join(', '));
});
