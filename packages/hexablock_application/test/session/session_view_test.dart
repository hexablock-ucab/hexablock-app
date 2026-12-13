import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

void main() {
  test('should_give_back_every_value_when_the_screen_reads_the_view', () {
    final cell = CellView([0, 1], ['red', 'cyan'], '1', ['locked']);
    final piece = PieceView(
      2,
      [
        [0, 0],
        [1, 0],
      ],
      'piece-2',
      true,
      false,
    );

    final view = SessionView(
      BoardView([cell]),
      [piece],
      [
        (
          labelKey: 'hudMoves',
          value: '3',
          shape: FigureShape.plain,
          total: 0,
          clockLimit: 0,
          noteKey: 'hudPar',
          noteArgs: const {'n': '5'},
        ),
      ],
      PhaseKind.paused,
      true,
      true,
      false,
      42,
      TrayUse.pickAndRotate,
      ['hintKey'],
      offersUndo: true,
      offersRedo: false,
    );

    final shown = view.board.cells.single;
    expect(
      [shown.position, shown.fills, shown.label, shown.marks],
      [
        [0, 1],
        ['red', 'cyan'],
        '1',
        ['locked'],
      ],
    );
    expect(
      [
        view.tray.single.slot,
        view.tray.single.fill,
        view.tray.single.isPlaced,
        view.tray.single.canRotate,
      ],
      [2, 'piece-2', true, false],
    );
    expect(view.tray.single.cells, [
      [0, 0],
      [1, 0],
    ]);
    expect(view.stats.single.value, '3');
    expect(view.stats.single.noteArgs, {'n': '5'});
    expect([view.offersUndo, view.offersRedo], [true, false]);
    expect(
      [view.phase, view.boardHidden, view.canUndo, view.canRedo],
      [PhaseKind.paused, true, true, false],
    );
    expect(view.elapsedSeconds, 42);
    expect(
      [view.trayUse, view.hintKeys],
      [
        TrayUse.pickAndRotate,
        ['hintKey'],
      ],
    );
  });
}
