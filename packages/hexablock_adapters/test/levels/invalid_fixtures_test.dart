import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';

Matcher _check(String check) =>
    throwsA(isA<InvalidValueError>().having((e) => e.check, 'check', check));

void main() {
  final fit = LevelFileMother.fitMapper();
  final sort = LevelFileMother.sortMapper();

  test('should_fail_in_the_same_check_as_the_api_when_each_invalid_fixture_is_read', () {
    final cases = <String, (Object Function(String), Matcher)>{
      'fit-area-mismatch.json': (fit.toLevel, _check('F3')),
      'fit-ring-hole.json': (fit.toLevel, _check('F1')),
      'gameid-mismatch.json': (fit.toLevel, _check('L1')),
      'sort-min-gt-max.json': (sort.toLevel, _check('S1')),
      'sort-thresholds-ascending.json': (sort.toLevel, _check('S2')),
      'unknown-topology.json': (sort.toLevel, _check('board.topology')),
      'sort-unknown-color.json': (sort.toLevel, _check('payload.tray.colors')),
      'not-json.json': (fit.toLevel, throwsA(isA<FormatException>())),
    };

    for (final MapEntry(key: name, value: (read, expected)) in cases.entries) {
      final document = LevelFileMother.fixture(name);

      expect(() => read(document), expected, reason: name);
    }
  });

  test('should_build_the_level_when_only_the_json_schema_refuses_a_field', () {
    final unknownField = LevelFileMother.fixture('fit-unknown-field.json');

    final level = fit.toLevel(unknownField);

    expect(level, isNotNull);
  });

  test(
    'should_build_the_level_when_only_the_json_schema_refuses_its_solution',
    () {
      final badSolution = LevelFileMother.fixture('fit-bad-solution.json');

      final level = fit.toLevel(badSolution);

      expect(level, isNotNull);
    },
  );
}
