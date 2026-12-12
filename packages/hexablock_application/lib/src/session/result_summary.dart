import 'session_view.dart';

/// What the result sheet of a finished game says (spec §6.5, C-20), as the
/// presenter of each variant decides, so the sheet never asks which game
/// ended: the translation keys of its title, of its lead (with [leadArgs])
/// and of the button that plays again, the [score] to count up (null for a
/// game that shows none) and its rows, read like the figures of the HUD.
typedef ResultSummary = ({
  String titleKey,
  String leadKey,
  Map<String, Object> leadArgs,
  String retryKey,
  int? score,
  List<StatLine> lines,
});
