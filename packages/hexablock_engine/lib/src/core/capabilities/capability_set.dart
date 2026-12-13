import '../errors/invalid_value_error.dart';
import 'redoable.dart';
import 'timed.dart';
import 'undoable.dart';

/// The optional capabilities of one game (C-21, C-20, C-22).
///
/// A capability the game lacks is absent, and the set answers for it: [undo]
/// and [redo] answer false and do nothing, [canUndo] and [canRedo] answer
/// false, [elapsedSeconds] answers 0 when the game is not timed. So the game
/// session asks the set and never checks for an absent capability or the
/// type of the variant (tell, don't ask). [hidesBoardWhilePaused] is the game
/// rule FIT-6, decided by the variant's factory.
class CapabilitySet {
  /// Creates the set: [redoable] only with [undoable] (check
  /// `capability-redo`), [hidesBoardWhilePaused] only with a [timer] (check
  /// `capability-hidden-board`).
  CapabilitySet({
    required IUndoable? undoable,
    required IRedoable? redoable,
    required ITimed? timer,
    required bool hidesBoardWhilePaused,
  }) : _undoable = undoable,
       _redoable = redoable,
       _timer = timer,
       _hidesBoardWhilePaused = hidesBoardWhilePaused {
    if (redoable != null && undoable == null) {
      throw InvalidValueError(
        'a game cannot redo without undo',
        'capability-redo',
      );
    }
    if (hidesBoardWhilePaused && timer == null) {
      throw InvalidValueError(
        'only a timed game hides its board while paused',
        'capability-hidden-board',
      );
    }
  }

  /// A game without optional capabilities.
  CapabilitySet.none()
    : this(
        undoable: null,
        redoable: null,
        timer: null,
        hidesBoardWhilePaused: false,
      );

  final IUndoable? _undoable;
  final IRedoable? _redoable;
  final ITimed? _timer;
  final bool _hidesBoardWhilePaused;

  /// The redo of this game, for what saves its history; absent when the game
  /// has none.
  IRedoable? get redoable => _redoable;

  /// The timer of this game, for what saves its time; absent when the game is
  /// not timed.
  ITimed? get timer => _timer;

  /// Whether the game offers undo at all, so the screen shows the button
  /// even while there is nothing to undo.
  bool get offersUndo => _undoable != null;

  /// Whether the game offers redo at all.
  bool get offersRedo => _redoable != null;

  /// Whether the game can undo a move now.
  bool get canUndo => _undoable?.canUndo ?? false;

  /// Undoes the last move when the game can; answers whether it was restored.
  bool undo() {
    final undoable = _undoable;
    if (undoable == null || !undoable.canUndo) {
      return false;
    }
    return undoable.undo();
  }

  /// Whether the game can redo a move now.
  bool get canRedo => _redoable?.canRedo ?? false;

  /// Redoes the last undone move when the game can; answers whether it was
  /// restored.
  bool redo() {
    final redoable = _redoable;
    if (redoable == null || !redoable.canRedo) {
      return false;
    }
    return redoable.redo();
  }

  /// Whether the game measures its time.
  bool get isTimed => _timer != null;

  /// The time played in whole seconds; 0 when the game is not timed.
  int get elapsedSeconds => _timer?.elapsedSeconds ?? 0;

  /// Whether the time counts now; false when the game is not timed.
  bool get isTimeRunning => _timer?.isRunning ?? false;

  /// Whether the board is hidden while the game is paused (FIT-6).
  bool get hidesBoardWhilePaused => _hidesBoardWhilePaused;
}
