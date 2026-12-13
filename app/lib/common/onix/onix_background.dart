import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';

/// The background of every screen (spec §6.1): `bg` with a radial gradient
/// from `bg-2` at the top centre to `bg` at 64 %, an ellipse of 130 % of the
/// width by 60 % of the height.
class OnixBackground extends StatelessWidget {
  /// Paints the background behind [child].
  const OnixBackground({required this.child, super.key});

  /// What goes on top.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    return CustomPaint(
      painter: _BackgroundPainter(colors.color('bg-2'), colors.color('bg')),
      child: child,
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter(this.top, this.base);

  final Color top;
  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = base);
    final radiusX = size.width * 1.3;
    final radiusY = size.height * 0.6;
    final centre = Offset(size.width / 2, 0);
    // A circle of radius [radiusX], squashed vertically into the ellipse.
    final squash = Matrix4.identity()
      ..translateByDouble(centre.dx, centre.dy, 0, 1)
      ..scaleByDouble(1, radiusY / radiusX, 1, 1)
      ..translateByDouble(-centre.dx, -centre.dy, 0, 1);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          centre,
          radiusX,
          [top, base],
          const [0, 0.64],
          TileMode.clamp,
          squash.storage,
        ),
    );
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) =>
      old.top != top || old.base != base;
}

/// A screen of the Ónix interface: [OnixBackground] behind a transparent
/// [Scaffold], so restyled screens keep their structure (spec §6.7).
class OnixScaffold extends StatelessWidget {
  /// A scaffold with the Ónix background.
  const OnixScaffold({
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    super.key,
  });

  /// The bar on top, if any.
  final PreferredSizeWidget? appBar;

  /// The content.
  final Widget body;

  /// A bar at the bottom, if any.
  final Widget? bottomNavigationBar;

  /// A floating button, if any.
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) => OnixBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
    ),
  );
}
