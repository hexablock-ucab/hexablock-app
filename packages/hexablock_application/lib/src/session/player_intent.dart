import 'package:hexablock_engine/hexablock_engine.dart';

import 'gesture.dart';

/// What the player did on screen, independent of the variant (C-20, C-22,
/// FR-03): a request model.
///
/// A cell is the numbers of its position, as the renderer reads it; the
/// presenter builds the `Coordinate`. The values a gesture does not use are
/// 0 and an empty cell, and no presenter reads them.
class PlayerIntent {
  PlayerIntent._(
    Gesture gesture,
    List<int> cell,
    int slot,
    int direction,
    int steps,
  ) : _gesture = gesture,
      _cell = List.unmodifiable(cell),
      _slot = slot,
      _direction = direction,
      _steps = steps {
    if (slot < 0) {
      throw InvalidValueError('tray slot $slot is below 0', 'intent-slot');
    }
    if (direction < 0) {
      throw InvalidValueError(
        'direction $direction is below 0',
        'intent-direction',
      );
    }
    if (gesture == Gesture.rotate && steps == 0) {
      throw InvalidValueError('rotation steps cannot be 0', 'intent-steps');
    }
  }

  /// A tap on [cell] (Sort).
  static PlayerIntent tap(List<int> cell) =>
      PlayerIntent._(Gesture.tap, cell, 0, 0, 0);

  /// The tray piece of [slot] dropped on [cell] (Lines, Fit).
  static PlayerIntent drop(int slot, List<int> cell) =>
      PlayerIntent._(Gesture.drop, cell, slot, 0, 0);

  /// A swipe towards [direction] (Merge).
  static PlayerIntent swipe(int direction) =>
      PlayerIntent._(Gesture.swipe, const [], 0, direction, 0);

  /// The tray piece of [slot] turned by [steps] (positive right, negative left;
  /// Fit).
  static PlayerIntent rotate(int slot, [int steps = 1]) =>
      PlayerIntent._(Gesture.rotate, const [], slot, 0, steps);

  /// The piece on [cell] lifted back to the tray (Fit).
  static PlayerIntent lift(List<int> cell) =>
      PlayerIntent._(Gesture.lift, cell, 0, 0, 0);

  final Gesture _gesture;
  final List<int> _cell;
  final int _slot;
  final int _direction;
  final int _steps;

  /// The kind of gesture.
  Gesture get gesture => _gesture;

  /// The position of the cell it names.
  List<int> get cell => _cell;

  /// The tray slot it names.
  int get slot => _slot;

  /// The direction of a swipe.
  int get direction => _direction;

  /// The signed rotation steps of a rotate gesture.
  int get steps => _steps;
}
