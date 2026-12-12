import '../../core/engine/game_rules.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import 'fit_state.dart';

const Validation _accepted = (accepted: true, reason: '');

/// A Hexa Fit move: place, relocate, remove or rotate one piece (FR-41, FR-42,
/// FIT-4, FIT-8).
///
/// Each kind validates itself against the state and applies itself through
/// the state's transition, so the rules delegate instead of switching over
/// the kinds. It is not a Command: undo is the Memento of FR-45.
sealed class FitMove {
  FitMove(int piece) : _piece = piece;

  final int _piece;

  /// Whether the move can be made on [state], and why not.
  Validation validate(FitState state);

  /// [state] after the move.
  FitState applyTo(FitState state);
}

/// Place a free piece, in its current orientation, with its origin at a cell
/// (FR-41).
class PlaceFitPiece extends FitMove {
  /// Place [piece] with its origin at [at].
  PlaceFitPiece(super.piece, Coordinate at) : _at = at;

  final Coordinate _at;

  @override
  Validation validate(FitState state) => state.canPlace(_piece, _at)
      ? _accepted
      : (accepted: false, reason: 'hexa-fit-cannot-place');

  @override
  FitState applyTo(FitState state) => state.withPlaced(_piece, _at);
}

/// Move a placed piece, in its current orientation, to another origin cell on
/// the figure in one atomic move (FR-41, FIT-4, FIT-8).
class RelocateFitPiece extends FitMove {
  /// Move placed [piece] to origin [at].
  RelocateFitPiece(super.piece, Coordinate at) : _at = at;

  final Coordinate _at;

  @override
  Validation validate(FitState state) => state.canRelocate(_piece, _at)
      ? _accepted
      : (accepted: false, reason: 'hexa-fit-cannot-place');

  @override
  FitState applyTo(FitState state) => state.withRelocated(_piece, _at);
}

/// Take a placed piece off the figure (FR-41).
class RemoveFitPiece extends FitMove {
  /// Remove [piece].
  RemoveFitPiece(super.piece);

  @override
  Validation validate(FitState state) => state.isPlaced(_piece)
      ? _accepted
      : (accepted: false, reason: 'hexa-fit-not-placed');

  @override
  FitState applyTo(FitState state) => state.withLifted(_piece);
}

/// Turn a free piece by some non-zero rotation steps (left or right), each
/// step counting one move (FR-42, FIT-2, FIT-4, FIT-7).
class RotateFitPiece extends FitMove {
  /// Turn [piece] by [steps] (positive or negative); refuses 0 steps (check
  /// `rotation-steps`).
  RotateFitPiece(super.piece, int steps) : _steps = steps {
    if (steps == 0) {
      throw InvalidValueError(
        'a rotation needs at least one step, not $steps',
        'rotation-steps',
      );
    }
  }

  final int _steps;

  @override
  Validation validate(FitState state) =>
      state.freePieces.any((piece) => piece.id == _piece)
      ? _accepted
      : (accepted: false, reason: 'hexa-fit-rotate-off-board');

  @override
  FitState applyTo(FitState state) => state.withRotated(_piece, _steps);
}
