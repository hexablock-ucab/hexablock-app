import 'package:flutter/services.dart';

/// How a moment of the game feels on the phone (spec §11).
enum _Touch { selection, light, medium, heavy }

/// A moment of the game the player feels.
enum GameMoment {
  /// A game opens from the home screen.
  screen(_Touch.selection),

  /// A piece leaves its place under the finger.
  lift(_Touch.selection),

  /// The held piece is over another cell where it fits.
  target(_Touch.selection),

  /// A piece lands on the board.
  drop(_Touch.medium),

  /// A piece snaps into the figure.
  snap(_Touch.medium),

  /// A piece goes back where it was.
  back(_Touch.light),

  /// A new piece comes into the tray.
  trayPiece(_Touch.selection),

  /// A tile of a block lands on another stack.
  tileLands(_Touch.light, every: 2),

  /// A tile of a removed block leaves.
  tileLeaves(_Touch.light, every: 2),

  /// The last tile of a removed block has left.
  blockGone(_Touch.heavy),

  /// An orb reaches the HUD.
  orb(_Touch.light),

  /// One line is cleared.
  line(_Touch.light),

  /// Several lines at once, or a streak.
  combo(_Touch.heavy),

  /// The tiles slide.
  slide(_Touch.selection),

  /// Two tiles merge.
  merge(_Touch.light),

  /// Two tiles merge into 256 or more.
  greatMerge(_Touch.medium),

  /// The game reaches its target.
  goal(_Touch.heavy),

  /// A move is undone or redone.
  undo(_Touch.selection),

  /// A piece turns.
  turn(_Touch.selection),

  /// The wave of a completed figure has passed.
  figureDone(_Touch.medium),

  /// An earned star lights.
  star(_Touch.light),

  /// The last earned star lights.
  lastStar(_Touch.medium),

  /// The game is lost.
  lost(_Touch.light);

  const GameMoment(this._touch, {this._every = 1});

  final _Touch _touch;

  // Of a run of equal moments, only one in this many is felt.
  final int _every;
}

/// Makes the player feel each [GameMoment] (spec §11) while the vibration of
/// the settings is on.
class GameFeedback {
  /// The feedback of a phone where [hapticsOn] tells whether it vibrates.
  const GameFeedback({required this._hapticsOn});

  final bool Function() _hapticsOn;

  /// Gives [moment], the [step]th of its run.
  void give(GameMoment moment, {int step = 0}) {
    if (!_hapticsOn() || step % moment._every != 0) {
      return;
    }
    switch (moment._touch) {
      case _Touch.selection:
        HapticFeedback.selectionClick().ignore();
      case _Touch.light:
        HapticFeedback.lightImpact().ignore();
      case _Touch.medium:
        HapticFeedback.mediumImpact().ignore();
      case _Touch.heavy:
        HapticFeedback.heavyImpact().ignore();
    }
  }
}
