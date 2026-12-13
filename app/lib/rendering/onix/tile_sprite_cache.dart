import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A recorded tile: its image and where that image goes around the anchor.
typedef TileSprite = ({ui.Image image, Rect box});

/// Each Ónix tile painted once (specification §5.5): the first time a key is
/// drawn its picture is recorded and turned into an image at the device
/// density × 1.25; after that the board only places, scales and fades that
/// image. The prototype's `mk` and `spr`.
class TileSpriteCache {
  /// A cache for a screen of [density] device pixels per logical pixel; by
  /// default the density of the app's view.
  TileSpriteCache({this._density});

  final double? _density;
  final Map<String, TileSprite> _sprites = {};
  int _recordings = 0;

  /// How many sprites were recorded; each key is recorded once.
  int get recordings => _recordings;

  /// The resolution of the images: device pixels per logical pixel × 1.25.
  double get resolution =>
      (_density ??
          ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ??
          3) *
      1.25;

  /// Draws the sprite [key] with its anchor at [at], scaled by [scale] and
  /// faded to [opacity], composed with [blend]. The first time, [record]
  /// paints it inside [box] (relative to its anchor).
  void draw(
    Canvas canvas,
    String key,
    Rect box,
    Offset at,
    void Function(Canvas canvas) record, {
    double scale = 1,
    double opacity = 1,
    BlendMode blend = BlendMode.srcOver,
  }) {
    final sprite = _sprites[key] ??= _record(box, record);
    final b = sprite.box;
    canvas.drawImageRect(
      sprite.image,
      Rect.fromLTWH(
        0,
        0,
        sprite.image.width.toDouble(),
        sprite.image.height.toDouble(),
      ),
      Rect.fromLTWH(
        at.dx + b.left * scale,
        at.dy + b.top * scale,
        b.width * scale,
        b.height * scale,
      ),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = blend
        ..color = Color.fromRGBO(0, 0, 0, opacity),
    );
  }

  /// Drops every sprite, for example when the screen density changes.
  void clear() {
    for (final sprite in _sprites.values) {
      sprite.image.dispose();
    }
    _sprites.clear();
  }

  TileSprite _record(Rect box, void Function(Canvas canvas) record) {
    final k = resolution;
    final width = (box.width * k).ceil();
    final height = (box.height * k).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(k)
      ..translate(-box.left, -box.top);
    record(canvas);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    _recordings++;
    // The image covers whole device pixels, so its box grows to match them.
    return (
      image: image,
      box: Rect.fromLTWH(box.left, box.top, width / k, height / k),
    );
  }
}
