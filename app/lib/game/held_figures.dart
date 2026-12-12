import 'package:hexablock_application/hexablock_application.dart';

/// The figures the HUD still shows from before a move while the move plays
/// (spec §7.2, §7.3, §7.5): the score, the goal and the best score wait for
/// the orbs that bring them, though the session already has the new ones.
class HeldFigures {
  Map<String, StatLine> _held = const {};
  int _move = 0;

  static const _counted = {
    FigureShape.score,
    FigureShape.goal,
    FigureShape.best,
  };

  /// Keeps what [figures] show from now on, only the score, the goal and
  /// the best score unless [all], and answers the number of the move that
  /// keeps them.
  int hold(List<StatLine> figures, {required bool all}) {
    _held = {
      for (final figure in figures)
        if (all || _counted.contains(figure.shape)) figure.labelKey: figure,
    };
    return ++_move;
  }

  /// Adds [points] to the score and [goals] to the goal kept for [move];
  /// nothing when another move keeps the figures.
  void add(int move, {int points = 0, int goals = 0}) {
    if (move != _move) {
      return;
    }
    _held = {
      for (final MapEntry(:key, value: figure) in _held.entries)
        key: switch (figure.shape) {
          FigureShape.score => _raised(figure, points),
          FigureShape.goal => _raised(figure, goals),
          _ => figure,
        },
    };
  }

  /// Shows the figures of the session again, unless another move keeps
  /// them.
  void release(int move) {
    if (move == _move) {
      _held = const {};
    }
  }

  /// Shows the figures of the session again, whatever keeps them.
  void clear() => release(_move);

  /// What the HUD shows for the [current] figures of the session.
  List<StatLine> over(List<StatLine> current) => [
    for (final figure in current) _held[figure.labelKey] ?? figure,
  ];

  static StatLine _raised(StatLine figure, int by) => (
    labelKey: figure.labelKey,
    value: '${(int.tryParse(figure.value) ?? 0) + by}',
    shape: figure.shape,
    total: figure.total,
    clockLimit: figure.clockLimit,
    noteKey: figure.noteKey,
    noteArgs: figure.noteArgs,
  );
}
