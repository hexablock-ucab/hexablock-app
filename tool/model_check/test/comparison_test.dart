import 'package:test/test.dart';

import 'support/model_check_test_api.dart';

void main() {
  late ModelCheckTestApi api;

  setUp(() => api = ModelCheckTestApi());
  tearDown(() => api.dispose());

  const constructor = ModelCheckTestApi.constructor;
  const operation = ModelCheckTestApi.operation;
  const relation = ModelCheckTestApi.relation;

  group('classes', () {
    test('should_agree_when_the_model_and_the_code_say_the_same', () async {
      api.givenCode(
        'core/mergeable.dart',
        'abstract interface class IMergeable<T> { bool canMergeWith(T other); }',
      );
      api.givenCode('core/tile.dart', '''
import 'mergeable.dart';
typedef Move = ({int slot, Tile tile});
typedef TileBox = Box<Tile>;
enum Color { red, blue }
class Tile implements IMergeable<Tile> {
  const Tile(this._value);
  const Tile.zero() : _value = 0;
  static const limit = 9;
  final int? _value;
  int? get value => _value;
  @override
  bool canMergeWith(Tile other) => _same(other);
  bool _same(Tile other) => other._value == _value;
  @override
  String toString() => '\$_value';
}
class Box<TCell extends IMergeable<TCell>> {
  Box(List<TCell> cells) : _cells = cells;
  final List<TCell> _cells;
  R read<R>(R Function(List<TCell>) reader) => reader(_cells);
}
''');
      api.givenModelClass(
        'IMergeable',
        kind: 'interface',
        typeParameters: [
          {'name': 'T', 'bound': null},
        ],
        operations: [
          operation(
            'canMergeWith',
            parameters: {'other': 'T'},
            returns: 'bool',
          ),
        ],
      );
      api.givenModelClass('Color', kind: 'enum', literals: ['red', 'blue']);
      api.givenModelClass(
        'Tile',
        attributes: {'value': 'int'},
        operations: [
          constructor('Tile', {'value': 'int'}),
          operation('zero', returns: 'Tile', kind: 'factory', isStatic: true),
          operation('value', returns: 'int'),
          operation(
            'canMergeWith',
            parameters: {'other': 'Tile'},
            returns: 'bool',
          ),
        ],
        relations: [
          relation('realization', 'IMergeable', targetType: 'IMergeable<Tile>'),
        ],
      );
      api.givenModelClass(
        'Box',
        typeParameters: [
          {'name': 'TCell', 'bound': 'IMergeable<TCell>'},
        ],
        attributes: {'cells': 'List<TCell>'},
        operations: [
          constructor('Box', {'cells': 'List<TCell>'}),
          {
            ...operation(
              'read',
              parameters: {'reader': 'R Function(List<TCell>)'},
              returns: 'R',
            ),
            'typeParameters': ['R'],
          },
        ],
      );
      api.givenModelClass(
        'TileBox',
        operations: [
          constructor('TileBox', {'cells': 'List<Tile>'}),
        ],
        relations: [relation('bind', 'Box', targetType: 'Box<Tile>')],
      );
      api.givenModelRecord('Move', '({int slot, Tile tile})');

      await api.whenCompared();

      api.thenTheyAgree();
    });

    test(
      'should_report_the_line_of_the_model_when_the_code_lacks_a_class',
      () async {
        api.givenCode('core/empty.dart', '');
        api.givenModelClass('Board');

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs(
          'missing-in-code',
          'Board',
          saying: ['model.json:4'],
        );
      },
    );

    test('should_report_the_file_and_line_of_the_code_when_the_model_lacks_a_class', () async {
      api.givenCode('core/board.dart', '\n\nclass Board {}');

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'missing-in-model',
        'Board',
        saying: ['lib/src/core/board.dart:3', 'exceptions.json'],
      );
    });

    test(
      'should_agree_when_an_exception_covers_the_class_the_model_lacks',
      () async {
        api.givenCode('core/board.dart', 'class Board {}');
        api.givenException('Board');

        await api.whenCompared();

        api.thenTheyAgree();
      },
    );

    test(
      'should_report_a_stale_exception_when_no_class_has_its_name',
      () async {
        api.givenCode('core/empty.dart', '');
        api.givenException('Board');

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs('stale-exception', 'Board');
      },
    );

    test(
      'should_report_the_place_when_the_class_is_in_another_folder',
      () async {
        api.givenCode('rules/board.dart', 'class Board {}');
        api.givenModelClass('Board', operations: [constructor('Board')]);

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs(
          'place',
          'Board',
          saying: ['game/core', 'game/rules'],
        );
      },
    );

    test('should_report_the_kind_when_the_model_draws_an_interface_and_the_code_has_a_class', () async {
      api.givenCode('core/board.dart', 'class Board {}');
      api.givenModelClass('Board', kind: 'interface');

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('kind', 'Board');
    });

    test('should_report_the_type_parameters_when_the_bound_differs', () async {
      api.givenCode('core/board.dart', 'class Board<TCell extends num> {}');
      api.givenModelClass(
        'Board',
        typeParameters: [
          {'name': 'TCell', 'bound': null},
        ],
        operations: [constructor('Board')],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'type-parameters',
        'Board',
        saying: ['TCell extends num'],
      );
    });

    test(
      'should_report_the_literals_when_an_enum_has_one_more_value',
      () async {
        api.givenCode('core/color.dart', 'enum Color { red, blue }');
        api.givenModelClass('Color', kind: 'enum', literals: ['red']);

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs('literals', 'Color');
      },
    );

    test('should_report_the_fields_when_a_record_differs', () async {
      api.givenCode('core/move.dart', 'typedef Move = ({int slot});');
      api.givenModelRecord('Move', '({String slot})');

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('fields', 'Move');
    });

    test(
      'should_report_the_bind_when_the_typedef_has_other_arguments',
      () async {
        api.givenCode(
          'core/board.dart',
          'class Box<T> {}\ntypedef Board = Box<int>;',
        );
        api.givenModelClass(
          'Box',
          typeParameters: [
            {'name': 'T', 'bound': null},
          ],
          operations: [constructor('Box')],
        );
        api.givenModelClass(
          'Board',
          operations: [constructor('Board')],
          relations: [relation('bind', 'Box', targetType: 'Box<String>')],
        );

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs(
          'bind',
          'Board',
          saying: ['Box<String>', 'Box<int>'],
        );
      },
    );
  });

  group('members', () {
    test(
      'should_agree_when_an_interface_specializes_another_interface',
      () async {
        api.givenCode('core/board.dart', '''
abstract interface class IBoard { void clear(); }
abstract interface class ISquareBoard implements IBoard { void fill(); }
''');
        api.givenModelClass(
          'IBoard',
          kind: 'interface',
          operations: [operation('clear')],
        );
        api.givenModelClass(
          'ISquareBoard',
          kind: 'interface',
          operations: [operation('fill')],
          relations: [relation('generalization', 'IBoard')],
        );

        await api.whenCompared();

        api.thenTheyAgree();
      },
    );

    test('should_report_the_supertype_when_the_code_does_not_implement_the_interface', () async {
      api.givenCode(
        'core/board.dart',
        'abstract interface class IBoard {}\nclass Board {}',
      );
      api.givenModelClass('IBoard', kind: 'interface');
      api.givenModelClass(
        'Board',
        operations: [constructor('Board')],
        relations: [relation('realization', 'IBoard')],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'supertype',
        'Board',
        saying: ['implements IBoard', 'the code does not'],
      );
    });

    test('should_report_the_supertype_when_the_model_does_not_draw_the_inheritance', () async {
      api.givenCode(
        'core/board.dart',
        'class Grid {}\nclass Board extends Grid {}',
      );
      api.givenModelClass('Grid', operations: [constructor('Grid')]);
      api.givenModelClass('Board', operations: [constructor('Board')]);

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'supertype',
        'Board',
        saying: ['extends Grid', 'the model does not'],
      );
    });

    test('should_report_the_attribute_when_the_code_lacks_the_field', () async {
      api.givenCode('core/board.dart', 'class Board {}');
      api.givenModelClass(
        'Board',
        attributes: {'size': 'int'},
        operations: [constructor('Board')],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('attribute-missing-in-code', 'Board.size');
    });

    test(
      'should_report_the_attribute_when_the_model_lacks_the_field',
      () async {
        api.givenCode(
          'core/board.dart',
          'class Board { final int _size = 3; }',
        );
        api.givenModelClass('Board', operations: [constructor('Board')]);

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs('attribute-missing-in-model', 'Board.size');
      },
    );

    test('should_report_the_attribute_type_when_it_differs', () async {
      api.givenCode('core/board.dart', 'class Board { final int _size = 3; }');
      api.givenModelClass(
        'Board',
        attributes: {'size': 'String'},
        operations: [constructor('Board')],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('attribute-type', 'Board.size');
    });

    test('should_report_a_writable_attribute_when_another_class_could_change_the_field', () async {
      api.givenCode('core/board.dart', 'class Board { int size = 3; }');
      api.givenModelClass(
        'Board',
        attributes: {'size': 'int'},
        operations: [
          constructor('Board'),
          operation('size', returns: 'int'),
        ],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('attribute-writable', 'Board.size');
    });

    test('should_report_the_constructor_when_its_parameters_differ', () async {
      api.givenCode('core/board.dart', 'class Board { Board(int size); }');
      api.givenModelClass('Board', operations: [constructor('Board')]);

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'signature',
        'Board.Board',
        saying: ['Board(size : int)'],
      );
    });

    test('should_report_the_operation_when_the_code_lacks_it', () async {
      api.givenCode('core/board.dart', 'class Board {}');
      api.givenModelClass(
        'Board',
        operations: [constructor('Board'), operation('clear')],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('operation-missing-in-code', 'Board.clear');
    });

    test('should_report_the_operation_when_the_model_lacks_it', () async {
      api.givenCode('core/board.dart', 'class Board { void clear() {} }');
      api.givenModelClass('Board', operations: [constructor('Board')]);

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('operation-missing-in-model', 'Board.clear');
    });

    test('should_report_the_signature_when_the_return_type_differs', () async {
      api.givenCode('core/board.dart', 'class Board { bool clear() => true; }');
      api.givenModelClass(
        'Board',
        operations: [constructor('Board'), operation('clear')],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'signature',
        'Board.clear',
        saying: ['clear() : void', 'clear() : bool'],
      );
    });

    test('should_report_the_visibility_when_the_model_says_public_and_the_code_private', () async {
      api.givenCode(
        'core/board.dart',
        'class Board { void _clear() {} void reset() => _clear(); }',
      );
      api.givenModelClass(
        'Board',
        operations: [
          constructor('Board'),
          operation('clear'),
          operation('reset'),
        ],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('visibility', 'Board.clear');
    });
  });

  group('relations', () {
    test('should_report_the_relation_when_no_field_has_its_role', () async {
      api.givenCode('core/board.dart', 'class Cell {}\nclass Board {}');
      api.givenModelClass('Cell', operations: [constructor('Cell')]);
      api.givenModelClass(
        'Board',
        operations: [constructor('Board')],
        relations: [
          relation('composition', 'Cell', role: 'cells', multiplicity: '*'),
        ],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'relation',
        'Board → Cell',
        saying: ['cells'],
      );
    });

    test('should_report_the_multiplicity_when_the_field_holds_one_and_the_model_says_many', () async {
      api.givenCode(
        'core/board.dart',
        'class Cell {}\nclass Board { final Cell _cell = Cell(); }',
      );
      api.givenModelClass('Cell', operations: [constructor('Cell')]);
      api.givenModelClass(
        'Board',
        attributes: {'cell': 'Cell'},
        operations: [constructor('Board')],
        relations: [
          relation('composition', 'Cell', role: 'cell', multiplicity: '*'),
        ],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('multiplicity', 'Board → Cell');
    });

    test(
      'should_report_the_relation_when_the_code_never_creates_the_target',
      () async {
        api.givenCode(
          'core/board.dart',
          'class Cell {}\nclass Board { void place(Cell cell) {} }',
        );
        api.givenModelClass('Cell', operations: [constructor('Cell')]);
        api.givenModelClass(
          'Board',
          operations: [
            constructor('Board'),
            operation('place', parameters: {'cell': 'Cell'}),
          ],
          relations: [relation('association', 'Cell', label: 'creates')],
        );

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs(
          'relation',
          'Board → Cell',
          saying: ['calls no constructor'],
        );
      },
    );

    test(
      'should_agree_when_a_private_helper_of_the_file_creates_the_target',
      () async {
        api.givenCode(
          'core/board.dart',
          'class Cell {}\nObject _cell() => Cell();\nclass Board { void fill() => _cell(); }',
        );
        api.givenModelClass('Cell', operations: [constructor('Cell')]);
        api.givenModelClass(
          'Board',
          operations: [constructor('Board'), operation('fill')],
          relations: [relation('association', 'Cell', label: 'creates')],
        );

        await api.whenCompared();

        api.thenTheyAgree();
      },
    );

    test(
      'should_report_the_relation_when_the_code_never_refers_to_the_target',
      () async {
        api.givenCode('core/board.dart', 'class Cell {}\nclass Board {}');
        api.givenModelClass('Cell', operations: [constructor('Cell')]);
        api.givenModelClass(
          'Board',
          operations: [constructor('Board')],
          relations: [relation('association', 'Cell', label: 'uses')],
        );

        await api.whenCompared();

        api.thenTheOnlyDifferenceIs(
          'relation',
          'Board → Cell',
          saying: ['never refers to it'],
        );
      },
    );
  });

  group('widgets', () {
    const flutter = 'class Widget {}\nclass State<T> {}\n';

    test('should_leave_out_a_painter_when_the_project_holds_widgets', () async {
      api.givenProjectWithWidgets();
      api.givenCode('rendering/tile_painter.dart', 'class TilePainter {}');

      await api.whenCompared();

      api.thenTheyAgree();
    });

    test('should_ask_for_a_driver_when_the_project_holds_widgets', () async {
      api.givenProjectWithWidgets();
      api.givenCode('platform/system_clock.dart', 'class SystemClock {}');

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs('missing-in-model', 'SystemClock');
    });

    test('should_read_a_screen_and_its_state_as_one_class_when_build_is_in_the_state', () async {
      api.givenProjectWithWidgets();
      api.givenCode(
        'core/home_screen.dart',
        '${flutter}class HomeScreen extends Widget { HomeScreen(this.title); final String title; }\nclass _HomeState extends State<HomeScreen> { int _tab = 0; Widget build() { _tab++; return Widget(); } }',
      );
      api.givenModelClass(
        'HomeScreen',
        attributes: {'title': 'String'},
        operations: [
          constructor('HomeScreen', {'title': 'String'}),
          operation('build', returns: 'Widget'),
        ],
        relations: [relation('generalization', 'Widget')],
      );
      api.givenModelClass('Widget', operations: [constructor('Widget')]);
      api.givenModelClass(
        'State',
        typeParameters: [
          {'name': 'T', 'bound': null},
        ],
        operations: [constructor('State')],
      );

      await api.whenCompared();

      api.thenTheyAgree();
    });

    test('should_report_the_field_of_a_screen_when_its_state_has_one_with_the_same_name', () async {
      api.givenProjectWithWidgets();
      api.givenCode(
        'core/home_screen.dart',
        '${flutter}class HomeScreen extends Widget { HomeScreen(this.level); final int level; }\nclass _HomeState extends State<HomeScreen> { int _level = 0; int build() => _level++; }',
      );
      api.givenModelClass(
        'HomeScreen',
        operations: [
          constructor('HomeScreen', {'level': 'int'}),
          operation('build', returns: 'int'),
        ],
        relations: [relation('generalization', 'Widget')],
      );
      api.givenModelClass('Widget', operations: [constructor('Widget')]);
      api.givenModelClass(
        'State',
        typeParameters: [
          {'name': 'T', 'bound': null},
        ],
        operations: [constructor('State')],
      );

      await api.whenCompared();

      api.thenTheOnlyDifferenceIs(
        'attribute-missing-in-model',
        'HomeScreen.level',
      );
    });
  });
}
