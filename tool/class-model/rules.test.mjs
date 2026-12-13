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
const ctor = (name, parameters = []) => op(name, null, parameters, { kind: 'constructor' });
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

// Rules added by the second model pass (task 0009, decisions of 2026-12-02 and the model audit).

const errorClass = () => cls('InvalidValueError', {
  stereotypes: ['Error'], folder: 'core/errors',
  attributes: [attr('check', 'String')],
  operations: [ctor('InvalidValueError', [param('check', 'String')]), op('check', 'String')],
});
const raises = (o) => ({ ...o, exceptions: ['InvalidValueError'] });
const inputPort = (name, execute) => cls(name, {
  kind: 'interface', stereotypes: ['interface'], layer: 'application', port: 'input', package: 'hexablock_application', folder: 'ports/input',
  operations: [{ ...execute, abstract: true }],
});
const useCase = (name, execute, extra = {}) => cls(name, {
  stereotypes: ['Use Case'], layer: 'application', package: 'hexablock_application', folder: 'use_cases',
  operations: [ctor(name), execute],
  relations: [{ type: 'realization', target: `I${name}`, targetType: `I${name}` }],
  ...extra,
});
const enumClass = (name, literals) => cls(name, { kind: 'enum', literals });

test('should_report_an_exception_target_when_an_operation_raises_a_class_that_is_not_an_error', () => {
  const model = validModel();
  find(model, 'Coordinate').operations[0].exceptions = ['Board'];

  const rules = rulesOf(model);

  assert.ok(rules.includes('exception-target'), rules.join(', '));
});

test('should_report_a_relation_to_an_error_when_a_class_draws_a_line_to_it', () => {
  const model = validModel();
  model.classes.push(errorClass());
  find(model, 'Coordinate').relations.push({ type: 'association', target: 'InvalidValueError', targetType: 'InvalidValueError', label: 'raises' });

  const rules = rulesOf(model);

  assert.ok(rules.includes('relation-to-error'), rules.join(', '));
});

test('should_accept_an_error_without_relations_when_an_operation_declares_it', () => {
  const model = validModel();
  model.classes.push(errorClass());
  find(model, 'Coordinate').operations[0] = raises(find(model, 'Coordinate').operations[0]);

  const rules = rulesOf(model);

  assert.deepEqual(rules, []);
});

test('should_report_a_relation_to_an_enum_when_a_class_draws_a_line_to_it', () => {
  const model = validModel();
  model.classes.push(enumClass('TileColor', ['red', 'blue']));
  find(model, 'CellPlaced').attributes.push(attr('color', 'TileColor'));
  find(model, 'CellPlaced').relations.push({ type: 'association', target: 'TileColor', targetType: 'TileColor', multiplicity: '1', role: 'color' });

  const rules = rulesOf(model);

  assert.ok(rules.includes('relation-to-enum'), rules.join(', '));
});

test('should_accept_an_enum_without_relations_when_a_member_uses_it_as_a_type', () => {
  const model = validModel();
  model.classes.push(enumClass('TileColor', ['red', 'blue']));
  find(model, 'CellPlaced').attributes.push(attr('color', 'TileColor'));

  const rules = rulesOf(model);

  assert.deepEqual(rules, []);
});

test('should_report_an_interface_association_when_an_interface_links_to_a_class', () => {
  const model = validModel();
  find(model, 'IRules').relations.push({ type: 'association', target: 'Board', targetType: 'Board<int>', label: 'creates' });

  const rules = rulesOf(model);

  assert.ok(rules.includes('interface-association'), rules.join(', '));
});

test('should_report_an_empty_class_when_a_bound_class_shows_no_constructor', () => {
  const model = validModel();
  model.classes.push(cls('IntBoard', {
    relations: [{ type: 'bind', target: 'Board', targetType: 'Board<int>', bindings: [{ parameter: 'TCell', argument: 'int' }] }],
  }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('empty-class'), rules.join(', '));
});

test('should_report_an_empty_class_when_a_bound_class_has_another_relation', () => {
  const model = validModel();
  model.classes.push(cls('IntBoard', {
    operations: [ctor('IntBoard', [param('contents', 'Map<Coordinate, int>')])],
    relations: [
      { type: 'bind', target: 'Board', targetType: 'Board<int>', bindings: [{ parameter: 'TCell', argument: 'int' }] },
      { type: 'association', target: 'Coordinate', targetType: 'Coordinate', label: 'uses' },
    ],
  }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('empty-class'), rules.join(', '));
});

test('should_accept_a_use_case_when_its_class_implements_its_port_with_execute', () => {
  const model = validModel();
  const execute = op('execute', 'bool', [param('at', 'Coordinate')], { kind: 'command' });
  model.classes.push(inputPort('IPlaceCellUseCase', execute), useCase('PlaceCellUseCase', execute));

  const rules = rulesOf(model);

  assert.deepEqual(rules, []);
});

test('should_report_a_use_case_port_when_an_input_port_has_an_operation_other_than_execute', () => {
  const model = validModel();
  const execute = op('execute', 'bool', [], { kind: 'command' });
  model.classes.push(inputPort('IPlaceCellUseCase', op('place', 'bool', [], { kind: 'command' })), useCase('PlaceCellUseCase', execute));

  const rules = rulesOf(model);

  assert.ok(rules.includes('use-case-port'), rules.join(', '));
});

test('should_report_a_use_case_class_when_it_offers_an_operation_besides_execute', () => {
  const model = validModel();
  const execute = op('execute', 'bool', [], { kind: 'command' });
  const extra = useCase('PlaceCellUseCase', execute);
  extra.operations.push(op('undo', 'bool', [], { kind: 'command' }));
  model.classes.push(inputPort('IPlaceCellUseCase', execute), extra);

  const rules = rulesOf(model);

  assert.ok(rules.includes('use-case-class'), rules.join(', '));
});

test('should_report_a_use_case_class_when_its_execute_differs_from_its_port', () => {
  const model = validModel();
  model.classes.push(
    inputPort('IPlaceCellUseCase', op('execute', 'bool', [], { kind: 'command' })),
    useCase('PlaceCellUseCase', op('execute', 'void', [], { kind: 'command' })),
  );

  const rules = rulesOf(model);

  assert.ok(rules.includes('use-case-class'), rules.join(', '));
});

test('should_report_a_use_case_port_when_no_class_implements_it', () => {
  const model = validModel();
  model.classes.push(inputPort('IPlaceCellUseCase', op('execute', 'bool', [], { kind: 'command' })));

  const rules = rulesOf(model);

  assert.ok(rules.includes('use-case-port'), rules.join(', '));
});

test('should_report_a_domain_type_in_a_boundary_model_when_a_response_model_holds_a_domain_class', () => {
  const model = validModel();
  model.classes.push(cls('CellView', {
    stereotypes: ['Response Model'], layer: 'application', package: 'hexablock_application', folder: 'session',
    attributes: [attr('at', 'Coordinate')],
    operations: [ctor('CellView', [param('at', 'Coordinate')]), op('at', 'Coordinate')],
    relations: [{ type: 'association', target: 'Coordinate', targetType: 'Coordinate', multiplicity: '1', role: 'at' }],
  }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('boundary-domain-type'), rules.join(', '));
});

test('should_report_a_domain_type_in_a_boundary_model_when_a_named_record_of_it_holds_a_domain_class', () => {
  const model = validModel();
  model.records = [{ name: 'Mark', fields: '({String kind, Coordinate at})', layer: 'application', package: 'hexablock_application', folder: 'session', scope: 'generic', checkedBy: '—', summary: 'A mark.', traces: ['C-20'] }];
  model.classes.push(cls('CellView', {
    stereotypes: ['Response Model'], layer: 'application', package: 'hexablock_application', folder: 'session',
    attributes: [attr('marks', 'List<Mark>')],
    operations: [ctor('CellView', [param('marks', 'List<Mark>')]), op('marks', 'List<Mark>')],
    relations: [{ type: 'association', target: 'CellPlaced', targetType: 'CellPlaced', label: 'shows' }],
  }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('boundary-domain-type'), rules.join(', '));
});

test('should_accept_a_domain_enum_in_a_boundary_model_when_a_response_model_holds_one', () => {
  const model = validModel();
  model.classes.push(enumClass('GameEnd', ['won', 'lost']), cls('ResultView', {
    stereotypes: ['Response Model'], layer: 'application', package: 'hexablock_application', folder: 'session',
    attributes: [attr('end', 'GameEnd'), attr('position', 'List<int>')],
    operations: [ctor('ResultView', [param('end', 'GameEnd')]), op('end', 'GameEnd'), op('position', 'List<int>')],
    relations: [{ type: 'association', target: 'CellPlaced', targetType: 'CellPlaced', label: 'reports' }],
  }));

  const rules = rulesOf(model);

  assert.deepEqual(rules, []);
});

test('should_report_an_inline_record_when_a_signature_writes_one', () => {
  const model = validModel();
  find(model, 'Board').operations[1].returns = '({TCell cell, bool empty})';

  const rules = rulesOf(model);

  assert.ok(rules.includes('inline-record'), rules.join(', '));
});

test('should_report_a_constructor_return_type_when_a_constructor_has_one', () => {
  const model = validModel();
  find(model, 'Rules').operations[0].returns = 'Rules';

  const rules = rulesOf(model);

  assert.ok(rules.includes('constructor-return-type'), rules.join(', '));
});

test('should_report_an_undeclared_type_variable_when_an_operation_uses_one_nobody_declares', () => {
  const model = validModel();
  find(model, 'Rules').operations.push(op('first', 'TPiece', [param('pieces', 'List<TPiece>')]));

  const rules = rulesOf(model);

  assert.ok(rules.includes('undeclared-type-variable'), rules.join(', '));
});

test('should_accept_a_type_variable_when_the_operation_declares_it', () => {
  const model = validModel();
  find(model, 'Rules').operations.push(op('first', 'TPiece', [param('pieces', 'List<TPiece>')], { typeParameters: ['TPiece'] }));

  const rules = rulesOf(model);

  assert.deepEqual(rules, []);
});

test('should_report_an_unimplemented_operation_when_a_concrete_class_omits_one_of_its_interface', () => {
  const model = validModel();
  find(model, 'Rules').operations.splice(1, 1);

  const rules = rulesOf(model);

  assert.ok(rules.includes('unimplemented-operation'), rules.join(', '));
});

test('should_report_an_unmarked_port_when_an_outer_layer_implements_an_inner_interface', () => {
  const model = validModel();
  find(model, 'Rules').layer = 'adapters';

  const rules = rulesOf(model);

  assert.ok(rules.includes('unmarked-port'), rules.join(', '));
});

test('should_report_an_interface_name_when_an_interface_lacks_the_i_prefix', () => {
  const model = validModel();
  model.classes.push(cls('Clock', { kind: 'interface', stereotypes: ['interface'], operations: [op('now', 'DateTime', [], { abstract: true })] }));
  model.classes.push(cls('SystemClock', { operations: [ctor('SystemClock'), op('now', 'DateTime')], relations: [{ type: 'realization', target: 'Clock', targetType: 'Clock' }] }));

  const rules = rulesOf(model);

  assert.ok(rules.includes('interface-name'), rules.join(', '));
});

test('should_report_a_memento_query_when_a_memento_answers_outside_its_package', () => {
  const model = validModel();
  find(model, 'CellPlaced').stereotypes = ['Memento'];

  const rules = rulesOf(model);

  assert.ok(rules.includes('memento-query'), rules.join(', '));
});

test('should_report_an_invariant_without_exception_when_no_operation_of_the_class_raises', () => {
  const model = validModel();
  model.classes.push(errorClass());
  find(model, 'Coordinate').operations[0] = raises(find(model, 'Coordinate').operations[0]);
  find(model, 'Board').invariant = 'contents only on board coordinates.';

  const rules = rulesOf(model);

  assert.ok(rules.includes('invariant-without-exception'), rules.join(', '));
});

test('should_report_an_unknown_type_when_a_type_names_no_class_record_or_external_type', () => {
  const model = validModel();
  find(model, 'Rules').attributes.push(attr('database', 'AppDatabase'));

  const rules = rulesOf(model);

  assert.ok(rules.includes('unknown-type'), rules.join(', '));
});

test('should_accept_an_external_type_when_the_model_lists_it', () => {
  const model = validModel();
  model.externalTypes = [{ name: 'QueryExecutor', from: 'package:drift' }];
  find(model, 'Rules').operations[0].parameters.push(param('executor', 'QueryExecutor'));

  const rules = rulesOf(model);

  assert.deepEqual(rules, []);
});

test('should_report_the_layer_when_it_is_not_the_one_of_the_package', () => {
  const model = validModel();
  find(model, 'Board').package = 'app';

  const rules = rulesOf(model);

  assert.ok(rules.includes('layer-of-package'), rules.join());
});
