import 'dart:math' as math;

import 'game_audio.dart';
import 'game_feedback.dart';

/// The sound of each [GameMoment] (spec §10.3), in one scale, so the steps of
/// a run rise without going out of tune.
class GameSounds implements IMomentListener {
  /// The sounds on [audio]. [runs] says, by game id, the sounds with many
  /// pitches that a game uses (the start of their file names), to have them
  /// ready before they are needed; a game without them only loads them late.
  GameSounds(IGameAudio audio, {this._runs = const {}}) : _audio = audio;

  final IGameAudio _audio;
  final Map<String, List<String>> _runs;

  static const String _folder = 'audio/';
  static const int _greatestMerge = 16384;

  /// The sounds of one pitch, which any game may use.
  static const List<String> _single = [
    'click_002', 'toggle_001', 'tick_002', 'lift', 'drop', 'back', 'refill', //
    'bloom', 'orb', 'chord_2', 'chord_3', 'swish', 'spawn', 'target', 'undo',
    'snap', 'remove', 'win', 'lose', 'star_1', 'star_2', 'star_3',
  ];

  /// The sounds of many pitches, by the start of their names.
  static final Map<String, List<String>> _pitched = {
    'land': [for (var i = 0; i < 14; i++) _land(i)],
    for (final rise in [0, 2, 4, 6])
      'pop_s$rise': [for (var i = 0; i < 10; i++) _pop(i, rise)],
    'merge': [for (var v = 2; v <= _greatestMerge; v *= 2) _merge(v)],
  };

  /// Every file the sounds use, relative to `assets/`.
  static Set<String> get everyAsset => {
    for (final name in [..._single, ..._pitched.values.expand((run) => run)])
      _assetOf(name),
  };

  /// Gets ready what [gameId] plays; an empty id, what the menus do.
  void prepareFor(String gameId) => _audio.prepare({
    for (final name in [
      ..._single,
      for (final run in _runs[gameId] ?? const <String>[]) ...?_pitched[run],
    ])
      _assetOf(name),
  });

  @override
  void onMoment(
    GameMoment moment, {
    required int step,
    required int note,
    required int streak,
  }) {
    final name = _nameOf(moment, note, streak);
    if (name.isNotEmpty) {
      _audio.play(_assetOf(name));
    }
  }

  static String _assetOf(String name) => '$_folder$name.wav';

  static String _land(int note) => 'land_${_two(note.clamp(0, 13))}';

  static String _pop(int note, int rise) =>
      'pop_s${rise}_${_two(note.clamp(0, 9))}';

  static String _merge(int value) =>
      'merge_${'${math.min(value, _greatestMerge)}'.padLeft(4, '0')}';

  static String _two(int n) => '$n'.padLeft(2, '0');

  static String _nameOf(GameMoment moment, int note, int streak) =>
      switch (moment) {
        GameMoment.tap => 'click_002',
        GameMoment.toggle => 'toggle_001',
        GameMoment.lift => 'lift',
        GameMoment.take => 'remove',
        GameMoment.drop => 'drop',
        GameMoment.snap => 'snap',
        GameMoment.back => 'back',
        GameMoment.refill => 'refill',
        GameMoment.tileLands => _land(note),
        GameMoment.tileLeaves || GameMoment.columnRises => _pop(note, 0),
        // A streak raises the wave two semitones each time, up to six.
        GameMoment.ringLeaves => _pop(note, (2 * (streak - 1)).clamp(0, 6)),
        GameMoment.blockGone => 'bloom',
        GameMoment.orb => 'orb',
        GameMoment.combo => note >= 3 ? 'chord_3' : 'chord_2',
        GameMoment.slide => 'swish',
        GameMoment.merge || GameMoment.greatMerge => _merge(note),
        GameMoment.spawn => 'spawn',
        GameMoment.goal => 'target',
        GameMoment.undo => 'undo',
        GameMoment.turn => 'tick_002',
        GameMoment.star || GameMoment.lastStar => 'star_${note + 1}',
        GameMoment.won => 'win',
        GameMoment.lost => 'lose',
        GameMoment.screen ||
        GameMoment.target ||
        GameMoment.trayPiece ||
        GameMoment.line ||
        GameMoment.figureDone => '',
      };
}
