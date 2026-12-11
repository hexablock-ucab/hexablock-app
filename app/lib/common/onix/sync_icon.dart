import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/onix_motion.dart';
import 'onix_icons.dart';

/// What the sync icon shows (spec §6.3): a cloud with a check, a cloud with
/// turning arrows, a crossed cloud, or nothing for a guest. Each state has
/// its own shape, not only a color (NFR-07c).
enum SyncLook {
  /// Not signed in: no icon.
  guest,

  /// Progress synced.
  synced,

  /// A sync is running.
  syncing,

  /// No connection, or the last sync failed.
  offline,
}

/// The look of a player's sync (spec §6.3): nothing for a guest, turning
/// arrows while [syncing], then a check when [status] is synced and a
/// crossed cloud when offline or failed.
SyncLook syncLookOf({
  required bool signedIn,
  required bool syncing,
  required SyncStatus status,
}) => !signedIn
    ? SyncLook.guest
    : syncing
    ? SyncLook.syncing
    : status == SyncStatus.synced
    ? SyncLook.synced
    : SyncLook.offline;

/// The sync icon: its arrows turn once every 1200 ms while syncing, and
/// stay still when the system asks for reduced motion.
class SyncIcon extends StatefulWidget {
  /// An icon for [look], [size] wide, with [strokeWidth] on the 24 grid.
  const SyncIcon(
    this.look, {
    this.size = 18,
    this.strokeWidth = 1.5,
    this.color,
    super.key,
  });

  /// The state to show.
  final SyncLook look;

  /// The side of the icon.
  final double size;

  /// The stroke width on the 24 grid.
  final double strokeWidth;

  /// The stroke color; the [IconTheme] color when null.
  final Color? color;

  @override
  State<SyncIcon> createState() => _SyncIconState();
}

class _SyncIconState extends State<SyncIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: OnixMotion.syncSpin,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(SyncIcon old) {
    super.didUpdateWidget(old);
    _follow();
  }

  void _follow() {
    final turning =
        widget.look == SyncLook.syncing &&
        !MediaQuery.disableAnimationsOf(context);
    if (turning && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!turning && _spin.isAnimating) {
      _spin
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (widget.look) {
    SyncLook.guest => SizedBox.square(dimension: widget.size),
    SyncLook.synced => _icon(OnixIcons.syncOk),
    SyncLook.offline => _icon(OnixIcons.syncOff),
    SyncLook.syncing => AnimatedBuilder(
      animation: _spin,
      builder: (context, _) => StrokeIcon(
        OnixIcons.syncing,
        size: widget.size,
        strokeWidth: widget.strokeWidth,
        color: widget.color,
        turning: OnixIcons.syncArrows,
        turn: _spin.value,
      ),
    ),
  };

  Widget _icon(List<String> paths) => StrokeIcon(
    paths,
    size: widget.size,
    strokeWidth: widget.strokeWidth,
    color: widget.color,
  );
}
