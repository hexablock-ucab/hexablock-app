import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_motion.dart';
import '../../theme/onix_type.dart';

/// A notice over the board (spec §6.6): a pill that drops 14 px while it
/// fades in, stays 2400 ms and fades out; it never takes a touch. The
/// [strong] parts of its [text] are gold.
class OnixToast extends StatefulWidget {
  /// The notice [text]; [onGone] runs once it has left.
  const OnixToast({
    required this.text,
    required this.onGone,
    this.strong = const [],
    super.key,
  });

  /// What it says.
  final String text;

  /// The parts of [text] in gold.
  final List<String> strong;

  /// Called after it left.
  final VoidCallback onGone;

  @override
  State<OnixToast> createState() => _OnixToastState();
}

class _OnixToastState extends State<OnixToast>
    with SingleTickerProviderStateMixin {
  static final Duration _length =
      OnixMotion.mRing + OnixMotion.toast + OnixMotion.toastOut;

  late final AnimationController _life = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
    duration: _length,
  );

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void didUpdateWidget(OnixToast old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _play();
    }
  }

  void _play() => _life.forward(from: 0).whenComplete(() {
    if (mounted) {
      widget.onGone();
    }
  });

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _life,
        builder: (context, child) {
          final at = _length * _life.value;
          final entered = _part(at, OnixMotion.mRing);
          final left = _part(
            at - OnixMotion.mRing - OnixMotion.toast,
            OnixMotion.toastOut,
          );
          final e = OnixMotion.easeOutCubic.transform(entered);
          return Transform.translate(
            offset: Offset(0, reduced ? 0 : -14 * (1 - e)),
            child: Opacity(
              opacity: e * (1 - OnixMotion.easeInCubic.transform(left)),
              child: child,
            ),
          );
        },
        child: Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            decoration: BoxDecoration(
              color: colors.color('toast-bg'),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.color('toast-border')),
            ),
            child: Text.rich(
              TextSpan(children: _spans(const Color(0xFFD6B983))),
              textAlign: TextAlign.center,
              // The pill is graphite in both themes, so its ink is ivory.
              style: OnixType.body.copyWith(color: const Color(0xFFF3EEE4)),
            ),
          ),
        ),
      ),
    );
  }

  static double _part(Duration at, Duration length) =>
      (at.inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);

  List<TextSpan> _spans(Color gold) {
    final marks = [for (final part in widget.strong) RegExp.escape(part)];
    if (marks.isEmpty) {
      return [TextSpan(text: widget.text)];
    }
    final spans = <TextSpan>[];
    widget.text.splitMapJoin(
      RegExp(marks.join('|')),
      onMatch: (match) {
        spans.add(
          TextSpan(
            text: match[0],
            style: TextStyle(color: gold, fontWeight: FontWeight.w600),
          ),
        );
        return '';
      },
      onNonMatch: (text) {
        spans.add(TextSpan(text: text));
        return '';
      },
    );
    return spans;
  }
}
