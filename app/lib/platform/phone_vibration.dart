import 'package:flutter/services.dart';

import 'game_feedback.dart';

/// Makes the player feel each [GameMoment] (spec §11) while the vibration of
/// the settings is on.
class PhoneVibration implements IMomentListener {
  /// The vibration of a phone where [hapticsOn] tells whether it is on.
  const PhoneVibration({required this._hapticsOn});

  final bool Function() _hapticsOn;

  /// Of the tiles of a block, only one in this many is felt.
  static const int _everyTile = 2;

  @override
  void onMoment(
    GameMoment moment, {
    required int step,
    required int note,
    required int streak,
  }) {
    final ofABlock =
        moment == GameMoment.tileLands || moment == GameMoment.tileLeaves;
    if (_hapticsOn() && !(ofABlock && step % _everyTile != 0)) {
      _touchOf(moment)?.call().ignore();
    }
  }

  static Future<void> Function()? _touchOf(GameMoment moment) =>
      switch (moment) {
        GameMoment.screen ||
        GameMoment.lift ||
        GameMoment.take ||
        GameMoment.target ||
        GameMoment.trayPiece ||
        GameMoment.slide ||
        GameMoment.undo ||
        GameMoment.turn => HapticFeedback.selectionClick,
        GameMoment.back ||
        GameMoment.tileLands ||
        GameMoment.tileLeaves ||
        GameMoment.orb ||
        GameMoment.line ||
        GameMoment.merge ||
        GameMoment.star ||
        GameMoment.lost => HapticFeedback.lightImpact,
        GameMoment.drop ||
        GameMoment.snap ||
        GameMoment.greatMerge ||
        GameMoment.figureDone ||
        GameMoment.lastStar => HapticFeedback.mediumImpact,
        GameMoment.blockGone ||
        GameMoment.combo ||
        GameMoment.goal => HapticFeedback.heavyImpact,
        GameMoment.tap ||
        GameMoment.toggle ||
        GameMoment.refill ||
        GameMoment.ringLeaves ||
        GameMoment.spawn ||
        GameMoment.columnRises ||
        GameMoment.won => null,
      };
}
