import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

/// Builds with the current preferences of [settings] and again whenever one
/// changes, so a sheet shows its own switches move.
class SettingsBuilder extends StatefulWidget {
  /// Builds [builder] over [settings].
  const SettingsBuilder({
    required this.settings,
    required this.builder,
    super.key,
  });

  /// The preferences shown and changed.
  final SettingsViewModel settings;

  /// Builds the content with the preferences of now.
  final Widget Function(BuildContext context, Preferences preferences) builder;

  @override
  State<SettingsBuilder> createState() => _SettingsBuilderState();
}

class _SettingsBuilderState extends State<SettingsBuilder> {
  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.settings.current);
}
