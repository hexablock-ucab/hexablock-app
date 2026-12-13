import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/merge_slide.dart';
import 'package:hexablock_app/game/motion_cue.dart';
import 'package:hexablock_application/hexablock_application.dart';

/// Three 2s on a row swipe east: the two nearest the edge merge into a 4 on
/// (2, 0), the third stops on (1, 0), and a 2 spawns on (0, -2) (MERGE-2).
final _before = _board({(-2, 0): '2', (-1, 0): '2', (0, 0): '2'});
final _after = _board({(1, 0): '2', (2, 0): '4', (0, -2): '2'});

final _effects = <Effect>[
  (
    kind: 'tiles-slid',
    cells: const [
      [0, 0],
      [2, 0],
      [-1, 0],
      [2, 0],
      [-2, 0],
      [1, 0],
    ],
    amount: 3,
  ),
  (
    kind: 'tiles-merged',
    cells: const [
      [2, 0],
    ],
    amount: 0,
  ),
  (
    kind: 'tile-spawned',
    cells: const [
      [0, -2],
    ],
    amount: 0,
  ),
];

MergeSlide _slide({bool reduced = false}) =>
    MergeSlide(_before, _after, _effects, reduced: reduced);

void main() {
  test('should_cue_each_merge_and_the_new_tile_when_the_swipe_merges', () {
    final slide = _slide();

    final cues = slide.cues;

    expect(
      [for (final c in cues) (c.kind, c.at.inMilliseconds, c.amount)],
      [
        (CueKind.tileMerges, 120, 4),
        (CueKind.tilesMerged, 300, 4),
        (CueKind.tileSpawns, 380, 0),
      ],
    );
  });

  test('should_widen_a_ring_around_the_tile_when_a_merge_makes_256', () {
    final slide = MergeSlide(
      _board({(-1, 0): '128', (0, 0): '128'}),
      _board({(2, 0): '256', (0, -2): '2'}),
      _effects,
    );

    final start = slide.frameAt(const Duration(milliseconds: 146));
    final later = slide.frameAt(const Duration(milliseconds: 325));

    expect(start.rings.single.progress, closeTo(0, .02));
    expect(later.rings.single.progress, inExclusiveRange(.8, 1));
    expect(later.rings.single.at, [2, 0]);
    expect(_slide().frameAt(const Duration(milliseconds: 200)).rings, isEmpty);
  });

  test('should_end_on_the_board_the_rules_left_when_the_swipe_has_played', () {
    final slide = _slide();

    final last = slide.frameAt(slide.duration);

    expect(slide.duration, const Duration(milliseconds: 560));
    expect(_labels(last.board), _labels(_after));
    expect(last.tiles, isEmpty);
  });

  test(
    'should_stretch_every_moving_tile_along_the_swipe_when_it_is_halfway',
    () {
      final slide = _slide();

      final frame = slide.frameAt(const Duration(milliseconds: 60));

      expect(frame.tiles, hasLength(3));
      expect(frame.tiles.every((t) => t.label == '2'), isTrue);
      expect(frame.tiles.first.progress, closeTo(.875, 1e-3));
      expect(frame.tiles.every((t) => t.stretch > 0), isTrue);
      expect(_labels(frame.board).values.toSet(), {''});
    },
  );

  test(
    'should_pulse_the_merged_tile_and_swap_its_number_when_the_slide_ends',
    () {
      final slide = _slide();

      final frame = slide.frameAt(const Duration(milliseconds: 145));
      final merged = frame.tiles.single;

      expect(merged.to, [2, 0]);
      expect(merged.label, '4');
      expect(merged.oldLabel, '2');
      expect(merged.labelOpacity, closeTo(.5, 1e-9));
      expect(merged.light, lessThan(.5));
      expect(_labels(frame.board)[(1, 0)], '2');
      expect(_labels(frame.board)[(0, -2)], '');
    },
  );

  test('should_grow_the_new_tile_from_nothing_when_the_merges_are_over', () {
    final slide = _slide();

    final early = slide.frameAt(const Duration(milliseconds: 370));
    final growing = slide.frameAt(const Duration(milliseconds: 430));

    expect(early.tiles, isEmpty);
    expect(_labels(early.board)[(0, -2)], '');
    expect(growing.tiles.single.to, [0, -2]);
    expect(growing.tiles.single.scale, inExclusiveRange(0, 1.2));
  });

  test(
    'should_slide_without_stretch_and_fade_the_new_tile_when_motion_is_reduced',
    () {
      final slide = _slide(reduced: true);

      final moving = slide.frameAt(const Duration(milliseconds: 40));
      final fading = slide.frameAt(const Duration(milliseconds: 340));

      expect(slide.duration, const Duration(milliseconds: 400));
      expect(moving.tiles.every((t) => t.stretch == 0), isTrue);
      expect(fading.tiles.single.scale, 1);
      expect(fading.tiles.single.opacity, closeTo(.5, 1e-9));
    },
  );
}

BoardView _board(Map<(int, int), String> labels) => BoardView([
  for (final at in const [(-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0), (0, -2)])
    CellView([at.$1, at.$2], const [], labels[at] ?? '', const []),
]);

Map<(int, int), String> _labels(BoardView board) => {
  for (final cell in board.cells)
    (cell.position[0], cell.position[1]): cell.label,
};
