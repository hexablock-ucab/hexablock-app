import 'package:material_ui/material_ui.dart';

/// The Ónix type scale (spec §2.3), in Geist 400 and 600. Widgets take a
/// named style and add the color of their theme; the sizes, weights, line
/// heights and tracking come from the prototype `ronda-2.html` and live here
/// only. Tracking is given in em in the spec and stored here in pixels; it is
/// 0 where the spec gives none, or the Material theme would add its own.
abstract final class OnixType {
  /// The bundled typeface family declared in `app/pubspec.yaml`.
  static const String family = 'Geist';

  /// Tabular figures for every number the player reads.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// «HexaBlock» on the home screen.
  static const TextStyle brand = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 27,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: 27 * -0.025,
  );

  /// The game name on a home carousel card.
  static const TextStyle cardTitle = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 25,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: 25 * -0.02,
  );

  /// The title of the pause, how-to-play and result sheets.
  static const TextStyle sheetTitle = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: 26 * -0.02,
  );

  /// The points on the result sheet.
  static const TextStyle resultPoints = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 40,
    fontWeight: FontWeight.w600,
    height: 1.1,
    fontFeatures: tabular,
  );

  /// The heading of a group of rows.
  static const TextStyle groupTitle = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.45,
    letterSpacing: 0,
  );

  /// The second line of a row.
  static const TextStyle rowDetail = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.35,
    letterSpacing: 0,
  );

  /// An option of a segmented selector.
  static const TextStyle segment = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.2,
    letterSpacing: 0,
  );

  /// The name of a podium place.
  static const TextStyle podiumName = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
  );

  /// The figure of a podium place.
  static const TextStyle podiumFigure = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// The line under a podium figure.
  static const TextStyle podiumDetail = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// A header of the ranking table.
  static const TextStyle tableHeader = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0,
  );

  /// A cell of the ranking table.
  static const TextStyle tableCell = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Why a game is lost, over its board (spec §7.6).
  static const TextStyle defeatTitle = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -.52,
  );

  /// The title of an anchored sheet (spec §6.7).
  static const TextStyle dockTitle = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 20 * -0.02,
  );

  /// «Combo ×L» and «Racha ×s» over the board, with a black shadow .5 two
  /// pixels below.
  static const TextStyle comboLabel = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 34,
    fontWeight: FontWeight.w600,
    fontFeatures: tabular,
    shadows: [Shadow(color: Color(0x80000000), offset: Offset(0, 2))],
  );

  /// A figure of the HUD row (points, moves, time).
  static const TextStyle hudFigure = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: 22 * -0.01,
    fontFeatures: tabular,
  );

  /// The game name in the HUD bar.
  static const TextStyle barTitle = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: 17 * -0.01,
  );

  /// The text of a button.
  static const TextStyle button = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  /// The text of a small button.
  static const TextStyle smallButton = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  /// The text of sheets and cards.
  static const TextStyle body = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// «Nivel 5», «Partida libre»; shown in `text-muted`.
  static const TextStyle subtitle = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );

  /// HUD labels and chips, in `text-muted` and never in capitals.
  static const TextStyle label = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// A floating «+N», with a black shadow .55 at 1.5 pixels. Placing in
  /// Lines and Merge uses 15 and the line clear 19 in gold (spec §2.3).
  static const TextStyle plus = TextStyle(
    fontFamily: family,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    fontFeatures: tabular,
    shadows: [Shadow(color: Color(0x8C000000), offset: Offset(0, 1.5))],
  );
}
