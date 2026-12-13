import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_icons.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';

/// A field of the account (spec §6.7): at least 58 high, with its label
/// always in sight and, under it, what is wrong or what is expected.
class AccountField extends StatefulWidget {
  /// The field of [label].
  const AccountField({
    required this.fieldKey,
    required this.label,
    required this.icon,
    required this.controller,
    this.error = '',
    this.hint = '',
    this.enabled = true,
    this.obscured = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
    super.key,
  });

  /// The key of the text field.
  final Key fieldKey;

  /// What the field asks for.
  final String label;

  /// The icon before it.
  final List<String> icon;

  /// The text.
  final TextEditingController controller;

  /// What is wrong; empty for nothing.
  final String error;

  /// What is expected, when nothing is wrong; empty for nothing.
  final String hint;

  /// Whether it can be typed in.
  final bool enabled;

  /// Whether the text is hidden.
  final bool obscured;

  /// The keyboard.
  final TextInputType? keyboardType;

  /// The key of the keyboard that ends the field.
  final TextInputAction? textInputAction;

  /// Called on every change.
  final ValueChanged<String>? onChanged;

  /// Called when the keyboard ends the field.
  final ValueChanged<String>? onSubmitted;

  /// What is after the text.
  final Widget? suffix;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_redraw);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    final danger = colors.color('danger');
    final wrong = widget.error.isNotEmpty;
    final note = wrong ? widget.error : widget.hint;
    final focused = _focus.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _focus.requestFocus,
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.only(left: 14, right: 4),
            decoration: BoxDecoration(
              color: colors.color('field'),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: wrong
                    ? danger
                    : colors.color(focused ? 'primary' : 'line-strong'),
              ),
              boxShadow: [
                if (focused)
                  BoxShadow(
                    color: colors.color('primary').withValues(alpha: .16),
                    spreadRadius: 4,
                  ),
              ],
            ),
            child: Row(
              spacing: 12,
              children: [
                StrokeIcon(
                  widget.icon,
                  size: 20,
                  color: wrong ? danger : muted,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.label,
                            style: OnixType.podiumDetail.copyWith(color: muted),
                          ),
                          TextField(
                            key: widget.fieldKey,
                            controller: widget.controller,
                            focusNode: _focus,
                            enabled: widget.enabled,
                            obscureText: widget.obscured,
                            keyboardType: widget.keyboardType,
                            textInputAction: widget.textInputAction,
                            autocorrect: false,
                            onChanged: widget.onChanged,
                            onSubmitted: widget.onSubmitted,
                            cursorColor: colors.color('star'),
                            style: OnixType.body.copyWith(
                              fontSize: 16,
                              color: colors
                                  .color('text')
                                  .withValues(alpha: widget.enabled ? 1 : .6),
                            ),
                            // The box around it is the field's; the theme draws none.
                            decoration: const InputDecoration(
                              isCollapsed: true,
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                widget.suffix ?? const SizedBox(width: 6),
              ],
            ),
          ),
        ),
        if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Semantics(
              liveRegion: wrong,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  if (wrong)
                    StrokeIcon(OnixIcons.warn, size: 16, color: danger),
                  Expanded(
                    child: Text(
                      note,
                      style: OnixType.rowDetail.copyWith(
                        color: wrong ? danger : muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
