import 'package:test/test.dart';

import '../support/level_file_mother.dart';

Matcher _formatErrorNaming(String field) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(field)),
);

void main() {
  final fit = LevelFileMother.fitMapper();

  test('should_name_the_field_when_a_common_field_is_missing', () {
    final document = LevelFileMother.fitWithout('version');

    void attempt() => fit.toLevel(document);

    expect(attempt, _formatErrorNaming('version'));
  });

  test('should_name_the_field_when_a_common_field_has_the_wrong_type', () {
    final document = LevelFileMother.fitWith('number', 'one');

    void attempt() => fit.toLevel(document);

    expect(attempt, _formatErrorNaming('number'));
  });

  test(
    'should_refuse_a_hexa_fit_figure_when_the_board_is_a_regular_region',
    () {
      final document = LevelFileMother.fitWith('board', {
        'topology': 'hex',
        'shape': {'kind': 'regular', 'radius': 2},
      });

      void attempt() => fit.toLevel(document);

      expect(attempt, _formatErrorNaming('cells'));
    },
  );
}
