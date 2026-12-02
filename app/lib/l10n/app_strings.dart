import 'package:flutter/widgets.dart';
import 'package:hexablock_application/hexablock_application.dart';

import 'app_strings.g.dart';

/// The texts of the app in one language (FR-10).
///
/// They come from `docs/ui/l10n/`, the strings of the mockups, through
/// `tool/generate-ui.mjs`. A placeholder such as `{level}` is filled from
/// the arguments.
class AppStrings {
  /// The texts of [language].
  const AppStrings(this.language);

  /// The language of the texts.
  final Language language;

  /// The text of [key], with each `{name}` replaced by `args[name]`.
  String text(String key, [Map<String, Object> args = const {}]) {
    var result =
        appStringsByLanguage[language.name]?[key] ??
        appStringsByLanguage['es']?[key] ??
        key;
    for (final entry in args.entries) {
      result = result.replaceAll('{${entry.key}}', '${entry.value}');
    }
    return result;
  }

  /// The texts of the closest [StringsScope].
  static AppStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StringsScope>()?.strings ??
      const AppStrings(Language.es);
}

/// Makes the texts of the chosen language available below it.
class StringsScope extends InheritedWidget {
  /// Creates the scope.
  const StringsScope({required this.strings, required super.child, super.key});

  /// The texts in use.
  final AppStrings strings;

  @override
  bool updateShouldNotify(StringsScope oldWidget) =>
      oldWidget.strings.language != strings.language;
}
