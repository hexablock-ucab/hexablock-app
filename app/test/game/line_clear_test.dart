import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/line_clear.dart';
import 'package:hexablock_app/game/motion_cue.dart';
import 'package:hexablock_app/theme/onix_motion.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// A domino placed on (0, 0) and (1, 0) completes two lines that cross it:
/// five cells go, two of them one step away and one two steps away (LINES-2).
final _before = BoardView([
  _cell(0, 0, 'r'),
  _cell(1, 0, 'r'),
  _cell(2, 0, 'c'),
  _cell(0, 1, 'y'),
  _cell(0, 2, 'y'),
  _cell(3, -1, 'g'),
]);

const _placed = [
  [0, 0],
  [1, 0],
];

final _combo = <Effect>[
  (
    kind: 'lines-cleared',
    cells: const [
      [0, 0],
      [1, 0],
      [2, 0],
      [0, 1],
      [0, 2],
    ],
    amount: 2,
  ),
];

final _topology = HexTopology();

LineClear _clear(List<Effect> effects, {bool reduced = false}) =>
    LineClear(_before, _placed, effects, _topology, reduced: reduced);

void main() {
  test('should_cue_the_wave_ring_by_ring_when_lines_are_cleared', () {
    final clear = _clear(_combo);

    final struck = clear.cues.firstWhere((c) => c.kind == CueKind.linesStruck);
    final leaving = clear.cues.where((c) => c.kind == CueKind.cellLeaves);
    final rings = clear.cues.where((c) => c.kind == CueKind.ringLeaves);
    final gone = clear.cues.firstWhere((c) => c.kind == CueKind.linesGone);

    expect((struck.at.inMilliseconds, struck.amount), (180, 2));
    expect(
      [for (final c in leaving) (c.at.inMilliseconds, c.step)],
      [(260, 0), (260, 0), (290, 1), (290, 1), (320, 2)],
    );
    expect([for (final c in rings) c.step], [0, 1, 2]);
    expect((gone.at.inMilliseconds, gone.cells.length), (500, 5));
  });

  test(
    'should_end_on_the_board_without_the_lines_when_the_wave_has_played',
    () {
      final clear = _clear(_combo);

      final last = clear.frameAt(clear.duration);

      expect(clear.duration, const Duration(milliseconds: 500));
      expect(_fills(last.board), {
        (0, 0): '',
        (1, 0): '',
        (2, 0): '',
        (0, 1): '',
        (0, 2): '',
        (3, -1): 'g',
      });
      expect(last.cells, isEmpty);
      expect(last.shake, Offset.zero);
    },
  );

  test(
    'should_seat_each_placed_cell_from_a_little_larger_when_the_piece_lands',
    () {
      final clear = _clear(const []);

      final start = clear.frameAt(Duration.zero);
      final lowest = clear.frameAt(const Duration(milliseconds: 96));

      expect(clear.duration, const Duration(milliseconds: 175));
      expect([for (final c in start.cells) c.scale], [1.04, 1.04]);
      expect(lowest.cells.first.scale, closeTo(.96, 1e-9));
      expect(_fills(lowest.board)[(0, 0)], '');
    },
  );

  test('should_pause_then_shake_and_light_the_lines_when_two_lines_clear', () {
    final clear = _clear(_combo);

    final paused = clear.frameAt(const Duration(milliseconds: 170));
    final lit = clear.frameAt(const Duration(milliseconds: 220));

    expect(paused.shake, Offset.zero);
    expect(lit.shake, isNot(Offset.zero));
    expect(lit.cells, hasLength(5));
    expect(lit.cells.every((c) => (c.light - .5).abs() < 1e-9), isTrue);
  });

  test(
    'should_shrink_the_cells_ring_by_ring_from_the_piece_when_the_wave_runs',
    () {
      final clear = _clear(_combo);

      final frame = clear.frameAt(const Duration(milliseconds: 440));
      final scales = {for (final c in frame.cells) (c.at[0], c.at[1]): c.scale};

      expect(scales.containsKey((0, 0)), isFalse);
      expect(scales[(0, 2)], greaterThan(1));
      expect(scales[(2, 0)], lessThan(1.12));
    },
  );

  test('should_cue_one_note_when_motion_is_reduced', () {
    final clear = _clear(_combo, reduced: true);

    final rings = clear.cues.where((c) => c.kind == CueKind.ringLeaves);

    expect([for (final c in rings) (c.at, c.step)], [(Duration.zero, 0)]);
  });

  test(
    'should_fade_the_lines_without_seat_or_shake_when_motion_is_reduced',
    () {
      final clear = _clear(_combo, reduced: true);

      final frame = clear.frameAt(const Duration(milliseconds: 100));

      expect(clear.duration, OnixMotion.reducedClear);
      expect(frame.shake, Offset.zero);
      expect(frame.cells.every((c) => c.scale == 1 && c.opacity == .5), isTrue);
    },
  );

  test('should_enter_hold_and_rise_away_when_a_combo_label_plays', () {
    final entering = LineClear.labelAt(Duration.zero);
    final held = LineClear.labelAt(const Duration(milliseconds: 400));
    final gone = LineClear.labelAt(LineClear.labelLength);

    expect((entering.opacity, entering.scale), (0, .92));
    expect((held.opacity, held.scale, held.rise), (1, 1, 0));
    expect((gone.opacity, gone.rise), (0, 12));
  });

  test('should_tell_the_lines_a_drop_would_fill_when_it_is_still_held', () {
    final empty = {
      Coordinate([0, 0]),
      Coordinate([1, 0]),
    };
    final board = BoardView([
      for (final at in _topology.regularShape(1))
        _cell(at.component(0), at.component(1), empty.contains(at) ? '' : 'r'),
    ]);

    final rows = LineClear.rowsFilledBy(
      const [
        [0, 0],
      ],
      board,
      _topology,
    );

    expect(rows, hasLength(2));
    expect(rows.map((row) => row.length), everyElement(3));
  });
}

CellView _cell(int q, int r, String fills) =>
    CellView([q, r], [for (final f in fills.split('')) f], '', const []);

Map<(int, int), String> _fills(BoardView board) => {
  for (final cell in board.cells)
    (cell.position[0], cell.position[1]): cell.fills.join(),
};
