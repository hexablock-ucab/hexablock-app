import 'game_feedback.dart';
import 'haptic_device.dart';

/// Makes the player feel each [GameMoment] (spec §11) while the vibration of
/// the settings is on.
class PhoneVibration implements IMomentListener {
  /// The vibration of [device] while [hapticsOn] tells it is on.
  const PhoneVibration(this._device, {required this._hapticsOn});

  final IHapticDevice _device;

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
    if (!_hapticsOn() || (ofABlock && step % _everyTile != 0)) {
      return;
    }
    if (_touchOf(moment) case final strength?) {
      _device.touch(strength);
    }
  }

  static TouchStrength? _touchOf(GameMoment moment) => switch (moment) {
    GameMoment.screen ||
    GameMoment.lift ||
    GameMoment.take ||
    GameMoment.target ||
    GameMoment.trayPiece ||
    GameMoment.slide ||
    GameMoment.undo ||
    GameMoment.turn => TouchStrength.selection,
    GameMoment.back ||
    GameMoment.tileLands ||
    GameMoment.tileLeaves ||
    GameMoment.orb ||
    GameMoment.line ||
    GameMoment.merge ||
    GameMoment.star ||
    GameMoment.lost => TouchStrength.light,
    GameMoment.drop ||
    GameMoment.snap ||
    GameMoment.greatMerge ||
    GameMoment.figureDone ||
    GameMoment.lastStar => TouchStrength.medium,
    GameMoment.blockGone ||
    GameMoment.combo ||
    GameMoment.goal => TouchStrength.heavy,
    GameMoment.tap ||
    GameMoment.toggle ||
    GameMoment.refill ||
    GameMoment.ringLeaves ||
    GameMoment.spawn ||
    GameMoment.columnRises ||
    GameMoment.won => null,
  };
}
