// Draws the app icon and the native launch images from the same painters the app
// uses (spec 6.8), and writes them where each platform looks for them.
//
// Usage, from app/: flutter test tool/draw_app_icons.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/common/onix/hexa_logo.dart';
import 'package:hexablock_app/launch/splash_mark.dart';

// The radius of the mark as a share of the side of the icon.
const double _markShare = .37;
// Android shows the middle 72 of the 108 dp of an adaptive icon.
const double _adaptiveShare = _markShare * 72 / 108;
// A maskable web icon may be cropped to a circle of 80 % of its side.
const double _maskableShare = .32;

const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

const _ios = 'ios/Runner/Assets.xcassets';
const _res = 'android/app/src/main/res';

void _background(Canvas canvas, double side) {
  canvas.drawRect(
    Rect.fromLTWH(0, 0, side, side),
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(side / 2, 0),
        side * 1.05,
        const [Color(0xFF2A2D33), Color(0xFF0C0D0F)],
        const [0, .75],
      ),
  );
}

void _mark(Canvas canvas, double side, double share) =>
    HexaLogo.paint(canvas, Offset(side / 2, side / 2), side * share);

// The face of the mark alone, for the themed icon of Android.
void _silhouette(Canvas canvas, double side) {
  final outline = HexaLogo.outline(
    Offset(side / 2, side / 2),
    side * _adaptiveShare,
  );
  canvas.drawPath(
    Path()..addPolygon(outline, true),
    Paint()..color = const Color(0xFFFFFFFF),
  );
}

Future<ui.Image> _draw(
  int width,
  int height,
  void Function(Canvas canvas) paint,
) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  return recorder.endRecording().toImage(width, height);
}

Future<void> _write(String file, Uint8List bytes) async {
  File(file)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes);
}

/// A square icon with no alpha channel, which iOS refuses.
Future<void> _icon(String file, int side, double share) async {
  final image = await _draw(side, side, (canvas) {
    _background(canvas, side.toDouble());
    _mark(canvas, side.toDouble(), share);
  });
  await _write(file, await _opaquePng(image));
}

/// A picture with transparency.
Future<void> _layer(
  String file,
  int width,
  int height,
  void Function(Canvas canvas) paint,
) async {
  final image = await _draw(width, height, paint);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  await _write(file, bytes!.buffer.asUint8List());
}

/// The empty plate that waits for the mark, at [scale] pixels per point, in
/// the middle of a picture of [size] points.
Future<void> _plate(String file, Size size, double scale) => _layer(
  file,
  (size.width * scale).round(),
  (size.height * scale).round(),
  (canvas) {
    canvas.scale(scale);
    const SplashMarkPainter().paint(canvas, size);
  },
);

Future<Uint8List> _opaquePng(ui.Image image) async {
  final data = await image.toByteData();
  final rgba = data!.buffer.asUint8List();
  final side = image.width;
  final lines = Uint8List((side * 3 + 1) * image.height);
  var out = 0;
  var at = 0;
  for (var y = 0; y < image.height; y++) {
    lines[out++] = 0;
    for (var x = 0; x < side; x++) {
      lines.setRange(out, out + 3, rgba, at);
      out += 3;
      at += 4;
    }
  }
  final header = ByteData(13)
    ..setUint32(0, side)
    ..setUint32(4, image.height)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  return Uint8List.fromList([
    137,
    80,
    78,
    71,
    13,
    10,
    26,
    10,
    ..._chunk('IHDR', header.buffer.asUint8List()),
    ..._chunk('IDAT', ZLibCodec(level: 9).encode(lines)),
    ..._chunk('IEND', const []),
  ]);
}

List<int> _chunk(String type, List<int> data) {
  final body = [...ascii.encode(type), ...data];
  var crc = 0xFFFFFFFF;
  for (final byte in body) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc.isOdd ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  List<int> word(int value) => [
    for (var shift = 24; shift >= 0; shift -= 8) (value >> shift) & 0xFF,
  ];
  return [...word(data.length), ...body, ...word(crc ^ 0xFFFFFFFF)];
}

void main() {
  test('draws the icons and the launch images', () async {
    await _icon('web/favicon.png', 48, .42);
    for (final side in [192, 512]) {
      await _icon('web/icons/Icon-$side.png', side, _markShare);
      await _icon('web/icons/Icon-maskable-$side.png', side, _maskableShare);
    }
    await _icon('web/icons/apple-touch-icon.png', 180, _markShare);
    await _plate('web/icons/launch.png', SplashMarkPainter.room, 3);

    const iosSet = '$_ios/AppIcon.appiconset';
    final contents = jsonDecode(
      File('$iosSet/Contents.json').readAsStringSync(),
    ) as Map<String, Object?>;
    for (final entry in contents['images']! as List<Object?>) {
      final image = entry! as Map<String, Object?>;
      final points = double.parse((image['size']! as String).split('x').first);
      final scale = int.parse((image['scale']! as String).replaceAll('x', ''));
      await _icon(
        '$iosSet/${image['filename']}',
        (points * scale).round(),
        _markShare,
      );
    }
    for (final (suffix, scale) in [('', 1), ('@2x', 2), ('@3x', 3)]) {
      await _plate(
        '$_ios/LaunchImage.imageset/LaunchImage$suffix.png',
        SplashMarkPainter.room,
        scale.toDouble(),
      );
    }

    for (final MapEntry(key: density, value: scale) in _densities.entries) {
      final icon = (48 * scale).round();
      final layer = (108 * scale).round();
      final mipmap = '$_res/mipmap-$density';
      await _icon('$mipmap/ic_launcher.png', icon, _markShare);
      await _layer(
        '$mipmap/ic_launcher_background.png',
        layer,
        layer,
        (canvas) => _background(canvas, layer.toDouble()),
      );
      await _layer(
        '$mipmap/ic_launcher_foreground.png',
        layer,
        layer,
        (canvas) => _mark(canvas, layer.toDouble(), _adaptiveShare),
      );
      await _layer(
        '$mipmap/ic_launcher_monochrome.png',
        layer,
        layer,
        (canvas) => _silhouette(canvas, layer.toDouble()),
      );
      await _plate(
        '$_res/drawable-$density/launch_mark.png',
        SplashMarkPainter.room,
        scale,
      );
      // Android 12 and later draws its own splash screen around a 288 dp icon.
      await _plate(
        '$_res/drawable-$density/splash_icon.png',
        const Size.square(288),
        scale,
      );
    }
  });
}
