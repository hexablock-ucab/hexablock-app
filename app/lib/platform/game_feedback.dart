/// A moment of the game the player feels, hears or both.
enum GameMoment {
  /// A button or a card is touched.
  tap,

  /// A switch is touched.
  toggle,

  /// A game opens from the home screen.
  screen,

  /// A piece leaves its place under the finger.
  lift,

  /// A placed piece leaves the board under the finger.
  take,

  /// The held piece is over another cell where it fits.
  target,

  /// A piece lands on the board.
  drop,

  /// A piece snaps into the figure.
  snap,

  /// A piece goes back where it was.
  back,

  /// The tray starts to fill again.
  refill,

  /// A new piece comes into the tray.
  trayPiece,

  /// A tile of a block lands on another stack.
  tileLands,

  /// A tile of a removed block leaves.
  tileLeaves,

  /// The last tile of a removed block has left.
  blockGone,

  /// An orb reaches the HUD.
  orb,

  /// A ring of the wave that clears the lines starts to leave.
  ringLeaves,

  /// One line is cleared.
  line,

  /// Several lines at once, or a streak.
  combo,

  /// The tiles slide.
  slide,

  /// Two tiles merge.
  merge,

  /// Two tiles merge into 256 or more.
  greatMerge,

  /// A new tile appears.
  spawn,

  /// The game reaches its target.
  goal,

  /// A move is undone or redone.
  undo,

  /// A piece turns.
  turn,

  /// A column of a completed figure rises.
  columnRises,

  /// The wave of a completed figure has passed.
  figureDone,

  /// An earned star lights.
  star,

  /// The last earned star lights.
  lastStar,

  /// The level is won.
  won,

  /// The game is lost.
  lost,
}

/// Who answers the moments of the game: the vibration and the sound
/// (Observer, assignment §3.3).
abstract interface class IMomentListener {
  /// [moment] happens now, the [step]th of its run. [note] is the pitch it
  /// has in that run, or the lines or the value it is about, and [streak] how
  /// many moves in a row have done the same.
  void onMoment(
    GameMoment moment, {
    required int step,
    required int note,
    required int streak,
  });
}

/// Tells its listeners each [GameMoment] when the player sees it. The events
/// of a move are known at once, but its animations play them one by one, so
/// the screen gives the moments and does not know who answers them.
class GameFeedback {
  /// The feedback that [listeners] answer.
  const GameFeedback(this._listeners);

  final List<IMomentListener> _listeners;

  /// Gives [moment] ([IMomentListener.onMoment]).
  void give(GameMoment moment, {int step = 0, int note = 0, int streak = 1}) {
    for (final listener in _listeners) {
      listener.onMoment(moment, step: step, note: note, streak: streak);
    }
  }
}
