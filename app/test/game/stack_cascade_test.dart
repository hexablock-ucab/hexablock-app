import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/motion_cue.dart';
import 'package:hexablock_app/game/stack_cascade.dart';
import 'package:hexablock_application/hexablock_application.dart';

/// The prototype's demo 0: the stack placed at (0, 0) starts a cascade that
/// removes two blocks of ten (SORT-1 to SORT-4).
final _before = BoardView([
  _cell(0, 0, 'rrccc'),
  _cell(0, -1, 'ooccccccc'),
  _cell(1, -1, 'roooo'),
  _cell(1, 0, 'yrrrrrrrr'),
]);

final _effects = <Effect>[
  _effect('stack-transferred', [(0, 0), (0, -1)], 3),
  _effect('block-removed', [(0, -1)], 10),
  _effect('stack-transferred', [(0, -1), (1, -1)], 2),
  _effect('stack-transferred', [(0, 0), (1, 0)], 2),
  _effect('block-removed', [(1, 0)], 10),
];

void main() {
  test('should_end_on_the_board_the_rules_left_when_every_step_has_played', () {
    final cascade = StackCascade(_before, _effects);

    final last = cascade.frameAt(cascade.duration);

    expect(cascade.duration, const Duration(milliseconds: 2660));
    expect(_fills(last.board), {
      (0, 0): '',
      (0, -1): '',
      (1, -1): 'roooooo',
      (1, 0): 'y',
    });
    expect(last.flights, isEmpty);
  });

  test('should_fly_the_top_tile_first_and_hide_both_counts_when_a_transfer_is_halfway', () {
    final cascade = StackCascade(_before, _effects);

    final frame = cascade.frameAt(const Duration(milliseconds: 100));

    expect(_fills(frame.board)[(0, 0)], 'rr');
    expect(_labels(frame.board)[(0, 0)], '');
    expect(_labels(frame.board)[(0, -1)], '');
    expect(
      [for (final f in frame.flights) (f.fromLevel, f.toLevel)],
      [(4, 9), (3, 10), (2, 11)],
    );
  });

  test('should_light_the_block_before_it_leaves_when_it_reaches_ten_tiles', () {
    final cascade = StackCascade(_before, _effects);

    final frame = cascade.frameAt(const Duration(milliseconds: 450));

    expect(_labels(frame.board)[(0, -1)], '');
    expect(frame.loose, hasLength(10));
    expect(frame.loose.every((t) => t.light > 0 && t.scale == 1), isTrue);
  });

  test('should_cue_each_tile_as_it_lands_when_a_stack_is_transferred', () {
    final cascade = StackCascade(_before, _effects);

    final landing = cascade.cues.where((c) => c.kind == CueKind.tileLands);

    expect(
      [for (final c in landing.take(3)) (c.at.inMilliseconds, c.level, c.step)],
      [(260, 9, 0), (305, 10, 1), (350, 11, 2)],
    );
  });

  test(
    'should_cue_the_tiles_from_the_top_and_then_the_block_when_one_is_removed',
    () {
      final cascade = StackCascade(_before, _effects);

      final leaving = cascade.cues
          .where((c) => c.kind == CueKind.tileLeaves)
          .take(10);
      final gone = cascade.cues.firstWhere((c) => c.kind == CueKind.blockGone);

      expect(leaving.first.at, const Duration(milliseconds: 550));
      expect(
        [for (final c in leaving) c.level],
        [for (var level = 11; level >= 2; level--) level],
      );
      expect(gone.at, const Duration(milliseconds: 1200));
      expect((gone.level, gone.fill, gone.amount), (2, 'c', 10));
    },
  );
}

CellView _cell(int q, int r, String fills) =>
    CellView([q, r], fills.split(''), '${_topRun(fills)}', const []);

int _topRun(String fills) {
  var n = 0;
  while (n < fills.length && fills[fills.length - 1 - n] == fills.at(-1)) {
    n++;
  }
  return n;
}

Effect _effect(String kind, List<(int, int)> cells, int amount) => (
  kind: kind,
  cells: [
    for (final (q, r) in cells) [q, r],
  ],
  amount: amount,
);

Map<(int, int), String> _fills(BoardView board) => {
  for (final cell in board.cells)
    (cell.position[0], cell.position[1]): cell.fills.join(),
};

Map<(int, int), String> _labels(BoardView board) => {
  for (final cell in board.cells)
    (cell.position[0], cell.position[1]): cell.label,
};

extension on String {
  String at(int index) => this[length + index];
}
