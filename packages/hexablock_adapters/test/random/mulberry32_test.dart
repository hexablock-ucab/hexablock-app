import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/random_mother.dart';

/// The next [count] outputs of [source] and the source after them.
({List<int> values, IRandomSource next}) drawMany(
  IRandomSource source,
  int count,
) {
  final values = <int>[];
  var current = source;
  for (var i = 0; i < count; i++) {
    final draw = current.next();
    values.add(draw.value);
    current = draw.next;
  }
  return (values: values, next: current);
}

/// The first [count] stacks of a Sort tray (SORT-8): a size, then each tile
/// bottom first.
({List<List<String>> stacks, IRandomSource next}) drawStacks(
  IRandomSource source, {
  required int count,
  required List<String> colors,
  required int minSize,
  required int maxSize,
}) {
  final stacks = <List<String>>[];
  var current = source;
  for (var s = 0; s < count; s++) {
    final size = current.nextBelow(maxSize - minSize + 1);
    current = size.next;
    final stack = <String>[];
    for (var t = 0; t < minSize + size.value; t++) {
      final color = current.nextBelow(colors.length);
      current = color.next;
      stack.add(colors[color.value]);
    }
    stacks.add(stack);
  }
  return (stacks: stacks, next: current);
}

Matcher throwsInvalidValue(String check) =>
    throwsA(isA<InvalidValueError>().having((e) => e.check, 'check', check));

void main() {
  group('Mulberry32 shared test vector (docs/domain-model.md §9, MD-10)', () {
    test('should_match_the_shared_vector_when_seeded_with_zero', () {
      final source = RandomMother.seeded(0);

      final drawn = drawMany(source, 5);

      expect(drawn.values, [
        1144304738,
        1416247,
        958946056,
        627933444,
        2007157716,
      ]);
      expect(drawn.next.state, 567894473);
    });

    test('should_match_the_shared_vector_when_seeded_with_1001', () {
      final source = RandomMother.seeded(1001);

      final drawn = drawMany(source, 5);

      expect(drawn.values, [
        606341916,
        1148489751,
        477154826,
        1429770400,
        2821583145,
      ]);
      expect(drawn.next.state, 567895474);
    });

    test(
      'should_draw_the_three_stacks_of_hexa_sort_001_when_seeded_with_its_seed',
      () {
        final source = RandomMother.hexaSort001();

        final drawn = drawStacks(
          source,
          count: 3,
          colors: const ['red', 'cyan', 'green'],
          minSize: 1,
          maxSize: 4,
        );

        expect(drawn.stacks, [
          ['red'],
          ['cyan', 'red', 'red'],
          ['cyan', 'red'],
        ]);
        expect(drawn.next.state, 3599191430);
      },
    );
  });

  group('Mulberry32 as an immutable source', () {
    test('should_give_the_same_value_when_drawing_twice_from_one_source', () {
      final source = RandomMother.seeded(42);

      final first = source.next();
      final second = source.next();

      expect(second.value, first.value);
      expect(second.next.state, first.next.state);
    });

    test(
      'should_continue_the_same_sequence_when_restored_at_a_saved_state',
      () {
        final saved = drawMany(RandomMother.seeded(1001), 2).next;

        final drawn = drawMany(saved.atState(saved.state), 3);

        expect(drawn.values, [477154826, 1429770400, 2821583145]);
      },
    );

    test('should_refuse_the_state_when_it_is_outside_32_bits', () {
      const outOfRange = 0x100000000;

      void act() => RandomMother.atState(outOfRange);

      expect(act, throwsInvalidValue('random-state'));
    });

    test('should_refuse_the_state_when_it_is_negative', () {
      const negative = -1;

      void act() => RandomMother.atState(negative);

      expect(act, throwsInvalidValue('random-state'));
    });

    test('should_refuse_the_seed_when_it_is_outside_32_bits', () {
      final source = RandomMother.seeded();

      void act() => source.seeded(0x100000000);

      expect(act, throwsInvalidValue('random-state'));
    });
  });

  group('Mulberry32 ranges', () {
    test('should_answer_below_the_bound_when_drawing_a_thousand_values_below_seven', () {
      var source = RandomMother.seeded(7);
      final values = <int>[];

      for (var i = 0; i < 1000; i++) {
        final draw = source.nextBelow(7);
        values.add(draw.value);
        source = draw.next;
      }

      expect(values, everyElement(allOf(greaterThanOrEqualTo(0), lessThan(7))));
      expect(values.toSet(), hasLength(7));
    });

    test('should_refuse_the_bound_when_it_is_zero', () {
      final source = RandomMother.seeded();

      void act() => source.nextBelow(0);

      expect(act, throwsArgumentError);
    });
  });
}
